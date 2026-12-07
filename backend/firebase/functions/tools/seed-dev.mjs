// Fills the Firestore EMULATOR (never production) with approved template
// content so the app has something to show.
//   FIRESTORE_EMULATOR_HOST=127.0.0.1:8080 GOOGLE_CLOUD_PROJECT=demo-bhakti npm run seed-dev
import { initializeApp } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';
import { seedDev } from '../shared/content/seed-dev.mjs';
import { seedCurated } from '../shared/dinvishesh/seed-curated.mjs';
import { FirestoreContentStore, FirestoreDinviseshStore } from '../src/firestore-stores.mjs';

if (!process.env.FIRESTORE_EMULATOR_HOST) {
  throw new Error('Refusing to seed: FIRESTORE_EMULATOR_HOST is not set (emulator only).');
}
initializeApp();
const db = getFirestore();
const from = new Date().toISOString().slice(0, 10);
await seedDev({ store: new FirestoreContentStore(db), from, days: 14 });
await seedCurated(new FirestoreDinviseshStore(db));
console.log('seeded emulator');
