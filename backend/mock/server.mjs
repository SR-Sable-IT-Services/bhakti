// Zero-dependency dev server for the Bhakti API (docs/api/openapi.yaml).
// Panchang is computed (backend/panchang); rashi forecasts come from the
// reviewed-content store (backend/content, approved entries only); Dinvishesh
// comes from backend/dinvishesh (approved items only).
import http from 'node:http';
import { fileURLToPath } from 'node:url';
import { FileStore } from '../content/store.mjs';
import { DinviseshStore, monthDayOf } from '../dinvishesh/store.mjs';
import { computePanchang, findLocation, LOCATIONS } from '../panchang/panchang.mjs';

export const RASHIS = ['mesha', 'vrishabha', 'mithuna', 'karka', 'simha', 'kanya',
  'tula', 'vrishchika', 'dhanu', 'makara', 'kumbha', 'meena'];
const LANGS = ['mr', 'en'];

const isDate = (s) => /^\d{4}-\d{2}-\d{2}$/.test(s ?? '') && !Number.isNaN(Date.parse(s));
const addDays = (date, n) => new Date(Date.parse(`${date}T00:00:00Z`) + n * 86400000)
  .toISOString().slice(0, 10);

/**
 * Builds one day's bundle. The rashi forecast card is included only when a
 * reviewer has approved text for that date and rashi; otherwise it is omitted
 * and the app simply shows no forecast card.
 */
export async function buildBundle({ date, lang, rashi, location }, store, dvStore) {
    const approved = await store?.getApproved(date, rashi);
  const dvItems = (await dvStore?.getApproved(monthDayOf(date), lang)) ?? [];
  const dinvishesh = dvItems.length === 0 ? [] : [{
    type: 'dinvishesh', version: 1,
    payload: { items: dvItems.map((i) => ({
      kind: i.kind, ...(i.year ? { year: i.year } : {}), text: i.text[lang],
      ...(i.source.license ? { source: i.source.name, sourceUrl: i.source.url } : {}),
    })) },
  }];
  const forecast = approved ? [{ type: 'rashi_prediction', version: 1, payload: approved.content[lang] }] : [];
  return {
    date, lang, rashi, location,
    cards: [
      { type: 'panchang', version: 1, payload: computePanchang({ date, location, lang }) },
      ...forecast,
      ...dinvishesh,
    ],
  };
}

function parseQuery(url) {
  const p = url.searchParams;
  const date = p.get('date');
  const lang = p.get('lang') ?? 'mr';
  const rashi = p.get('rashi');
  const location = p.get('location') ?? 'pune';
  if (!isDate(date)) return { error: 'date must be YYYY-MM-DD' };
  if (!LANGS.includes(lang)) return { error: `lang must be one of ${LANGS.join(', ')}` };
  if (!RASHIS.includes(rashi)) return { error: 'rashi is missing or unknown' };
  if (!findLocation(location)) {
    return { error: `location must be one of ${LOCATIONS.map((l) => l.key).join(', ')}` };
  }
  return { date, lang, rashi, location, p };
}

export function createServer({ store, dinviseshStore } = {}) {
  return http.createServer(async (req, res) => {
    const url = new URL(req.url, 'http://localhost');
    const send = (code, body) => {
      res.writeHead(code, { 'content-type': 'application/json; charset=utf-8' });
      res.end(JSON.stringify(body));
    };
    if (req.method !== 'GET') return send(405, { error: 'method not allowed' });
    if (url.pathname !== '/v1/bundle' && url.pathname !== '/v1/bundles') {
      return send(404, { error: 'not found' });
    }
    const q = parseQuery(url);
    if (q.error) return send(400, { error: q.error });
    if (url.pathname === '/v1/bundle') return send(200, await buildBundle(q, store, dinviseshStore));
    const days = Number(q.p.get('days') ?? 7);
    if (!Number.isInteger(days) || days < 1 || days > 14) {
      return send(400, { error: 'days must be 1..14' });
    }
    const bundles = [];
    for (let i = 0; i < days; i++) bundles.push(await buildBundle({ ...q, date: addDays(q.date, i) }, store, dinviseshStore));
    return send(200, { bundles });
  });
}

if (import.meta.url === `file://${process.argv[1]}`) {
  const port = Number(process.env.PORT ?? 8787);
  const dir = process.env.CONTENT_DIR ?? fileURLToPath(new URL('../content/data', import.meta.url));
  const dvDir = process.env.DINVISHESH_DIR ?? fileURLToPath(new URL('../dinvishesh/data', import.meta.url));
  createServer({ store: new FileStore(dir), dinviseshStore: new DinviseshStore(dvDir) }).listen(port, () => console.log(`mock API on :${port}`));
}
