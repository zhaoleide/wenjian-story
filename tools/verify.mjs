import { trial } from './balance.mjs'
import { books, newSave, parseProgress, spellIds } from './logic.mjs'
import { chromium } from 'playwright'
import { pathToFileURL } from 'node:url'
import { mkdirSync, writeFileSync, readFileSync } from 'node:fs'
import { strict as assert } from 'node:assert'
const url = process.env.URL || pathToFileURL('dist/问剑山海-归灯.html').href
const dir = 'output/' + (process.env.VERIFY || 'verify')
mkdirSync(dir, { recursive: true })
const browser = await chromium.launch({ channel: 'chrome', headless: true })
const storage = 'wenjian.guideng.v2'
const report = { errors: [], network: [], passed: [], failed: [] }
async function run(name, fn, options = {}) {
  if (process.env.SCENARIOS && !process.env.SCENARIOS.split(',').includes(name)) return
  const ctx = await browser.newContext({ viewport: { width: 1366, height: 812 }, offline: true, ...options })
  const page = await ctx.newPage()
  page.setDefaultTimeout(5500)
  page.on('pageerror', e => report.errors.push(e.message.slice(0, 230)))
  page.on('console', m => {
    if (m.type() === 'error') report.errors.push(m.text().slice(0, 180))
  })
  page.on('request', r => {
    if (/^https?:/.test(r.url())) report.network.push(r.url().slice(0, 115))
  })
  const btn = k => page.locator('[data-do="' + k + '"]:visible').last()
  const click = k => btn(k).click()
  const key = async (k, n = 1) => {
    while (n-- > 0) await page.keyboard.press(k)
  }
  const state = () => page.evaluate(() => JSON.parse(window.render_game_to_text()))
  const step = t =>
    page.evaluate(ms => {
      window.advanceTime(ms)
      return JSON.parse(window.render_game_to_text())
    }, t)
  const raw = () => page.evaluate(k => localStorage.getItem(k), storage)
  const shot = label => page.screenshot({ path: dir + '/' + label + '.jpg', quality: 94 })
  const start = async (enter = false) => {
    await page.waitForSelector('#start-btn')
    await step(0)
    if (enter) await key('Enter')
    else await click('play')
    await page.waitForSelector('#app.playing')
    let st = await step(0)
    assert.equal(st.mode, 'ready')
    if (st.story.scene) {
      assert.equal(st.story.scene.painting, 'map' + st.stage)
      await key('e', st.story.scene.pages)
      st = await step(0)
    }
    return st
  }
  const hold = async (k, ms) => {
    await page.keyboard.down(k)
    const st = await step(ms)
    await page.keyboard.up(k)
    return st
  }
  const reach = async () => {
    await key('v')
    for (let i = 0; i < 32; i++) {
      const s = await step(600)
      if (!s.story.guide || s.mode === 'fight') return s
    }
    assert.fail('纸鹤引路超时')
  }
  const first = async () => {
    const st = await reach()
    assert.equal(st.story.point, 'main')
    await key('e', 5)
    assert.equal((await state()).story.step, 1)
    await reach()
    await key('e', 4)
    assert.equal((await state()).story.step, 2)
    const f = await reach()
    assert.equal(f.mode, 'fight')
    return f
  }
  const preset = async data => {
    assert(parseProgress(JSON.stringify(data)))
    const seed = await page.addInitScript(
      ([k, s]) => {
        if (!localStorage.getItem(k)) localStorage.setItem(k, JSON.stringify(s))
      },
      [storage, data]
    )
    await page.goto(url)
    // Only seed the first document. Reload must exercise the game’s own stored save.
    await seed.dispose()
  }
  const chest = async () => {
    // Start at the central island. First pickup, storage and reloading use the real game.
    const st = await hold('a', 900)
    assert(st.chest.open)
    assert.equal(st.drops.length, 1)
    return st
  }
  try {
    await fn({ ctx, page, click, btn, key, state, step, start, shot, hold, chest, raw, first, reach, preset })
    console.log('PASS', name)
    report.passed.push(name)
  } catch (e) {
    const why = String(e.stack || e).slice(0, 550)
    console.error('FAIL', name, why)
    report.failed.push({ name, why })
    await shot('failure-' + name).catch(() => {})
  } finally {
    await ctx.close()
  }
}
const byChest = { ...newSave(), step: 5, choices: [1, 0, 0, 0, 0, 0, 0, 0] }
try {
  for (const [width, height] of [
    [1366, 812],
    [360, 640],
    [844, 390],
  ]) {
    await run(
      'volumes-' + width,
      async ({ page, start, key, click, step, raw, shot, state, btn }) => {
        const previous = 'wenjian.shanhai.v1'
        await page.goto(url)
        await page.waitForSelector('#start-btn')
        await page.evaluate(k => localStorage.setItem(k, '{"legacy":true}'), previous)
        await start()
        await key('v')
        await step(1650)
        await key('e', 5)
        await key('Escape')
        await click('home')
        const saved = await raw()
        assert.equal(JSON.parse(saved).step, 1)
        await shot('resume-' + width)
        assert.equal((await state()).slot, 0)
        await click('volumes')
        await shot('volumes-' + width)
        assert.equal((await state()).panel, 'volumes')
        assert.equal(await page.locator('.volume').count(), 3)
        await click('volume-1')
        assert.equal((await state()).slot, 1)
        assert(!(await state()).canResume)
        assert.equal(await page.evaluate(k => localStorage.getItem(k + '.2'), storage), null)
        const run = await start()
        assert.equal(run.story.step, 0)
        assert.equal(run.slot, 1)
        await page.reload()
        const again = await start()
        assert.equal(again.slot, 1)
        assert.equal(again.story.step, 0)
        await key('Escape')
        await click('home')
        await page.evaluate(k => localStorage.setItem(k + '.3', 'invalid'), storage)
        await click('volumes')
        assert(await btn('volume-2').isDisabled())
        await click('volume-0')
        assert.equal(await raw(), saved)
        const a = await start()
        assert.equal(a.slot, 0)
        assert.equal(a.story.step, 1)
        assert.equal(await page.evaluate(k => localStorage.getItem(k), previous), '{"legacy":true}')
        assert.equal(await page.evaluate(k => localStorage.getItem(k + '.3'), storage), 'invalid')
      },
      { viewport: { width, height }, hasTouch: width < 900, isMobile: width < 900 }
    )
  }
  await run('windows', async ({ ctx, page, start, raw, key, click, shot }) => {
    await page.goto(url)
    await start()
    const other = await ctx.newPage()
    other.setDefaultTimeout(5500)
    await other.goto(url)
    await other.waitForSelector('#start-btn')
    await other.evaluate(() => window.advanceTime(0))
    await other.locator('#start-btn').click()
    await other.waitForSelector('#app.playing')
    await other.keyboard.press('e')
    await other.keyboard.press('e')
    await other.keyboard.press('v')
    await other.evaluate(() => window.advanceTime(1700))
    for (let i = 0; i < 5; i++) await other.keyboard.press('e')
    const latest = await other.evaluate(k => localStorage.getItem(k), storage)
    assert.equal(JSON.parse(latest).step, 1)
    assert.equal(await raw(), latest)
    await page.evaluate(() => window.dispatchEvent(new Event('pagehide')))
    assert.equal(await raw(), latest, 'an old window must not overwrite a newer snapshot')
    await key('Escape')
    assert.match(await page.locator('#screen').innerText(), /其他窗口/)
    await shot('collision')
    const exportEvent = page.waitForEvent('download')
    await click('export')
    const snapshot = JSON.parse(readFileSync(await (await exportEvent).path(), 'utf8'))
    assert.equal(snapshot.step, 0)
    await click('home')
    assert.equal(await raw(), latest)
    await page.close()
    assert.equal(await other.evaluate(k => localStorage.getItem(k), storage), latest)
    await other.reload()
    await other.waitForSelector('#start-btn')
    assert((await other.evaluate(() => JSON.parse(window.render_game_to_text()))).canResume)
  })
  await run('mouse-chords', async ({ page, start, step }) => {
    await page.goto(url)
    await start()
    for (const first of ['left', 'right'])
      for (const release of ['left', 'right']) {
        const opposite = b => (b === 'left' ? 'right' : 'left')
        const x = (await step(0)).hero.x
        await page.mouse.move(900, 405)
        await page.mouse.down({ button: first })
        await step(60)
        await page.mouse.down({ button: opposite(first) })
        const together = await step(150)
        assert(together.hero.x > x + 0.5 && together.spells[0].cd > 0, 'press ' + first + ' then ' + opposite(first))
        await page.mouse.up({ button: release })
        await page.mouse.move(410, 405)
        const partial = await step(450)
        if (release === 'left') {
          assert(partial.hero.x < together.hero.x)
          assert.equal(partial.spells[0].cd, 0)
        } else {
          assert(partial.hero.x >= together.hero.x)
          assert(partial.spells[0].cd > 0)
        }
        await page.mouse.up({ button: opposite(release) })
        for (let i = 0; i < 4; i++) {
          await page.mouse.move(910, 405)
          await step(270)
        }
        const fixed = await step(1200)
        assert.equal(fixed.spells[0].cd, 0)
        await page.mouse.move(390, 405)
        const after = await step(400)
        assert.equal(fixed.hero.x, after.hero.x, 'following must stop when both buttons lift')
        await page.reload()
        await start()
      }
  })
  await run('keys', async ({ page, click, btn, key, state, step, start, shot, hold, reach }) => {
    await page.goto(url)
    await page.waitForSelector('#start-btn')
    await key('h')
    assert.equal((await state()).panel, 'help')
    await key('Escape')
    await click('mute')
    assert((await state()).muted)
    await key('f')
    await page.waitForFunction(() => !!document.fullscreenElement)
    assert((await state()).fullscreen)
    await key('f')
    await page.waitForFunction(() => !document.fullscreenElement)
    const s = await start(true)
    assert.equal(s.hero.level, 1)
    assert.deepEqual(s.book, [])
    assert.equal(s.nextSkill.name, '流光剑雨')
    assert.equal((await step(660)).mode, 'ready')
    const walk = await hold('a', 300)
    assert(walk.hero.x < s.hero.x - 1.8)
    await page.keyboard.down('w')
    await key('Space')
    const dash = await step(100)
    assert(dash.hero.z < s.hero.z - 2 && dash.hero.dash > 0 && dash.spells.find(n => n.id === 6).cd > 1)
    await page.keyboard.up('w')
    await step(150)
    await key('1')
    const skill = await step(100)
    assert.equal(skill.hero.mp, s.hero.mp)
    assert.equal(skill.book.length, 0)
    await key('k')
    assert(await btn('train').isDisabled())
    assert.equal(await page.locator('.spell.locked').count(), 20)
    await click('read-15')
    assert.match(await page.locator('.spell-info').innerText(), /22 级/)
    await shot('locked')
    await key('Escape')
    await key('Escape')
    const paused = await state()
    assert.equal(paused.panel, 'pause')
    assert.deepEqual(await step(1300), paused)
    await click('help')
    await click('close')
    assert.equal((await state()).panel, 'pause')
    await key('Escape')
    assert.equal((await state()).panel, '')
    await key('m')
    assert(await btn('enter-1').isDisabled())
    await click('enter-0')
    assert.equal((await state()).panel, '')
    assert.equal((await state()).elapsed, paused.elapsed)
    await key('l')
    await shot('journal')
    assert(await btn('chapter-1').isDisabled())
    await click('track')
    assert((await step(200)).story.guide)
    await step(2400)
    await key('e')
    const line = await step(1300)
    assert.equal(line.story.scene.speaker, '唐梨')
    await key('e')
    assert.equal((await state()).story.scene.speaker, '云行舟')
    await key('ArrowLeft')
    assert.deepEqual((await state()).story.scene, line.story.scene)
    await click('skip')
    await key('Enter')
    assert.equal((await state()).story.step, 1)
    await key('v')
    await step(1200)
    await key('e', 4)
    assert.equal((await reach()).mode, 'fight')
    await key('m')
    await click('enter-0')
    await click('cancel')
    assert.equal((await state()).panel, 'map')
    await key('Escape')
    await key('m')
    await click('enter-0')
    await click('agree')
    const fresh = await state()
    assert.equal(fresh.elapsed, 0)
    assert.equal(fresh.mode, 'ready')
    await page.mouse.move(833, 407)
    await page.mouse.down({ button: 'right' })
    assert((await step(235)).hero.x > fresh.hero.x + 1)
    await page.mouse.up({ button: 'right' })
    await page.mouse.move(695, 225)
    await page.mouse.down()
    const attack = await step(840)
    await page.mouse.up()
    assert(attack.spells[0].cd > 0)
    await step(90)
    await key('p')
    await click('home')
    await step(0)
    assert.equal((await state()).mode, 'title')
    await page.reload()
    await page.waitForSelector('#start-btn')
    assert((await state()).muted)
    await start()
    assert.equal((await state()).elapsed, 0)
    assert.equal((await reach()).mode, 'fight')
    await page.keyboard.down('j')
    await step(800)
    await page.evaluate(() => window.dispatchEvent(new Event('blur')))
    assert.equal((await state()).panel, 'pause')
    await page.keyboard.up('j')
  })
  await run('loot', async ({ page, click, btn, key, state, step, start, chest, raw, shot, preset, reach }) => {
    await preset(byChest)
    await start()
    const st = await chest()
    assert.equal(st.bag, 0)
    assert.equal(JSON.parse(await raw()).stash.length, 1)
    await page.reload()
    const resume = await start()
    assert.equal(resume.bag, 1)
    assert.equal(resume.stones, 45)
    await key('b')
    await click('equip')
    const equipped = await state()
    assert(equipped.items[0] && equipped.hero.power > resume.hero.power)
    await click('refine')
    const refined = await state()
    assert(refined.items[0].endsWith('+1'))
    assert(refined.stones < resume.stones)
    await key('Escape')
    assert((await state()).chest.open)
    await reach()
    await key('e', 3)
    await reach()
    await key('e', 5)
    assert.equal((await state()).story.step, 7)
    await reach()
    await key('e', 3)
    assert.equal((await state()).story.battle.kind, 'raid')
    assert.equal((await state()).mode, 'fight')
    const defeat = await step(180000)
    assert.equal(defeat.mode, 'fallen')
    assert.equal(defeat.hero.hp, 0)
    assert.equal(defeat.panel, 'result')
    await shot('fallen')
    await click('retry')
    const retry = await state()
    assert.equal(retry.story.step, 7)
    assert.equal(retry.mode, 'ready')
    assert.equal(retry.hero.hp, retry.hero.max)
    assert.deepEqual(retry.items, refined.items)
    await page.reload()
    const stored = await start()
    assert.deepEqual(stored.items, refined.items)
    assert.equal(stored.stones, retry.stones)
  })
  await run('salvage', async ({ page, click, btn, key, state, start, chest, step, preset }) => {
    await preset(byChest)
    await start()
    await chest()
    await key('e')
    await step(20)
    assert.equal((await state()).bag, 1)
    await key('b')
    await click('lock')
    assert(await btn('salvage').isDisabled())
    await click('lock')
    await key('Escape')
    await key('b')
    await click('salvage')
    await click('cancel')
    assert.equal((await state()).bag, 1)
    await click('salvage')
    await click('agree')
    const salvaged = await state()
    assert(salvaged.stones > 45)
    assert.equal(salvaged.bag, 0)
    await page.reload()
    assert.equal((await start()).bag, 0)
  })
  for (const [width, height] of [
    [844, 390],
    [390, 844],
  ]) {
    await run(
      'touch-' + width,
      async ({ ctx, page, start, btn, state, step, shot }) => {
        await page.goto(url)
        await page.waitForSelector('#start-btn')
        await step(0)
        await btn('play').tap()
        await page.waitForSelector('#app.playing')
        await step(30)
        await shot('intro-' + width)
        await btn('continue').tap()
        await btn('continue').tap()
        const origin = (await state()).hero.x
        const client = await ctx.newCDPSession(page)
        const send = (type, touchPoints) => client.send('Input.dispatchTouchEvent', { type, touchPoints })
        const center = async k => {
          const b = await btn(k).boundingBox()
          return { id: 2, x: b.x + b.width / 2, y: b.y + b.height / 2 }
        }
        const left = { id: 1, x: width * 0.145, y: height * 0.58 }
        await send('touchStart', [left])
        left.x += 46
        await send('touchMove', [left])
        assert((await step(292)).hero.x > origin + 1)
        const attack = await center('cast-0')
        await send('touchStart', [left, attack])
        const st = await step(490)
        assert(st.hero.x > origin + 4 && st.spells[0].cd > 0)
        await shot('multi-' + width)
        await send('touchEnd', [])
        await step(460)
        assert(!(await state()).hero.move)
        await btn('cast-6').tap()
        assert((await step(82)).hero.dash > 0)
        await step(360)
        await btn('journal').tap()
        assert.equal((await state()).panel, 'journal')
        await shot('journal-' + width)
        await btn('track').tap()
        await step(3000)
        await btn('interact').tap()
        assert.equal((await state()).story.scene.speaker, '唐梨')
        await btn('skip').tap()
        await btn('continue').tap()
        assert.equal((await state()).story.step, 1)
        await btn('bag').tap()
        assert.equal((await state()).panel, 'bag')
        await btn('close').tap()
        assert.equal((await state()).panel, '')
        await btn('arts').tap()
        await btn('read-4').tap()
        assert(await btn('train').isDisabled())
        await shot('arts-' + width)
        await btn('close').tap()
        await btn('map').tap()
        assert.equal((await state()).panel, 'map')
        assert(await page.locator('.sheet').evaluate(e => e.scrollWidth <= e.clientWidth + 1))
      },
      { hasTouch: true, isMobile: true, viewport: { width, height } }
    )
  }
  await run('backup', async ({ page, click, start, key, raw, chest, state, shot, preset }) => {
    const choose = async buffer => {
      const result = page.waitForEvent('filechooser')
      await click('import')
      const picker = await result
      await picker.setFiles({ name: '问剑山海.json', mimeType: 'application/json', buffer })
    }
    await preset(byChest)
    await start()
    await chest()
    await key('Escape')
    const download = page.waitForEvent('download')
    await click('export')
    const file = await download
    assert(file.suggestedFilename().endsWith('.json'))
    const bytes = readFileSync(await file.path()),
      saved = JSON.parse(bytes.toString('utf8'))
    assert.equal(saved.stash.length, 1)
    assert.equal(saved.stones, 45)
    assert.deepEqual(saved, JSON.parse(await raw()))
    await click('home')
    await start()
    await key('b')
    await click('equip')
    await key('Escape')
    await key('Escape')
    const second = await raw()
    assert.equal(JSON.parse(second).stash.length, 0)
    assert(JSON.parse(second).items[0])
    await choose(Buffer.from('{"v":1,"stage":7}'))
    await page.waitForFunction(() => document.querySelector('#message').innerText.includes('未变更'))
    assert.equal(second, await raw())
    await choose(bytes)
    await page.locator('.ask').waitFor()
    assert.match(await page.locator('.ask').textContent(), /装备 1 件/)
    await shot('backup')
    await click('cancel')
    assert.equal(second, await raw())
    await choose(bytes)
    await click('agree')
    assert.equal((await state()).mode, 'ready')
    assert.deepEqual(JSON.parse(await raw()), saved)
    await page.reload()
    const restored = await start()
    assert.equal(restored.bag, 1)
    assert.equal(restored.stones, 45)
  })
  await run('storage-full', async ({ page, start, key, click, chest, raw, preset }) => {
    await preset(byChest)
    await start()
    const original = await raw()
    await page.evaluate(() => {
      const write = Storage.prototype.setItem
      Storage.prototype.setItem = function (k, v) {
        if (k === 'wenjian.guideng.v2') throw new DOMException('no space', 'QuotaExceededError')
        write.call(this, k, v)
      }
    })
    await chest()
    await key('Escape')
    assert.match(await page.locator('#screen').innerText(), /自动存档不可用/)
    assert.equal(await raw(), original)
    const d = page.waitForEvent('download')
    await click('export')
    const backup = JSON.parse(readFileSync(await (await d).path(), 'utf8'))
    assert.equal(backup.stash.length, 1)
    assert.equal(backup.stones, 45)
  })
  await run('corrupt', async ({ page, raw, start, hold, first }) => {
    const bad = '{"v":1,"level":99,"stage":5}'
    await page.goto(url)
    await page.waitForSelector('#start-btn')
    await page.evaluate(([k, data]) => localStorage.setItem(k, data), [storage, bad])
    await page.reload()
    await start()
    assert.match(await page.locator('#message').innerText(), /不会覆盖/)
    await first()
    assert((await hold('j', 4000)).kills > 0)
    assert.equal(await raw(), bad)
  })
  await run('blocked-storage', async ({ page, start, hold, click, state, first }) => {
    await page.addInitScript(() =>
      Object.defineProperty(window, 'localStorage', {
        get() {
          throw new DOMException('storage disabled')
        },
      })
    )
    await page.goto(url)
    await start()
    assert.match(await page.locator('#message').innerText(), /无法读取/)
    await click('mute')
    assert((await state()).muted)
    // A random spawn can take two seconds to kill by basic attack alone.
    await first()
    const st = await hold('j', 4000)
    assert(st.kills > 0)
  })
  const finale = trial(19, { side: true }).game.snapshot()
  const postgame = { ...finale, stage: 0 }
  await run('storm-preset', async ({ page, btn, key, click, state, step, start, raw, preset, shot }) => {
    await preset(postgame)
    await start()
    await key('k')
    await click('electric')
    assert.equal(await page.locator('.spell').count(), 8)
    await click('read-20')
    await click('stormset')
    assert.deepEqual((await state()).book, [16, 17, 19, 21, 20])
    await click('read-22')
    await click('stormset')
    await shot('storm-arts')
    assert.deepEqual((await state()).book, [16, 17, 19, 21, 22])
    await key('t')
    await step(1460)
    await click('formation')
    const single = await step(4580)
    assert(single.trial.single && single.trial.hits > 0)
    await key('e')
    await key('Escape')
    await step(30)
    assert.deepEqual(JSON.parse(await raw()).spellbook, [16, 17, 19, 21, 22])
    await key('n')
    assert.equal(await page.locator('.map-pin').count(), 10)
    await click('place-8')
    assert(await btn('return-8').isDisabled())
    await shot('storm-atlas')
    await click('walk-8')
    const altar = await step(32000)
    assert.equal(altar.story.area, 8)
    assert.equal(altar.story.point, 'pact')
    assert(!altar.story.guide)
    await key('n')
    await click('place-3')
    await click('return-3')
    assert.equal((await state()).story.area, 3)
    await page.reload()
    const again = await start()
    assert.deepEqual(again.book, [16, 17, 19, 21, 22])
    await key('n')
    await click('place-8')
    await click('return-8')
    assert.equal((await state()).story.area, 8)
  })
  await run('storm-play', async ({ page, btn, key, click, state, step, start, raw, preset, shot }) => {
    await preset(postgame)
    const old = await start()
    await key('k')
    await click('read-22')
    await click('stormset')
    await key('Escape')
    await key('l')
    await btn('challenge').scrollIntoViewIfNeeded()
    await shot('storm-track')
    await click('challenge')
    assert.equal((await step(32000)).story.point, 'pact')
    await key('e', 2)
    const pact = await state()
    assert.deepEqual(pact.story.scene.choices, ['逐电', '破军', '长生'])
    await shot('storm-choice')
    await key('1')
    await key('e')
    assert.equal((await step(26000)).story.point, 'tempest')
    assert.equal((await state()).story.tempest.pact, 1)
    await key('e', 3)
    const f = await step(560)
    assert.equal(f.story.battle.kind, 'tempest')
    await key('n')
    await click('place-3')
    assert((await btn('walk-3').isDisabled()) && (await btn('return-3').isDisabled()))
    await key('Escape')
    await page.mouse.move(4, 400)
    await page.keyboard.down('j')
    const seen = new Set()
    for (let i = 0; i < 220; i++) {
      const now = await state()
      if (now.mode !== 'fight') break
      if (now.hero.hp < now.hero.max * 0.69 && now.hero.potions) await key('q')
      if (now.enemies.length)
        for (const [k, button] of [
          [4, 'r'],
          [0, '1'],
          [1, '2'],
          [3, '4'],
          [2, '3'],
        ]) {
          const sk = now.spells[k + 1]
          if (!sk.cd && sk.cost <= now.hero.mp) {
            await key(button)
            break
          }
        }
      const st = await step(450)
      const n = st.story.tempest.round
      if (n && !seen.has(n) && st.enemies.length > 0) {
        seen.add(n)
        await shot('storm-round-' + n)
      }
      if (i === 7) await shot('storm-round-volley')
    }
    await page.keyboard.up('j')
    assert.deepEqual([...seen], [1, 2, 3])
    const won = await state()
    assert.equal(won.mode, 'ready')
    assert.equal(won.story.tempest.completed, 1)
    assert.deepEqual(won.clears, old.clears)
    assert.equal(won.story.step, old.story.step)
    await key('e')
    await shot('storm-reward')
    await key('e', 2)
    if ((await state()).story.newSkill) await key('e')
    await key('b')
    await click('sort-5')
    const item = JSON.parse(await raw()).stash.filter(it => it.set === 4)
    assert.equal(item.length, 1)
    assert.equal((await state()).selected, item[0].uid)
    await shot('storm-gear')
    await click('equip')
    assert.match((await state()).items[0], /^震泽/)
    await key('Escape')
    await page.reload()
    const replay = await start()
    assert.match(replay.items[0], /^震泽/)
    assert.equal(replay.story.tempest.completed, 1)
    assert.equal(replay.story.tempest.pact, 0)
    assert.equal(JSON.parse(await raw()).ending, postgame.ending)
  })
  await run('roaming-pack', async ({ page, key, click, state, step, start, raw, preset, shot }) => {
    await preset(postgame)
    await start()
    await key('k')
    await click('read-22')
    await click('stormset')
    await key('Escape')
    await key('n')
    assert.equal(await page.locator('.map-pin.wild').count(), 4)
    await click('place-1')
    await shot('roaming-atlas')
    await click('walk-1')
    const at = await step(23000)
    assert.equal(at.story.area, 1)
    assert.equal(at.story.point, 'wild-1')
    assert.equal(at.mode, 'ready')
    await page.keyboard.down('s')
    await step(950)
    await page.keyboard.up('s')
    for (let i = 0; i < 20; i++) await step(50)
    await shot('roaming-camp')
    await key('r')
    await step(410)
    assert.equal((await state()).story.battle.kind, 'wild')
    await page.keyboard.down('j')
    for (let i = 0; i < 70 && (await state()).mode === 'fight'; i++) {
      await key(['1', '2', '3', '4', 'r', 'q'][i % 6])
      await step(650)
      if (i === 2) await shot('roaming-combat')
    }
    await page.keyboard.up('j')
    const won = await state()
    assert.equal(won.mode, 'ready')
    assert.equal(won.story.markers.filter(m => m.id.startsWith('wild-')).length, 3)
    const s = JSON.parse(await raw())
    assert.equal(s.stash[0].slot, 0)
    assert(s.stash[0].quality >= 3)
    assert.equal(s.ending, postgame.ending)
    assert.equal(s.wishes.join(','), postgame.wishes.join(','))
    await page.reload()
    assert.equal((await start()).story.markers.filter(m => m.id.startsWith('wild-')).length, 4)
    assert.equal(JSON.parse(await raw()).stash.length, s.stash.length)
  })
  await run('legacy-letters', async ({ page, key, click, state, step, start, raw, preset, shot }) => {
    const s = { ...postgame, v: 2, talents: postgame.talents.slice(0, 16) }
    for (const k of ['oaths', 'retell', 'survey', 'storms', 'wild']) delete s[k]
    await preset(s)
    await start()
    await key('l')
    const memories = await page.locator('.journal').textContent()
    assert.match(memories, /师妹，别问谁还记得我/)
    assert.doesNotMatch(memories, /师弟/)
    await click('retell')
    assert.equal((await step(25000)).story.point, 'main')
    await key('e')
    const x = await step(950)
    assert.equal(x.story.scene.speaker, '江小弦')
    await shot('storm-courier')
    await key('e', x.story.scene.pages)
    await page.reload()
    const again = await start()
    assert.equal(again.story.task, 'raid')
    assert.equal(again.story.retell[0], 2)
    assert.equal(again.story.step, 0)
    assert.equal(JSON.parse(await raw()).v, 5)
    assert.equal(JSON.parse(await raw()).ending, postgame.ending)
  })
  finale.ending = 0
  finale.clears[7] = 0
  finale.step = books[7].steps.length - 1
  await run(
    'long-intro',
    async ({ page, click, key, step, shot }) => {
      await page.addInitScript(() =>
        Object.defineProperty(window, 'localStorage', {
          get() {
            throw new DOMException('blocked')
          },
        })
      )
      await page.goto(url)
      await page.waitForSelector('#start-btn')
      await step(0)
      await click('play')
      await page.waitForSelector('#app.playing')
      await step(5100)
      await key('e', 2)
      await page.waitForTimeout(300)
      const visible = await page
        .locator('#message')
        .evaluate(e => getComputedStyle(e).visibility === 'visible' && +getComputedStyle(e).opacity > 0.8)
      await shot('delayed-warning')
      assert(visible, '存储警告在读完开场之前已经消失')
      assert.match(await page.locator('#message').innerText(), /无法读取/)
    },
    { viewport: { width: 390, height: 844 }, hasTouch: true, isMobile: true }
  )
  await run('safe-exit', async ({ page, preset, start, state, raw, reach, click, btn, key, shot }) => {
    await preset(finale)
    await start()
    await reach()
    const last = await raw()
    await page.evaluate(() => {
      const write = Storage.prototype.setItem
      Storage.prototype.setItem = function (k, v) {
        if (k === 'wenjian.guideng.v2') throw new DOMException('no space', 'QuotaExceededError')
        write.call(this, k, v)
      }
    })
    await click('interact')
    await click('skip')
    await click('reply-2')
    await click('skip')
    await click('continue')
    assert.equal((await state()).panel, 'result')
    assert.equal((await state()).story.ending, 3)
    const home = await btn('home').innerText()
    const offered = await btn('export').isVisible()
    await shot('unsaved-result')
    await click('home')
    const title = await page.locator('#start-btn').innerText()
    await page.setViewportSize({ width: 360, height: 640 })
    await page.waitForTimeout(270)
    await shot('unsaved-title')
    await click('volumes')
    await click('volume-1')
    await shot('exit-protection')
    const before = await state()
    assert.equal(
      before.slot,
      0,
      JSON.stringify({ home, offered, title, afterSwitch: before.slot, level: before.level })
    )
    assert.equal(before.panel, 'volumes')
    assert(!home.includes('存档') && offered)
    assert.match(title, /继续/)
    assert.equal(await raw(), last)
    const download = page.waitForEvent('download')
    await click('export')
    const data = parseProgress(readFileSync(await (await download).path(), 'utf8'))
    assert(data && data.ending === 3 && data.stash.length === finale.stash.length)
    await click('cancel')
    await click('close')
    await start()
    assert.equal((await state()).story.ending, 3)
    await key('Escape')
    await click('home')
    await click('volumes')
    await click('volume-0')
    await key('Escape')
    assert.equal((await state()).panel, 'volumes')
    await click('volume-1')
    await click('drop-progress')
    assert.equal((await state()).slot, 1)
    assert.equal(await raw(), last)
    const other = await start()
    assert.equal(other.hero.level, 1)
    assert.equal(other.story.ending, 0)
  })
  for (const [width, height] of [
    [390, 844],
    [844, 390],
  ]) {
    await run(
      'swipe-' + width,
      async ({ ctx, page, preset, start, btn, click, state, shot }) => {
        const full = trial(8, { side: true }).game.snapshot()
        full.stage = 0
        await preset(full)
        await start()
        await click('journal')
        const rail = page.locator('.journal aside'),
          el = btn('chapter-7')
        const client = await ctx.newCDPSession(page)
        const send = (type, touchPoints) => client.send('Input.dispatchTouchEvent', { type, touchPoints })
        const pos = async () =>
          rail.evaluate(e => ({ x: e.scrollLeft, remain: e.scrollWidth - e.scrollLeft - e.clientWidth }))
        const b = await rail.boundingBox()
        const y = b.y + b.height / 2
        const x = b.x + b.width * 0.78
        const onButton = await page.evaluate(
          ([x, y]) => document.elementFromPoint(x, y)?.closest('button')?.dataset.do,
          [x, y]
        )
        assert.match(onButton || '', /^chapter-/)
        for (let k = 0; k < 6 && (await pos()).remain > 2; k++) {
          await send('touchStart', [{ id: 1, x, y }])
          for (let n = 1; n <= 8; n++) {
            await send('touchMove', [{ id: 1, x: x - (b.width * 0.65 * n) / 8, y }])
            await page.waitForTimeout(14)
          }
          await send('touchEnd', [])
          await page.waitForTimeout(200)
          if (k === 0)
            assert((await pos()).x > 2, '横滑被拦截，起点 ' + onButton + '，位置 ' + JSON.stringify(await pos()))
        }
        assert((await pos()).remain <= 2)
        await el.tap()
        const selected = await rail.evaluate(e => {
          const box = e.getBoundingClientRect(),
            s = e.querySelector('.selected').getBoundingClientRect()
          return s.x >= box.x - 1 && s.right <= box.right + 1
        })
        assert(selected, '选中的章节不在视口内')
        await shot('swiped-' + width)
        await btn('recall').tap()
        assert((await state()).story.scene.memory)
      },
      { viewport: { width, height }, isMobile: true, hasTouch: true }
    )
  }
  for (const scenario of ['revisit-skill', 'fallen-skill', 'double-skill']) {
    const win = scenario !== 'fallen-skill',
      multiple = scenario === 'double-skill'
    await run(scenario, async ({ page, preset, start, click, step, key, raw, state, shot }) => {
      const s = trial(21, { stop: 1 }).game.snapshot()
      s.stage = 0
      // Three-level returning sword wielder with a chapter clear, as in old progress files.
      s.level = 3
      s.spellbook = [1, 2]
      s.talents.fill(0)
      s.exp = !win || multiple ? 160 : 0
      assert(parseProgress(JSON.stringify(s)))
      await preset(s)
      await start()
      await key('l')
      await click('track')
      assert.equal((await step(18500)).story.point, 'practice')
      await key('e')
      assert.equal((await state()).mode, 'fight')
      await page.keyboard.down('j')
      if (win) {
        for (let n = 0; n < 85 && (await state()).mode === 'fight'; n++) {
          await key(n % 2 ? '1' : '2')
          if (n % 7 === 5) await key('q')
          await step(660)
        }
      } else {
        for (let n = 0; n < 55 && (await state()).hero.level < 4; n++) await step(250)
        await page.keyboard.up('j')
        await step(130000)
      }
      await page.keyboard.up('j')
      const r = await state()
      assert.equal(r.mode, win ? 'clear' : 'fallen')
      assert(r.hero.level >= 4)
      await page.waitForTimeout(350)
      await shot(multiple ? 'double-discovery' : win ? 'revisit-discovery' : 'fallen-discovery')
      assert.equal(
        r.story.newSkill,
        '风卷残云',
        JSON.stringify({ panel: r.panel, mode: r.mode, level: r.hero.level, queue: r.story.unlocked })
      )
      assert.equal(r.panel, '')
      const before = await raw()
      await key('t')
      const hit = await step(2500)
      assert.equal(hit.trial.skill, 8)
      assert(hit.trial.hits > 0)
      await key('e')
      assert.equal((await state()).story.newSkill, '风卷残云')
      if (multiple) {
        assert.deepEqual(r.story.unlocked, [8, 16, 4])
        const control = page.locator('#script [data-do^="study-"]')
        const offered = await control.isVisible()
        await key('k')
        const x = await state()
        assert.equal(
          x.story.newSkill,
          '风卷残云',
          JSON.stringify({ offered, afterK: x.story.newSkill, panel: x.panel })
        )
        assert(!offered)
        await click('continue')
        assert.equal((await state()).story.newSkill, '回天雷环')
        await click('continue')
        assert.equal((await state()).story.newSkill, '冰莲绽华')
        await page.waitForTimeout(310)
        await shot('second-discovery')
        assert(await control.isVisible())
        await click('preview')
        assert.equal((await step(1400)).trial.skill, 4)
        await key('e')
        await key('k')
        assert.equal((await state()).panel, 'arts')
        assert.equal((await state()).selected, 4)
        await key('Escape')
      } else {
        await key('e')
        assert.equal((await state()).story.newSkill, '回天雷环')
        await key('e')
      }
      assert.equal((await state()).panel, 'result')
      assert.equal(before, await raw())
      if (win) await click('next')
      else await click('retry')
      const continued = await state()
      assert.equal(continued.stage, win ? 1 : 0)
      assert(continued.book.includes(8) && continued.book.includes(16))
      if (multiple) assert(continued.book.includes(4))
      assert.equal(continued.hero.level, r.hero.level)
      assert.equal(continued.story.newSkill, undefined)
    })
  }
  await run('drill', async ({ page, key, click, state, step, raw, shot, preset, start }) => {
    await preset(finale)
    await start()
    const initial = await raw()
    await key('k')
    for (const id of spellIds) {
      await click('read-' + id)
      await click('preview')
      const x = await step(id === 9 ? 1030 : id === 3 ? 590 : 725)
      assert.equal(x.panel, 'preview')
      assert.equal(x.trial.skill, id)
      if ([1, 12, 15, 3, 4, 16, 17, 18, 19, 20, 21, 22].includes(id)) await shot('try-' + id)
      const record = await step(5300)
      assert(record.trial.hits > 0, JSON.stringify(record.trial))
      if (id === 15) assert.equal(record.trial.hits, 24)
      await click('formation')
      const solo = await step(5800)
      assert(solo.trial.single && solo.trial.targets === 1)
      await key('Space')
      assert((await state()).trial.hits === 0)
      await key('Escape')
      assert.equal((await state()).panel, 'arts')
      assert.equal((await state()).selected, id)
      assert.equal(await raw(), initial)
    }
    await key('Escape')
    assert.equal((await state()).story.step, finale.step)
    assert.equal(await raw(), initial)
    assert.equal(await page.locator('#drill').isVisible(), false)
  })
  await run('new-skill', async ({ page, key, click, state, step, raw, shot, preset, start, reach }) => {
    let fox
    trial(21, {
      stop: 1,
      record(g) {
        if (!fox && g.save.step === 3) fox = structuredClone(g.snapshot())
      },
    })
    assert.equal(fox.kills, 6)
    await preset(fox)
    await start()
    await reach()
    await key('e', 3)
    await key('1')
    await key('e')
    const x = await step(450)
    assert.equal(x.story.newSkill, '流光剑雨')
    const initial = await raw()
    await page.waitForTimeout(270)
    await shot('memory')
    await key('t')
    await step(558)
    await shot('seven')
    assert.equal((await step(2500)).trial.hits, 7)
    await click('finish-drill')
    assert.equal((await state()).story.newSkill, '流光剑雨')
    await key('k')
    assert.equal((await state()).selected, 1)
    assert.equal(await raw(), initial)
    await click('train')
    assert.equal((await state()).hero.points, 0)
    await key('Escape')
    await key('1')
    assert((await step(100)).spells[1].cd > 2.7)
    await key('q')
    assert.equal((await state()).hero.potions, 2)
  })
  await run('map-chimes', async ({ preset, start, key, click, step, raw, state, shot }) => {
    const ch = trial(17, { stop: 1 }).game.snapshot()
    ch.step = books[1].steps.findIndex(q => q.type === 'bells')
    const q = books[1].steps[ch.step]
    ch.seals = 1
    await preset(ch)
    await start()
    for (const [k, n] of q.order.entries()) {
      if (k === 1) {
        await key('l')
        await click('side')
      }
      if (k === 2) {
        await key('l')
        await click('challenge')
      }
      await key('n')
      await click('place-' + q.at[0])
      await click('walk-' + q.at[0])
      const r = await step(5600)
      assert.equal(r.story.point, 'bell' + n)
      if (k === 2) await shot('map-chime')
      await key('e')
    }
    assert.equal((await state()).story.step, ch.step + 1)
    assert.equal(JSON.parse(await raw()).seals, 0)
  })
  await run('journal-travel', async ({ key, click, state, step, raw, preset, start, page, shot, reach }) => {
    const next = trial(19, { stop: 1 }).game.snapshot()
    await preset(next)
    await start()
    await key('v')
    await step(1300)
    await key('e', 4)
    assert.equal((await reach()).mode, 'fight')
    await key('l')
    await click('chapter-0')
    await click('enter-0')
    assert.equal((await state()).panel, 'map')
    assert(await page.locator('.ask').isVisible())
    await shot('confirm')
    await click('cancel')
    await key('Escape')
    assert.equal((await state()).mode, 'fight')
    await key('l')
    await click('chapter-0')
    await click('enter-0')
    await click('agree')
    const v = await state()
    assert.equal(v.stage, 0)
    assert(!v.story.active)
    assert.equal(JSON.parse(await raw()).step, 1)
    await key('l')
    await click('chapter-1')
    await click('enter-1')
    assert((await state()).story.active)
    assert.equal((await state()).story.step, 1)
  })
  for (const [width, height] of [
    [1366, 812],
    [844, 390],
    [390, 844],
    [667, 375],
    [360, 640],
    [320, 568],
  ]) {
    await run(
      'decision-' + width,
      async ({ page, key, btn, step, start, raw, reach, shot, preset, state }) => {
        const allow = width > 370
        const data = structuredClone(finale)
        if (!allow) data.wishes[0] = data.wishes[1] = data.wishes[2] = data.wishes[3] = data.wishes[4] = 0
        await preset(data)
        await start()
        await reach()
        const tap = async id => btn(id).tap()
        await tap('interact')
        await tap('skip')
        await step(300)
        const scene = (await state()).story.scene
        assert.equal(scene.choices.length, 3)
        await page.waitForTimeout(270)
        await shot('choices-' + width)
        assert.equal(await btn('reply-2').isDisabled(), !allow)
        const inBounds = await page.locator('.answers button,.cine-top,.script-paper').evaluateAll(els =>
          els
            .map(e => {
              const r = e.getBoundingClientRect()
              return r.x >= -1 && r.right <= innerWidth + 1 && r.y >= 0 && r.bottom <= innerHeight + 1
                ? null
                : [r.x, r.y, r.width, r.height]
            })
            .filter(Boolean)
        )
        assert.deepEqual(inBounds, [])
        await tap('leave-dialog')
        assert.equal((await state()).story.ending, 0)
        await tap('interact')
        await tap('skip')
        const pick = allow ? 2 : 0
        await tap('reply-' + pick)
        await key('e', 3)
        assert.equal((await state()).story.scene.painting, 'end' + (pick + 1))
        await page.waitForTimeout(265)
        await shot('ending-' + width)
        await tap('skip')
        await tap('continue')
        const done = JSON.parse(await raw())
        assert.equal(done.ending, pick + 1)
        assert.equal((await state()).panel, 'result')
        await tap('journal')
        await tap('recall')
        assert((await state()).story.scene.memory)
        await tap('skip')
        await tap('reply-1')
        await tap('skip')
        assert.match(await page.locator('#script .words p').innerText(), /师姐妹/)
        await page.waitForTimeout(260)
        await shot('ending-alt-' + width)
        await tap('continue')
        assert.deepEqual(JSON.parse(await raw()), done)
        assert.equal((await state()).panel, 'result')
        await page.reload()
        assert.equal(parseProgress(await raw())?.ending, pick + 1, '刷新后应仍可解析原结局')
        await start()
        assert.equal((await state()).story.ending, pick + 1)
      },
      { viewport: { width, height }, isMobile: width < 1000, hasTouch: true }
    )
  }
  await run(
    'reduced-motion',
    async ({ page, start, key, click, state, shot }) => {
      await page.goto(url)
      await page.waitForSelector('#start-btn')
      await page.evaluate(() => window.advanceTime(0))
      const pixels = () => page.locator('#game').evaluate(canvas => canvas.toDataURL('image/jpeg', 0.7))
      const title = await pixels()
      await start()
      assert((await pixels()) !== title)
      await key('Escape')
      await click('home')
      await page.waitForSelector('#start-btn')
      assert.equal((await state()).mode, 'title')
      await shot('home-reduced')
      assert((await pixels()) === title, 'resume must restore the cover even when rendering is suspended')
    },
    { reducedMotion: 'reduce' }
  )
} finally {
  writeFileSync(dir + '/report.json', JSON.stringify(report, null, 2))
  await browser.close()
}
for (const [key, list] of Object.entries(report))
  if (key !== 'passed' && list.length) {
    process.exitCode = 1
    console.log(key, list.length)
  }
