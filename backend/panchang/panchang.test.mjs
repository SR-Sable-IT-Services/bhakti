import assert from 'node:assert/strict';
import { test } from 'node:test';
import { moonTropical } from './astro.mjs';
import { computePanchang, LOCATIONS, lunarMonth } from './panchang.mjs';

const p = (date, location = 'pune', lang = 'en') => computePanchang({ date, location, lang });
const names = (date, location) => p(date, location).specials.map((s) => s.name);
const minutes = (hhmm) => Number(hhmm.slice(0, 2)) * 60 + Number(hhmm.slice(3));

test('moon longitude matches Meeus example 47.a', () => {
  assert.ok(Math.abs(moonTropical(Date.UTC(1992, 3, 12)) - 133.162655) < 0.05);
});

test('sunrise/sunset are plausible for Pune in December and June', () => {
  const dec = p('2026-12-07');
  const jun = p('2026-06-21');
  assert.ok(Math.abs(minutes(dec.sunrise) - 7 * 60) < 15, dec.sunrise);
  assert.ok(Math.abs(minutes(dec.sunset) - (17 * 60 + 58)) < 15, dec.sunset);
  const decDay = minutes(dec.sunset) - minutes(dec.sunrise);
  const junDay = minutes(jun.sunset) - minutes(jun.sunrise);
  assert.ok(decDay > 10 * 60 + 40 && decDay < 11 * 60 + 20, `dec day ${decDay}`);
  assert.ok(junDay > 12 * 60 + 40 && junDay < 13 * 60 + 20, `jun day ${junDay}`);
});

test('amanta month names, including Adhik Jyeshtha 2026', () => {
  assert.equal(p('2025-12-07').marathiMonth, 'Margashirsha');
  assert.equal(p('2026-05-25').marathiMonth, 'Adhik Jyeshtha');
  assert.equal(p('2026-07-10').marathiMonth, 'Jyeshtha'); // nija, after adhik
  assert.equal(p('2026-07-20').marathiMonth, 'Ashadha');
  assert.equal(p('2026-03-25').marathiMonth, 'Chaitra');
});

test('known festival dates', () => {
  assert.ok(names('2026-03-19').includes('Gudi Padwa'), 'Gudi Padwa 2026');
  assert.ok(names('2026-03-26').includes('Ram Navami'), 'Ram Navami 2026');
  assert.ok(names('2025-08-27').includes('Ganesh Chaturthi'), 'Ganesh Chaturthi 2025');
  assert.ok(names('2025-07-10').includes('Guru Purnima'), 'Guru Purnima 2025');
  assert.ok(names('2026-02-15').includes('Maha Shivaratri'), 'Maha Shivaratri 2026');
});

test('known ekadashi dates', () => {
  assert.ok(names('2025-12-01').includes('Ekadashi'), 'Mokshada Ekadashi 2025');
  assert.ok(names('2025-12-30').includes('Ekadashi'), 'Vaikuntha Ekadashi 2025');
  assert.ok(names('2025-07-06').some((n) => n.includes('Devshayani')), 'Ashadhi 2025');
});

test('festival days are rare: <= 3 of any 30 consecutive days share a vrat name', () => {
  const counts = {};
  for (let d = 1; d <= 30; d++) {
    for (const n of names(`2026-09-${String(d).padStart(2, '0')}`)) counts[n] = (counts[n] ?? 0) + 1;
  }
  for (const [n, c] of Object.entries(counts)) assert.ok(c <= 3, `${n} x${c}`);
});

test('every day has sane fields in both languages for all cities', () => {
  for (const loc of LOCATIONS) {
    for (const lang of ['mr', 'en']) {
      const r = computePanchang({ date: '2026-12-07', location: loc.key, lang });
      assert.ok(r.tithi && r.nakshatra && r.yoga && r.karana && r.marathiMonth, loc.key);
      assert.match(r.sunrise, /^\d\d:\d\d$/);
      assert.match(r.rahukaal, /^\d\d:\d\d-\d\d:\d\d$/);
      assert.match(r.tithiEndsAt, /^\d{4}-\d\d-\d\dT\d\d:\d\d$/);
      assert.ok(['shukla', 'krishna'].includes(r.paksha));
    }
  }
});

test('tithi ends after sunrise and within ~27 hours', () => {
  const r = p('2026-12-07');
  const end = Date.parse(`${r.tithiEndsAt}:00Z`);
  const rise = Date.parse(`2026-12-07T${r.sunrise}:00Z`);
  assert.ok(end > rise && end - rise < 27 * 3600000);
});

test('lunarMonth is consistent across a month boundary', () => {
  // 2025-11-21 is the first day after Kartik amavasya => Margashirsha starts.
  assert.equal(lunarMonth(Date.UTC(2025, 10, 22)).index, 8);
  assert.equal(lunarMonth(Date.UTC(2025, 10, 15)).index, 7);
});

test('unknown location is rejected', () => {
  assert.throws(() => computePanchang({ date: '2026-12-07', location: 'nowhere', lang: 'en' }));
});

test('muhurta windows: well-formed, ordered and consistent with sunrise/sunset', () => {
  const toMin = (t) => Number(t.slice(0, 2)) * 60 + Number(t.slice(3, 5));
  for (const loc of LOCATIONS) {
    const r = computePanchang({ date: '2026-12-07', location: loc.key, lang: 'en' });
    const rise = toMin(r.sunrise);
    const set = toMin(r.sunset);
    for (const k of ['rahukaal', 'yamaganda', 'gulika', 'abhijit', 'brahmaMuhurta']) {
      assert.match(r[k], /^\d\d:\d\d-\d\d:\d\d$/, `${loc.key} ${k}`);
    }
    for (const k of ['rahukaal', 'yamaganda', 'gulika']) {
      const [a, b] = r[k].split('-').map(toMin);
      assert.ok(a >= rise - 1 && b <= set + 1 && b > a, `${loc.key} ${k} within daylight`);
    }
    const [a, b] = r.abhijit.split('-').map(toMin);
    assert.ok(Math.abs((a + b) / 2 - (rise + set) / 2) <= 1, 'abhijit centred on solar noon');
    assert.ok(Math.abs(b - a - (set - rise) / 15) <= 1.5, `abhijit is one daytime muhurta (1/15 of daylight), got ${b - a}`);
    const [c, d] = r.brahmaMuhurta.split('-').map(toMin);
    assert.ok(Math.abs(rise - d - 48) <= 1 && Math.abs(d - c - 48) <= 1);
  }
});

test('rahu, yamaganda and gulika never overlap on a day', () => {
  const toMin = (t) => Number(t.slice(0, 2)) * 60 + Number(t.slice(3, 5));
  for (let d = 7; d <= 13; d++) {
    const r = computePanchang({ date: `2026-12-${String(d).padStart(2, '0')}`, location: 'pune', lang: 'en' });
    const spans = ['rahukaal', 'yamaganda', 'gulika'].map((k) => r[k].split('-').map(toMin)).sort((x, y) => x[0] - y[0]);
    for (let i = 1; i < spans.length; i++) assert.ok(spans[i][0] >= spans[i - 1][1] - 1, `day ${d}`);
  }
});

test('moon rashi is named in both languages', () => {
  assert.match(p('2026-12-07', 'pune', 'mr').moonRashi, /^[\u0900-\u097F]+$/);
  assert.match(p('2026-12-07', 'pune', 'en').moonRashi, /\(/);
});

test('more festivals, 2026 (Holi and Dussehra dates need astrologer review)', () => {
  assert.ok(names('2026-01-14').includes('Makar Sankranti'));
  assert.ok(names('2026-04-02').includes('Hanuman Jayanti'));
  assert.ok(names('2026-08-17').includes('Nag Panchami'));
  assert.ok(names('2026-08-28').some((n) => n.includes('Raksha Bandhan')));
  assert.ok(names('2026-09-04').includes('Janmashtami'));
  assert.ok(names('2026-11-08').includes('Lakshmi Pujan'));
  assert.ok(names('2026-11-11').includes('Bhaubeej'));
  const kinds = p('2026-11-08').specials.map((s) => s.kind);
  assert.ok(kinds.includes('festival'));
});

test('Marathi names exist for every festival of a year', () => {
  for (let i = 0; i < 366; i++) {
    const date = new Date(Date.UTC(2026, 0, 1) + i * 864e5).toISOString().slice(0, 10);
    for (const s of p(date, 'pune', 'mr').specials) assert.match(s.name, /[ऀ-ॿ]/, `${date} ${s.name}`);
  }
});
