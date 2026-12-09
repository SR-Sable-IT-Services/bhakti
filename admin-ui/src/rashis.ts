/** The 12 rashis in zodiac order, as the backend names them. */
export const RASHIS = [
  'mesha',
  'vrishabha',
  'mithuna',
  'karka',
  'simha',
  'kanya',
  'tula',
  'vrishchika',
  'dhanu',
  'makara',
  'kumbha',
  'meena',
] as const

export const zodiacIndex = (r: string) => {
  const i = (RASHIS as readonly string[]).indexOf(r)
  return i < 0 ? 99 : i
}

/** The Monday on or before `date` (YYYY-MM-DD), which is the key of a weekly forecast. */
export function mondayOf(date: string): string {
  const d = new Date(date + 'T00:00:00Z')
  d.setUTCDate(d.getUTCDate() - ((d.getUTCDay() + 6) % 7))
  return d.toISOString().slice(0, 10)
}

/** The first day of `date`'s month, which is the key of a monthly forecast. */
export function firstOfMonth(date: string): string {
  return date.slice(0, 8) + '01'
}

/** The key a forecast of this period is filed under for any date inside it. */
export function periodKey(period: 'day' | 'week' | 'month', date: string): string {
  return period === 'week' ? mondayOf(date) : period === 'month' ? firstOfMonth(date) : date
}

/** Moves a key one period forward (+1) or back (-1). */
export function stepKey(period: 'day' | 'week' | 'month', key: string, dir: 1 | -1): string {
  if (period === 'month') {
    const d = new Date(key + 'T00:00:00Z')
    d.setUTCMonth(d.getUTCMonth() + dir, 1)
    return d.toISOString().slice(0, 10)
  }
  return addDays(key, dir * (period === 'week' ? 7 : 1))
}

export function addDays(date: string, days: number): string {
  const d = new Date(date + 'T00:00:00Z')
  d.setUTCDate(d.getUTCDate() + days)
  return d.toISOString().slice(0, 10)
}
