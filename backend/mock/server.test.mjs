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
import { DinviseshStore } from '../dinvishesh/store.mjs';
import { seedCurated } from '../dinvishesh/seed-curated.mjs';
import { approveItem } from '../dinvishesh/review.mjs';
import { createServer, RASHIS } from './server.mjs';

let store;
let dvStore;
async function withServer(fn) {
  store ??= new FileStore(await mkdtemp(join(tmpdir(), 'bhakti-api-')));
  await seedDev({ store, from: '2026-12-07', days: 3 });
  await seedDev({ store, from: '2026-12-30', days: 3 });
  if (!dvStore) {
    dvStore = new DinviseshStore(await mkdtemp(join(tmpdir(), 'bhakti-dv-api-')));
    await seedCurated(dvStore);
  }
  const server = createServer({ store, dinviseshStore: dvStore }).listen(0);
  const { port } = server.address();
  try { await fn(`http://127.0.0.1:${port}`); } finally { server.close(); }
}

test('bundle has known card types and required fields', async () => {
  await withServer(async (base) => {
    const r = await fetch(`${base}/v1/bundle?date=2026-12-07&rashi=mesha`);
    assert.equal(r.status, 200);
    const b = await r.json();
    assert.deepEqual(b.cards.map((c) => c.type), ['panchang', 'rashi_prediction']); // 12-07 has no curated day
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
    assert.deepEqual(await types('mesha'), ['panchang']);
    // A draft is not served.
    await generateDay({ store, provider: templateProvider, date: '2026-12-20' });
    assert.deepEqual(await types('mesha'), ['panchang']);
    // Approval publishes exactly the reviewed text, in the requested language.
    await approveEntry(store, { date: '2026-12-20', rashi: 'mesha', reviewer: 'Asha' });
    const cards = (await (await fetch(q('mesha'))).json()).cards;
    assert.deepEqual(cards.map((c) => c.type), ['panchang', 'rashi_prediction']);
    assert.match(cards[1].payload.headline, /[\u0900-\u097F]/);
    // Other rashis are unaffected; rejecting unpublishes.
    assert.deepEqual(await types('tula'), ['panchang']);
    await rejectEntry(store, { date: '2026-12-20', rashi: 'mesha', reviewer: 'Asha' });
    assert.deepEqual(await types('mesha'), ['panchang']);
  });
});

test('dinvishesh card appears only for days with approved items, in the right language', async () => {
  await withServer(async (base) => {
    const get = async (date, lang) => (await (await fetch(
      `${base}/v1/bundle?date=${date}&rashi=mesha&lang=${lang}`)).json()).cards.find((c) => c.type === 'dinvishesh');
    assert.equal(await get('2026-12-07', 'mr'), undefined);
    const may1 = await get('2026-05-01', 'mr');
    assert.match(may1.payload.items[0].text, /महाराष्ट्र दिन/);
    assert.equal(may1.payload.items[0].year, 1960);
    assert.match((await get('2026-05-01', 'en')).payload.items[0].text, /Maharashtra Day/);
    // A pending item for the same day is not served.
    await dvStore.addItems('05-01', [{ origin: 'wikimedia-mr', kind: 'event', year: 1999,
      text: { mr: 'प्रलंबित मजकूर.' }, source: { name: 'मराठी विकिपीडिया', url: 'u', license: 'CC BY-SA 4.0' } }]);
    assert.equal((await get('2026-05-01', 'mr')).payload.items.length, 1);
    // Once approved, it is served with attribution.
    const day = await dvStore.load('05-01');
    const pending = day.items.find((i) => i.status === 'pending');
    await approveItem(dvStore, { monthDay: '05-01', id: pending.id, reviewer: 'Asha' });
    const items = (await get('2026-05-01', 'mr')).payload.items;
    const wikiItem = items.find((i) => i.year === 1999);
    assert.equal(wikiItem.source, 'मराठी विकिपीडिया');
    assert.equal(wikiItem.sourceUrl, 'u');
  });
});

// ---- weekly outlook ----
import { seedDevWeekly } from '../content/seed-dev.mjs';
import { generateWeek } from '../content/generate.mjs';

test('weekly card appears on every day of an approved week, and only then', async () => {
  const weeklyStore = new FileStore(await mkdtemp(join(tmpdir(), 'bhakti-wk-api-')));
  await generateWeek({ store: weeklyStore, provider: templateProvider, weekStart: '2026-12-07' });
  const server = createServer({ store: new FileStore(await mkdtemp(join(tmpdir(), 'bhakti-d-api-'))), weeklyStore }).listen(0);
  const base = `http://127.0.0.1:${server.address().port}`;
  const q = (date) => `${base}/v1/bundle?date=${date}&lang=en&rashi=mesha&location=pune`;
  try {
    let b = await (await fetch(q('2026-12-09'))).json();
    assert.ok(!b.cards.some((c) => c.type === 'rashi_weekly'), 'draft is hidden');
    await seedDevWeekly({ store: weeklyStore, weekStart: '2026-12-07', weeks: 1 });
    for (const d of ['2026-12-07', '2026-12-10', '2026-12-13']) {
      b = await (await fetch(q(d))).json();
      const w = b.cards.find((c) => c.type === 'rashi_weekly');
      assert.equal(w.version, 1);
      assert.equal(w.payload.weekStart, '2026-12-07');
      assert.equal(w.payload.weekEnd, '2026-12-13');
      assert.ok(w.payload.headline && w.payload.overall);
    }
    b = await (await fetch(q('2026-12-14'))).json(); // next week: not approved
    assert.ok(!b.cards.some((c) => c.type === 'rashi_weekly'));
  } finally { server.close(); }
});

test('calendar returns every day of the month with specials', async () => {
  await withServer(async (base) => {
    const r = await fetch(`${base}/v1/calendar?month=2026-11&lang=en`);
    assert.equal(r.status, 200);
    const b = await r.json();
    assert.equal(b.days.length, 30);
    assert.equal(b.days[0].date, '2026-11-01');
    const diwali = b.days.find((d) => d.date === '2026-11-08');
    assert.ok(diwali.specials.some((s) => s.name === 'Lakshmi Pujan' && s.kind === 'festival'));
    assert.ok(b.days.every((d) => d.tithi && d.paksha));
  });
});

test('calendar rejects bad input', async () => {
  await withServer(async (base) => {
    for (const q of ['month=2026-13', 'month=abc', 'month=2026-11&lang=xx', 'month=2026-11&location=nowhere']) {
      assert.equal((await fetch(`${base}/v1/calendar?${q}`)).status, 400, q);
    }
  });
});
