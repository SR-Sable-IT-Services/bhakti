// Copies the shared backend modules next to the function so they are part of
// the deployed bundle (Firebase only uploads the functions directory).
import { cp, rm } from 'node:fs/promises';
import { fileURLToPath } from 'node:url';

const root = fileURLToPath(new URL('../../../', import.meta.url));
const out = fileURLToPath(new URL('../shared/', import.meta.url));
const skip = (src) => !/(node_modules|[\\/]data|[\\/]fixtures|\.test\.mjs$|package(-lock)?\.json$|README\.md$)/.test(src);

await rm(out, { recursive: true, force: true });
for (const dir of ['api', 'panchang', 'content', 'dinvishesh']) {
  await cp(`${root}${dir}`, `${out}${dir}`, { recursive: true, filter: skip });
}
console.log('shared modules synced');
