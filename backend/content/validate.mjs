import { FIELDS, LANGS, MAX_LEN } from './schema.mjs';

// Phrases a reviewer should never have to read in an auto-drafted forecast.
// Matching is substring, case-insensitive. Errors block approval until edited.
const BANNED = {
  en: ['death', 'die ', 'dead', 'kill', 'suicide', 'cancer', 'disease', 'surgery', 'accident',
    'divorce', 'lawsuit', 'arrest', 'guarantee', 'definitely', 'certainly', '100%', 'will surely',
    'must buy', 'invest in'],
  mr: ['मृत्यू', 'मरण', 'आत्महत्या', 'कर्करोग', 'अपघात', 'घटस्फोट', 'खटला', 'अटक', 'हमखास',
    'निश्चितच', 'नक्कीच', '१००%', 'शंभर टक्के', 'आजारपण', 'शस्त्रक्रिया'],
};

const DEVANAGARI = /[ऀ-ॿ]/g;
const LATIN = /[A-Za-z]/g;
const count = (s, re) => (s.match(re) ?? []).length;

/** Returns `{errors, warnings}` (arrays of strings) for a `{mr, en}` content object. */
export function validateContent(content) {
  const errors = [];
  const warnings = [];
  for (const lang of LANGS) {
    const c = content?.[lang];
    if (!c || typeof c !== 'object') {
      errors.push(`${lang}: missing`);
      continue;
    }
    for (const f of FIELDS) {
      const v = c[f];
      if (typeof v !== 'string' || v.trim() === '') {
        errors.push(`${lang}.${f}: missing or empty`);
        continue;
      }
      if (v.length > MAX_LEN[f]) errors.push(`${lang}.${f}: ${v.length} chars (max ${MAX_LEN[f]})`);
      const low = v.toLowerCase();
      for (const bad of BANNED[lang]) {
        if (low.includes(bad.toLowerCase())) errors.push(`${lang}.${f}: contains "${bad.trim()}"`);
      }
      if (/[₹$]|\brs\.?\s*\d|रु\.?\s*[\d०-९]/i.test(v)) {
        warnings.push(`${lang}.${f}: mentions an amount of money`);
      }
      const dev = count(v, DEVANAGARI);
      const lat = count(v, LATIN);
      if (f !== 'luckyColour') {
        if (lang === 'mr' && dev < lat) errors.push(`${lang}.${f}: not mainly Devanagari`);
        if (lang === 'en' && dev > 0) errors.push(`${lang}.${f}: contains Devanagari`);
      }
    }
    const n = c.luckyNumber;
    if (!Number.isInteger(n) || n < 1 || n > 9) errors.push(`${lang}.luckyNumber: must be 1-9`);
  }
  if (content?.mr?.luckyNumber !== content?.en?.luckyNumber) {
    warnings.push('luckyNumber differs between mr and en');
  }
  return { errors, warnings };
}
