// DEV ONLY: fills the store with template text, auto-approved as "dev-auto",
// so the app shows forecasts locally. Never run against a production store.
import { fileURLToPath } from 'node:url';
import { generateRange, generateWeeks } from './generate.mjs';
import { templateProvider } from './providers/template.mjs';
import { approveEntry } from './review.mjs';
import { FileStore } from './store.mjs';
import { RASHIS } from './facts.mjs';

export async function seedDev({ store, from, days }) {
  const totals = await generateRange({ store, provider: templateProvider, date: from, days, force: true });
  for (let i = 0; i < days; i++) {
    const date = new Date(Date.parse(`${from}T00:00:00Z`) + i * 86400000).toISOString().slice(0, 10);
    for (const rashi of RASHIS) await approveEntry(store, { date, rashi, reviewer: 'dev-auto' });
  }
  return totals;
}

/** DEV ONLY: template weekly outlooks for `weeks` weeks from the Monday `weekStart`, auto-approved. */
export async function seedDevWeekly({ store, weekStart, weeks }) {
  const totals = await generateWeeks({ store, provider: templateProvider, weekStart, weeks, force: true });
  for (let i = 0; i < weeks; i++) {
    const date = new Date(Date.parse(`${weekStart}T00:00:00Z`) + i * 7 * 86400000).toISOString().slice(0, 10);
    for (const rashi of RASHIS) await approveEntry(store, { date, rashi, reviewer: 'dev-auto' });
  }
  return totals;
}

if (import.meta.url === `file://${process.argv[1]}`) {
  const dir = process.env.CONTENT_DIR ?? fileURLToPath(new URL('./data', import.meta.url));
  const from = process.argv[2] ?? new Date().toISOString().slice(0, 10);
  const days = Number(process.argv[3] ?? 14);
  console.log(JSON.stringify(await seedDev({ store: new FileStore(dir), from, days })), 'seeded', dir);
  const { weekStartOf } = await import('./weeks.mjs');
  console.log(JSON.stringify(await seedDevWeekly({ store: new FileStore(`${dir}/weekly`), weekStart: weekStartOf(from), weeks: Math.ceil(days / 7) + 1 })), 'weekly seeded');
}
