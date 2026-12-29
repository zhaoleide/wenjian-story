import { chromium } from 'playwright'
import { strict as assert } from 'node:assert'
import { pathToFileURL } from 'node:url'
import { mkdirSync, writeFileSync } from 'node:fs'
const file = pathToFileURL('dist/heroine/index.html').href
const root = 'output/jianxian/viewer/'
mkdirSync(root, { recursive: true })
const shots = [],
  errors = [],
  http = []
const browser = await chromium.launch({ channel: 'chrome', headless: true })
try {
  const context = await browser.newContext({
    viewport: { width: 393, height: 852 },
    hasTouch: true,
    isMobile: true,
    deviceScaleFactor: 2,
    reducedMotion: 'reduce',
    offline: true,
    locale: 'zh-CN',
  })
  const p = await context.newPage()
  p.setDefaultTimeout(70000)
  p.on('console', m => {
    if (m.type() === 'error') errors.push(m.text().slice(0, 300))
  })
  p.on('pageerror', e => {
    errors.push(e.message.slice(0, 250))
  })
  p.on('request', r => {
    if (r.url().startsWith('http')) http.push(r.url().slice(0, 120))
  })
  await p.goto(file)
  await p.waitForFunction(() => document.querySelector('#status').hidden)
  const tap = selector => p.locator(selector).tap()
  const settle = () => p.evaluate(() => new Promise(r => requestAnimationFrame(() => requestAnimationFrame(r))))
  const shot = async name => {
    await settle()
    const path = root + 'touch-' + name + '.jpg'
    await p.screenshot({ path, type: 'jpeg', quality: 95, timeout: 90000 })
    console.log('screenshot', name)
    shots.push(path)
  }
  const session = await context.newCDPSession(p)
  const send = (type, points = []) =>
    session.send('Input.dispatchTouchEvent', {
      type,
      touchPoints: points.map(([x, y], i) => ({ x, y, id: i + 1, radiusX: 3, radiusY: 3 })),
    })
  await shot('before')
  await send('touchStart', [
    [140, 320],
    [260, 320],
  ])
  for (const dx of [24, 54, 84, 115])
    await send('touchMove', [
      [140 - dx, 320],
      [260 + dx, 320],
    ])
  await send('touchEnd')
  assert.equal(await p.locator('#zoom').getAttribute('aria-pressed'), 'true')
  await shot('pinch')
  await tap('#reset')
  await tap('#turn')
  assert.equal(await p.locator('#turn').getAttribute('aria-pressed'), 'true')
  await send('touchStart', [[100, 280]])
  for (const dx of [24, 72, 120, 168, 216]) await send('touchMove', [[100 + dx, 280]])
  await send('touchEnd')
  assert.equal(await p.locator('#turn').getAttribute('aria-pressed'), 'false')
  await shot('back')
  await tap('#reset')
  for (const name of ['Run', 'Cut', 'Return', 'Cleave', 'Ward', 'Sweep', 'Thrust', 'Raise', 'Dodge', 'Ride', 'Fly']) {
    await tap('[data-clip="' + name + '"]')
    assert.equal(await p.locator('#stage').getAttribute('data-pose'), name)
    await shot(name)
  }
  const bar = await p.locator('#position').boundingBox()
  await send('touchStart', [[bar.x + 6, bar.y + bar.height * 0.47]])
  for (const x of [0.25, 0.5, 0.73, 0.88])
    await send('touchMove', [[bar.x + x * bar.width, bar.y + bar.height * 0.47]])
  await send('touchEnd')
  await settle()
  assert.equal(await p.locator('#play').getAttribute('aria-label'), '播放')
  assert(Number(await p.locator('#position').inputValue()) > 830)
  await tap('#play')
  await p.waitForFunction(() => Number(document.querySelector('#position').value) < 530)
  await tap('#play')
  await tap('[data-rate="0.5"]')
  await p.setViewportSize({ width: 852, height: 393 })
  await tap('[data-clip="Ward"]')
  await shot('wide')
  assert.deepEqual(http, [])
  assert.deepEqual(errors, [])
  console.log('PASS', shots.length, 'touch shots, pinch, orbit, scrub, rate and orientation')
} finally {
  writeFileSync(root + 'touch-report.json', JSON.stringify({ shots, errors, http }, null, 2))
  await browser.close()
}
