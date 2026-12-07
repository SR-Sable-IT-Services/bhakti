// Local reviewer tool: node review-server.mjs   (needs REVIEW_TOKEN)
// Binds to 127.0.0.1 only. Put it behind real auth before exposing it.
import { timingSafeEqual } from 'node:crypto';
import http from 'node:http';
import { fileURLToPath } from 'node:url';
import { approveEntry, editEntry, rejectEntry } from './review.mjs';
import { REVIEW_PAGE } from './review-page.mjs';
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

export function createReviewServer({ store, token }) {
  if (!token || token.length < 12) throw new Error('REVIEW_TOKEN must be at least 12 characters');
  return http.createServer(async (req, res) => {
    const url = new URL(req.url, 'http://localhost');
    const send = (code, body, type = 'application/json; charset=utf-8') => {
      res.writeHead(code, { 'content-type': type, 'cache-control': 'no-store' });
      res.end(type.startsWith('application/json') ? JSON.stringify(body) : body);
    };
    if (req.method === 'GET' && url.pathname === '/') {
      return send(200, REVIEW_PAGE, 'text/html; charset=utf-8');
    }
    if (!url.pathname.startsWith('/api/')) return send(404, { error: 'not found' });
    if (!tokenOk(req.headers.authorization, token)) return send(401, { error: 'unauthorized' });
    try {
      if (req.method === 'GET' && url.pathname === '/api/entries') {
        return send(200, { entries: await store.list(url.searchParams.get('date') ?? '') });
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

if (import.meta.url === `file://${process.argv[1]}`) {
  const dir = process.env.CONTENT_DIR ?? fileURLToPath(new URL('./data', import.meta.url));
  const port = Number(process.env.PORT ?? 8788);
  createReviewServer({ store: new FileStore(dir), token: process.env.REVIEW_TOKEN })
    .listen(port, '127.0.0.1', () => console.log(`review UI on http://127.0.0.1:${port}`));
}
