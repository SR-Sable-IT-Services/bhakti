import { KINDS } from './store.mjs';

const DEVANAGARI = /[ऀ-ॿ]/g;
const MAX_LEN = 220;

/** Returns an array of error strings; empty means the item may be approved. */
export function validateItem(item) {
  const errors = [];
  if (!KINDS.includes(item.kind)) errors.push(`kind must be one of ${KINDS.join(', ')}`);
  if (item.year !== undefined && item.year !== null) {
    if (!Number.isInteger(item.year) || item.year < 1 || item.year > new Date().getUTCFullYear()) {
      errors.push('year out of range');
    }
  }
  const langs = Object.keys(item.text ?? {}).filter((l) => item.text[l]);
  if (langs.length === 0) errors.push('needs text in at least one language');
  for (const l of langs) {
    const t = item.text[l];
    if (typeof t !== 'string') errors.push(`${l}: text must be a string`);
    else {
      if (t.length > MAX_LEN) errors.push(`${l}: ${t.length} chars (max ${MAX_LEN})`);
      const dev = (t.match(DEVANAGARI) ?? []).length;
      if (l === 'mr' && dev === 0) errors.push('mr: no Devanagari text');
      if (l === 'en' && dev > 0) errors.push('en: contains Devanagari');
    }
  }
  if (!item.source?.name) errors.push('source name is required (attribution)');
  return errors;
}
