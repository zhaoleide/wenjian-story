import { chromium } from 'playwright'
import { strict as assert } from 'node:assert'
import { pathToFileURL } from 'node:url'
import { mkdirSync, writeFileSync } from 'node:fs'
const file = pathToFileURL('dist/heroine/index.html').href
const root = 'output/jianxian/viewer/'
mkdirSync(root, { recursive: true })
const home = 'https://example.invalid/wenjian-story/'
const online = home + 'heroine/'
const simulatedPages = []
const shots = [],
  errors = [],
  http = [],
  checks = []
const browser = await chromium.launch({ channel: 'chrome', headless: true })
try {
  const context = await browser.newContext({
    viewport: { width: 1440, height: 900 },
    reducedMotion: 'reduce',
    offline: true,
    locale: 'zh-CN',
  })
  const p = await context.newPage()
  p.setDefaultTimeout(60000)
  p.on('console', msg => {
    if (msg.type() === 'error') {
      errors.push(msg.text().slice(0, 300))
      console.log('ERROR', errors.at(-1))
    }
  })
  p.on('pageerror', err => {
    errors.push(err.message.slice(0, 350))
    console.log('ERROR', errors.at(-1))
  })
  p.on('request', r => {
    if (r.url() === online) simulatedPages.push(r.url())
    else if (r.url().startsWith('http')) http.push(r.url().slice(0, 120))
  })
  await p.goto(file)
  await p.waitForFunction(() => document.querySelector('#status').hidden)
  const click = selector => p.locator(selector).click()
  const settle = () => p.evaluate(() => new Promise(r => requestAnimationFrame(() => requestAnimationFrame(r))))
  const shot = async name => {
    await settle()
    const path = root + name + '.jpg'
    await p.screenshot({ path, type: 'jpeg', quality: 95, timeout: 90000 })
    console.log('screenshot', name)
    shots.push(path)
  }
  const check = async entry => {
    await settle()
    const errors = await p.evaluate(() => {
      const isSmall = innerHeight < 400
      const invalid = []
      for (const node of document.querySelectorAll('button,#position,.title,.name')) {
        const { x, y, width: w, height: h } = node.getBoundingClientRect()
        for (const i of [0.18, 0.5, 0.82]) {
          const target = document.elementFromPoint(x + w * i, y + h / 2)
          if (
            x < -0.1 ||
            y < -0.1 ||
            x + w > innerWidth + 0.1 ||
            y + h > innerHeight + 0.1 ||
            w < 18 ||
            h < (isSmall ? 18 : 22) ||
            (!node.matches('.title,.name') && !node.contains(target))
          ) {
            invalid.push([node.id || node.textContent?.trim(), x, y, w, h, target?.nodeName])
            break
          }
        }
      }
      return invalid
    })
    checks.push({ entry, errors })
    if (errors.length) console.log('BOUNDS', entry, JSON.stringify(errors))
  }
  const clip = async name => {
    await click('[data-clip="' + name + '"]')
    assert.equal(await p.locator('#stage').getAttribute('data-pose'), name)
    assert.equal(await p.locator('[data-clip][aria-pressed=true]').count(), 1)
  }
  const resize = async (width, height) => {
    await p.setViewportSize({ width, height })
    await settle()
    await check([width, height].join('x'))
  }
  const seek = async percent => {
    await p.locator('#position').evaluate((node, value) => {
      node.valueAsNumber = value
      node.dispatchEvent(new Event('input', { bubbles: true }))
    }, percent)
    await settle()
    assert.equal(await p.locator('#play').getAttribute('aria-label'), '播放')
  }
  await check('1440x900')
  const actions = await p.locator('#actions button').evaluateAll(nodes => nodes.map(n => n.dataset.clip))
  assert.equal(actions.length, 12)
  await shot('Idle')
  await click('#zoom')
  await shot('close')
  await p.mouse.move(704, 326)
  await p.mouse.down()
  await p.mouse.move(1168, 362, { steps: 5 })
  await p.mouse.up()
  await shot('back')
  await p.keyboard.press('r')
  for (const name of actions.slice(1)) {
    await clip(name)
    await seek(372)
    await shot(name)
    await click('#reset')
  }
  await clip('Idle')
  for (const [w, h] of [
    [1366, 768],
    [900, 800],
    [768, 1024],
    [412, 915],
    [390, 844],
    [320, 568],
    [568, 320],
    [844, 390],
    [1024, 768],
    [360, 640],
    [320, 480],
    [1920, 1080],
  ]) {
    await resize(w, h)
    await shot(w + 'x' + h)
    if ([390, 568, 320].includes(w)) {
      await click('#zoom')
      await shot(w + 'x' + h + '-close')
      await click('#reset')
      await clip('Ride')
      await shot(w + 'x' + h + '-ride')
      await clip('Idle')
      await click('#reset')
    }
  }
  await resize(980, 612)
  await click('#prev')
  assert.equal(await p.locator('#stage').getAttribute('data-pose'), 'Ward')
  await click('#next')
  assert.equal(await p.locator('#stage').getAttribute('data-pose'), 'Idle')
  await click('#turn')
  assert.equal(await p.locator('#turn').getAttribute('aria-pressed'), 'true')
  await p.mouse.move(361, 199)
  await p.mouse.down()
  await p.mouse.up()
  assert.equal(await p.locator('#turn').getAttribute('aria-pressed'), 'false')
  await p.mouse.wheel(0, -465)
  await p.waitForFunction(() => document.querySelector('#zoom').getAttribute('aria-pressed') === 'true')
  await click('#reset')
  await click('[data-rate="0.25"]')
  assert.equal(await p.locator('[data-rate][aria-pressed=true]').getAttribute('data-rate'), '0.25')
  await click('#play')
  const at = await p.locator('#position').inputValue()
  await p.waitForFunction(a => document.querySelector('#position').value !== a, at)
  await p.keyboard.press('Space')
  assert.equal(await p.locator('#play').getAttribute('aria-label'), '播放')
  await p.keyboard.press('ArrowRight')
  assert.equal(await p.locator('#stage').getAttribute('data-pose'), 'Run')
  await p.keyboard.press('ArrowLeft')
  assert.equal(await p.locator('#stage').getAttribute('data-pose'), 'Idle')
  await p.keyboard.press('z')
  assert.equal(await p.locator('#zoom').getAttribute('aria-pressed'), 'true')
  await p.emulateMedia({ reducedMotion: 'no-preference' })
  await p.reload()
  await p.waitForFunction(() => document.querySelector('#status').hidden)
  assert.equal(await p.locator('#play').getAttribute('aria-label'), '暂停')
  await p.waitForFunction(() => Number(document.querySelector('#position').value) > 15)
  await click('#turn')
  await clip('Run')
  await p.waitForFunction(() => Number(document.querySelector('#position').value) > 600)
  await shot('running')
  await seek(120)
  await click('#reset')
  assert.deepEqual(errors, [])
  assert.deepEqual(http, [])
  assert.deepEqual(
    checks.flatMap(c => c.errors),
    []
  )
  assert.equal(await p.locator('a.title').getAttribute('href'), null)
  // Pages hosts the viewer beneath the game. Serve the exact same file on
  // a simulated site so the return link can be checked without networking.
  await p.route(online, route => route.fulfill({ path: 'dist/heroine/index.html', contentType: 'text/html' }))
  await p.emulateMedia({ reducedMotion: 'reduce' })
  await p.goto(online)
  await p.waitForFunction(() => document.querySelector('#status').hidden)
  for (const viewport of [
    { width: 1366, height: 768 },
    { width: 320, height: 568 },
  ]) {
    await p.setViewportSize(viewport)
    const link = p.getByRole('link', { name: '进入问剑山海 · 归灯' })
    assert.equal(await link.evaluate(el => el.href), home)
    await link.click({ trial: true })
    assert(
      await link.evaluate(
        el => el.getBoundingClientRect().right < document.querySelector('.tools').getBoundingClientRect().left
      )
    )
    await shot('hosted-' + viewport.width)
  }
  assert.deepEqual(errors, [])
  assert.deepEqual(simulatedPages, [online])
  assert.deepEqual(http, [])
  console.log('PASS', actions.length, 'clips', checks.length, 'sizes', shots.length, 'captures')
} finally {
  writeFileSync(root + 'report.json', JSON.stringify({ shots, checks, errors, http, simulatedPages }, null, 2))
  await browser.close()
}
