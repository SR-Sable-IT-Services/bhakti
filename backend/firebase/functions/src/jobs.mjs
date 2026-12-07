import { ingestDay } from '../shared/dinvishesh/ingest.mjs';
import { ingestDayEn } from '../shared/dinvishesh/ingest-en.mjs';
import { generateRange, generateWeeks } from '../shared/content/generate.mjs';
import { addDays as addDaysW, weekStartOf } from '../shared/content/weeks.mjs';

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

/** Drafts weekly outlooks for the next `weeks` weeks (starting with next Monday). Drafts only. */
export async function runWeeklyDrafts({ store, provider, now = new Date(), weeks = 2, log = console.log }) {
  const nextMonday = addDaysW(weekStartOf(todayIst(now)), 7);
  return generateWeeks({ store, provider, weekStart: nextMonday, weeks, log });
}

/**
 * Fetches Marathi and English Wikipedia candidates for the next few days, as
 * `pending` (nothing is public until approved). One source failing does not
 * stop the other; failures are returned, and the caller decides whether to throw.
 */
export async function runDinviseshIngest({ store, contact, now = new Date(), days = 3,
  sources = { mr: ingestDay, en: ingestDayEn } }) {
  const out = [];
  for (let i = 1; i <= days; i++) {
    const monthDay = addDays(todayIst(now), i).slice(5);
    for (const [lang, ingest] of Object.entries(sources)) {
      try {
        out.push({ lang, ...(await ingest({ store, monthDay, contact })) });
      } catch (e) {
        out.push({ lang, monthDay, error: String(e.message ?? e) });
      }
    }
  }
  return out;
}
