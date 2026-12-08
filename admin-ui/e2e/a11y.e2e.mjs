// Accessibility check with axe-core on every screen, desktop and phone width.
//   BASE=http://127.0.0.1:8787 TOKEN=... node e2e/a11y.e2e.mjs
// Fails on any serious or critical violation (and lists the rest as notes).
import { createRequire } from 'node:module'
const require = createRequire(import.meta.url)
const { chromium } = require('playwright')
const axeSource = (await import('node:fs')).readFileSync(require.resolve('axe-core/axe.min.js'), 'utf8')

const BASE = process.env.BASE ?? 'http://127.0.0.1:8787'
const TOKEN = process.env.TOKEN ?? ''
const date = new Date(Date.now() + 400 * 864e5).toISOString().slice(0, 10)

const routes = [
  ['dashboard', '#/'],
  ['review', '#/review'],
  ['review entry', null], // opened by clicking
  ['browse', `#/browse?date=${date}`],
  ['dinvishesh', '#/dinvishesh'],
  ['history', '#/history'],
  ['tools', '#/tools'],
]

let failed = false
const browser = await chromium.launch()
try {
  // sign-in screen
  for (const [label, viewport] of [['desktop', { width: 1280, height: 800 }], ['phone', { width: 375, height: 760 }]]) {
    const page = await (await browser.newContext({ viewport })).newPage()
    await page.goto(`${BASE}/admin/`)
    await page.getByLabel('Review token').waitFor()
    await scan(page, `sign-in (${label})`)

    await page.getByLabel('Review token').fill(TOKEN)
    await page.getByRole('button', { name: 'Sign in' }).click()
    await page.getByText('forecasts to review').waitFor()
    // make sure there is something to review
    await fetch(`${BASE}/admin/api/draft`, {
      method: 'POST',
      headers: { Authorization: `Bearer ${TOKEN}`, 'Content-Type': 'application/json' },
      body: JSON.stringify({ period: 'day', key: date }),
    })
    for (const [name, hash] of routes) {
      if (hash) {
        await page.evaluate((h) => (location.hash = h), hash)
      } else {
        await page.evaluate(() => (location.hash = '#/review'))
        await page.getByRole('link', { name: /mesha/ }).first().click()
        await page.getByLabel('Headline').first().waitFor()
      }
      await page.waitForTimeout(400)
      await scan(page, `${name} (${label})`)
    }
    await page.context().close()
  }
} finally {
  await browser.close()
}
process.exitCode = failed ? 1 : 0

async function scan(page, name) {
  await page.evaluate(axeSource)
  const result = await page.evaluate(() => globalThis.axe.run(document, { resultTypes: ['violations'] }))
  const bad = result.violations.filter((v) => v.impact === 'serious' || v.impact === 'critical')
  const minor = result.violations.filter((v) => !bad.includes(v))
  console.log(`${bad.length ? 'FAIL' : 'PASS'}  ${name}${minor.length ? `  (+${minor.length} minor)` : ''}`)
  for (const v of bad) {
    failed = true
    console.log(`      ${v.impact}: ${v.id} — ${v.help}`)
    for (const n of v.nodes.slice(0, 3)) console.log(`        ${n.target.join(' ')}  ${n.failureSummary?.split('\n')[1] ?? ''}`)
  }
  for (const v of minor) console.log(`      note: ${v.id} — ${v.help}`)
}
