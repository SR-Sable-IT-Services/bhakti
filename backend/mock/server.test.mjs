import assert from 'node:assert/strict';
import { test } from 'node:test';
import { createServer, RASHIS } from './server.mjs';

async function withServer(fn) {
  const server = createServer().listen(0);
  const { port } = server.address();
  try { await fn(`http://127.0.0.1:${port}`); } finally { server.close(); }
}

test('bundle has known card types and required fields', async () => {
  await withServer(async (base) => {
    const r = await fetch(`${base}/v1/bundle?date=2026-12-07&rashi=mesha`);
    assert.equal(r.status, 200);
    const b = await r.json();
    assert.deepEqual(b.cards.map((c) => c.type), ['panchang', 'rashi_prediction', 'dinvishesh']);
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
