import { mkdir, readdir, readFile, rename, writeFile } from 'node:fs/promises';
import { join } from 'node:path';
import { RASHIS } from './facts.mjs';

const DATE = /^\d{4}-\d{2}-\d{2}$/;

function check(date, rashi) {
  if (!DATE.test(date)) throw new RangeError(`bad date: ${date}`);
  if (rashi !== undefined && !RASHIS.includes(rashi)) throw new RangeError(`bad rashi: ${rashi}`);
}

/**
 * File-backed content store: `<dir>/<date>/<rashi>.json`.
 * Entry: {date, rashi, facts, source, status: draft|approved|rejected,
 *         content:{mr,en}, errors[], warnings[], history[], reviewedBy, reviewedAt}.
 * Swap for a database later behind the same methods.
 */
export class FileStore {
  constructor(dir) {
    this.dir = dir;
  }

  async get(date, rashi) {
    check(date, rashi);
    try {
      return JSON.parse(await readFile(join(this.dir, date, `${rashi}.json`), 'utf8'));
    } catch (e) {
      if (e.code === 'ENOENT') return null;
      throw e;
    }
  }

  async put(entry) {
    check(entry.date, entry.rashi);
    const folder = join(this.dir, entry.date);
    await mkdir(folder, { recursive: true });
    const file = join(folder, `${entry.rashi}.json`);
    const tmp = `${file}.${process.pid}.tmp`;
    await writeFile(tmp, `${JSON.stringify(entry, null, 2)}\n`);
    await rename(tmp, file);
    return entry;
  }

  async list(date) {
    check(date);
    let names;
    try {
      names = await readdir(join(this.dir, date));
    } catch (e) {
      if (e.code === 'ENOENT') return [];
      throw e;
    }
    const entries = [];
    for (const n of names.filter((x) => x.endsWith('.json'))) {
      entries.push(JSON.parse(await readFile(join(this.dir, date, n), 'utf8')));
    }
    return entries.sort((a, b) => RASHIS.indexOf(a.rashi) - RASHIS.indexOf(b.rashi));
  }

  /** Content for the public API: only approved entries are ever served. */
  async getApproved(date, rashi) {
    const e = await this.get(date, rashi);
    return e?.status === 'approved' ? e : null;
  }
}
