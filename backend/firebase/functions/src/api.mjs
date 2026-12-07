import { handleApi } from '../shared/api/handler.mjs';

/** Express-style (req, res) handler around the shared API logic. */
export function apiHandler({ store, dinviseshStore, voice, weeklyStore }) {
  return async (req, res) => {
    try {
      const { status, body } = await handleApi(
        { method: req.method, url: new URL(req.originalUrl ?? req.url, 'http://localhost') },
        { store, dinviseshStore, weeklyStore, voice: voice?.() });
      if (status === 200) res.set('Cache-Control', 'public, max-age=300, s-maxage=1800');
      res.status(status).json(body);
    } catch (e) {
      console.error('api error', e);
      res.status(500).json({ error: 'internal error' });
    }
  };
}
