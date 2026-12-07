import assert from 'node:assert/strict';
import { mkdtemp } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { test } from 'node:test';
import { buildFacts, RASHIS } from './facts.mjs';
import { generateDay } from './generate.mjs';
import { anthropicProvider } from './providers/anthropic.mjs';
import { templateProvider } from './providers/template.mjs';
import { approveEntry, editEntry, rejectEntry } from './review.mjs';
import { createReviewServer } from './review-server.mjs';
import { FileStore } from './store.mjs';
import { validateContent } from './validate.mjs';

const newStore = async () => new FileStore(await mkdtemp(join(tmpdir(), 'bhakti-content-')));
const DATE = '2026-12-08';

test('facts: Chandra bala follows the moon house from the natal rashi', () => {
  const f = buildFacts({ date: DATE, rashi: 'mesha' });
  assert.ok(f.moonHouseFromRashi >= 1 && f.moonHouseFromRashi <= 12);
  const idx = RASHIS.indexOf(f.moonSignAtSunrise);
  assert.equal(f.moonHouseFromRashi, ((idx - 0 + 12) % 12) + 1);
  assert.equal(f.chandraBala,
    [1, 3, 6, 7, 10, 11].includes(f.moonHouseFromRashi) ? 'favourable' : 'challenging');
  // The same day gives a different house for a different rashi.
  const g = buildFacts({ date: DATE, rashi: 'tula' });
  assert.equal(g.moonSignAtSunrise, f.moonSignAtSunrise);
  assert.notEqual(g.moonHouseFromRashi, f.moonHouseFromRashi);
});

test('template provider output passes validation for every rashi over two weeks', async () => {
  for (let d = 1; d <= 14; d++) {
    const date = `2026-12-${String(d).padStart(2, '0')}`;
    for (const rashi of RASHIS) {
      const content = await templateProvider.generate(buildFacts({ date, rashi }));
      const { errors } = validateContent(content);
      assert.deepEqual(errors, [], `${date} ${rashi}`);
    }
  }
});

test('validation catches banned words, wrong script, length, and bad numbers', async () => {
  const good = await templateProvider.generate(buildFacts({ date: DATE, rashi: 'mesha' }));
  const bad = structuredClone(good);
  bad.en.overall = 'You will definitely face an accident.';
  bad.mr.career = 'Work is fine';
  bad.en.headline = 'x'.repeat(200);
  bad.mr.luckyNumber = 12;
  bad.mr.money = 'आज अपघात होईल';
  const { errors } = validateContent(bad);
  const has = (s) => errors.some((e) => e.includes(s));
  assert.ok(has('en.overall: contains "definitely"'));
  assert.ok(has('en.overall: contains "accident"'));
  assert.ok(has('mr.career: not mainly Devanagari'));
  assert.ok(has('en.headline: 200 chars'));
  assert.ok(has('mr.luckyNumber'));
  assert.ok(has('mr.money: contains "अपघात"'));
  assert.deepEqual(validateContent(undefined).errors.sort(), ['en: missing', 'mr: missing']);
});

test('generate creates drafts, skips existing, never serves unapproved text', async () => {
  const store = await newStore();
  const r1 = await generateDay({ store, provider: templateProvider, date: DATE });
  assert.equal(r1.created, 12);
  const r2 = await generateDay({ store, provider: templateProvider, date: DATE });
  assert.equal(r2.skipped, 12);
  assert.equal((await store.get(DATE, 'meena')).status, 'draft');
  assert.equal(await store.getApproved(DATE, 'meena'), null);
});

test('review flow: edit resets approval; approve needs reviewer and clean text', async () => {
  const store = await newStore();
  await generateDay({ store, provider: templateProvider, date: DATE });
  const e = await store.get(DATE, 'karka');

  await assert.rejects(approveEntry(store, { date: DATE, rashi: 'karka', reviewer: ' ' }), /reviewer/);

  const approved = await approveEntry(store, { date: DATE, rashi: 'karka', reviewer: 'Pandit A' });
  assert.equal(approved.status, 'approved');
  assert.ok((await store.getApproved(DATE, 'karka')).content.mr.headline);

  // An edit sends it back to draft and unpublishes it.
  const content = structuredClone(e.content);
  content.en.headline = 'Edited headline';
  const edited = await editEntry(store, { date: DATE, rashi: 'karka', content, reviewer: 'Pandit A' });
  assert.equal(edited.status, 'draft');
  assert.equal(await store.getApproved(DATE, 'karka'), null);

  // Approval is refused while errors remain.
  content.en.overall = 'This is guaranteed.';
  await editEntry(store, { date: DATE, rashi: 'karka', content, reviewer: 'Pandit A' });
  await assert.rejects(approveEntry(store, { date: DATE, rashi: 'karka', reviewer: 'Pandit A' }), /cannot approve/);
  assert.equal(await store.getApproved(DATE, 'karka'), null);

  const rejected = await rejectEntry(store, { date: DATE, rashi: 'karka', reviewer: 'Pandit A', reason: 'tone' });
  assert.equal(rejected.status, 'rejected');
  assert.deepEqual(rejected.history.map((h) => h.action),
    ['generate', 'approve', 'edit', 'edit', 'reject']);
});

test('store rejects path-like input', async () => {
  const store = await newStore();
  await assert.rejects(store.get('../etc', 'mesha'), /bad date/);
  await assert.rejects(store.get(DATE, '../mesha'), /bad rashi/);
});

test('anthropic provider sends a well-formed request and parses the JSON reply', async () => {
  const facts = buildFacts({ date: DATE, rashi: 'simha' });
  const reply = await templateProvider.generate(facts);
  let seen;
  const client = {
    beta: { messages: { create: async (req) => {
      seen = req;
      return { stop_reason: 'end_turn', content: [{ type: 'text', text: JSON.stringify(reply) }] };
    } } },
  };
  const out = await anthropicProvider({ client, model: 'claude-opus-5-5' }).generate(facts);
  assert.deepEqual(out, reply);
  assert.equal(seen.model, 'claude-opus-5-5');
  assert.equal(seen.fallbacks, 'default');
  assert.deepEqual(seen.betas, ['server-side-fallback-2026-07-01']);
  assert.equal(seen.output_config.format.type, 'json_schema');
  assert.equal(seen.temperature, undefined); // sampling params are rejected on this model
  assert.ok(seen.messages[0].content.includes('"chandraBala"'));
  assert.match(seen.system, /ONLY the facts/);
});

test('anthropic provider surfaces refusals and truncation instead of storing junk', async () => {
  const mk = (reply) => anthropicProvider({ client: { beta: { messages: { create: async () => reply } } } });
  const facts = buildFacts({ date: DATE, rashi: 'simha' });
  await assert.rejects(mk({ stop_reason: 'refusal', stop_details: { category: 'general_harms' }, content: [] })
    .generate(facts), /refused \(general_harms\)/);
  await assert.rejects(mk({ stop_reason: 'max_tokens', content: [] }).generate(facts), /truncated/);
  await assert.rejects(mk({ stop_reason: 'end_turn', content: [{ type: 'text', text: 'not json' }] })
    .generate(facts));
});

test('a failing provider is recorded per rashi and does not stop the others', async () => {
  const store = await newStore();
  let n = 0;
  const flaky = { name: 'flaky', async generate(f) {
    if (++n === 3) throw new Error('boom');
    return templateProvider.generate(f);
  } };
  const r = await generateDay({ store, provider: flaky, date: DATE });
  assert.equal(r.created, 11);
  assert.equal(r.failed.length, 1);
  assert.equal(r.failed[0].error, 'boom');
});

test('review server: auth, edit/approve over HTTP, size limit, no unauthenticated API', async () => {
  const store = await newStore();
  await generateDay({ store, provider: templateProvider, date: DATE });
  const server = createReviewServer({ store, token: 'test-token-123456' });
  await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
  const base = `http://127.0.0.1:${server.address().port}`;
  const auth = { authorization: 'Bearer test-token-123456', 'content-type': 'application/json' };
  try {
    assert.equal((await fetch(`${base}/`)).status, 200);
    assert.equal((await fetch(`${base}/api/entries?date=${DATE}`)).status, 401);
    assert.equal((await fetch(`${base}/api/entries?date=${DATE}`,
      { headers: { authorization: 'Bearer wrong-token-12345' } })).status, 401);
    const list = await (await fetch(`${base}/api/entries?date=${DATE}`, { headers: auth })).json();
    assert.equal(list.entries.length, 12);

    const res = await fetch(`${base}/api/entries/${DATE}/mesha/approve`,
      { method: 'POST', headers: auth, body: JSON.stringify({ reviewer: 'Asha' }) });
    assert.equal(res.status, 200);
    assert.equal((await store.getApproved(DATE, 'mesha')).reviewedBy, 'Asha');

    const noReviewer = await fetch(`${base}/api/entries/${DATE}/vrishabha/approve`,
      { method: 'POST', headers: auth, body: '{}' });
    assert.equal(noReviewer.status, 400);

    const big = await fetch(`${base}/api/entries/${DATE}/mesha`,
      { method: 'PUT', headers: auth, body: JSON.stringify({ reviewer: 'a', content: 'x'.repeat(1_100_000) }) });
    assert.equal(big.status, 413);
  } finally {
    server.close();
  }
  assert.throws(() => createReviewServer({ store, token: 'short' }), /REVIEW_TOKEN/);
});

test('review server: dinvishesh items can be listed, edited, approved and rejected', async () => {
  const { DinviseshStore } = await import('../dinvishesh/store.mjs');
  const dvStore = new DinviseshStore(await mkdtemp(join(tmpdir(), 'bhakti-dv-rs-')));
  await dvStore.addItems('12-08', [{ origin: 'wikimedia-mr', kind: 'event', year: 1980,
    text: { mr: 'नमुना घटना येथे.' }, relevance: 1,
    source: { name: 'मराठी विकिपीडिया', url: 'u', license: 'CC BY-SA 4.0' } }]);
  const store = await newStore();
  const server = createReviewServer({ store, token: 'test-token-123456', dinviseshStore: dvStore });
  await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
  const base = `http://127.0.0.1:${server.address().port}`;
  const auth = { authorization: 'Bearer test-token-123456', 'content-type': 'application/json' };
  try {
    assert.equal((await fetch(`${base}/dinvishesh`)).status, 200);
    assert.equal((await fetch(`${base}/api/dinvishesh?day=12-08`)).status, 401);
    const day = await (await fetch(`${base}/api/dinvishesh?day=12-08`, { headers: auth })).json();
    const id = day.items[0].id;
    const put = await fetch(`${base}/api/dinvishesh/12-08/${id}`, { method: 'PUT', headers: auth,
      body: JSON.stringify({ reviewer: 'Asha', text: { mr: 'सुधारित घटना.', en: 'Edited event.' }, year: 1981 }) });
    assert.equal(put.status, 200);
    const ok = await fetch(`${base}/api/dinvishesh/12-08/${id}/approve`, { method: 'POST', headers: auth,
      body: JSON.stringify({ reviewer: 'Asha' }) });
    assert.equal(ok.status, 200);
    const served = await dvStore.getApproved('12-08', 'en');
    assert.equal(served[0].text.en, 'Edited event.');
    assert.equal(served[0].year, 1981);
    const noName = await fetch(`${base}/api/dinvishesh/12-08/${id}/reject`, { method: 'POST', headers: auth, body: '{}' });
    assert.equal(noName.status, 400);
    const rej = await fetch(`${base}/api/dinvishesh/12-08/${id}/reject`, { method: 'POST', headers: auth,
      body: JSON.stringify({ reviewer: 'Asha' }) });
    assert.equal(rej.status, 200);
    assert.deepEqual(await dvStore.getApproved('12-08', 'en'), []);
  } finally {
    server.close();
  }
});

// ---- weekly outlook ----
import { buildWeeklyFacts } from './facts.mjs';
import { generateWeek } from './generate.mjs';
import { addDays, isMonday, weekEndOf, weekStartOf } from './weeks.mjs';
import { seedDevWeekly } from './seed-dev.mjs';

test('weeks: Monday..Sunday arithmetic', () => {
  assert.equal(weekStartOf('2026-12-07'), '2026-12-07'); // Monday
  assert.equal(weekStartOf('2026-12-13'), '2026-12-07'); // Sunday
  assert.equal(weekStartOf('2026-12-14'), '2026-12-14');
  assert.equal(weekEndOf('2026-12-07'), '2026-12-13');
  assert.equal(addDays('2026-12-30', 3), '2027-01-02');
  assert.ok(isMonday('2026-12-07') && !isMonday('2026-12-08'));
});

test('weekly facts: seven grounded days and a summary that adds up', () => {
  const f = buildWeeklyFacts({ weekStart: '2026-12-07', rashi: 'karka' });
  assert.equal(f.days.length, 7);
  assert.equal(f.days[0].weekday, 'Monday');
  assert.equal(f.favourableDays.length + f.challengingDays.length, 7);
  assert.throws(() => buildWeeklyFacts({ weekStart: '2026-12-08', rashi: 'karka' }), /Monday/);
});

test('weekly generate: drafts for all rashis, idempotent, template text validates', async () => {
  const store = new FileStore(await mkdtemp(join(tmpdir(), 'bhakti-wk-')));
  const r = await generateWeek({ store, provider: templateProvider, weekStart: '2026-12-07' });
  assert.equal(r.created, 12);
  const e = await store.get('2026-12-07', 'mesha');
  assert.equal(e.status, 'draft');
  assert.equal(e.period, 'week');
  assert.deepEqual(e.errors, []);
  assert.equal((await generateWeek({ store, provider: templateProvider, weekStart: '2026-12-07' })).skipped, 12);
});

test('weekly drafts are never served until approved', async () => {
  const store = new FileStore(await mkdtemp(join(tmpdir(), 'bhakti-wk2-')));
  await generateWeek({ store, provider: templateProvider, weekStart: '2026-12-07' });
  assert.equal(await store.getApproved('2026-12-07', 'mesha'), null);
  await seedDevWeekly({ store, weekStart: '2026-12-07', weeks: 1 });
  assert.equal((await store.getApproved('2026-12-07', 'mesha')).status, 'approved');
});

test('review server: weekly entries use their own store, behind the same auth', async () => {
  const store = await newStore();
  const weeklyStore = await newStore();
  await generateDay({ store, provider: templateProvider, date: DATE });
  await generateWeek({ store: weeklyStore, provider: templateProvider, weekStart: '2026-12-07' });
  const server = createReviewServer({ store, weeklyStore, token: 'test-token-123456' });
  await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
  const base = `http://127.0.0.1:${server.address().port}`;
  const auth = { authorization: 'Bearer test-token-123456', 'content-type': 'application/json' };
  try {
    assert.equal((await fetch(`${base}/api/weekly/entries?date=2026-12-07`)).status, 401);
    const list = await (await fetch(`${base}/api/weekly/entries?date=2026-12-07`, { headers: auth })).json();
    assert.equal(list.entries.length, 12);
    assert.equal((await (await fetch(`${base}/api/entries?date=2026-12-07`, { headers: auth })).json()).entries.length, 0);
    const res = await fetch(`${base}/api/weekly/entries/2026-12-07/mesha/approve`,
      { method: 'POST', headers: auth, body: JSON.stringify({ reviewer: 'Asha' }) });
    assert.equal(res.status, 200);
    assert.equal((await weeklyStore.getApproved('2026-12-07', 'mesha')).reviewedBy, 'Asha');
  } finally { server.close(); }
});

test('Marathi text names special days in Marathi, never in Latin script', async () => {
  // Every day of a year: wherever a special day is listed, the Marathi overall has no Latin letters.
  let withSpecial = 0;
  for (let d = Date.UTC(2026, 0, 1); d < Date.UTC(2027, 0, 1); d += 86400000) {
    const date = new Date(d).toISOString().slice(0, 10);
    const facts = buildFacts({ date, rashi: 'karka' });
    assert.equal(facts.panchang.specialsMr.length, facts.panchang.specials.length, date);
    if (!facts.panchang.specials.length) continue;
    withSpecial++;
    const out = await templateProvider.generate(facts);
    assert.doesNotMatch(out.mr.overall, /[A-Za-z]/, `${date}: ${out.mr.overall}`);
    assert.ok(out.en.overall.startsWith(facts.panchang.specials[0]), date);
  }
  assert.ok(withSpecial > 100);
});
