// Weeks run Monday..Sunday; a weekly forecast is keyed by its Monday.
const DAY = 86400000;
const parse = (date) => new Date(`${date}T00:00:00Z`);
const fmt = (ms) => new Date(ms).toISOString().slice(0, 10);

export const addDays = (date, n) => fmt(parse(date).getTime() + n * DAY);
export const isMonday = (date) => parse(date).getUTCDay() === 1;

/** The Monday on or before `date`. */
export function weekStartOf(date) {
  const dow = parse(date).getUTCDay(); // 0 = Sunday
  return addDays(date, -((dow + 6) % 7));
}
export const weekEndOf = (weekStart) => addDays(weekStart, 6);
