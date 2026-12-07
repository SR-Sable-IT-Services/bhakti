import { initializeApp } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';
import { onRequest } from 'firebase-functions/v2/https';
import { onSchedule } from 'firebase-functions/v2/scheduler';
import { defineSecret, defineString } from 'firebase-functions/params';
import { apiHandler } from './src/api.mjs';
import { FirestoreContentStore, FirestoreDinviseshStore } from './src/firestore-stores.mjs';
import { runDinviseshIngest, runForecastDrafts } from './src/jobs.mjs';

initializeApp();
const db = getFirestore();
const stores = () => ({ store: new FirestoreContentStore(db), dinviseshStore: new FirestoreDinviseshStore(db) });

const REGION = 'asia-south1';
const anthropicKey = defineSecret('ANTHROPIC_API_KEY');
const contact = defineString('WIKIMEDIA_CONTACT'); // URL or email for the Wikimedia User-Agent

/** Public read-only API; reached as /v1/** through Hosting (see firebase.json). */
export const api = onRequest(
  { region: REGION, invoker: 'public', maxInstances: 10, memory: '256MiB' },
  (req, res) => apiHandler(stores())(req, res),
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

/** Every night: fetch pending Dinvishesh candidates for the next days. */
export const ingestDinvishesh = onSchedule(
  { region: REGION, schedule: '0 2 * * *', timeZone: 'Asia/Kolkata', timeoutSeconds: 300 },
  async () => {
    console.log(JSON.stringify(await runDinviseshIngest({ store: stores().dinviseshStore, contact: contact.value() })));
  },
);
