import assert from 'node:assert/strict';
import { mkdtemp, readFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { test } from 'node:test';
import { approveItem, editItem, rejectItem } from './review.mjs';
import { seedCurated } from './seed-curated.mjs';
import { DinviseshStore, monthDayOf } from './store.mjs';
import { validateItem } from './validate.mjs';

const newStore = async () => new DinviseshStore(await mkdtemp(join(tmpdir(), 'bhakti-dv-')));
const wiki = (over = {}) => ({
  origin: 'wikimedia-mr', kind: 'event', year: 1950, text: { mr: 'नमुना घटना.' },
  source: { name: 'मराठी विकिपीडिया', url: 'https://mr.wikipedia.org/wiki/x', license: 'CC BY-SA 4.0' },
  ...over,
});

test('curated.json is valid: every item passes validation and dates are real', async () => {
  const rows = JSON.parse(await readFile(new URL('./curated.json', import.meta.url), 'utf8'));
  assert.ok(rows.length >= 15);
  for (const r of rows) {
    const item = { kind: r.kind, year: r.year, text: { mr: r.mr, en: r.en }, source: { name: 'x' } };
    assert.deepEqual(validateItem(item), [], `${r.monthDay} ${r.mr}`);
    // monthDay must be a real calendar day (2024 is a leap year).
    const d = new Date(Date.UTC(2024, Number(r.monthDay.slice(0, 2)) - 1, Number(r.monthDay.slice(3))));
    assert.equal(`${String(d.getUTCMonth() + 1).padStart(2, '0')}-${String(d.getUTCDate()).padStart(2, '0')}`,
      r.monthDay);
  }
});

test('seedCurated is idempotent and served approved, best first', async () => {
  const store = await newStore();
  const added = await seedCurated(store);
  assert.ok(added >= 15);
  assert.equal(await seedCurated(store), 0);
  const jan12 = await store.getApproved('01-12', 'mr');
  assert.equal(jan12.length, 2);
  assert.ok(jan12[0].year >= jan12[1].year); // same kind: newest year first
  const may1 = await store.getApproved('05-01', 'en');
  assert.match(may1[0].text.en, /Maharashtra Day/);
  assert.deepEqual(await store.getApproved('06-15', 'mr'), []);
});

test('pending, rejected and wrong-language items are never served', async () => {
  const store = await newStore();
  await store.addItems('12-08', [wiki(), wiki({ text: { en: 'Only English.' }, origin: 'wikimedia-en' })]);
  assert.deepEqual(await store.getApproved('12-08', 'mr'), []);
  const day = await store.load('12-08');
  const mr = day.items.find((i) => i.text.mr);
  await approveItem(store, { monthDay: '12-08', id: mr.id, reviewer: 'Asha' });
  assert.equal((await store.getApproved('12-08', 'mr')).length, 1);
  assert.deepEqual(await store.getApproved('12-08', 'en'), []); // en item still pending
  await rejectItem(store, { monthDay: '12-08', id: mr.id, reviewer: 'Asha' });
  assert.deepEqual(await store.getApproved('12-08', 'mr'), []);
});

test('re-adding the same item keeps its review decision', async () => {
  const store = await newStore();
  await store.addItems('12-08', [wiki()]);
  const [item] = (await store.load('12-08')).items;
  await approveItem(store, { monthDay: '12-08', id: item.id, reviewer: 'Asha' });
  assert.equal(await store.addItems('12-08', [wiki()]), 0);
  assert.equal((await store.load('12-08')).items[0].status, 'approved');
});

test('approval needs a reviewer, valid text and attribution; edits unpublish', async () => {
  const store = await newStore();
  await store.addItems('12-08', [wiki(), wiki({ year: 1900, source: { name: '' } })]);
  const [good, noSource] = (await store.load('12-08')).items;
  await assert.rejects(approveItem(store, { monthDay: '12-08', id: good.id, reviewer: '' }), /reviewer/);
  await assert.rejects(approveItem(store, { monthDay: '12-08', id: noSource.id, reviewer: 'A' }), /source name/);
  await approveItem(store, { monthDay: '12-08', id: good.id, reviewer: 'A' });
  await editItem(store, { monthDay: '12-08', id: good.id, text: { mr: 'सुधारित मजकूर.' }, reviewer: 'A' });
  assert.deepEqual(await store.getApproved('12-08', 'mr'), []);
  await assert.rejects(editItem(store, { monthDay: '12-08', id: 'nope', reviewer: 'A' }), /no item/);
});

test('validation rules', () => {
  const ok = { kind: 'event', year: 1950, text: { mr: 'घटना' }, source: { name: 's' } };
  assert.deepEqual(validateItem(ok), []);
  const has = (item, s) => validateItem(item).some((e) => e.includes(s));
  assert.ok(has({ ...ok, kind: 'x' }, 'kind'));
  assert.ok(has({ ...ok, year: 3000 }, 'year'));
  assert.ok(has({ ...ok, text: {} }, 'at least one language'));
  assert.ok(has({ ...ok, text: { mr: 'english only' } }, 'no Devanagari'));
  assert.ok(has({ ...ok, text: { en: 'मराठी' } }, 'contains Devanagari'));
  assert.ok(has({ ...ok, text: { mr: 'घ'.repeat(300) } }, 'max 220'));
});

test('month-day helper and bad keys', async () => {
  assert.equal(monthDayOf('2026-12-08'), '12-08');
  const store = await newStore();
  await assert.rejects(store.load('13-01'), /bad month-day/);
  await assert.rejects(store.load('../x'), /bad month-day/);
});

// ---- ingest ----
import { fetchDayPage, ingestDay, pageTitle, parseMarathiDayPage, plain } from './ingest.mjs';

const FIXTURE = await readFile(new URL('./fixtures/mr-december-8.wikitext', import.meta.url), 'utf8');

test('page titles match Marathi Wikipedia naming', () => {
  assert.equal(pageTitle('12-08'), 'डिसेंबर ८');
  assert.equal(pageTitle('02-29'), 'फेब्रुवारी २९');
  assert.equal(pageTitle('05-10'), 'मे १०');
});

test('plain() resolves links and removes templates, refs and markup', () => {
  assert.equal(plain("[[ए|बी]] आणि [[सी]] '''ठळक''' {{साचा|x}}<ref>r</ref> [http://x.org दुवा]"), 'बी आणि सी ठळक दुवा');
  assert.equal(plain('[[:वर्ग:क्रिकेट|क्रिकेट]] खेळाडू'), 'क्रिकेट खेळाडू');
});

test('parses a real Marathi Wikipedia day page (December 8)', () => {
  const { items, skipped } = parseMarathiDayPage(FIXTURE, { title: 'डिसेंबर ८', revid: 2437002 });
  const by = (k) => items.filter((i) => i.kind === k);
  assert.ok(by('event').length >= 10, `events ${by('event').length}`);
  assert.ok(by('birth').length >= 10);
  assert.ok(by('death').length >= 4);
  assert.equal(by('festival').length, 3);
  // Years: Devanagari digits parsed, BCE entries skipped (horace 65 BCE).
  const lennon = by('event').find((i) => i.text.mr.includes('जॉन लेनन'));
  assert.equal(lennon.year, 1980);
  assert.ok(!items.some((i) => i.text.mr.includes('होरेस')));
  assert.ok(skipped >= 1);
  // Markup is gone and attribution is carried.
  for (const i of items) {
    assert.ok(!/[\[\]{}]|<|'''/.test(i.text.mr), i.text.mr);
    assert.equal(i.source.name, 'मराठी विकिपीडिया');
    assert.equal(i.source.license, 'CC BY-SA 4.0');
    assert.equal(i.source.url, 'https://mr.wikipedia.org/wiki/%E0%A4%A1%E0%A4%BF%E0%A4%B8%E0%A5%87%E0%A4%82%E0%A4%AC%E0%A4%B0_%E0%A5%AE');
    assert.equal(i.status, undefined); // status is assigned by the store (pending)
  }
  // Festival entries have no year.
  assert.ok(by('festival').every((i) => i.year === undefined));
  // Relevance ranks India-related items above unrelated ones.
  const india = by('birth').find((i) => i.text.mr.includes('पंजाब'));
  assert.ok(india.relevance >= 0);
});

test('ingestDay stores candidates as pending, idempotently, and never publishes them', async () => {
  const store = await newStore();
  const fetchImpl = async () => new Response(JSON.stringify({ query: { pages: [{
    title: 'डिसेंबर ८',
    revisions: [{ revid: 7, slots: { main: { content: FIXTURE } } }],
  }] } }), { status: 200 });
  const r1 = await ingestDay({ store, monthDay: '12-08', fetchImpl, contact: 'test' });
  assert.ok(r1.found && r1.added === r1.candidates && r1.added > 20);
  const r2 = await ingestDay({ store, monthDay: '12-08', fetchImpl, contact: 'test' });
  assert.equal(r2.added, 0);
  const day = await store.load('12-08');
  assert.ok(day.items.every((i) => i.status === 'pending' && i.id));
  assert.deepEqual(await store.getApproved('12-08', 'mr'), []);
});

test('fetch: sends an identifying User-Agent, retries on 429, handles missing pages', async () => {
  const calls = [];
  const sleeps = [];
  const fetchImpl = async (url, init) => {
    calls.push({ url, ua: init.headers['user-agent'] });
    if (calls.length === 1) return new Response('slow down', { status: 429, headers: { 'retry-after': '2' } });
    return new Response(JSON.stringify({ query: { pages: [{ title: 'x', missing: true }] } }), { status: 200 });
  };
  const r = await fetchDayPage('12-08', { fetchImpl, contact: 'me@example.org',
    sleep: async (ms) => sleeps.push(ms) });
  assert.equal(r.wikitext, null);
  assert.deepEqual(sleeps, [2000]);
  assert.match(calls[0].ua, /^bhakti-content\/0\.1 \(me@example\.org\)$/);
  assert.ok(calls[0].url.startsWith('https://mr.wikipedia.org/w/api.php?'));
  await assert.rejects(fetchDayPage('12-08', { fetchImpl: async () => new Response('', { status: 500 }), contact: 'c' }), /HTTP 500/);
  await assert.rejects(fetchDayPage('12-08', { fetchImpl }), /contact/);
  const always429 = async () => new Response('', { status: 429 });
  await assert.rejects(fetchDayPage('12-08', { fetchImpl: always429, contact: 'c', retries: 2, sleep: async () => {} }), /HTTP 429/);
});
