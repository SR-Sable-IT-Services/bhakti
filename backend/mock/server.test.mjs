import assert from 'node:assert/strict';
import { test } from 'node:test';
import { mkdtemp } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { FileStore } from '../content/store.mjs';
import { seedDev } from '../content/seed-dev.mjs';
import { approveEntry, rejectEntry } from '../content/review.mjs';
import { generateDay } from '../content/generate.mjs';
import { templateProvider } from '../content/providers/template.mjs';
import { createServer, RASHIS } from './server.mjs';

let store;
async function withServer(fn) {
  store ??= new FileStore(await mkdtemp(join(tmpdir(), 'bhakti-api-')));
  await seedDev({ store, from: '2026-12-07', days: 3 });
  await seedDev({ store, from: '2026-12-30', days: 3 });
  const server = createServer({ store }).listen(0);
  const { port } = server.address();
  try { await fn(`http://127.0.0.1:${port}`); } finally { server.close(); }
}

test('bundle has known card types and required fields', async () => {
  await withServer(async (base) => {
    const r = await fetch(`${base}/v1/bundle?date=2026-12-07&rashi=mesha`);
    assert.equal(r.status, 200);
    const b = await r.json();
    assert.deepEqual(b.cards.map((c) => c.type), ['panchang', 'rashi_prediction', 'dinvishesh']);
    assert.ok(b.cards[1].payload.headline.length > 0);
    for (const c of b.cards) assert.ok(c.version >= 1 && typeof c.payload === 'object');
    assert.equal(b.lang, 'mr');
  });
});

test('panchang card is computed for the requested city', async () => {
  await withServer(async (base) => {
    const get = async (location) => (await (await fetch(
      `${base}/v1/bundle?date=2026-12-07&rashi=mesha&lang=en&location=${location}`)).json())
      .cards.find((c) => c.type === 'panchang').payload;
    const pune = await get('pune');
    const delhi = await get('delhi');
    assert.match(pune.sunrise, /^\d\d:\d\d$/);
    assert.notEqual(pune.sunrise, delhi.sunrise);
    assert.equal(pune.marathiMonth, 'Kartika'); // new moon is ~Dec 9, 2026
  });
});

test('unknown location is 400', async () => {
  await withServer(async (base) => {
    assert.equal((await fetch(`${base}/v1/bundle?date=2026-12-07&rashi=mesha&location=atlantis`)).status, 400);
  });
});

test('bundles returns consecutive days', async () => {
  await withServer(async (base) => {
    const r = await fetch(`${base}/v1/bundles?date=2026-12-30&days=3&rashi=meena&lang=en`);
    const { bundles } = await r.json();
    assert.deepEqual(bundles.map((b) => b.date), ['2026-12-30', '2026-12-31', '2027-01-01']);
  });
});

test('validation errors are 400', async () => {
  await withServer(async (base) => {
    for (const q of ['date=nope&rashi=mesha', 'date=2026-12-07', 'date=2026-12-07&rashi=mesha&lang=fr',
      'date=2026-12-07&rashi=mesha&days=1']) {
      const path = q.includes('days') ? 'bundles' : 'bundle';
      const r = await fetch(`${base}/v1/${path}?${q}`);
      if (q.includes('days=1')) assert.equal(r.status, 200); else assert.equal(r.status, 400);
    }
    assert.equal((await fetch(`${base}/v1/bundles?date=2026-12-07&rashi=mesha&days=99`)).status, 400);
  });
});

test('all rashis are served', async () => {
  await withServer(async (base) => {
    for (const rashi of RASHIS) {
      assert.equal((await fetch(`${base}/v1/bundle?date=2026-12-07&rashi=${rashi}`)).status, 200);
    }
  });
});

test('only approved forecasts are served; edits and rejections unpublish', async () => {
  await withServer(async (base) => {
    const q = (rashi) => `${base}/v1/bundle?date=2026-12-20&rashi=${rashi}&lang=mr`;
    const types = async (rashi) => (await (await fetch(q(rashi))).json()).cards.map((c) => c.type);
    // No content for that date yet: no forecast card, everything else still served.
    assert.deepEqual(await types('mesha'), ['panchang', 'dinvishesh']);
    // A draft is not served.
    await generateDay({ store, provider: templateProvider, date: '2026-12-20' });
    assert.deepEqual(await types('mesha'), ['panchang', 'dinvishesh']);
    // Approval publishes exactly the reviewed text, in the requested language.
    await approveEntry(store, { date: '2026-12-20', rashi: 'mesha', reviewer: 'Asha' });
    const cards = (await (await fetch(q('mesha'))).json()).cards;
    assert.deepEqual(cards.map((c) => c.type), ['panchang', 'rashi_prediction', 'dinvishesh']);
    assert.match(cards[1].payload.headline, /[\u0900-\u097F]/);
    // Other rashis are unaffected; rejecting unpublishes.
    assert.deepEqual(await types('tula'), ['panchang', 'dinvishesh']);
    await rejectEntry(store, { date: '2026-12-20', rashi: 'mesha', reviewer: 'Asha' });
    assert.deepEqual(await types('mesha'), ['panchang', 'dinvishesh']);
  });
});
