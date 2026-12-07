// English "On this day" candidates from Wikipedia's REST feed
// (https://en.wikipedia.org/api/rest_v1/feed/onthisday/all/MM/DD, CC BY-SA 4.0).
// Items are stored as `pending` with English text only; a reviewer approves
// them in the review tool. Marathi users do not see them (no `mr` text).
import { fileURLToPath } from 'node:url';

const MONTHS_EN = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August',
  'September', 'October', 'November', 'December'];
const KIND_OF = { events: 'event', births: 'birth', deaths: 'death', holidays: 'festival' };
const MAX_LEN = 220;
const MAX_PER_KIND = 8;

// Ranks India/Maharashtra-related items first (same idea as the Marathi ingest).
const RELEVANT = ['India', 'Indian', 'Maharashtra', 'Marathi', 'Mumbai', 'Bombay', 'Pune',
  'Gandhi', 'Shivaji', 'Tilak', 'Ambedkar', 'Tagore', 'Nehru', 'Hindu', 'Mughal', 'Maratha'];

const pageUrl = (monthDay) => {
  const [m, d] = monthDay.split('-').map(Number);
  return `https://en.wikipedia.org/wiki/${MONTHS_EN[m - 1]}_${d}`;
};

/** Parses the feed JSON into candidate items. Returns {items, skipped}. */
export function parseEnglishFeed(feed, monthDay) {
  const items = [];
  let skipped = 0;
  const source = { name: 'English Wikipedia', url: pageUrl(monthDay), license: 'CC BY-SA 4.0' };
  for (const [section, kind] of Object.entries(KIND_OF)) {
    const rows = [];
    for (const r of feed[section] ?? []) {
      const text = String(r.text ?? '').replace(/\s+/g, ' ').trim();
      const needsYear = kind !== 'festival';
      const bad = text.length < 8 || text.length > MAX_LEN || /[ऀ-ॿ]/.test(text)
        || (needsYear && !(Number.isInteger(r.year) && r.year >= 1)); // BCE not supported
      if (bad) { skipped++; continue; }
      const relevance = RELEVANT.filter((w) => new RegExp(`\\b${w}\\b`).test(text)).length;
      rows.push({
        origin: 'wikimedia-en', kind, ...(needsYear ? { year: r.year } : {}), text: { en: text },
        relevance, source,
      });
    }
    // Relevant first, then more recent; keep a manageable number for the reviewer.
    rows.sort((a, b) => (b.relevance - a.relevance) || ((b.year ?? 0) - (a.year ?? 0)));
    skipped += Math.max(0, rows.length - MAX_PER_KIND);
    items.push(...rows.slice(0, MAX_PER_KIND));
  }
  return { items, skipped };
}

/** Fetches one day's feed. `fetchImpl` and `sleep` are injectable for tests. */
export async function fetchEnglishFeed(monthDay, { fetchImpl = fetch, contact, retries = 5,
  sleep = (ms) => new Promise((r) => setTimeout(r, ms)) } = {}) {
  if (!contact) throw new Error('contact (URL or email) is required for the Wikimedia User-Agent');
  const [mm, dd] = monthDay.split('-');
  const url = `https://en.wikipedia.org/api/rest_v1/feed/onthisday/all/${mm}/${dd}`;
  for (let attempt = 0; ; attempt++) {
    const res = await fetchImpl(url, {
      headers: { 'user-agent': `bhakti-content/0.1 (${contact})`, accept: 'application/json' } });
    if (res.status === 429 && attempt < retries) {
      await sleep((Number(res.headers.get('retry-after')) || 20 * (attempt + 1)) * 1000);
      continue;
    }
    if (!res.ok) throw new Error(`Wikipedia returned HTTP ${res.status} for ${url}`);
    return res.json();
  }
}

export async function ingestDayEn({ store, monthDay, ...opts }) {
  const feed = await fetchEnglishFeed(monthDay, opts);
  const { items, skipped } = parseEnglishFeed(feed, monthDay);
  const added = await store.addItems(monthDay, items);
  return { monthDay, source: 'en', candidates: items.length, added, skipped };
}

// Command line entry point. Kept in a function: a top-level `await` anywhere in this module
// would stop it being require()d, which breaks Cloud Functions' trigger discovery.
async function main() {
  const { parseArgs } = await import('node:util');
  const { DinviseshStore } = await import('./store.mjs');
  const { values } = parseArgs({ options: {
    day: { type: 'string' }, // MM-DD
    dir: { type: 'string', default: fileURLToPath(new URL('./data', import.meta.url)) },
  } });
  const contact = process.env.BHAKTI_CONTACT;
  if (!contact) throw new Error('set BHAKTI_CONTACT to a contact URL or email for the User-Agent');
  if (!values.day) throw new Error('--day MM-DD is required');
  console.log(JSON.stringify(await ingestDayEn({ store: new DinviseshStore(values.dir), monthDay: values.day, contact })));
}

if (import.meta.url === `file://${process.argv[1]}`) {
  main().catch((e) => {
    console.error(e.message ?? e);
    process.exitCode = 1;
  });
}
