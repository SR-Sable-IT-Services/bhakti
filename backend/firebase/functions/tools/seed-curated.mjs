// Loads the repo-reviewed curated Dinvishesh items (approved via PR) into the
// real Firestore. Idempotent. GOOGLE_CLOUD_PROJECT=<id> npm run seed-curated
import { initializeApp } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';
import { seedCurated } from '../shared/dinvishesh/seed-curated.mjs';
import { FirestoreDinviseshStore } from '../src/firestore-stores.mjs';

initializeApp();
console.log('added', await seedCurated(new FirestoreDinviseshStore(getFirestore())));
