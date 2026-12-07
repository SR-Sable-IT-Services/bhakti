// Local reviewer tool: node review-server.mjs   (needs REVIEW_TOKEN)
// Binds to 127.0.0.1 only. Put it behind real auth before exposing it.
import { timingSafeEqual } from 'node:crypto';
import http from 'node:http';
import { fileURLToPath } from 'node:url';
import { approveEntry, editEntry, rejectEntry } from './review.mjs';
import { approveItem, editItem, rejectItem } from '../dinvishesh/review.mjs';
import { DINVISHESH_PAGE } from './dinvishesh-page.mjs';
import { REVIEW_PAGE } from './review-page.mjs';
import { DinviseshStore } from '../dinvishesh/store.mjs';
import { FileStore } from './store.mjs';

const MAX_BODY = 1_000_000;

function tokenOk(header, token) {
  const given = Buffer.from((header ?? '').replace(/^Bearer /, ''));
  const want = Buffer.from(token);
  return given.length === want.length && timingSafeEqual(given, want);
}

async function readJson(req) {
  let size = 0;
  const chunks = [];
  for await (const c of req) {
    size += c.length;
    if (size > MAX_BODY) throw new RangeError('body too large');
    chunks.push(c);
  }
  return chunks.length ? JSON.parse(Buffer.concat(chunks).toString('utf8')) : {};
}

export function createReviewServer({ store: dailyStore, token, dinviseshStore, weeklyStore }) {
  if (!token || token.length < 12) throw new Error('REVIEW_TOKEN must be at least 12 characters');
  return http.createServer(async (req, res) => {
    const url = new URL(req.url, 'http://localhost');
    const send = (code, body, type = 'application/json; charset=utf-8') => {
      res.writeHead(code, { 'content-type': type, 'cache-control': 'no-store' });
      res.end(type.startsWith('application/json') ? JSON.stringify(body) : body);
    };
    // /api/weekly/... is the same API over the weekly store (keyed by Monday).
    let store = dailyStore;
    if (url.pathname.startsWith('/api/weekly/')) {
      if (!weeklyStore) return send(404, { error: 'weekly review is not enabled' });
      store = weeklyStore;
      url.pathname = url.pathname.replace('/api/weekly', '/api');
    }
    if (req.method === 'GET' && url.pathname === '/') {
      return send(200, REVIEW_PAGE, 'text/html; charset=utf-8');
    }
    if (req.method === 'GET' && url.pathname === '/dinvishesh' && dinviseshStore) {
      return send(200, DINVISHESH_PAGE, 'text/html; charset=utf-8');
    }
    if (!url.pathname.startsWith('/api/')) return send(404, { error: 'not found' });
    if (!tokenOk(req.headers.authorization, token)) return send(401, { error: 'unauthorized' });
    try {
      if (req.method === 'GET' && url.pathname === '/api/entries') {
        return send(200, { entries: await store.list(url.searchParams.get('date') ?? '') });
      }
      if (dinviseshStore && url.pathname.startsWith('/api/dinvishesh')) {
        return await handleDinvishesh(req, res, url, send, dinviseshStore);
      }
      const m = url.pathname.match(/^\/api\/entries\/(\d{4}-\d{2}-\d{2})\/([a-z]+)(\/approve|\/reject)?$/);
      if (!m) return send(404, { error: 'not found' });
      const [, date, rashi, action] = m;
      if (Number(req.headers['content-length'] ?? 0) > MAX_BODY) {
        res.setHeader('connection', 'close');
        return send(413, { error: 'body too large' });
      }
      const body = await readJson(req);
      if (req.method === 'PUT' && !action) {
        return send(200, await editEntry(store, { date, rashi, content: body.content, reviewer: body.reviewer }));
      }
      if (req.method === 'POST' && action === '/approve') {
        return send(200, await approveEntry(store, { date, rashi, reviewer: body.reviewer }));
      }
      if (req.method === 'POST' && action === '/reject') {
        return send(200, await rejectEntry(store, { date, rashi, reviewer: body.reviewer, reason: body.reason }));
      }
      return send(405, { error: 'method not allowed' });
    } catch (e) {
      if (e instanceof RangeError && e.message === 'body too large') {
        res.setHeader('connection', 'close');
        send(413, { error: e.message });
        return req.destroy();
      }
      return send(400, { error: String(e.message ?? e) });
    }
  });
}

async function handleDinvishesh(req, res, url, send, store) {
  if (req.method === 'GET' && url.pathname === '/api/dinvishesh') {
    return send(200, await store.load(url.searchParams.get('day') ?? ''));
  }
  const m = url.pathname.match(/^\/api\/dinvishesh\/(\d\d-\d\d)\/([0-9a-f]{12})(\/approve|\/reject)?$/);
  if (!m) return send(404, { error: 'not found' });
  const [, monthDay, id, action] = m;
  if (Number(req.headers['content-length'] ?? 0) > MAX_BODY) {
    res.setHeader('connection', 'close');
    return send(413, { error: 'body too large' });
  }
  const body = await readJson(req);
  const reviewer = body.reviewer;
  if (req.method === 'PUT' && !action) {
    return send(200, await editItem(store, { monthDay, id, text: body.text, year: body.year ?? undefined, reviewer }));
  }
  if (req.method === 'POST' && action === '/approve') return send(200, await approveItem(store, { monthDay, id, reviewer }));
  if (req.method === 'POST' && action === '/reject') return send(200, await rejectItem(store, { monthDay, id, reviewer }));
  return send(405, { error: 'method not allowed' });
}
if (import.meta.url === `file://${process.argv[1]}`) {
  const dir = process.env.CONTENT_DIR ?? fileURLToPath(new URL('./data', import.meta.url));
  const port = Number(process.env.PORT ?? 8788);
  const dvDir = process.env.DINVISHESH_DIR ?? fileURLToPath(new URL('../dinvishesh/data', import.meta.url));
  createReviewServer({ store: new FileStore(dir), token: process.env.REVIEW_TOKEN,
    dinviseshStore: new DinviseshStore(dvDir) })
    .listen(port, '127.0.0.1', () => console.log(`review UI on http://127.0.0.1:${port}`));
}
