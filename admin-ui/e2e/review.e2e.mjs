// End-to-end check against a running backend (NOT the dev profile) and the admin UI:
//   BASE=http://127.0.0.1:5199 API=http://127.0.0.1:18790 TOKEN=... node e2e/review.e2e.mjs
// Signs in, drafts a day, approves one rashi on desktop and one on a phone-sized screen, and
// checks the public app endpoint serves exactly the approved ones.
import { createRequire } from 'node:module'
const require = createRequire(import.meta.url)
const { chromium } = require('playwright')

const BASE = process.env.BASE ?? 'http://127.0.0.1:5199'
const API = process.env.API ?? 'http://127.0.0.1:8787'
const TOKEN = process.env.TOKEN ?? ''
// The name the TOKEN belongs to (REVIEWERS=Name=token) as it appears in the history.
const REVIEWER = process.env.REVIEWER ?? 'Asha'
const SHOTS = process.env.SHOTS ?? '.'
// A fresh future day each run, so a rerun does not find yesterday's approvals.
const date = process.env.DATE ?? new Date(Date.now() + (20 + Math.floor(Math.random() * 300)) * 864e5).toISOString().slice(0, 10)

const forecastFor = async (rashi) => {
  const r = await fetch(`${API}/v1/bundle?date=${date}&lang=en&rashi=${rashi}&location=pune`)
  return (await r.json()).cards.some((c) => c.type === 'rashi_prediction')
}
const check = (ok, msg) => {
  console.log(`${ok ? 'PASS' : 'FAIL'}  ${msg}`)
  if (!ok) process.exitCode = 1
}

const browser = await chromium.launch()
try {
  check(!(await forecastFor('mesha')), 'before approval the app endpoint has no forecast')

  // ---- desktop
  const desk = await (await browser.newContext({ viewport: { width: 1280, height: 800 } })).newPage()
  await desk.goto(`${BASE}/admin/`)
  await desk.getByLabel('Review token').fill(TOKEN)
  await desk.getByRole('button', { name: 'Sign in' }).click()
  await desk.getByText('forecasts to review').waitFor()
  await desk.getByLabel('Date').fill(date)
  await desk.getByRole('button', { name: /draft all 12/i }).click()
  await desk.getByRole('status').filter({ hasText: /new/ }).waitFor()
  await desk.screenshot({ path: `${SHOTS}/dashboard-desktop.png` })
  await desk.getByRole('link', { name: 'Review' }).click()
  await desk.locator(`a[href$="/review/day/${date}/mesha"]`).click()
  await desk.getByLabel('Headline').first().waitFor()
  await desk.screenshot({ path: `${SHOTS}/review-desktop.png` })
  await desk.keyboard.press('a')
  await desk.getByText(/Approved mesha/).waitFor()
  check(await forecastFor('mesha'), 'desktop: A key approves mesha and the app endpoint now serves it')
  check(!(await forecastFor('vrishabha')), 'desktop: other rashis are still hidden')

  // ---- phone
  const phone = await (await browser.newContext({ viewport: { width: 375, height: 760 }, hasTouch: true })).newPage()
  await phone.goto(`${BASE}/admin/`)
  await phone.getByLabel('Review token').fill(TOKEN)
  await phone.getByRole('button', { name: 'Sign in' }).click()
  await phone.getByRole('link', { name: 'Review' }).click()
  await phone.screenshot({ path: `${SHOTS}/queue-phone.png` })
  await phone.locator(`a[href$="/review/day/${date}/vrishabha"]`).click()
  await phone.getByRole('link', { name: /back to list/i }).waitFor()
  await phone.screenshot({ path: `${SHOTS}/review-phone.png` })
  check(!(await phone.evaluate(() => document.documentElement.scrollWidth > innerWidth)), 'phone: no sideways scrolling')
  await phone.getByRole('button', { name: /^approve a$/i }).click()
  await phone.getByText(/Approved vrishabha/).waitFor()
  check(await forecastFor('vrishabha'), 'phone: tapping Approve serves vrishabha')

  // ---- browse: take a live entry down, then it disappears from the app
  const br = await (await browser.newContext({ viewport: { width: 1280, height: 800 } })).newPage()
  await br.goto(`${BASE}/admin/`)
  await br.getByLabel('Review token').fill(TOKEN)
  await br.getByRole('button', { name: 'Sign in' }).click()
  await br.getByRole('link', { name: 'Browse' }).click()
  // Wait for the page itself: filling the date before it has mounted loses the value.
  await br.getByRole('heading', { name: 'Browse and fix' }).waitFor()
  await br.getByLabel('Date').fill(date)
  await br.getByRole('button', { name: 'mesha approved' }).click()
  await br.getByText(/live in the app/i).waitFor()
  await br.screenshot({ path: `${SHOTS}/browse-desktop.png` })
  await br.getByLabel('Reason for rejecting').fill('e2e take down')
  await br.getByRole('button', { name: /take down/i }).click()
  await br.getByText(/Took down mesha/).waitFor()
  check(!(await forecastFor('mesha')), 'browse: taking a live entry down removes it from the app endpoint')

  // ---- dinvishesh: take a curated item down, then approve it again (no internet needed)
  await br.getByRole('link', { name: 'Dinvishesh' }).click()
  await br.getByRole('tab', { name: 'approved' }).click()
  await br.getByRole('button', { name: 'Take down' }).first().click()
  await br.getByText(/^Rejected \d\d-\d\d$/).waitFor()
  await br.getByRole('tab', { name: 'rejected' }).click()
  await br.getByRole('button', { name: 'Approve' }).first().click()
  await br.getByText(/^Approved \d\d-\d\d$/).waitFor()
  await br.screenshot({ path: `${SHOTS}/dinvishesh-desktop.png` })
  check(true, 'dinvishesh: an item can be taken down and approved again')

  // ---- history shows the approvals and takedown just made
  await br.getByRole('link', { name: 'History' }).click()
  await br.getByRole('heading', { name: 'History' }).waitFor()
  // The table fills in after the data arrives: wait for the row, then check it.
  await br.getByRole('row', { name: /e2e take down/ }).first().waitFor().catch(() => {})
  const rows = await br.getByRole('row').allTextContents()
  check(rows.some((r) => r.includes(REVIEWER) && /rejected/.test(r) && /e2e take down/.test(r)), 'history: shows the take-down with its reason')
  await br.screenshot({ path: `${SHOTS}/history-desktop.png` })

  // ---- tools: download a backup
  await br.getByRole('link', { name: 'Tools' }).click()
  const [dl] = await Promise.all([br.waitForEvent('download'), br.getByRole('button', { name: /download backup/i }).click()])
  check(/^bhakti-review-.*\.json$/.test(dl.suggestedFilename()), 'tools: backup downloads as a JSON file')

  // ---- wrong token
  const bad = await (await browser.newContext()).newPage()
  await bad.goto(`${BASE}/admin/`)
  await bad.getByLabel('Review token').fill('definitely-wrong-token')
  await bad.getByRole('button', { name: 'Sign in' }).click()
  const alert = bad.getByRole('alert').filter({ hasText: /not accepted/i })
  await alert.waitFor({ timeout: 5000 }).catch(() => {})
  check(await alert.isVisible(), 'wrong token is refused with a clear message')
} finally {
  await browser.close()
}
