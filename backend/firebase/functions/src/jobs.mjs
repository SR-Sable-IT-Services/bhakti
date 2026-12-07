import { ingestDay } from '../shared/dinvishesh/ingest.mjs';
import { generateRange } from '../shared/content/generate.mjs';

const addDays = (date, n) =>
  new Date(Date.parse(`${date}T00:00:00Z`) + n * 86400000).toISOString().slice(0, 10);
export const todayIst = (now = new Date()) =>
  new Date(now.getTime() + 5.5 * 3600000).toISOString().slice(0, 10);

/**
 * Drafts forecasts for the next `days` days starting tomorrow (existing
 * entries are skipped, so a daily run only creates the new day). Drafts are
 * NOT served until a reviewer approves them.
 */
export async function runForecastDrafts({ store, provider, now = new Date(), days = 7, log = console.log }) {
  return generateRange({ store, provider, date: addDays(todayIst(now), 1), days, log });
}

/** Fetches Marathi Wikipedia candidates for the next few days, as `pending`. */
export async function runDinviseshIngest({ store, contact, now = new Date(), days = 3, ingest = ingestDay }) {
  const out = [];
  for (let i = 1; i <= days; i++) {
    const monthDay = addDays(todayIst(now), i).slice(5);
    out.push(await ingest({ store, monthDay, contact }));
  }
  return out;
}
