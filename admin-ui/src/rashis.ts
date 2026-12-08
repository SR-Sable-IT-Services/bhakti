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

export function addDays(date: string, days: number): string {
  const d = new Date(date + 'T00:00:00Z')
  d.setUTCDate(d.getUTCDate() + days)
  return d.toISOString().slice(0, 10)
}
