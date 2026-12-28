import assert from 'node:assert/strict'
import { chromium } from 'playwright'
import { mkdirSync, writeFileSync } from 'node:fs'
import { pathToFileURL } from 'node:url'
import { parseProgress, markersByDomain, domains } from './logic.mjs'
import { advanced, equipped } from './pilgrim.mjs'

const url = pathToFileURL('dist/问剑山海-归灯.html').href
const browser = await chromium.launch({ channel: 'chrome', headless: true })
const storage = 'wenjian.guideng.v2'
const dir = 'output/' + (process.env.REALMS || 'realms')
mkdirSync(dir, { recursive: true })
const report = { passed: [], failed: [], errors: [], network: [] }
async function run(name, data, fn, touch = false) {
  if (process.env.SCENARIOS && !process.env.SCENARIOS.split(',').includes(name)) return
  assert(parseProgress(JSON.stringify(data)))
  const context = await browser.newContext({
    offline: true,
    viewport: touch ? { width: 390, height: 844 } : { width: 1060, height: 700 },
    hasTouch: touch,
  })
  const page = await context.newPage()
  page.on('pageerror', e => report.errors.push(name + ': ' + e.message.slice(0, 300)))
  page.on('console', msg => {
    if (msg.type() === 'error') report.errors.push(name + ': ' + msg.text().slice(0, 600))
  })
  page.on('request', r => {
    if (/^https?:/.test(r.url())) report.network.push(r.url().slice(0, 120))
  })
  const key = k => page.keyboard.press(k)
  const click = k => {
    const button = page.locator('[data-do="' + k + '"]:visible').last()
    return touch ? button.tap() : button.click()
  }
  const state = () => page.evaluate(() => JSON.parse(window.render_game_to_text()))
  const step = ms =>
    page.evaluate(ms => {
      window.advanceTime(ms)
      return JSON.parse(window.render_game_to_text())
    }, ms)
  const raw = async () => parseProgress(await page.evaluate(k => localStorage.getItem(k), storage))
  const shot = label => page.screenshot({ path: dir + '/' + label + '.jpg', quality: 91 })
  const start = async () => {
    await page.waitForSelector('#start-btn')
    await step(0)
    await click('play')
    await page.waitForSelector('#app.playing')
    return step(0)
  }
  try {
    await page.addInitScript(
      ([k, s]) => {
        if (!localStorage.getItem(k)) localStorage.setItem(k, JSON.stringify(s))
      },
      [storage, data]
    )
    await page.goto(url)
    const initial = await start()
    await fn({ page, key, click, state, step, raw, shot, start, initial })
    report.passed.push(name)
    console.log('PASS', name)
  } catch (e) {
    const why = String(e.stack || e).slice(0, 800)
    console.error('FAIL', name, why)
    report.failed.push({ name, why })
    await shot('failure-' + name).catch(() => {})
  } finally {
    await context.close()
  }
}
try {
  const next = advanced()
  next.sky.realm = 1
  next.sky.stops[0] = [-321, 12, false]
  next.sky.cool = [[77, 3, 30]]
  await run('same-tab', next, async ({ page, key, click, step, raw, start }) => {
    await key('Shift')
    await page.keyboard.down('d')
    const airborne = await step(2700)
    await page.keyboard.up('d')
    assert(airborne.world.flying && airborne.world.x > -257)
    await key('Escape')
    await click('home')
    const written = await raw()
    assert(written.sky.stops[0][2])
    assert(written.sky.cool[0][2] < 30)
    const resumed = await start()
    assert.equal(resumed.world.x, airborne.world.x)
    assert(resumed.world.flying)
    assert.deepEqual((await raw()).sky.cool, written.sky.cool)
    await page.reload()
    const refreshed = await start()
    assert.equal(refreshed.world.x, airborne.world.x)
    assert(refreshed.world.flying)
    assert.deepEqual((await raw()).sky.cool, written.sky.cool)
  })
  for (const realm of [1, 3, 4]) {
    const s = advanced()
    s.sky.realm = realm
    s.sky.stops[realm - 1] = [512, 2, false]
    await run(
      'map-back-' + realm,
      s,
      async ({ click, state }) => {
        for (const button of ['realm', 'rr-0', 'rz-8', 'rb-1', 'rb-0']) await click(button)
        const info = (await state()).realms
        assert.equal(info.tab, '五界')
        assert.equal(info.realm, realm)
        assert.equal(info.zone, 2)
      },
      realm === 4
    )
  }
  for (let zone = 0; zone < 3; zone++) {
    const realm = 1 + Math.floor(zone / 3)
    const arrival = advanced(equipped(Math.max(73, domains[zone].start), 2, 3))
    arrival.sky.realm = realm
    arrival.sky.pet = zone % 3
    const camp = markersByDomain[zone][0]
    arrival.sky.stops[realm - 1] = [camp.x - 2, camp.z + 1.64, false]
    await run('vista-' + zone, arrival, async ({ step, shot, click, key }) => {
      await key('x')
      const still = await step(5000)
      assert.equal(still.world.zone, zone)
      assert(still.world.shelter)
      await shot('vista-' + zone)
      await click('realm')
      await click('rb-1')
      await shot('region-' + zone)
    })
  }
  const pets = advanced()
  pets.sky.realm = 1
  await run('pets', pets, async ({ page, key, click, step, raw, start, shot }) => {
    await page.mouse.wheel(0, -790)
    for (const pet of [0, 1, 2, -1]) {
      await key('y')
      await click('rb-4')
      await click(pet < 0 ? 'rrest' : 'rpet-' + pet)
      await key('Escape')
      assert.equal((await step(100)).voyage.pet, pet)
      if (pet === 0) {
        assert((await step(100)).mount.riding)
        await key('x')
        assert(!(await step(100)).mount.riding)
      } else if (pet === 1) {
        await key('Shift')
        assert((await step(1300)).world.flying)
      } else if (pet === 2) {
        await key('z')
        assert((await step(100)).mount.riding)
        await key('Escape')
        await click('home')
        assert.equal((await raw()).sky.pet, 2)
        await page.reload()
        const saved = await start()
        assert.equal(saved.voyage.pet, 2)
        assert(saved.world.flying && saved.mount.riding)
      }
      await step(480)
      await shot('pet-' + pet)
    }
  })
  const den = advanced()
  den.sky.realm = 1
  den.sky.pet = 1
  const point = markersByDomain[0][9]
  den.sky.stops[0] = [point.x, point.z, false]
  await run('pack', den, async ({ step, shot }) => {
    await step(2900)
    await shot('den')
    const s = await step(350)
    assert(s.world.combat && s.voyage.petCast.pet === 1)
    await shot('ice')
  })
  await run('camp', equipped(26), async ({ click, key, step, state, shot }) => {
    for (const button of ['realm', 'rr-1', 'travelrealm-1']) await click(button)
    const letter = await state()
    assert.equal(letter.story.scene.painting, 'beyond1')
    for (let i = 0; i < letter.story.scene.pages; i++) await key('e')
    await step(100)
    await shot('forest-arrival')
    await key('e')
    const intro = await state()
    assert(intro.story.scene)
    for (let i = 0; i < intro.story.scene.pages; i++) await key('e')
    assert.equal((await state()).voyage.chapters[0], 1)
    await key('e')
    assert.equal((await state()).panel, 'realm')
  })
} finally {
  await browser.close()
  writeFileSync(dir + '/report.json', JSON.stringify(report, null, 2))
}
assert(report.passed.length)
assert.deepEqual(report.failed, [])
assert.deepEqual(report.errors, [])
assert.deepEqual(report.network, [])
