// Post-deploy check of the live API: node scripts/smoke.mjs https://<project>.web.app
const base = process.argv[2]?.replace(/\/$/, '');
if (!base) throw new Error('usage: node scripts/smoke.mjs <base-url>');
const date = new Date(Date.now() + 5.5 * 3600000).toISOString().slice(0, 10);
const get = async (path) => {
  const res = await fetch(`${base}${path}`);
  return { status: res.status, body: await res.json().catch(() => null) };
};
let failed = false;
const check = (name, ok, detail = '') => {
  console.log(`${ok ? 'PASS' : 'FAIL'}  ${name} ${detail}`);
  if (!ok) failed = true;
};

const day = await get(`/v1/bundle?date=${date}&lang=mr&rashi=mesha&location=pune`);
check('bundle 200', day.status === 200, `(${day.status})`);
const types = day.body?.cards?.map((c) => c.type) ?? [];
check('panchang card present', types.includes('panchang'), `(${types.join(',')})`);
console.log(`INFO  forecast card ${types.includes('rashi_prediction') ? 'present' : 'absent (nothing approved for today yet)'}`);
check('week 200 with 7 bundles', (await get(`/v1/bundles?date=${date}&lang=mr&rashi=mesha&location=pune&days=7`)).body?.bundles?.length === 7);
check('bad input is 400', (await get('/v1/bundle?date=nope')).status === 400);
process.exit(failed ? 1 : 0);
