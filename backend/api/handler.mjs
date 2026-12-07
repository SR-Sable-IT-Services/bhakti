// Transport-independent Bhakti API logic (docs/api/openapi.yaml), shared by the
// local dev server (backend/mock) and the Firebase function (backend/firebase).
// Panchang is computed (backend/panchang); rashi forecasts come from the
// reviewed-content store (approved entries only); Dinvishesh comes from the
// Dinvishesh store (approved items only).
import { weekEndOf, weekStartOf } from '../content/weeks.mjs';
import { voiceKey, voiceScriptFor } from './voice-script.mjs';
import { monthDayOf } from '../dinvishesh/store.mjs';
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
export async function buildBundle({ date, lang, rashi, location }, store, dvStore, voice, weeklyStore) {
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
  // Weekly outlook: shown on every day of its week once a reviewer approved it.
  const weekStart = weekStartOf(date);
  const weeklyApproved = await weeklyStore?.getApproved(weekStart, rashi);
  const weekly = weeklyApproved ? [{ type: 'rashi_weekly', version: 1,
    payload: { weekStart, weekEnd: weekEndOf(weekStart), ...weeklyApproved.content[lang] } }] : [];
  const bundle = {
    date, lang, rashi, location,
    cards: [
      { type: 'panchang', version: 1, payload: computePanchang({ date, location, lang }) },
      ...forecast,
      ...weekly,
      ...dinvishesh,
    ],
  };
  // Optional server-rendered audio. Present only when the server has it
  // configured AND the audio for exactly this text already exists; clients
  // otherwise speak the summary with the on-device voice.
  const script = voice?.store ? voiceScriptFor(bundle) : null;
  if (script) {
    const audioUrl = await voice.store.urlFor(voiceKey(script, lang, voice.names?.[lang] ?? ''));
    if (audioUrl) bundle.voice = { audioUrl };
  }
  return bundle;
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


/**
 * Pure request handler: ({method, url}) -> {status, body}. `url` is a URL
 * object. Never throws for bad input; store errors propagate to the caller.
 */
export async function handleApi({ method, url }, { store, dinviseshStore, voice, weeklyStore } = {}) {
  if (method !== 'GET') return { status: 405, body: { error: 'method not allowed' } };
  if (url.pathname !== '/v1/bundle' && url.pathname !== '/v1/bundles') {
    return { status: 404, body: { error: 'not found' } };
  }
  const q = parseQuery(url);
  if (q.error) return { status: 400, body: { error: q.error } };
  if (url.pathname === '/v1/bundle') {
    return { status: 200, body: await buildBundle(q, store, dinviseshStore, voice, weeklyStore) };
  }
  const days = Number(q.p.get('days') ?? 7);
  if (!Number.isInteger(days) || days < 1 || days > 14) {
    return { status: 400, body: { error: 'days must be 1..14' } };
  }
  const bundles = [];
  for (let i = 0; i < days; i++) {
    bundles.push(await buildBundle({ ...q, date: addDays(q.date, i) }, store, dinviseshStore, voice, weeklyStore));
  }
  return { status: 200, body: { bundles } };
}
