// Cloud Functions trigger discovery (and the emulator) load index.js with require(), which fails on
// any module in the graph that uses top-level await. Command-line entry points must live in a function.
import assert from 'node:assert/strict';
import { createRequire } from 'node:module';
import { test } from 'node:test';

test('index.js can be require()d (no top-level await in the module graph)', () => {
  const require = createRequire(import.meta.url);
  const fns = require('../index.js');
  for (const name of ['api', 'draftForecasts', 'draftWeekly', 'ingestDinvishesh', 'renderVoice']) {
    assert.ok(fns[name], `${name} is exported`);
  }
});
