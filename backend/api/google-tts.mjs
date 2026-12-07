// Google Cloud Text-to-Speech (REST). `getToken` returns an OAuth access token
// (Application Default Credentials in Cloud Functions); `fetchImpl` is injectable.
const LANG_CODE = { mr: 'mr-IN', en: 'en-IN' };

export function googleTts({ getToken, fetchImpl = fetch, speakingRate = 0.95 }) {
  return {
    async synthesize(text, lang, voiceName) {
      const languageCode = LANG_CODE[lang];
      if (!languageCode) throw new Error(`unsupported language: ${lang}`);
      const res = await fetchImpl('https://texttospeech.googleapis.com/v1/text:synthesize', {
        method: 'POST',
        headers: { authorization: `Bearer ${await getToken()}`, 'content-type': 'application/json' },
        body: JSON.stringify({
          input: { text },
          voice: { languageCode, ...(voiceName ? { name: voiceName } : {}) },
          audioConfig: { audioEncoding: 'MP3', speakingRate },
        }),
      });
      if (!res.ok) throw new Error(`Cloud TTS HTTP ${res.status}: ${(await res.text()).slice(0, 200)}`);
      const { audioContent } = await res.json();
      if (!audioContent) throw new Error('Cloud TTS returned no audio');
      return Buffer.from(audioContent, 'base64');
    },
  };
}
