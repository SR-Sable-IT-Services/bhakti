// Loads curated.json into the store as approved items (reviewed in the repo via
// pull request, so the git history is the approval record). Idempotent.
import { readFile } from 'node:fs/promises';
import { fileURLToPath } from 'node:url';
import { DinviseshStore } from './store.mjs';

const CURATED = fileURLToPath(new URL('./curated.json', import.meta.url));

export async function seedCurated(store, file = CURATED) {
  const rows = JSON.parse(await readFile(file, 'utf8'));
  const byDay = new Map();
  for (const r of rows) {
    const list = byDay.get(r.monthDay) ?? [];
    list.push({
      origin: 'curated', kind: r.kind, year: r.year, text: { mr: r.mr, en: r.en },
      source: { name: 'Bhakti editors', url: null, license: null },
      status: 'approved', reviewedBy: 'repo-review', reviewedAt: null,
    });
    byDay.set(r.monthDay, list);
  }
  let added = 0;
  for (const [monthDay, items] of byDay) added += await store.addItems(monthDay, items);
  return added;
}

if (import.meta.url === `file://${process.argv[1]}`) {
  const dir = process.env.DINVISHESH_DIR ?? fileURLToPath(new URL('./data', import.meta.url));
  console.log('added', await seedCurated(new DinviseshStore(dir)), 'curated items to', dir);
}
