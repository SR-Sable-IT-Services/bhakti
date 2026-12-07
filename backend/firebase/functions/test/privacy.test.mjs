import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { test } from 'node:test';
import { fill } from '../../scripts/build-privacy.mjs';

const template = await readFile(new URL('../../privacy/policy.template.html', import.meta.url), 'utf8');
const values = { OPERATOR: 'Acme <Ltd>', EMAIL: 'a@b.org', LOG_DAYS: '30', DATE: '2026-12-07' };

test('fills every placeholder and escapes values', () => {
  const html = fill(template, values);
  assert.ok(!/\{\{/.test(html));
  assert.ok(html.includes('Acme &lt;Ltd&gt;'));
});

test('refuses to build with a missing value', () => {
  assert.throws(() => fill(template, { ...values, EMAIL: '' }), /EMAIL/);
});

test('template only uses known placeholders', () => {
  const used = new Set([...template.matchAll(/\{\{(\w+)\}\}/g)].map((m) => m[1]));
  assert.deepEqual([...used].sort(), Object.keys(values).sort());
});
