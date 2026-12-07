import assert from 'node:assert/strict';
import { test } from 'node:test';
import { FakeFirestore } from './fake-firestore.mjs';
import { FirestoreContentStore, FirestoreDinviseshStore } from '../src/firestore-stores.mjs';
import { apiHandler } from '../src/api.mjs';
import { runDinviseshIngest, runForecastDrafts, runWeeklyDrafts, todayIst } from '../src/jobs.mjs';
import { generateDay } from '../shared/content/generate.mjs';
import { templateProvider } from '../shared/content/providers/template.mjs';
import { approveEntry } from '../shared/content/review.mjs';
import { seedCurated } from '../shared/dinvishesh/seed-curated.mjs';

function call(handler, path) {
  return new Promise((resolve) => {
    const headers = {};
    const res = {
      set: (k, v) => { headers[k] = v; },
      status(code) { this.code = code; return this; },
      json(body) { resolve({ status: this.code, body, headers }); },
    };
    handler({ method: 'GET', originalUrl: path }, res);
  });
}

const Q = 'date=2026-12-08&lang=mr&rashi=mesha&location=pune';

test('content store round-trips and lists by date in rashi order', async () => {
  const store = new FirestoreContentStore(new FakeFirestore());
  await generateDay({ store, provider: templateProvider, date: '2026-12-08' });
  assert.equal((await store.list('2026-12-08')).length, 12);
  assert.equal((await store.list('2026-12-08'))[0].rashi, 'mesha');
  assert.equal(await store.get('2026-12-09', 'mesha'), null);
  await assert.rejects(store.get('bad', 'mesha'), RangeError);
});

test('API serves only approved forecasts', async () => {
  const db = new FakeFirestore();
  const store = new FirestoreContentStore(db);
  const dviStore = new FirestoreDinviseshStore(db);
  const handler = apiHandler({ store, dinviseshStore: dviStore });
  await generateDay({ store, provider: templateProvider, date: '2026-12-08' });

  let r = await call(handler, `/v1/bundle?${Q}`);
  assert.equal(r.status, 200);
  assert.deepEqual(r.body.cards.map((c) => c.type), ['panchang']); // draft is hidden

  await approveEntry(store, { date: '2026-12-08', rashi: 'mesha', reviewer: 'tester' });
  r = await call(handler, `/v1/bundle?${Q}`);
  assert.deepEqual(r.body.cards.map((c) => c.type), ['panchang', 'rashi_prediction']);
  assert.match(r.headers['Cache-Control'], /s-maxage/);
});

test('Dinvishesh in Firestore: curated seed is idempotent and served', async () => {
  const db = new FakeFirestore();
  const dv = new FirestoreDinviseshStore(db);
  const first = await seedCurated(dv);
  assert.ok(first > 0);
  assert.equal(await seedCurated(dv), 0);
  const handler = apiHandler({ store: new FirestoreContentStore(db), dinviseshStore: dv });
  assert.ok((await dv.load('01-12')).items.length > 0, 'curated has Jan 12');
  const r = await call(handler, '/v1/bundle?date=2026-01-12&lang=mr&rashi=mesha&location=pune');
  assert.ok(r.body.cards.some((c) => c.type === 'dinvishesh'));
});

test('API errors: bad input is 400, store failure is a generic 500', async () => {
  const bad = apiHandler({ store: new FirestoreContentStore(new FakeFirestore()), dinviseshStore: null });
  assert.equal((await call(bad, '/v1/bundle?date=nope')).status, 400);
  const boom = apiHandler({ store: { getApproved: async () => { throw new Error('secret detail'); } } });
  const r = await call(boom, `/v1/bundle?${Q}`);
  assert.equal(r.status, 500);
  assert.deepEqual(r.body, { error: 'internal error' });
});

test('nightly draft job: tomorrow onwards, drafts only, idempotent', async () => {
  const store = new FirestoreContentStore(new FakeFirestore());
  const now = new Date('2026-12-07T20:30:00Z'); // 02:00 IST on Dec 8
  assert.equal(todayIst(now), '2026-12-08');
  const run = () => runForecastDrafts({ store, provider: templateProvider, now, days: 2, log: () => {} });
  const a = await run();
  assert.equal(a.created, 24);
  assert.equal((await store.get('2026-12-09', 'mesha')).status, 'draft');
  assert.equal(await store.get('2026-12-08', 'mesha'), null);
  assert.equal((await run()).created, 0);
});

test('Dinvishesh ingest job asks both sources for the next days; one failing does not stop the other', async () => {
  const asked = [];
  const results = await runDinviseshIngest({
    store: {}, contact: 'x', now: new Date('2026-12-07T20:30:00Z'), days: 2,
    sources: {
      mr: async ({ monthDay }) => { asked.push(`mr ${monthDay}`); return {}; },
      en: async ({ monthDay }) => { asked.push(`en ${monthDay}`); throw new Error('429'); },
    },
  });
  assert.deepEqual(asked, ['mr 12-09', 'en 12-09', 'mr 12-10', 'en 12-10']);
  assert.equal(results.filter((r) => r.error).length, 2);
});

test('weekly: nightly job drafts the next two Mondays; API serves only approved weeks', async () => {
  const db = new FakeFirestore();
  const weeklyStore = new FirestoreContentStore(db, 'forecasts_weekly');
  const now = new Date('2026-12-07T20:30:00Z'); // Tue 8 Dec 02:00 IST
  const r = await runWeeklyDrafts({ store: weeklyStore, provider: templateProvider, now, weeks: 2, log: () => {} });
  assert.equal(r.created, 24);
  assert.equal((await weeklyStore.get('2026-12-14', 'mesha')).status, 'draft'); // next Monday
  assert.equal(await weeklyStore.get('2026-12-07', 'mesha'), null); // this week is not drafted
  assert.equal((await runWeeklyDrafts({ store: weeklyStore, provider: templateProvider, now, weeks: 2, log: () => {} })).created, 0);

  const handler = apiHandler({ store: new FirestoreContentStore(db), weeklyStore, dinviseshStore: new FirestoreDinviseshStore(db) });
  const q = 'date=2026-12-16&lang=mr&rashi=mesha&location=pune';
  assert.ok(!(await call(handler, `/v1/bundle?${q}`)).body.cards.some((c) => c.type === 'rashi_weekly'));
  await approveEntry(weeklyStore, { date: '2026-12-14', rashi: 'mesha', reviewer: 'tester' });
  const w = (await call(handler, `/v1/bundle?${q}`)).body.cards.find((c) => c.type === 'rashi_weekly');
  assert.equal(w.payload.weekStart, '2026-12-14');
});
