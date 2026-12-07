// Runs the review UI locally against the real Firestore (Admin credentials:
// `gcloud auth application-default login`, or FIRESTORE_EMULATOR_HOST).
//   GOOGLE_CLOUD_PROJECT=<id> REVIEW_TOKEN=<12+ chars> npm run review
import { initializeApp } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';
import { createReviewServer } from '../shared/content/review-server.mjs';
import { FirestoreContentStore, FirestoreDinviseshStore } from '../src/firestore-stores.mjs';

initializeApp();
const db = getFirestore();
const port = Number(process.env.PORT ?? 8788);
createReviewServer({
  store: new FirestoreContentStore(db),
  weeklyStore: new FirestoreContentStore(db, 'forecasts_weekly'),
  dinviseshStore: new FirestoreDinviseshStore(db),
  token: process.env.REVIEW_TOKEN,
}).listen(port, '127.0.0.1', () => console.log(`review UI on http://127.0.0.1:${port}`));
