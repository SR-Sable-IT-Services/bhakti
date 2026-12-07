import { GoogleAuth } from 'google-auth-library';
import { initializeApp } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';
import { getStorage } from 'firebase-admin/storage';
import { onRequest } from 'firebase-functions/v2/https';
import { onSchedule } from 'firebase-functions/v2/scheduler';
import { defineSecret, defineString } from 'firebase-functions/params';
import { apiHandler } from './src/api.mjs';
import { FirestoreContentStore, FirestoreDinviseshStore, FirestoreVoiceStore, StorageBlobs } from './src/firestore-stores.mjs';
import { googleTts } from './shared/api/google-tts.mjs';
import { renderVoiceDays } from './shared/api/voice-render.mjs';
import { runDinviseshIngest, runForecastDrafts, runWeeklyDrafts, todayIst } from './src/jobs.mjs';

const todayIstDate = () => todayIst();

initializeApp();
const db = getFirestore();
const stores = () => ({
  store: new FirestoreContentStore(db),
  weeklyStore: new FirestoreContentStore(db, 'forecasts_weekly'),
  dinviseshStore: new FirestoreDinviseshStore(db),
});

const REGION = 'asia-south1';
const anthropicKey = defineSecret('ANTHROPIC_API_KEY');
const contact = defineString('WIKIMEDIA_CONTACT'); // URL or email for the Wikimedia User-Agent
// Server-rendered audio. 'off': apps always use the on-device voice.
const voiceAudio = defineString('VOICE_AUDIO', { default: 'off' });
const voiceNameMr = defineString('VOICE_NAME_MR', { default: 'mr-IN-Wavenet-A' });
const voiceNameEn = defineString('VOICE_NAME_EN', { default: 'en-IN-Wavenet-A' });
const voiceNames = () => ({ mr: voiceNameMr.value(), en: voiceNameEn.value() });
// Undefined when audio is off, so the API adds no `voice` field.
const voiceConfig = () => (voiceAudio.value() === 'on'
  ? { store: new FirestoreVoiceStore(db), names: voiceNames() } : undefined);

/** Public read-only API; reached as /v1/** through Hosting (see firebase.json). */
export const api = onRequest(
  { region: REGION, invoker: 'public', maxInstances: 10, memory: '256MiB' },
  (req, res) => apiHandler({ ...stores(), voice: voiceConfig })(req, res),
);

/** Every night: draft forecasts for the coming week (needs human approval to go live). */
export const draftForecasts = onSchedule(
  { region: REGION, schedule: '30 1 * * *', timeZone: 'Asia/Kolkata', secrets: [anthropicKey], timeoutSeconds: 540, memory: '512MiB' },
  async () => {
    const { anthropicProvider } = await import('./shared/content/providers/anthropic.mjs');
    const result = await runForecastDrafts({ store: stores().store, provider: anthropicProvider() });
    console.log(JSON.stringify(result));
    if (result.failed.length) throw new Error(`${result.failed.length} drafts failed`);
  },
);

/** Every night: draft weekly outlooks for the next two weeks (needs human approval to go live). */
export const draftWeekly = onSchedule(
  { region: REGION, schedule: '45 1 * * *', timeZone: 'Asia/Kolkata', secrets: [anthropicKey], timeoutSeconds: 540, memory: '512MiB' },
  async () => {
    const { anthropicProvider } = await import('./shared/content/providers/anthropic.mjs');
    const result = await runWeeklyDrafts({ store: stores().weeklyStore, provider: anthropicProvider() });
    console.log(JSON.stringify(result));
    if (result.failed.length) throw new Error(`${result.failed.length} weekly drafts failed`);
  },
);

/** Every night: fetch pending Dinvishesh candidates for the next days. */
export const ingestDinvishesh = onSchedule(
  { region: REGION, schedule: '0 2 * * *', timeZone: 'Asia/Kolkata', timeoutSeconds: 300 },
  async () => {
    const results = await runDinviseshIngest({ store: stores().dinviseshStore, contact: contact.value() });
    console.log(JSON.stringify(results));
    const failed = results.filter((r) => r.error);
    if (failed.length === results.length) throw new Error('all Dinvishesh ingests failed');
  },
);

/** Every night: render audio for approved days (Cloud Text-to-Speech). Only when VOICE_AUDIO=on. */
export const renderVoice = onSchedule(
  { region: REGION, schedule: '0 3 * * *', timeZone: 'Asia/Kolkata', timeoutSeconds: 540, memory: '512MiB' },
  async () => {
    if (voiceAudio.value() !== 'on') return;
    const auth = new GoogleAuth({ scopes: ['https://www.googleapis.com/auth/cloud-platform'] });
    const { locations } = await import('./src/voice-locations.mjs');
    const result = await renderVoiceDays({
      ...stores(), voiceStore: new FirestoreVoiceStore(db), blobs: new StorageBlobs(getStorage().bucket()),
      tts: googleTts({ getToken: async () => (await auth.getAccessToken()) }),
      names: voiceNames(), from: todayIstDate(), days: 7, locations, log: console.log,
    });
    console.log(JSON.stringify(result));
    if (result.failed.length) throw new Error(`${result.failed.length} audio renders failed`);
  },
);
