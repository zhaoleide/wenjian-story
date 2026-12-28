// Exercise the shipped game using its actual keyboard, mouse, touch and save paths.
import assert from 'node:assert/strict'
import { pathToFileURL } from 'node:url'
import { mkdirSync, writeFileSync, readFileSync } from 'node:fs'
import { chromium } from 'playwright'
import { trial } from './balance.mjs'
import { mounts, places, parseProgress } from './logic.mjs'

const dir = 'output/' + (process.env.MOUNTS || 'mounts')
mkdirSync(dir, { recursive: true })
const url = pathToFileURL('dist/问剑山海-归灯.html').href
const report = { errors: [], network: [], results: [] }
const browser = await chromium.launch({ channel: 'chrome', headless: true })
const saveKey = 'wenjian.guideng.v2'

async function check(width, height, touch, earned) {
  const context = await browser.newContext({
    viewport: { width, height },
    hasTouch: touch,
    offline: true,
    reducedMotion: width === 320 ? 'reduce' : 'no-preference',
  })
  const page = await context.newPage()
  page.on('pageerror', e => report.errors.push(e.message.slice(0, 160)))
  page.on('console', m => {
    if (m.type() === 'error') report.errors.push(m.text().slice(0, 190))
  })
  page.on('request', r => {
    if (/^https?:/.test(r.url())) report.network.push(r.url().slice(0, 120))
  })
  page.setDefaultTimeout(6500)
  await page.clock.setFixedTime(1798350000000 + width)
  let seed
  if (earned)
    seed = await page.addInitScript(
      ([key, data]) => {
        if (localStorage.getItem(key) === null) localStorage.setItem(key, JSON.stringify(data))
      },
      [saveKey, earned]
    )
  const snap = label => page.screenshot({ path: dir + '/' + width + '-' + label + '.jpg', quality: 92 })
  const read = async () => parseProgress(await page.evaluate(k => localStorage.getItem(k), saveKey))
  const key = k => page.keyboard.press(k)
  const tick = (ms = 0) =>
    page.evaluate(ms => {
      window.advanceTime(ms)
      return JSON.parse(window.render_game_to_text())
    }, ms)
  const click = s => (touch ? page.locator(s).last().tap() : page.locator(s).last().click())
  const act = k => click('#screen [data-do="' + k + '"]:visible')
  const open = () => (touch ? click('#stable-btn') : key('c'))
  const choose = i => (touch ? act('look-' + i) : key('' + (i + 1)))
  const confirm = () => (touch ? act('saddle') : key('Enter'))
  const ride = () => (touch ? click('#fly-btn') : key('Shift'))
  const exit = () => (touch ? act('close') : key('Escape'))
  const enter = async () => {
    await page.goto(url)
    await page.waitForSelector('#start-btn')
    await tick()
    await click('#start-btn')
    await page.waitForSelector('#app.playing')
    const s = await tick(20)
    for (let i = 0; i < (s.story.scene?.pages ?? 0); i++) await click('#script [data-do=continue]')
    return tick(150)
  }
  const fit = async () =>
    assert.deepEqual(
      await page.evaluate(() => {
        const nodes = document.querySelectorAll(
          '.stable button,.stable article,.stable .gift,.stable .paces,.stable nav,.stable .motions'
        )
        return [...nodes]
          .filter(el => {
            const r = el.getBoundingClientRect()
            const hit = document.elementFromPoint(r.left + r.width / 2, r.top + r.height / 2)
            return (
              r.left < 0 ||
              r.right > innerWidth + 1 ||
              r.top < 0 ||
              r.bottom > innerHeight + 1 ||
              el.scrollWidth > el.clientWidth + 3 ||
              el.scrollHeight > el.clientHeight + 3 ||
              (el.tagName === 'BUTTON' && !el.contains(hit))
            )
          })
          .map(el => (el.dataset.do || el.className) + ' ' + el.textContent.slice(0, 80))
      }),
      []
    )
  try {
    const start = await enter()
    await seed?.dispose()
    assert(start.world.shelter && !start.mount.riding && start.mount.id === null)
    assert.equal(start.mount.speed, 6.33)
    assert.equal(start.mount.unlocked.length, earned ? 5 : 2)
    const prev = await read()
    await open()
    let s = await tick(1100)
    assert.equal(s.panel, 'stable')
    assert.equal(s.elapsed, start.elapsed)
    assert.equal(await page.locator('.stable nav button').count(), 5)
    await snap('book')
    await choose(4)
    await act('pose-2')
    await act('rider')
    s = await tick(630)
    assert.equal(s.stable.name, '紫霄雷龙')
    assert.equal(s.stable.pose, '腾空')
    assert(s.stable.rider)
    assert.equal(await page.isDisabled('[data-do=saddle]'), !earned)
    await fit()
    await snap('dragon')
    const { x, y, width: w, height: h } = await page.locator('#paddock').boundingBox()
    const point = portion => ({ x: x + w * portion, y: y + h * 0.41 })
    if (touch) {
      const dev = await page.context().newCDPSession(page)
      for (const [type, u] of [
        ['touchStart', 0.3],
        ['touchMove', 0.5],
        ['touchMove', 0.6],
        ['touchEnd', 0],
      ])
        await dev.send('Input.dispatchTouchEvent', { type, touchPoints: u ? [{ ...point(u), id: 1 }] : [] })
    } else {
      await page.mouse.move(x + w * 0.3, y + h * 0.41)
      await page.mouse.down()
      await page.mouse.move(x + w * 0.6, y + h * 0.41, { steps: 6 })
      await page.mouse.up()
    }
    const spun = await tick(230)
    assert(Math.abs(spun.stable.angle - s.stable.angle) > 1)
    assert.equal(spun.elapsed, start.elapsed)
    assert.deepEqual(await read(), prev)
    await exit()
    assert.equal((await tick()).mount.id, null)
    if (!earned) {
      await open()
      await choose(0)
      await confirm()
      s = await tick(285)
      assert(s.mount.riding && s.mount.id === 0 && s.mount.speed === 15)
      await snap('horse')
      assert.deepEqual((await read()).mount, { id: 0, riding: true })
      if (touch) {
        await open()
        await choose(1)
        await confirm()
      } else await key('z')
      s = await tick(500)
      assert(s.mount.riding && s.mount.name === '瑶光灵鹿' && s.mount.speed === 10)
      await snap('deer')
      await ride()
      s = await tick(480)
      assert(s.world.flying && s.mount.speed === 26)
      await snap('flight')
      const restored = await enter()
      assert(restored.world.flying && restored.mount.riding && restored.mount.id === 1)
      if (touch) {
        await open()
        await confirm()
      } else await key('x')
      s = await tick(300)
      assert(!s.mount.riding && s.world.flying && s.mount.speed === 21 && s.mount.gift === '长生')
      assert.deepEqual((await read()).mount, { id: 1, riding: false })
      await open()
      assert.match(await page.locator('.stable .compare').textContent(), /御剑中/)
      assert.match(await page.locator('.stable .care').textContent(), /再次骑乘/)
      await fit()
      await snap('sword')
      await exit()
      await ride()
      await tick(320)
      await open()
      await fit()
      assert.match(await page.locator('.stable .compare').textContent(), /已下骑/)
      assert.match(await page.locator('.stable .care').textContent(), /天赋保留/)
      await snap('dismounted')
      await act('retire')
      s = await tick()
      assert(s.mount.id === null && !s.mount.autoRide && !s.world.flying && s.mount.speed === 6.33)
      assert(!(await read()).mount)
      if (!touch) {
        await key('x')
        await tick(150)
        const first = await read()
        assert.equal(first.mount.id, 0)
        await key('Escape')
        await act('home')
        await click('#resume-info')
        await act('volume-1')
        await click('#start-btn')
        await page.waitForSelector('#app.playing')
        await key('e')
        await key('e')
        assert.equal((await tick(120)).mount.id, null)
        await key('z')
        await key('z')
        const alt = await tick()
        assert.equal(alt.slot, 1)
        assert.equal(alt.mount.id, 1)
        assert.deepEqual((await read()).mount, first.mount)
        const slot2 = parseProgress(await page.evaluate(k => localStorage.getItem(k + '.2'), saveKey))
        assert.deepEqual(slot2.mount, { id: 1, riding: true })
        // Keep the older window in the gallery while the newer one writes to this slot.
        await open()
        const other = await context.newPage()
        await other.goto(url)
        await other.waitForSelector('#start-btn')
        await other.evaluate(() => window.advanceTime(0))
        await other.click('#start-btn')
        await other.waitForSelector('#app.playing')
        const otherState = await other.evaluate(() => JSON.parse(window.render_game_to_text()))
        assert.equal(otherState.slot, 1)
        assert.equal(otherState.mount.id, 1)
        for (let i = 0; i < (otherState.story.scene?.pages ?? 0); i++) await other.keyboard.press('e')
        await other.keyboard.press('z')
        const latest = await other.evaluate(k => localStorage.getItem(k + '.2'), saveKey)
        assert.equal(parseProgress(latest).mount.id, 0)
        await page.bringToFront()
        await page.waitForSelector('#message.show', { state: 'visible' })
        assert.match(await page.locator('#message').textContent(), /其他窗口/)
        await page.waitForFunction(() => getComputedStyle(document.getElementById('message')).opacity === '1')
        await snap('storage-warning')
        await exit()
        await key('x')
        await page.evaluate(() => window.dispatchEvent(new Event('pagehide')))
        assert.equal(await page.evaluate(k => localStorage.getItem(k + '.2'), saveKey), latest)
        await key('Escape')
        const downloaded = page.waitForEvent('download')
        await act('export')
        const copy = parseProgress(readFileSync(await (await downloaded).path(), 'utf8'))
        assert.deepEqual(copy.mount, { id: 1, riding: false })
        assert.equal(await other.evaluate(k => localStorage.getItem(k + '.2'), saveKey), latest)
        await other.close()
      }
      report.results.push({
        width,
        height,
        touch,
        level: s.hero.level,
        restored: restored.mount.name,
        air: restored.mount.speed,
      })
      return
    }
    await open()
    await choose(1)
    await act('pose-1')
    await tick(940)
    await snap('trot')
    await confirm()
    await ride()
    const order = []
    for (const id of [2, 3, 4, 0, 1]) {
      if (touch) {
        await open()
        await choose(id)
        await confirm()
      } else await key('z')
      const m = mounts[id]
      s = await tick(563)
      assert(s.world.flying && s.mount.riding && s.mount.name === m.name)
      assert.equal(s.mount.speed, m.fly)
      order.push([s.mount.name, s.mount.speed])
      await snap('air-' + id)
    }
    if (!touch) {
      await page.keyboard.down('d')
      await key('z')
      const t = await tick(250)
      assert(t.mount.riding && t.hero.move && t.world.flying)
      assert(Math.abs(t.world.x - s.world.x - mounts[2].fly * 0.25) < 0.11)
      await key('z')
      const bird = await tick(250)
      assert(Math.abs(bird.world.x - t.world.x - mounts[3].fly * 0.25) < 0.11)
      await page.keyboard.up('d')
      await page.keyboard.down('a')
      await tick(420)
      await page.keyboard.up('a')
    }
    await ride()
    await tick(400)
    await open()
    await choose(4)
    await confirm()
    await tick(830)
    if (touch) await click('.radar')
    else await key('g')
    await act('province-0')
    await act('spot-5')
    await act('soar')
    s = await tick(120)
    assert(s.mount.riding && s.world.flying && s.story.guide)
    for (let i = 0; i < 33 && s.story.guide; i++) s = await tick(117)
    s = await tick(465)
    assert(!s.mount.riding && !s.world.flying && s.world.combat && s.mount.autoRide)
    const enemies = s.world.crowd
    assert(enemies >= 20)
    if (!touch) {
      await key('z')
      await key('x')
    }
    await open()
    await choose(0)
    assert(await page.isDisabled('[data-do=saddle]'))
    await exit()
    assert.equal((await tick()).mount.id, 4)
    if (touch) await click('#belt [data-do=cast-2]')
    else await key('2')
    s = await tick(430)
    assert(s.mount.boltCooldown > 4)
    await snap('bolt')
    for (let i = 0; i < 38 && (s.world.combat || !s.mount.riding); i++) {
      if (s.story.newSkill) await click('#script [data-do=continue]')
      else if (i % 6 === 5 && s.world.combat) await key('1')
      s = await tick(220)
    }
    assert(s.mount.riding && s.mount.id === 4 && !s.world.combat && s.kills >= enemies)
    await snap('return')
    assert.deepEqual((await read()).mount, { id: 4, riding: true })
    report.results.push({
      width,
      height,
      touch,
      order,
      level: start.hero.level,
      enemies,
      kills: s.kills,
      remounted: s.mount.name,
    })
  } catch (e) {
    await snap('failure')
    const s = await tick()
    console.error(width, s.mode, s.panel, s.hero.level, s.mount, s.stable, s.world.crowd, s.world.combat, s.kills)
    throw e
  } finally {
    await context.close()
  }
}

try {
  for (const [w, h] of [
    [1440, 810],
    [390, 844],
    [320, 568],
    [568, 320],
  ])
    await check(w, h, w !== 1440)
  // Earn the mature character by playing the same simulation. No gameplay bypass in the build.
  const { game } = trial(17, { thunder: true, side: true, stop: 3 })
  assert(game.enter(0) && game.wild.warp(places[0]) && game.bind(2, 1))
  const earned = parseProgress(JSON.stringify(game.snapshot()))
  assert(earned && earned.level >= 8)
  await check(1280, 720, false, earned)
  await check(844, 390, true, earned)
  assert.deepEqual(report.errors, [])
  assert.deepEqual(report.network, [])
  console.log(JSON.stringify(report.results))
} finally {
  writeFileSync(dir + '/report.json', JSON.stringify(report, null, 2))
  await browser.close()
}
