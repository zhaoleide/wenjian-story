import assert from 'node:assert/strict'
import { trial } from './balance.mjs'
import { expedition } from './realm-route.mjs'
import { chromium } from 'playwright'
import { mkdirSync, writeFileSync } from 'node:fs'
import { pathToFileURL } from 'node:url'
import { parseProgress, markersByDomain, domains } from './logic.mjs'
import { advanced, equipped, setup, play, snapshot } from './pilgrim.mjs'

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
    // Fix the simulation seed without altering the game clock or its input loop.
    if (name === 'natural' || name.startsWith('route-')) await page.clock.setFixedTime(new Date(1800000000523))
    const seed = await page.addInitScript(
      ([k, s]) => {
        if (!localStorage.getItem(k)) localStorage.setItem(k, JSON.stringify(s))
      },
      [storage, data]
    )
    await page.goto(url)
    await seed.dispose()
    const initial = await start()
    await fn({ page, key, click, state, step, raw, shot, start, initial })
    report.passed.push(name)
    console.log('PASS', name)
  } catch (e) {
    const why = String(e.stack || e).slice(0, 800)
    console.error('FAIL', name, why)
    report.failed.push({ name, why })
    const latest = await raw().catch(() => null)
    const s = await state().catch(() => null)
    if (latest) writeFileSync(dir + '/fail-save-' + name + '.json', JSON.stringify(latest))
    if (s) writeFileSync(dir + '/fail-state-' + name + '.json', JSON.stringify(s))
    await shot('failure-' + name).catch(() => {})
  } finally {
    await context.close()
  }
}
try {
  if (!process.env.SCENARIOS || process.env.SCENARIOS.split(',').includes('natural')) {
    const origin = trial(19, { thunder: true }).game.snapshot()
    report.ascent = []
    await run('natural', origin, api => expedition(api, report.ascent))
  }
  for (const realm of [2, 3, 4]) {
    const preset = advanced()
    preset.sky.pet = 1
    for (let i = (realm - 1) * 3; i < (realm === 3 ? 12 : realm * 3); i++) {
      preset.sky.chapters[i] = preset.sky.decisions[i] = 0
    }
    await run('route-' + realm, preset, api => {
      const route = []
      report['preset' + realm] = route
      return expedition(api, route, [realm])
    })
  }
  if (!process.env.SCENARIOS || process.env.SCENARIOS.split(',').includes('honor')) {
    const winner = setup(15, 615, 3, 99, 10, 4)
    play(winner, 1200)
    assert(winner.voyage.finished && winner.voyage.exit())
    await run('honor', snapshot(winner), async ({ page, initial, key, click, step, shot, raw, start }) => {
      assert.equal(initial.voyage.title.name, '陨星使')
      const title = () => page.locator('#rank').innerText()
      assert.equal(await title(), '陨星使')
      await key('y')
      await click('rb-4')
      await click('raspect-0')
      await click('raspect-1')
      await shot('aspects')
      await click('rhide')
      await key('Escape')
      const hidden = await step(150)
      assert(!hidden.voyage.title)
      assert.equal(hidden.voyage.shards, initial.voyage.shards - 6)
      assert.equal(await title(), '真仙')
      await key('y')
      await click('rb-4')
      await click('rtitle-15')
      await key('Escape')
      await step(350)
      await key('Escape')
      await click('home')
      const saved = await raw()
      assert.equal(saved.sky.title, 15)
      await page.reload()
      const again = await start()
      assert.deepEqual(again.voyage.aspects, [1, 1, 0])
      assert.equal(again.voyage.title.name, '陨星使')
      if (!again.mount.riding) await key('x')
      await page.mouse.wheel(0, -850)
      assert((await step(2700)).mount.riding)
      await shot('honor-mounted')
      await key('c')
      await step(1500)
      await shot('honor-stable')
    })
  }
  if (!process.env.SCENARIOS || process.env.SCENARIOS.split(',').some(x => x.startsWith('fate-'))) {
    const keeper = setup(17, 168, 0, 99, 10, 4)
    play(keeper, 1200)
    assert(keeper.voyage.finished && keeper.voyage.exit())
    for (const count of [2, 3]) {
      const save = snapshot(keeper)
      if (count === 2) {
        save.sky.chapters.fill(0, 3, 6)
        save.sky.decisions.fill(0, 3, 6)
      }
      await run('fate-' + count, save, async ({ initial, page, step, shot, key, state, raw, start }) => {
        assert.equal(initial.world.follow.id, 'fate')
        await key('v')
        assert.equal((await step(45000)).world.near.id, 'fate')
        for (let i = 1; i <= count; i++) {
          await key('e')
          await key('Escape')
          assert.equal((await state()).story.scene.choices.length, count)
          if (i === 1) await shot('ending-' + count)
          await key(String(i))
          await key('Escape')
          // Escape advances to the final reply. E confirms the inscription.
          const reply = (await state()).story.scene
          assert.equal(reply.page, reply.pages)
          await key('e')
          const done = await step(800)
          assert.equal(done.voyage.ending, i)
          assert.equal(done.story.ending, initial.story.ending)
          assert.equal(done.world.near.id, 'fate')
          assert.equal((await raw()).sky.ending, i)
          await page.reload()
          assert.equal((await start()).voyage.ending, i)
        }
      })
    }
  }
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
  for (let zone = 0; zone < 12; zone++) {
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
assert.deepEqual(report.failed, [])
assert(report.passed.length)
assert.deepEqual(report.errors, [])
assert.deepEqual(report.network, [])
