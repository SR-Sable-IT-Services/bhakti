// Zero-dependency dev server for the Bhakti API (docs/api/openapi.yaml).
// Panchang is really computed (backend/panchang); rashi predictions and
// Dinvishesh are placeholder text for development and contract tests only.
import http from 'node:http';
import { computePanchang, findLocation, LOCATIONS } from '../panchang/panchang.mjs';

export const RASHIS = ['mesha', 'vrishabha', 'mithuna', 'karka', 'simha', 'kanya',
  'tula', 'vrishchika', 'dhanu', 'makara', 'kumbha', 'meena'];
const LANGS = ['mr', 'en'];
const COLOURS = { mr: ['लाल', 'पिवळा', 'हिरवा', 'निळा'], en: ['Red', 'Yellow', 'Green', 'Blue'] };

const dayNumber = (date) => Math.floor(Date.parse(`${date}T00:00:00Z`) / 86400000);
const isDate = (s) => /^\d{4}-\d{2}-\d{2}$/.test(s ?? '') && !Number.isNaN(Date.parse(s));
const addDays = (date, n) => new Date(Date.parse(`${date}T00:00:00Z`) + n * 86400000)
  .toISOString().slice(0, 10);

export function buildBundle({ date, lang, rashi, location }) {
  const n = dayNumber(date);
  const mr = lang === 'mr';
  return {
    date, lang, rashi, location,
    cards: [
      { type: 'panchang', version: 1, payload: computePanchang({ date, location, lang }) },
      { type: 'rashi_prediction', version: 1, payload: {
        headline: mr ? 'आजचा दिवस शुभ आहे (नमुना मजकूर)' : 'A good day ahead (sample text)',
        overall: mr ? 'हा केवळ नमुना मजकूर आहे.' : 'This is placeholder content only.',
        career: mr ? 'कामात प्रगती.' : 'Steady progress at work.',
        luckyColour: COLOURS[lang][(n + RASHIS.indexOf(rashi)) % 4],
        luckyNumber: ((n + RASHIS.indexOf(rashi)) % 9) + 1,
        caution: mr ? 'घाईत निर्णय टाळा.' : 'Avoid hasty decisions.' } },
      { type: 'dinvishesh', version: 1, payload: { items: [
        { kind: 'event', year: 1950, text: mr ? 'नमुना ऐतिहासिक घटना.' : 'Sample historical event.' },
        { kind: 'birth', year: 1900, text: mr ? 'नमुना जन्म.' : 'Sample birth.' }] } },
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

export function createServer() {
  return http.createServer((req, res) => {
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
    if (url.pathname === '/v1/bundle') return send(200, buildBundle(q));
    const days = Number(q.p.get('days') ?? 7);
    if (!Number.isInteger(days) || days < 1 || days > 14) {
      return send(400, { error: 'days must be 1..14' });
    }
    return send(200, { bundles: Array.from({ length: days },
      (_, i) => buildBundle({ ...q, date: addDays(q.date, i) })) });
  });
}

if (import.meta.url === `file://${process.argv[1]}`) {
  const port = Number(process.env.PORT ?? 8787);
  createServer().listen(port, () => console.log(`mock API on :${port}`));
}
