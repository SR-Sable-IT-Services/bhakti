// Zero-dependency dev server for the Bhakti API (docs/api/openapi.yaml).
// The request logic lives in ../api/handler.mjs (shared with Firebase).
import http from 'node:http';
import { fileURLToPath } from 'node:url';
import { FileStore } from '../content/store.mjs';
import { DinviseshStore } from '../dinvishesh/store.mjs';
import { handleApi } from '../api/handler.mjs';

export { RASHIS } from '../api/handler.mjs';

export function createServer({ store, dinviseshStore, weeklyStore } = {}) {
  return http.createServer(async (req, res) => {
    const { status, body } = await handleApi(
      { method: req.method, url: new URL(req.url, 'http://localhost') },
      { store, dinviseshStore, weeklyStore });
    res.writeHead(status, { 'content-type': 'application/json; charset=utf-8' });
    res.end(JSON.stringify(body));
  });
}

if (import.meta.url === `file://${process.argv[1]}`) {
  const port = Number(process.env.PORT ?? 8787);
  const dir = process.env.CONTENT_DIR ?? fileURLToPath(new URL('../content/data', import.meta.url));
  const dvDir = process.env.DINVISHESH_DIR ?? fileURLToPath(new URL('../dinvishesh/data', import.meta.url));
  createServer({ store: new FileStore(dir), weeklyStore: new FileStore(`${dir}/weekly`), dinviseshStore: new DinviseshStore(dvDir) }).listen(port, () => console.log(`mock API on :${port}`));
}
