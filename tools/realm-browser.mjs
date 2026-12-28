import { crossRealm, denStorm, watchGL } from './realm-flight.mjs'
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
    if (name.startsWith('flight-') || name === 'swarm-storm') await watchGL(page)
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
  for (const realm of [1, 2, 3, 4]) {
    const flyer = advanced()
    const point = markersByDomain[(realm - 1) * 3][4]
    flyer.sky.realm = realm
    flyer.sky.stops[realm - 1] = [point.x, point.z, true]
    await run(
      'flight-' + realm,
      flyer,
      async api => {
        report['flight' + realm] = await crossRealm(api, realm)
      },
      realm === 1
    )
  }
  if (!process.env.SCENARIOS || process.env.SCENARIOS.split(',').includes('redeem-tier')) {
    const tree = setup(5, 213, 1, 99, 10, 4)
    let rest
    play(tree, 1200, 0, 'auto', undefined, g => {
      if (rest || !g.voyage.needsChoice) return
      for (const i of [20, 21]) g.save.sky.wins[i] = g.save.sky.tokens[i] = 6
      rest = snapshot(g)
    })
    assert(rest)
    await run('redeem-tier', rest, async ({ page, key, click, raw, step, shot }) => {
      await key('y')
      for (const k of ['rb-0', 'rr-0', 'rb-1']) await click(k)
      const panel = page.locator('#screen')
      assert.match(await panel.innerText(), /困难凭证 6 枚/)
      await click('rex-5')
      await shot('tier-after-exchange')
      await click('close')
      await step(150)
      const saved = await raw()
      assert.deepEqual(saved.sky.tokens.slice(20, 22), [6, 0])
      assert.equal(saved.stash.find(it => it.relic === 5).depth, 1)
      assert.equal(saved.sky.run.tier, 1)
      assert.equal(saved.sky.run.room, 2)
    })
  }
  const patrol = advanced()
  patrol.sky.realm = 3
  const array = markersByDomain[8][1]
  patrol.sky.stops[2] = [array.x, array.z, false]
  await run('air-pickup', patrol, async ({ key, step, shot }) => {
    await key('e')
    const start = await step(180)
    assert(start.world.combat && start.world.airCombat && start.world.flying)
    for (const k of ['Enter', 'e', 'Shift']) {
      await key(k)
      const next = await step(180)
      assert(next.world.combat && next.world.airCombat && next.world.flying, k + ' 中断了强制御剑')
      assert.equal(next.mount.speed, start.mount.speed)
    }
    await shot('air-pickup')
  })
  const book = advanced()
  book.sky.realm = 3
  book.sky.stops[2] = [0, 1, false]
  await run('save-info', book, async ({ page, key, click, step, shot, start }) => {
    const inPanel = async text => assert.match(await page.locator('#screen').innerText(), text)
    await key('h')
    await inPanel(/五界图/)
    await inPanel(/仙界/)
    await key('Escape')
    await key('Escape')
    await inPanel(/仙界 · 万剑天域/)
    await click('home')
    assert.match(await page.locator('#resume-info').innerText(), /万剑天域/)
    await click('volumes')
    await inPanel(/万剑天域/)
    await shot('realm-saves')
    await click('volume-0')
    await start()
    await key('y')
    for (const k of ['rb-2', 'rf-13', 'renter-13']) await click(k)
    assert.equal((await step(100)).world.dungeon.id, 13)
    await key('Escape')
    await inPanel(/九霄雷狱 1\/3/)
    await click('home')
    assert.match(await page.locator('#resume-info').innerText(), /九霄雷狱 1\/3/)
    assert.equal((await start()).world.dungeon.id, 13)
  })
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
  if (!process.env.SCENARIOS || process.env.SCENARIOS.split(',').includes('relic-touch')) {
    const clear = setup(2, 533, 2, 99, 10, 4)
    play(clear, 1200)
    assert(clear.voyage.finished && clear.voyage.exit())
    const save = snapshot(clear)
    const original = save.items[0]
    assert.equal(save.sky.archive[2], 3)
    await run(
      'relic-touch',
      save,
      async ({ page, click, raw, shot, start, step, state }) => {
        const tap = async (...actions) => {
          for (const k of actions) await click(k)
        }
        await tap('realm', 'rb-3')
        assert.equal(
          await page.locator('.r-prizes.archive').evaluate(el => el.scrollWidth <= el.clientWidth + 1),
          true
        )
        await shot('relic-list')
        await click('rcopy-2')
        assert.equal((await state()).realms.confirm, '2')
        await shot('relic-confirm')
        await tap('rbno', 'close')
        await step(250)
        assert.deepEqual((await raw()).items[0], original)
        await tap('realm', 'rb-3', 'rcopy-2', 'rbyes', 'close')
        await step(250)
        assert.deepEqual((await raw()).items[0], { ...original, rune: 2 })
        await page.reload()
        await start()
        await tap('realm', 'rb-3')
        assert(await page.locator('[data-do="rcopy-2"]').isDisabled())
        await shot('relic-inscribed')
        await tap('rremove', 'rbyes', 'close')
        await step(250)
        const reset = await raw()
        assert.deepEqual(reset.items[0], original)
        assert.deepEqual(reset.sky.archive, save.sky.archive)
        assert.deepEqual(reset.sky.tokens, save.sky.tokens)
      },
      true
    )
  }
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
  const storm = structuredClone(den)
  storm.sky.pet = -1
  await run('swarm-storm', storm, async api => {
    report.storm = await denStorm(api)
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
