// Pulls candidate items for a calendar day from Marathi Wikipedia ("<month> <day>"
// pages, e.g. "डिसेंबर ८"). Everything lands as `pending`; a human decides what
// is published. Wikipedia text is CC BY-SA 4.0, so each item carries attribution.
import { fileURLToPath } from 'node:url';

export const MONTHS_MR = ['जानेवारी', 'फेब्रुवारी', 'मार्च', 'एप्रिल', 'मे', 'जून', 'जुलै', 'ऑगस्ट',
  'सप्टेंबर', 'ऑक्टोबर', 'नोव्हेंबर', 'डिसेंबर'];
const DEVANAGARI_DIGITS = '०१२३४५६७८९';
const toInt = (s) => Number([...s].map((c) => {
  const i = DEVANAGARI_DIGITS.indexOf(c);
  return i >= 0 ? i : c;
}).join(''));
const toDevanagari = (n) => [...String(n)].map((d) => DEVANAGARI_DIGITS[Number(d)]).join('');

export const pageTitle = (monthDay) => {
  const [m, d] = monthDay.split('-').map(Number);
  return `${MONTHS_MR[m - 1]} ${toDevanagari(d)}`;
};

const SECTION_KIND = [
  [/ठळक घटना|घटना/, 'event'],
  [/जन्म/, 'birth'],
  [/मृत्यू|निधन/, 'death'],
  [/प्रतिवार्षिक|सुट्ट्या|उत्सव|पालन/, 'festival'],
];

// Words that make an item more relevant to a Marathi audience; used only to
// sort the reviewer's queue, never to publish anything.
const RELEVANT = ['भारत', 'महाराष्ट्र', 'मराठ', 'मुंबई', 'पुणे', 'नाशिक', 'नागपूर', 'कोल्हापूर',
  'शिवाजी', 'संभाजी', 'पेशव', 'टिळक', 'आंबेडकर', 'फुले', 'गांधी', 'संत ', 'साहित्य', 'कवी', 'लेखक'];

/** Wikitext -> plain text: links resolved, templates/refs/markup removed. */
export function plain(wikitext) {
  let t = wikitext
    .replace(/<!--[\s\S]*?-->/g, '')
    .replace(/<ref[^>]*\/>/g, '')
    .replace(/<ref[\s\S]*?<\/ref>/g, '')
    .replace(/<[^>]+>/g, '');
  for (let i = 0; i < 3; i++) t = t.replace(/\{\{[^{}]*\}\}/g, '');
  t = t.replace(/\[\[(?:[^\]|]*\|)?([^\]]*)\]\]/g, '$1')
    .replace(/\[https?:\/\/\S+\s+([^\]]+)\]/g, '$1')
    .replace(/\[https?:\/\/\S+\]/g, '')
    .replace(/'{2,}/g, '');
  return t.replace(/\s+/g, ' ').trim();
}

/**
 * Parses one page's wikitext into candidate items.
 * @returns {{items: object[], skipped: number}}
 */
export function parseMarathiDayPage(wikitext, { title, revid } = {}) {
  const items = [];
  let skipped = 0;
  let kind = null;
  const url = title ? `https://mr.wikipedia.org/wiki/${encodeURIComponent(title.replace(/ /g, '_'))}` : null;
  for (const line of wikitext.split('\n')) {
    const h = line.match(/^==\s*([^=].*?)\s*==\s*$/); // level-2 headings only
    if (h) {
      kind = SECTION_KIND.find(([re]) => re.test(h[1]))?.[1] ?? null;
      continue;
    }
    if (!kind || !/^\*/.test(line)) continue;
    const raw = line.replace(/^\*+\s*/, '');
    if (/^\[\[इ\.स\.पू\./.test(raw) || /^इ\.स\.पू\./.test(raw)) { // BCE years: not supported
      skipped++;
      continue;
    }
    const text = plain(raw);
    let year = null;
    let body = text;
    if (kind !== 'festival') {
      const m = text.match(/^(?:इ\.स\.\s*)?([०-९0-9]{1,4})\s*[-–—]\s*(.+)$/);
      if (!m) {
        skipped++;
        continue;
      }
      year = toInt(m[1]);
      body = m[2].trim();
    }
    if (body.length < 8) {
      skipped++;
      continue;
    }
    const relevance = RELEVANT.filter((w) => body.includes(w)).length;
    items.push({
      origin: 'wikimedia-mr', kind, ...(year ? { year } : {}), text: { mr: body }, relevance,
      source: { name: 'मराठी विकिपीडिया', url, license: 'CC BY-SA 4.0', revid: revid ?? null },
    });
  }
  return { items, skipped };
}

/**
 * Fetches one day's page wikitext. `fetchImpl` is injectable for tests.
 * Honours 429 / Retry-After with bounded retries (Wikimedia rate-limits anonymous clients).
 */
export async function fetchDayPage(monthDay, { fetchImpl = fetch, contact, retries = 5,
  sleep = (ms) => new Promise((r) => setTimeout(r, ms)) } = {}) {
  if (!contact) throw new Error('contact (URL or email) is required for the Wikimedia User-Agent');
  const title = pageTitle(monthDay);
  const params = new URLSearchParams({ action: 'query', prop: 'revisions', rvprop: 'content|ids',
    rvslots: 'main', titles: title, format: 'json', formatversion: '2' });
  for (let attempt = 0; ; attempt++) {
    const res = await fetchImpl(`https://mr.wikipedia.org/w/api.php?${params}`,
      { headers: { 'user-agent': `bhakti-content/0.1 (${contact})`, accept: 'application/json' } });
    if (res.status === 429 && attempt < retries) {
      const wait = Number(res.headers.get('retry-after')) || 20 * (attempt + 1);
      await sleep(wait * 1000);
      continue;
    }
    if (!res.ok) throw new Error(`Wikipedia returned HTTP ${res.status} for ${title}`);
    const page = (await res.json()).query?.pages?.[0];
    if (!page || page.missing) return { title, wikitext: null, revid: null };
    const rev = page.revisions?.[0];
    return { title, wikitext: rev?.slots?.main?.content ?? null, revid: rev?.revid ?? null };
  }
}

export async function ingestDay({ store, monthDay, ...opts }) {
  const { title, wikitext, revid } = await fetchDayPage(monthDay, opts);
  if (wikitext === null) return { monthDay, found: false, added: 0, skipped: 0 };
  const { items, skipped } = parseMarathiDayPage(wikitext, { title, revid });
  const added = await store.addItems(monthDay, items);
  return { monthDay, found: true, candidates: items.length, added, skipped };
}

// Command line entry point. Kept in a function: a top-level `await` anywhere in this module
// would stop it being require()d, which breaks Cloud Functions' trigger discovery.
async function main() {
  const { parseArgs } = await import('node:util');
  const { DinviseshStore } = await import('./store.mjs');
  const { values } = parseArgs({ options: {
    day: { type: 'string' }, // MM-DD, or "all"
    dir: { type: 'string', default: fileURLToPath(new URL('./data', import.meta.url)) },
    delay: { type: 'string', default: '3000' }, // ms between pages; be polite
  } });
  const contact = process.env.BHAKTI_CONTACT;
  if (!contact) throw new Error('set BHAKTI_CONTACT to a contact URL or email for the User-Agent');
  if (!values.day) throw new Error('--day MM-DD (or all) is required');
  const days = values.day === 'all' ? allDays() : [values.day];
  const store = new DinviseshStore(values.dir);
  for (const monthDay of days) {
    console.log(JSON.stringify(await ingestDay({ store, monthDay, contact })));
    if (days.length > 1) await new Promise((r) => setTimeout(r, Number(values.delay)));
  }
}

if (import.meta.url === `file://${process.argv[1]}`) {
  main().catch((e) => {
    console.error(e.message ?? e);
    process.exitCode = 1;
  });
}

function allDays() {
  const out = [];
  for (let d = Date.UTC(2024, 0, 1); d <= Date.UTC(2024, 11, 31); d += 86400000) {
    out.push(new Date(d).toISOString().slice(5, 10));
  }
  return out;
}
