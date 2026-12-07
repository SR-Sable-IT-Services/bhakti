// Firestore implementations of the content stores. `db` is a Firestore
// instance (firebase-admin) or anything with the same collection/doc/get/set
// shape (tests use an in-memory fake).
import { RASHIS } from '../shared/content/facts.mjs';
import { DinviseshStore } from '../shared/dinvishesh/store.mjs';

const DATE = /^\d{4}-\d{2}-\d{2}$/;
const MONTH_DAY = /^(0[1-9]|1[0-2])-(0[1-9]|[12]\d|3[01])$/;

// Firestore rejects `undefined`; JSON round-trip drops it like the file store.
const plain = (v) => JSON.parse(JSON.stringify(v));

/** Forecasts: collection `forecasts`, doc `<date>_<rashi>`. Same interface as FileStore. */
export class FirestoreContentStore {
  constructor(db, collection = 'forecasts') {
    this.col = db.collection(collection);
  }

  static check(date, rashi) {
    if (!DATE.test(date)) throw new RangeError(`bad date: ${date}`);
    if (rashi !== undefined && !RASHIS.includes(rashi)) throw new RangeError(`bad rashi: ${rashi}`);
  }

  async get(date, rashi) {
    FirestoreContentStore.check(date, rashi);
    const snap = await this.col.doc(`${date}_${rashi}`).get();
    return snap.exists ? snap.data() : null;
  }

  async put(entry) {
    FirestoreContentStore.check(entry.date, entry.rashi);
    await this.col.doc(`${entry.date}_${entry.rashi}`).set(plain(entry));
    return entry;
  }

  async list(date) {
    FirestoreContentStore.check(date);
    const snap = await this.col.where('date', '==', date).get();
    return snap.docs.map((d) => d.data())
      .sort((a, b) => RASHIS.indexOf(a.rashi) - RASHIS.indexOf(b.rashi));
  }

  /** Only approved entries are ever served by the public API. */
  async getApproved(date, rashi) {
    const e = await this.get(date, rashi);
    return e?.status === 'approved' ? e : null;
  }
}

/** Dinvishesh: collection `dinvishesh`, one doc per MM-DD. Logic is inherited. */
export class FirestoreDinviseshStore extends DinviseshStore {
  constructor(db, collection = 'dinvishesh') {
    super(null);
    this.col = db.collection(collection);
  }

  async load(monthDay) {
    if (!MONTH_DAY.test(monthDay)) throw new RangeError(`bad month-day: ${monthDay}`);
    const snap = await this.col.doc(monthDay).get();
    return snap.exists ? snap.data() : { monthDay, items: [], history: [] };
  }

  async save(day) {
    if (!MONTH_DAY.test(day.monthDay)) throw new RangeError(`bad month-day: ${day.monthDay}`);
    await this.col.doc(day.monthDay).set(plain(day));
    return day;
  }
}

/** Index of rendered audio: collection `voice`, doc id = content key. */
export class FirestoreVoiceStore {
  constructor(db, collection = 'voice') {
    this.col = db.collection(collection);
  }

  async urlFor(key) {
    const snap = await this.col.doc(key).get();
    return snap.exists ? snap.data().url : null;
  }

  async put(key, url, meta = {}) {
    await this.col.doc(key).set(plain({ url, ...meta, createdAt: new Date().toISOString() }));
  }
}

/** Cloud Storage uploader: returns the public (rules-gated) download URL. */
export class StorageBlobs {
  constructor(bucket) {
    this.bucket = bucket;
  }

  async save(key, buffer) {
    const path = `voice/${key}.mp3`;
    await this.bucket.file(path).save(buffer, {
      contentType: 'audio/mpeg',
      metadata: { cacheControl: 'public, max-age=31536000, immutable' },
    });
    return `https://firebasestorage.googleapis.com/v0/b/${this.bucket.name}/o/${encodeURIComponent(path)}?alt=media`;
  }
}
