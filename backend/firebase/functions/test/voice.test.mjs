import assert from 'node:assert/strict';
import { test } from 'node:test';
import { FakeFirestore } from './fake-firestore.mjs';
import { FirestoreContentStore, FirestoreDinviseshStore, FirestoreVoiceStore } from '../src/firestore-stores.mjs';
import { apiHandler } from '../src/api.mjs';
import { googleTts } from '../shared/api/google-tts.mjs';
import { renderVoiceDays } from '../shared/api/voice-render.mjs';
import { voiceKey, voiceScriptFor } from '../shared/api/voice-script.mjs';
import { seedDev } from '../shared/content/seed-dev.mjs';

const NAMES = { mr: 'mr-IN-Test', en: 'en-IN-Test' };
const Q = 'date=2026-12-08&lang=mr&rashi=mesha&location=pune';

function setup() {
  const db = new FakeFirestore();
  const store = new FirestoreContentStore(db);
  const dviStore = new FirestoreDinviseshStore(db);
  const voiceStore = new FirestoreVoiceStore(db);
  const saved = [];
  const blobs = { save: async (key, buf) => { saved.push(key); return `https://audio.test/${key}.mp3`; } };
  const synthesized = [];
  const tts = { synthesize: async (text, lang, name) => { synthesized.push({ text, lang, name }); return Buffer.from('mp3'); } };
  return { db, store, dviStore, voiceStore, blobs, tts, saved, synthesized };
}
const run = (s, extra = {}) => renderVoiceDays({
  store: s.store, dinviseshStore: s.dviStore, voiceStore: s.voiceStore, blobs: s.blobs, tts: s.tts,
  names: NAMES, from: '2026-12-08', days: 1, locations: ['pune', 'mumbai'], ...extra,
});
function call(handler, path) {
  return new Promise((resolve) => {
    const res = { set() {}, status(c) { this.code = c; return this; }, json(body) { resolve({ status: this.code, body }); } };
    handler({ method: 'GET', originalUrl: path }, res);
  });
}

test('script is spoken in the selected language and needs an approved forecast', async () => {
  const s = setup();
  await seedDev({ store: s.store, from: '2026-12-08', days: 1 });
  const { buildBundle } = await import('../shared/api/handler.mjs');
  const mr = voiceScriptFor(await buildBundle({ date: '2026-12-08', lang: 'mr', rashi: 'mesha', location: 'pune' }, s.store, null));
  const en = voiceScriptFor(await buildBundle({ date: '2026-12-08', lang: 'en', rashi: 'mesha', location: 'pune' }, s.store, null));
  assert.match(mr, /^शुभ प्रभात\./);
  assert.match(en, /^Good morning\./);
  const none = voiceScriptFor(await buildBundle({ date: '2030-01-01', lang: 'mr', rashi: 'mesha', location: 'pune' }, s.store, null));
  assert.equal(none, null);
});

test('render: one file per unique script per language, idempotent', async () => {
  const s = setup();
  await seedDev({ store: s.store, from: '2026-12-08', days: 1 });
  const first = await run(s);
  // 12 rashis x 2 languages; pune and mumbai share the same text.
  assert.equal(first.rendered, 24);
  assert.equal(s.synthesized.length, 24);
  assert.ok(s.synthesized.every((x) => x.name === NAMES[x.lang]));
  const second = await run(s);
  assert.equal(second.rendered, 0);
  assert.equal(second.existing, 24);
  assert.equal(s.synthesized.length, 24);
});

test('render: skips days without approved forecast, honours the cost cap, records failures', async () => {
  const s = setup();
  assert.equal((await run(s)).noForecast > 0, true);
  assert.equal(s.synthesized.length, 0);

  await seedDev({ store: s.store, from: '2026-12-08', days: 1 });
  const capped = await run(s, { maxNew: 5 });
  assert.equal(capped.rendered, 5);
  assert.equal(capped.capped, true);

  s.tts.synthesize = async () => { throw new Error('quota'); };
  const failed = await run(s);
  assert.equal(failed.failed.length, 19);
  assert.match(failed.failed[0].error, /quota/);
});

test('API adds voice.audioUrl only when audio exists and the server enabled it', async () => {
  const s = setup();
  await seedDev({ store: s.store, from: '2026-12-08', days: 1 });
  const off = apiHandler({ store: s.store, dinviseshStore: s.dviStore, voice: () => undefined });
  const on = apiHandler({ store: s.store, dinviseshStore: s.dviStore, voice: () => ({ store: s.voiceStore, names: NAMES }) });

  assert.equal((await call(on, `/v1/bundle?${Q}`)).body.voice, undefined); // not rendered yet
  await run(s);
  const withAudio = (await call(on, `/v1/bundle?${Q}`)).body;
  assert.match(withAudio.voice.audioUrl, /^https:\/\/audio\.test\/[0-9a-f]{32}\.mp3$/);
  assert.equal((await call(off, `/v1/bundle?${Q}`)).body.voice, undefined); // server option off
  // A different voice name is a different key, so no stale audio is served.
  const other = apiHandler({ store: s.store, dinviseshStore: s.dviStore, voice: () => ({ store: s.voiceStore, names: { mr: 'x', en: 'y' } }) });
  assert.equal((await call(other, `/v1/bundle?${Q}`)).body.voice, undefined);
});

test('voiceKey separates language, voice and text', () => {
  const k = voiceKey('t', 'mr', 'a');
  assert.notEqual(k, voiceKey('t', 'en', 'a'));
  assert.notEqual(k, voiceKey('t', 'mr', 'b'));
  assert.notEqual(k, voiceKey('u', 'mr', 'a'));
});

test('Google TTS request uses the language code, voice and auth, and decodes audio', async () => {
  let seen;
  const tts = googleTts({
    getToken: async () => 'tok',
    fetchImpl: async (url, init) => {
      seen = { url, init, body: JSON.parse(init.body) };
      return { ok: true, json: async () => ({ audioContent: Buffer.from('abc').toString('base64') }) };
    },
  });
  const buf = await tts.synthesize('नमस्कार', 'mr', 'mr-IN-Wavenet-A');
  assert.equal(buf.toString(), 'abc');
  assert.match(seen.url, /texttospeech\.googleapis\.com/);
  assert.equal(seen.init.headers.authorization, 'Bearer tok');
  assert.deepEqual(seen.body.voice, { languageCode: 'mr-IN', name: 'mr-IN-Wavenet-A' });
  assert.equal(seen.body.audioConfig.audioEncoding, 'MP3');
  await assert.rejects(tts.synthesize('x', 'fr'), /unsupported/);
  const bad = googleTts({ getToken: async () => 't', fetchImpl: async () => ({ ok: false, status: 403, text: async () => 'denied' }) });
  await assert.rejects(bad.synthesize('x', 'mr'), /403/);
});
