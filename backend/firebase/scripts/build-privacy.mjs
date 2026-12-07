// Fills the privacy template and writes public/privacy/index.html.
//   PRIVACY_OPERATOR="Your Company" PRIVACY_EMAIL=help@example.org \
//   PRIVACY_LOG_DAYS=30 node scripts/build-privacy.mjs
// Refuses to build while any value is missing, so a draft is never published.
import { mkdir, readFile, writeFile } from 'node:fs/promises';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');

export function fill(template, values) {
  const missing = Object.entries(values)
    .filter(([, v]) => !v || !String(v).trim())
    .map(([k]) => k);
  if (missing.length) {
    throw new Error(`Missing privacy values: ${missing.join(', ')}`);
  }
  const escape = (s) =>
    String(s).replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' })[c]);
  return template.replace(/\{\{(\w+)\}\}/g, (_, k) => {
    if (!(k in values)) throw new Error(`Unknown placeholder {{${k}}}`);
    return escape(values[k]);
  });
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  const env = process.env;
  const html = fill(await readFile(join(root, 'privacy/policy.template.html'), 'utf8'), {
    OPERATOR: env.PRIVACY_OPERATOR,
    EMAIL: env.PRIVACY_EMAIL,
    LOG_DAYS: env.PRIVACY_LOG_DAYS,
    DATE: env.PRIVACY_DATE || new Date().toISOString().slice(0, 10),
  });
  const out = join(root, 'public/privacy/index.html');
  await mkdir(dirname(out), { recursive: true });
  await writeFile(out, html);
  console.log(`wrote ${out}`);
}
