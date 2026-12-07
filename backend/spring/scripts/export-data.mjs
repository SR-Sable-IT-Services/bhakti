// Regenerates the Java service's data files from the Node sources, so wording,
// names and cities have ONE source of truth. Run from backend/spring:
//   node scripts/export-data.mjs
// Also writes golden Panchang output (src/test/resources/golden-panchang.json)
// that the Java tests compare against exactly.
import { copyFile, mkdir, mkdtemp, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import * as names from '../../panchang/names.mjs';
import { computePanchang, LOCATIONS } from '../../panchang/panchang.mjs';
import { TEMPLATE_DATA } from '../../content/providers/template.mjs';
import { SYSTEM_PROMPT, WEEKLY_SYSTEM_PROMPT } from '../../content/prompt.mjs';
import { OUTPUT_SCHEMA } from '../../content/schema.mjs';
import { buildFacts, buildWeeklyFacts } from '../../content/facts.mjs';
import { parseEnglishFeed } from '../../dinvishesh/ingest-en.mjs';
import { parseMarathiDayPage } from '../../dinvishesh/ingest.mjs';
import { readFile } from 'node:fs/promises';
import { voiceKey, voiceScriptFor } from '../../api/voice-script.mjs';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const data = join(root, 'src/main/resources/data');
const test = join(root, 'src/test/resources');
await mkdir(data, { recursive: true });
await mkdir(test, { recursive: true });

await writeFile(join(data, 'names.json'), `${JSON.stringify({ ...names }, null, 1)}\n`);
await copyFile(join(root, '../panchang/locations.json'), join(data, 'locations.json'));
await copyFile(join(root, '../dinvishesh/curated.json'), join(data, 'dinvishesh-curated.json'));
await writeFile(join(data, 'forecast-templates.json'), `${JSON.stringify(TEMPLATE_DATA, null, 1)}\n`);

await writeFile(join(data, 'prompts.json'), `${JSON.stringify({
  system: SYSTEM_PROMPT, weeklySystem: WEEKLY_SYSTEM_PROMPT, schema: OUTPUT_SCHEMA }, null, 1)}\n`);

// Facts goldens (the model is shown exactly this JSON) and Wikipedia parser goldens.
const factsCases = [];
for (const [date, rashi] of [['2026-12-07', 'karka'], ['2026-11-08', 'mesha'], ['2026-03-03', 'meena'], ['2026-09-14', 'tula']]) {
  factsCases.push({ kind: 'day', date, rashi, expected: buildFacts({ date, rashi }) });
}
for (const [weekStart, rashi] of [['2026-12-07', 'karka'], ['2026-11-02', 'simha']]) {
  factsCases.push({ kind: 'week', weekStart, rashi, expected: buildWeeklyFacts({ weekStart, rashi }) });
}
await writeFile(join(test, 'golden-facts.json'), JSON.stringify(factsCases));

const fixtures = join(root, '../dinvishesh/fixtures');
await copyFile(join(fixtures, 'mr-december-8.wikitext'), join(test, 'mr-december-8.wikitext'));
await copyFile(join(fixtures, 'en-onthisday-12-08.json'), join(test, 'en-onthisday-12-08.json'));
const mrParsed = parseMarathiDayPage(await readFile(join(fixtures, 'mr-december-8.wikitext'), 'utf8'), { title: 'डिसेंबर ८', revid: 123 });
const enParsed = parseEnglishFeed(JSON.parse(await readFile(join(fixtures, 'en-onthisday-12-08.json'), 'utf8')), '12-08');
await writeFile(join(test, 'golden-ingest.json'), JSON.stringify({ mr: mrParsed, en: enParsed }));

// Golden output: every day of 2026 for Pune (both languages), plus a spread of
// cities and dates, so festival rules, times and names must match exactly.
const golden = [];
const add = (date, location, lang) =>
  golden.push({ date, location, lang, expected: computePanchang({ date, location, lang }) });
for (let i = 0; i < 365; i++) {
  const date = new Date(Date.UTC(2026, 0, 1) + i * 86400000).toISOString().slice(0, 10);
  add(date, 'pune', 'en');
  add(date, 'pune', 'mr');
}
for (const loc of LOCATIONS) {
  for (const date of ['2025-07-10', '2026-03-03', '2026-11-08', '2027-01-14', '2027-06-21']) {
    add(date, loc.key, 'en');
  }
}
await writeFile(join(test, 'golden-panchang.json'), JSON.stringify(golden));
// Golden bundles and a calendar month: the whole HTTP payload, as the Node
// service (with dev-approved template content) would serve it.
const { handleApi } = await import('../../api/handler.mjs');
const { FileStore } = await import('../../content/store.mjs');
const { seedDev, seedDevWeekly } = await import('../../content/seed-dev.mjs');
const { weekStartOf } = await import('../../content/weeks.mjs');
const { DinviseshStore } = await import('../../dinvishesh/store.mjs');
const { seedCurated } = await import('../../dinvishesh/seed-curated.mjs');
const store = new FileStore(await mkdtemp(join(tmpdir(), 'bhakti-golden-')));
const weeklyStore = new FileStore(await mkdtemp(join(tmpdir(), 'bhakti-golden-w-')));
const dvStore = new DinviseshStore(await mkdtemp(join(tmpdir(), 'bhakti-golden-dv-')));
await seedCurated(dvStore);
const dates = ['2026-01-03', '2026-01-12', '2026-03-03', '2026-08-15', '2026-09-14', '2026-11-08', '2026-12-07', '2026-12-31'];
for (const d of dates) {
  await seedDev({ store, from: d, days: 1 });
  await seedDevWeekly({ store: weeklyStore, weekStart: weekStartOf(d), weeks: 1 });
}
const call = async (path) => (await handleApi(
  { method: 'GET', url: new URL(`http://x${path}`) },
  { store, weeklyStore, dinviseshStore: dvStore })).body;
const bundles = [];
for (const date of dates) {
  for (const rashi of ['mesha', 'karka', 'meena']) {
    for (const lang of ['mr', 'en']) {
      const path = `/v1/bundle?date=${date}&rashi=${rashi}&lang=${lang}&location=nagpur`;
      bundles.push({ path, expected: await call(path) });
    }
  }
}
bundles.push({ path: '/v1/calendar?month=2026-11&lang=mr', expected: await call('/v1/calendar?month=2026-11&lang=mr') });
await writeFile(join(test, 'golden-api.json'), JSON.stringify(bundles));
// Voice goldens: the spoken script and its content-address key for every golden bundle.
const voice = bundles.filter((b) => b.expected.cards).map((b) => {
  const script = voiceScriptFor(b.expected);
  return { path: b.path, script, keyDefault: script && voiceKey(script, b.expected.lang, ''),
    keyNamed: script && voiceKey(script, b.expected.lang, 'x-Wavenet-A') };
});
await writeFile(join(test, 'golden-voice.json'), JSON.stringify(voice));
console.log(`exported data + ${golden.length} golden panchang + ${bundles.length} golden API cases`);
