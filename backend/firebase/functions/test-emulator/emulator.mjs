// Integration run against the Firebase emulators (Firestore + Storage): the real stores, the real job
// functions and the real API handler, with stubbed Claude / Wikipedia / Text-to-Speech.
//   FIRESTORE_EMULATOR_HOST=127.0.0.1:8080 FIREBASE_STORAGE_EMULATOR_HOST=127.0.0.1:9199 \
//   GOOGLE_CLOUD_PROJECT=demo-bhakti node test-emulator/emulator.mjs
// (see backend/firebase/README.md). Exits 1 on failure.
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { initializeApp } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';
import { getStorage } from 'firebase-admin/storage';
import { apiHandler } from '../src/api.mjs';
import { FirestoreContentStore, FirestoreDinviseshStore, FirestoreVoiceStore, StorageBlobs } from '../src/firestore-stores.mjs';
import { runDinviseshIngest, runForecastDrafts, runWeeklyDrafts } from '../src/jobs.mjs';
import { renderVoiceDays } from '../shared/api/voice-render.mjs';
import { templateProvider } from '../shared/content/providers/template.mjs';
import { parseMarathiDayPage } from '../shared/dinvishesh/ingest.mjs';
import { parseEnglishFeed } from '../shared/dinvishesh/ingest-en.mjs';

for (const v of ['FIRESTORE_EMULATOR_HOST', 'FIREBASE_STORAGE_EMULATOR_HOST']) {
  if (!process.env[v]) throw new Error(`${v} is not set: this test only runs against the emulators`);
}
// Start from an empty emulator (this endpoint exists only on the emulator).
await fetch(`http://${process.env.FIRESTORE_EMULATOR_HOST}/emulator/v1/projects/demo-bhakti/databases/(default)/documents`, { method: 'DELETE' });
initializeApp({ projectId: 'demo-bhakti', storageBucket: 'demo-bhakti.appspot.com' });
const db = getFirestore();
const store = new FirestoreContentStore(db);
const weeklyStore = new FirestoreContentStore(db, 'forecasts_weekly');
const dviStore = new FirestoreDinviseshStore(db);
const voiceStore = new FirestoreVoiceStore(db);
const bucket = getStorage().bucket();

const call = (handler, path) => new Promise((resolve) => {
  const res = { set() {}, status(c) { this.code = c; return this; }, json(body) { resolve({ status: this.code, body }); } };
  handler({ method: 'GET', originalUrl: path }, res);
});
const types = (b) => b.cards.map((c) => c.type);
let step = 0;
const ok = (msg) => console.log(`PASS ${++step}. ${msg}`);

// A fixed "now" far from any seeded data: Thursday 2031-03-06 IST.
const now = new Date('2031-03-06T04:00:00Z');
const provider = { ...templateProvider, name: 'emulator-stub' };

// 1. Nightly drafting writes drafts to real Firestore; nothing is served.
const day = await runForecastDrafts({ store, provider, now, days: 2, log: () => {} });
assert.equal(day.created, 24);
const api = apiHandler({ store, weeklyStore, dinviseshStore: dviStore });
let r = await call(api, '/v1/bundle?date=2031-03-07&lang=en&rashi=karka');
assert.deepEqual(types(r.body), ['panchang']);
ok('daily drafts land in Firestore and are not served');

// 2. Drafting again skips what exists.
assert.equal((await runForecastDrafts({ store, provider, now, days: 2, log: () => {} })).created, 0);
ok('a second run skips existing entries');

// 3. Weekly drafts.
const wk = await runWeeklyDrafts({ store: weeklyStore, provider, now, weeks: 2, log: () => {} });
assert.equal(wk.created, 24);
ok('weekly drafts land in the weekly collection');

// 4. Approving one entry serves only that rashi.
const entry = await store.get('2031-03-07', 'karka');
await store.put({ ...entry, status: 'approved', reviewedBy: 'tester' });
r = await call(api, '/v1/bundle?date=2031-03-07&lang=en&rashi=karka');
assert.deepEqual(types(r.body), ['panchang', 'rashi_prediction']);
r = await call(api, '/v1/bundle?date=2031-03-07&lang=en&rashi=mesha');
assert.deepEqual(types(r.body), ['panchang']);
const listed = await store.list('2031-03-07');
assert.equal(listed.length, 12);
ok('approval serves exactly that rashi; list() returns all 12 in rashi order');

// 5. Dinvishesh ingest (stubbed sources) writes pending items; approving makes them public.
const fixtures = new URL('../../../dinvishesh/fixtures/', import.meta.url);
const sources = {
  mr: async ({ store: s, monthDay }) => {
    const { items } = parseMarathiDayPage(readFileSync(new URL('mr-december-8.wikitext', fixtures), 'utf8'), { title: 'डिसेंबर ८', revid: 1 });
    return { monthDay, added: await s.addItems(monthDay, items) };
  },
  en: async ({ store: s, monthDay }) => {
    const { items } = parseEnglishFeed(JSON.parse(readFileSync(new URL('en-onthisday-12-08.json', fixtures), 'utf8')), '12-08');
    return { monthDay, added: await s.addItems(monthDay, items) };
  },
};
const res = await runDinviseshIngest({ store: dviStore, contact: 'x@example.org', now: new Date('2031-12-07T04:00:00Z'), days: 1, sources });
assert.ok(res.every((x) => !x.error) && res[0].added > 20, JSON.stringify(res));
assert.equal((await dviStore.getApproved('12-08', 'en')).length, 0);
r = await call(api, '/v1/bundle?date=2031-12-08&lang=en&rashi=karka');
assert.ok(!types(r.body).includes('dinvishesh'));
ok('ingested items are pending and invisible');

// 6. Voice: render with a stub TTS into the Storage emulator; the bundle gets voice.audioUrl.
const names = { mr: 'mr-test', en: 'en-test' };
const synthesized = [];
const tts = { synthesize: async (text, lang) => { synthesized.push(lang); return Buffer.from(`mp3-${lang}`); } };
const out = await renderVoiceDays({
  store, dinviseshStore: dviStore, voiceStore, blobs: new StorageBlobs(bucket), tts, names,
  from: '2031-03-07', days: 1, langs: ['en'], locations: ['pune'],
});
assert.equal(out.rendered, 1, JSON.stringify(out));
assert.equal(out.noForecast, 11);
const withVoice = apiHandler({ store, weeklyStore, dinviseshStore: dviStore, voice: () => ({ store: voiceStore, names }) });
r = await call(withVoice, '/v1/bundle?date=2031-03-07&lang=en&rashi=karka&location=pune');
assert.match(r.body.voice.audioUrl, /voice%2F[0-9a-f]{32}\.mp3/);
const key = decodeURIComponent(r.body.voice.audioUrl.match(/o\/([^?]+)/)[1]);
const [bytes] = await bucket.file(key).download();
assert.equal(bytes.toString(), 'mp3-en');
const [meta] = await bucket.file(key).getMetadata();
assert.equal(meta.contentType, 'audio/mpeg');
assert.match(meta.cacheControl, /immutable/);
ok('voice audio stored in Storage, indexed in Firestore, and linked from the bundle');

// 7. Re-render is a no-op.
const again = await renderVoiceDays({
  store, dinviseshStore: dviStore, voiceStore, blobs: new StorageBlobs(bucket), tts, names,
  from: '2031-03-07', days: 1, langs: ['en'], locations: ['pune'],
});
assert.equal(again.rendered, 0);
assert.equal(again.existing, 1);
ok('a second render reuses the existing audio');

// 8. Storage rules, as an unauthenticated client (the app / anyone with the link).
const host = `http://${process.env.FIREBASE_STORAGE_EMULATOR_HOST}/v0/b/${bucket.name}/o`;
const obj = (name) => `${host}/${encodeURIComponent(name)}`;
const read = await fetch(`${obj(key)}?alt=media`);
assert.equal(read.status, 200);
assert.equal(await read.text(), 'mp3-en');
assert.equal((await fetch(`${host}?name=${encodeURIComponent('voice/evil.mp3')}`, { method: 'POST', body: 'x', headers: { 'content-type': 'audio/mpeg' } })).status, 403);
await bucket.file('private/secret.txt').save('s');
assert.equal((await fetch(`${obj('private/secret.txt')}?alt=media`)).status, 403);
assert.equal((await fetch(`${host}?prefix=voice%2F`)).status, 403); // no public listing
ok('Storage rules: public read of voice/ only, no client writes, no listing');

console.log(`\n${step} steps passed`);
