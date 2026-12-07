import { createHash } from 'node:crypto';
import { mkdir, readFile, rename, writeFile } from 'node:fs/promises';
import { join } from 'node:path';

const MONTH_DAY = /^(0[1-9]|1[0-2])-(0[1-9]|[12]\d|3[01])$/;
export const KINDS = ['event', 'birth', 'death', 'festival'];
const KIND_ORDER = { festival: 0, event: 1, birth: 2, death: 3 };

export const monthDayOf = (date) => date.slice(5);

/** Stable id so re-ingesting the same item never creates a duplicate. */
export function itemId({ origin, kind, year, text }) {
  const basis = JSON.stringify([origin, kind, year ?? null, text.mr ?? '', text.en ?? '']);
  return createHash('sha256').update(basis).digest('hex').slice(0, 12);
}

/**
 * File-backed store of "this day" items, one file per calendar day (MM-DD).
 * Item: {id, origin, kind, year, text:{mr?,en?}, source:{name,url,license},
 *        status: pending|approved|rejected, reviewedBy, reviewedAt}.
 */
export class DinviseshStore {
  constructor(dir) {
    this.dir = dir;
  }

  async load(monthDay) {
    if (!MONTH_DAY.test(monthDay)) throw new RangeError(`bad month-day: ${monthDay}`);
    try {
      return JSON.parse(await readFile(join(this.dir, `${monthDay}.json`), 'utf8'));
    } catch (e) {
      if (e.code === 'ENOENT') return { monthDay, items: [], history: [] };
      throw e;
    }
  }

  async save(day) {
    if (!MONTH_DAY.test(day.monthDay)) throw new RangeError(`bad month-day: ${day.monthDay}`);
    await mkdir(this.dir, { recursive: true });
    const file = join(this.dir, `${day.monthDay}.json`);
    const tmp = `${file}.${process.pid}.tmp`;
    await writeFile(tmp, `${JSON.stringify(day, null, 2)}\n`);
    await rename(tmp, file);
    return day;
  }

  /**
   * Adds items not already present (by id). Existing items, and any review
   * decision on them, are left untouched. Returns the number added.
   */
  async addItems(monthDay, items) {
    const day = await this.load(monthDay);
    const have = new Set(day.items.map((i) => i.id));
    let added = 0;
    for (const raw of items) {
      const item = { status: 'pending', reviewedBy: null, reviewedAt: null, ...raw };
      item.id = itemId(item);
      if (have.has(item.id)) continue;
      have.add(item.id);
      day.items.push(item);
      added++;
    }
    if (added) await this.save(day);
    return added;
  }

  /** Items for the public API: approved, with text in `lang`, best first, capped. */
  async getApproved(monthDay, lang, limit = 5) {
    const day = await this.load(monthDay);
    return day.items
      .filter((i) => i.status === 'approved' && i.text?.[lang])
      .sort((a, b) => (KIND_ORDER[a.kind] - KIND_ORDER[b.kind]) || ((b.year ?? 0) - (a.year ?? 0)))
      .slice(0, limit);
  }
}
