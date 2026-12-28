// Interact only with the shipped offline build. Use isolated saves and deterministic gear fixtures.
import { chromium } from 'playwright'
import { pathToFileURL } from 'node:url'
import { mkdirSync, writeFileSync } from 'node:fs'
import assert from 'node:assert/strict'
import { newSave, parseProgress, stages, displayGear } from './logic.mjs'
const url = pathToFileURL('dist/问剑山海-归灯.html').href
const browser = await chromium.launch({ channel: 'chrome', headless: true })
const dir = 'output/' + (process.env.REGALIA || 'regalia')
mkdirSync(dir, { recursive: true })
const report = { errors: [], network: [], results: [] }
const storage = 'wenjian.guideng.v2'
function fixture() {
  const s = newSave()
  s.stones = 5500
  const make = (slot, level, quality, plus) => ({
    uid: s.next++,
    slot,
    set: 4,
    level,
    quality,
    roll: 8,
    plus,
    affix: 0,
    lock: false,
  })
  s.items = [0, 1, 2, 3].map(i => make(i, 1, 1, 0))
  s.stash = [0, 1, 2, 3].map(i => make(i, 20, 4, 0))
  s.stash.push(make(1, 10, 2, 1), make(0, 99, 4, 10), make(1, 99, 4, 10), make(2, 99, 4, 10), make(3, 99, 4, 10))
  assert(parseProgress(JSON.stringify(s)))
  return s
}
async function check(width, height, touch, fresh = false, partial = false) {
  const ctx = await browser.newContext({
    viewport: { width, height },
    hasTouch: touch,
    offline: true,
    reducedMotion: width === 320 ? 'reduce' : 'no-preference',
  })
  const p = await ctx.newPage()
  p.setDefaultTimeout(6500)
  await p.clock.setFixedTime(1798350000000 + width)
  const name = width + 'x' + height + (partial ? '-partial' : '')
  p.on('pageerror', e => report.errors.push(name + ' ' + e.message.slice(0, 140)))
  p.on('console', m => m.type() === 'error' && report.errors.push(name + ' ' + m.text().slice(0, 148)))
  p.on('request', r => /^https?:/.test(r.url()) && report.network.push(r.url().slice(0, 128)))
  const tick = (ms = 0) =>
    p.evaluate(ms => {
      window.advanceTime(ms)
      return JSON.parse(window.render_game_to_text())
    }, ms)
  const key = k => p.keyboard.press(k)
  const click = s => (touch ? p.locator(s).first().tap() : p.locator(s).first().click())
  const act = k => click('[data-do="' + k + '"]:visible')
  const close = () => (touch ? act('close') : key('Escape'))
  const bag = () => (touch ? act('bag') : key('b'))
  const read = () => p.evaluate(name => localStorage.getItem(name), storage)
  const snap = name2 => p.screenshot({ path: dir + '/' + name + '-' + name2 + '.jpg', quality: 94 })
  const checkBag = async () => {
    const labels = p.locator('.storage .item small')
    assert.equal(await labels.count(), 13)
    const invalid = await labels.evaluateAll(rows =>
      rows
        .filter(label => {
          if (label.scrollWidth > label.clientWidth + 1 || label.scrollHeight > label.clientHeight + 1) return true
          const text = document.createRange()
          text.selectNodeContents(label)
          const r = text.getBoundingClientRect()
          return !r.width || r.width > label.clientWidth + 1 || !label.closest('button').offsetWidth
        })
        .map(label => label.textContent)
    )
    assert.deepEqual(invalid, [])
  }
  const fit = async () => {
    const failed = await p.evaluate(() => {
      const view = document.querySelector('#paddock')
      const notes = [
        ...document.querySelectorAll(
          '.mirror button,.mirror h3,.mirror article,.mirror .wearing,.mirror nav,.mirror header,.mirror .motions'
        ),
      ]
        .filter(el => {
          const r = el.getBoundingClientRect()
          if (!r.width || !r.height) return false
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
        .map(el => el.dataset.do || el.tagName + ':' + el.textContent.slice(0, 45))
      const toast = document.querySelector('#message:empty')
      if (toast && getComputedStyle(toast).visibility !== 'hidden') notes.push('empty toast')
      if (!view || view.clientHeight < 140) notes.push('viewport')
      return notes
    })
    assert.deepEqual(failed, [])
  }
  const enter = async () => {
    await p.goto(url)
    await p.waitForSelector('#start-btn')
    await tick()
    await click('#start-btn')
    await p.waitForSelector('#app.playing')
    let s = await tick(50)
    for (let i = 0; i < (s.story.scene?.pages || 0); i++) await click('#script [data-do=continue]')
    return tick(100)
  }
  try {
    const s = fixture()
    if (partial) {
      s.items = [s.items[0], null, null, null]
      s.stash = [{ ...s.stash[2], set: 0 }]
      assert(parseProgress(JSON.stringify(s)))
    }
    let seed
    if (!fresh)
      seed = await p.addInitScript(
        ([key, raw]) => {
          if (!localStorage.getItem(key)) localStorage.setItem(key, raw)
        },
        [storage, JSON.stringify(s)]
      )
    const start = await enter()
    await seed?.dispose()
    assert.equal(start.hero.level, 1)
    const original = await read()
    assert.deepEqual(start.glory, displayGear(fresh ? newSave().items : s.items))
    await bag()
    if (partial) {
      // A trial for an empty ring slot must not display the sword's stats.
      await act('mirror')
      await act('tab-0')
      assert.match(await p.locator('.mirror .garment-grade').innerText(), /灵戒.*空位/)
      await snap('ring-vacant')
      await close()
      // Empty filter, no item selected, but the character is wearing a sword.
      await act('sort-5')
      await act('mirror')
      const summary = await tick(125)
      assert.equal(summary.mirror.view, '身上')
      assert.deepEqual(summary.mirror.gear, start.glory)
      await snap('no-selection')
      assert.match(await p.locator('.mirror .garment-grade').innerText(), /仙剑/)
      assert.equal(await p.locator('.mirror .studied').count(), 1)
      assert(await p.locator('.mirror [data-do="tab-1"]').isDisabled())
      await fit()
      await close()
      await close()
      assert.equal(await read(), original)
      report.results.push({ width, height, touch, partial })
      return
    }
    await snap('bag')
    if (!fresh) await checkBag()
    await act('mirror')
    let st = await tick(128)
    assert.equal(st.panel, 'mirror')
    assert.equal(st.mirror.view, fresh ? '图鉴' : '试穿')
    if (!fresh) {
      assert.equal(st.mirror.gear[0].level, 20)
      assert.deepEqual(st.mirror.gear.slice(1), start.glory.slice(1))
      await snap('try')
      await fit()
      if (!touch) await key('ArrowLeft')
      else await act('tab-0')
      st = await tick()
      assert.equal(st.mirror.view, '身上')
      assert.deepEqual(st.mirror.gear, start.glory)
      await snap('worn')
      await fit()
      await act('tab-2')
    }
    await act('grade-4')
    await act('shine-10')
    for (const [n, tier] of stages.entries()) {
      await act('tier-' + n)
      st = await tick(387)
      assert(
        st.mirror.gear.every(v => v.stage === tier.name && v.level === tier.level && v.plus === 10 && v.quality === 4)
      )
      if (n === 5 || n === 9 || (!touch && n === 0)) await snap('lv' + tier.level)
    }
    await fit()
    const before = st.mirror.angle
    const rect = await p.locator('#paddock').boundingBox()
    await p.mouse.move(rect.x + 0.15 * rect.width, rect.y + 0.43 * rect.height)
    await p.mouse.down()
    await p.mouse.move(rect.x + 0.8 * rect.width, rect.y + 0.46 * rect.height, { steps: 8 })
    await p.mouse.up()
    assert.notEqual((await tick()).mirror.angle, before)
    for (const [k, pose] of ['驻足', '疾行', '挥剑'].entries()) {
      await act('stance-' + k)
      await act('reverse')
      st = await tick(213)
      assert.equal(st.mirror.pose, pose)
    }
    for (let n = 0; n < 5; n++) {
      await act('collection-' + n)
      await act('grade-' + n)
      assert((await tick(60)).mirror.gear.every(v => v.set === n && v.quality === n))
    }
    assert.equal(st.hero.power, start.hero.power)
    assert.equal(st.elapsed, start.elapsed)
    assert.deepEqual(st.glory, start.glory)
    assert.equal(await read(), original)
    await close()
    assert.equal((await tick()).panel, 'bag')
    await close()
    assert.equal((await tick()).panel, '')
    if (fresh) {
      assert.equal(await read(), original)
      report.results.push({ width, height, touch, fresh })
      return
    }

    await bag()
    const expected = [...s.items]
    let power = start.hero.power
    for (const it of s.stash.slice(0, 4)) {
      await act('inspect-' + it.uid)
      await click('.fit-item')
      st = await tick(250)
      assert.equal(st.mirror.view, '试穿')
      assert.deepEqual(st.glory, displayGear(expected))
      expected[it.slot] = it
      assert.deepEqual(st.mirror.gear, displayGear(expected))
      assert.equal(st.hero.power, power)
      await fit()
      const target = Number((await p.locator('.mirror .strength b').innerText()).replace(/\D/g, ''))
      await act('mirrorwear')
      st = await tick()
      assert.equal(st.panel, 'bag')
      assert.deepEqual(st.glory, displayGear(expected))
      assert.equal(st.hero.power, target)
      assert(target > power)
      power = target
    }
    await act('inspect-' + expected[0].uid)
    await act('refine')
    expected[0].plus++
    st = await tick()
    assert.deepEqual(st.glory, displayGear(expected))
    await act('mirror')
    const worn = await tick(250)
    assert.equal(worn.mirror.view, '身上')
    assert.deepEqual(worn.mirror.gear, st.glory)
    await fit()
    await snap('equipped')
    await close()
    await close()
    await tick(1200)
    await snap('world')
    const stable = () => (touch ? click('#stable-btn') : key('c'))
    const flight = () => (touch ? click('#fly-btn') : key('Shift'))
    await stable()
    await act('look-0')
    await act('saddle')
    await tick(290)
    await flight()
    st = await tick(500)
    assert(st.world.flying && st.mount.riding && st.mount.id === 0)
    assert.deepEqual(st.glory, displayGear(expected))
    await bag()
    await act('best')
    await checkBag()
    await snap('best')
    const best = displayGear(s.stash.slice(-4))
    assert.deepEqual((await tick()).glory, best)
    await act('mirror')
    await act('tab-0')
    st = await tick(180)
    assert.deepEqual(st.mirror.gear, best)
    assert(st.mount.riding)
    await fit()
    await close()
    await close()
    await tick(500)
    await snap('mounted')
    await stable()
    await act('look-4')
    await act('pose-2')
    if (!(await tick()).stable.rider) await act('rider')
    st = await tick(500)
    assert(st.stable.rider && st.stable.pose === '腾空')
    await snap('dragon')
    await close()
    const old = parseProgress(await read())
    assert.deepEqual(displayGear(old.items), best)
    const restored = await enter()
    assert.deepEqual(restored.glory, best)
    assert(restored.world.flying && restored.mount.riding && restored.mount.id === 0)
    await stable()
    await act('saddle')
    st = await tick(370)
    assert(st.world.flying && !st.mount.riding)
    await snap('sky')
    await flight()
    await tick(400)
    await bag()
    for (const it of s.items) {
      await act('inspect-' + it.uid)
      await act('equip')
    }
    await close()
    st = await tick(1250)
    assert.deepEqual(st.glory, start.glory)
    assert.deepEqual(displayGear(parseProgress(await read()).items), start.glory)
    await snap('reverted')
    report.results.push({
      width,
      height,
      touch,
      fresh,
      trialPower: power,
      restored: restored.glory[1],
      mount: restored.mount.name,
    })
  } catch (e) {
    await snap('failed').catch(() => {})
    console.error(name, (await tick().catch(() => ({}))).panel)
    throw e
  } finally {
    await ctx.close()
  }
}
try {
  for (const args of [
    [1280, 720, false, false, true],
    [320, 568, true, false, true],
    [1280, 720, false, true],
    [1440, 900, false],
    [390, 844, true],
    [320, 568, true],
    [844, 390, true],
    [568, 320, true],
  ])
    await check(...args)
  assert.deepEqual(report.errors, [])
  assert.deepEqual(report.network, [])
  console.log(JSON.stringify(report))
} finally {
  writeFileSync(dir + '/report.json', JSON.stringify(report, null, 2))
  await browser.close()
}
