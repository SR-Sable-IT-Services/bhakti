// Spoken summary text for server-rendered audio. Mirrors the on-device script
// in app/lib/features/notifications/domain/morning_plan.dart (same wording);
// the audio never contains the user's name (it is shared by many users).
import { createHash } from 'node:crypto';

const S = {
  mr: {
    greeting: 'शुभ प्रभात.',
    paksha: { shukla: 'शुक्ल पक्ष', krishna: 'कृष्ण पक्ष' },
    tithi: (p, t, n) => `आज ${p}, ${t}, ${n} नक्षत्र.`,
    specials: (names) => `आजचे विशेष: ${names}.`,
    dinvishesh: (t) => `दिनविशेष: ${t}`,
  },
  en: {
    greeting: 'Good morning.',
    paksha: { shukla: 'Shukla paksha', krishna: 'Krishna paksha' },
    tithi: (p, t, n) => `Today is ${p}, ${t}, nakshatra ${n}.`,
    specials: (names) => `Today's special: ${names}.`,
    dinvishesh: (t) => `On this day: ${t}`,
  },
};

/** Builds the script from a bundle's cards. Returns null if there is nothing worth speaking. */
export function voiceScriptFor(bundle) {
  const s = S[bundle.lang];
  if (!s) return null;
  const card = (type) => bundle.cards.find((c) => c.type === type)?.payload;
  const p = card('panchang');
  const r = card('rashi_prediction');
  const d = card('dinvishesh');
  if (!p || !r) return null; // audio is only rendered for days with an approved forecast
  return [
    s.greeting,
    s.tithi(s.paksha[p.paksha] ?? p.paksha, p.tithi, p.nakshatra),
    ...(p.specials?.length ? [s.specials(p.specials.map((x) => x.name).join(', '))] : []),
    r.headline, r.overall,
    ...(d?.items?.length ? [s.dinvishesh(d.items[0].text)] : []),
  ].join(' ');
}

/** Content address: identical text + voice => the same audio file, shared by cities. */
export function voiceKey(script, lang, voiceName) {
  return createHash('sha256').update(JSON.stringify([lang, voiceName, script])).digest('hex').slice(0, 32);
}
