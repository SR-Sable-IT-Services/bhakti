// Renders audio for approved days: bundle -> script -> (missing?) TTS -> blob -> index.
import { buildBundle } from './handler.mjs';
import { voiceKey, voiceScriptFor } from './voice-script.mjs';
import { RASHIS } from '../content/facts.mjs';

const addDays = (date, n) =>
  new Date(Date.parse(`${date}T00:00:00Z`) + n * 86400000).toISOString().slice(0, 10);

/**
 * `tts.synthesize(text, lang, voiceName) -> Buffer`, `blobs.save(key, buffer) -> url`,
 * `voiceStore.urlFor(key)/put(key, url)`. Renders at most `maxNew` files per run
 * (a cost guard); the next run continues. Identical scripts (e.g. cities with the
 * same Panchang) share one file.
 */
export async function renderVoiceDays({ store, dinviseshStore, voiceStore, blobs, tts, names,
  from, days = 7, langs = ['mr', 'en'], locations, maxNew = 300, log = () => {} }) {
  const out = { rendered: 0, existing: 0, noForecast: 0, failed: [], capped: false };
  const seen = new Set();
  for (let i = 0; i < days; i++) {
    const date = addDays(from, i);
    for (const lang of langs) {
      for (const rashi of RASHIS) {
        for (const location of locations) {
          const bundle = await buildBundle({ date, lang, rashi, location }, store, dinviseshStore);
          const script = voiceScriptFor(bundle);
          if (!script) { out.noForecast++; continue; }
          const key = voiceKey(script, lang, names[lang] ?? '');
          if (seen.has(key)) continue;
          seen.add(key);
          if (await voiceStore.urlFor(key)) { out.existing++; continue; }
          if (out.rendered >= maxNew) { out.capped = true; continue; }
          try {
            const url = await blobs.save(key, await tts.synthesize(script, lang, names[lang]));
            await voiceStore.put(key, url, { date, lang, rashi, chars: script.length });
            out.rendered++;
            log(`${date} ${lang} ${rashi}: rendered ${script.length} chars`);
          } catch (e) {
            out.failed.push({ date, lang, rashi, error: String(e.message ?? e) });
          }
        }
      }
    }
  }
  return out;
}
