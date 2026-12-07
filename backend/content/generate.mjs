// Drafts forecasts into the store as `draft` for human review.
//   node generate.mjs --date 2026-12-08 [--days 7] [--provider anthropic|template]
//                     [--location pune] [--force] [--weekly]
import { fileURLToPath } from 'node:url';
import { buildFacts, buildWeeklyFacts, RASHIS } from './facts.mjs';
import { addDays as addDaysW } from './weeks.mjs';
import { validateContent } from './validate.mjs';

const addDays = (date, n) =>
  new Date(Date.parse(`${date}T00:00:00Z`) + n * 86400000).toISOString().slice(0, 10);

/**
 * Generates one draft per rashi for `date`. Existing entries are kept unless
 * `force` (an approved entry is never overwritten without `force`).
 * Returns {created, skipped, failed:[{rashi,error}]}.
 */
export async function generateDay({ store, provider, date, location = 'pune', force = false,
  log = () => {} }) {
  const result = { created: 0, skipped: 0, failed: [] };
  for (const rashi of RASHIS) {
    const existing = await store.get(date, rashi);
    if (existing && !force) {
      result.skipped++;
      continue;
    }
    try {
      const facts = buildFacts({ date, rashi, location });
      const content = await provider.generate(facts);
      const { errors, warnings } = validateContent(content);
      await store.put({
        date, rashi, facts, source: provider.name, status: 'draft', content, errors, warnings,
        history: [...(existing?.history ?? []),
          { at: new Date().toISOString(), by: provider.name, action: 'generate' }],
        reviewedBy: null, reviewedAt: null,
      });
      result.created++;
      log(`${date} ${rashi}: draft${errors.length ? ` (${errors.length} errors)` : ''}`);
    } catch (e) {
      result.failed.push({ rashi, error: String(e.message ?? e) });
      log(`${date} ${rashi}: FAILED ${e.message}`);
    }
  }
  return result;
}

export async function generateRange({ days = 1, date, ...rest }) {
  const totals = { created: 0, skipped: 0, failed: [] };
  for (let i = 0; i < days; i++) {
    const r = await generateDay({ ...rest, date: addDays(date, i) });
    totals.created += r.created;
    totals.skipped += r.skipped;
    totals.failed.push(...r.failed.map((f) => ({ ...f, date: addDays(date, i) })));
  }
  return totals;
}

/**
 * Weekly drafts (Monday..Sunday), keyed by the Monday date in `store`.
 * Same rules as daily: existing entries are kept unless `force`; everything
 * is stored as `draft` for human review.
 */
export async function generateWeek({ store, provider, weekStart, location = 'pune', force = false,
  log = () => {} }) {
  const result = { created: 0, skipped: 0, failed: [] };
  for (const rashi of RASHIS) {
    const existing = await store.get(weekStart, rashi);
    if (existing && !force) { result.skipped++; continue; }
    try {
      const facts = buildWeeklyFacts({ weekStart, rashi, location });
      const content = await provider.generateWeekly(facts);
      const { errors, warnings } = validateContent(content);
      await store.put({
        date: weekStart, rashi, period: 'week', facts, source: provider.name, status: 'draft',
        content, errors, warnings,
        history: [...(existing?.history ?? []),
          { at: new Date().toISOString(), by: provider.name, action: 'generate' }],
        reviewedBy: null, reviewedAt: null,
      });
      result.created++;
      log(`week ${weekStart} ${rashi}: draft${errors.length ? ` (${errors.length} errors)` : ''}`);
    } catch (e) {
      result.failed.push({ rashi, error: String(e.message ?? e) });
      log(`week ${weekStart} ${rashi}: FAILED ${e.message}`);
    }
  }
  return result;
}

export async function generateWeeks({ weeks = 1, weekStart, ...rest }) {
  const totals = { created: 0, skipped: 0, failed: [] };
  for (let i = 0; i < weeks; i++) {
    const w = addDaysW(weekStart, 7 * i);
    const r = await generateWeek({ ...rest, weekStart: w });
    totals.created += r.created;
    totals.skipped += r.skipped;
    totals.failed.push(...r.failed.map((f) => ({ ...f, weekStart: w })));
  }
  return totals;
}

// Command line entry point. Kept in a function: a top-level `await` anywhere in this module
// would stop it being require()d, which breaks Cloud Functions' trigger discovery.
async function main() {
  const { parseArgs } = await import('node:util');
  const { FileStore } = await import('./store.mjs');
  const { values } = parseArgs({ options: {
    date: { type: 'string' }, days: { type: 'string', default: '1' },
    provider: { type: 'string', default: 'anthropic' }, location: { type: 'string', default: 'pune' },
    dir: { type: 'string', default: fileURLToPath(new URL('./data', import.meta.url)) },
    force: { type: 'boolean', default: false },
    weekly: { type: 'boolean', default: false }, // --date must be a Monday; --days = number of weeks
  } });
  if (!values.date) throw new Error('--date YYYY-MM-DD is required');
  const provider = values.provider === 'template'
    ? (await import('./providers/template.mjs')).templateProvider
    : (await import('./providers/anthropic.mjs')).anthropicProvider();
  const totals = values.weekly
    ? await generateWeeks({
      store: new FileStore(`${values.dir}/weekly`), provider, weekStart: values.date,
      weeks: Number(values.days), location: values.location, force: values.force, log: console.log,
    })
    : await generateRange({
      store: new FileStore(values.dir), provider, date: values.date, days: Number(values.days),
      location: values.location, force: values.force, log: console.log,
    });
  console.log(JSON.stringify(totals));
  if (totals.failed.length) process.exitCode = 1;
}

if (import.meta.url === `file://${process.argv[1]}`) {
  main().catch((e) => {
    console.error(e.message ?? e);
    process.exitCode = 1;
  });
}
