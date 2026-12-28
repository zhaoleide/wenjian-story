// Earn the gear used to clear three packs with one spell, starting from an empty save.
import assert from 'node:assert/strict'
import { pathToFileURL } from 'node:url'
import { mkdirSync, writeFileSync } from 'node:fs'
import { chromium } from 'playwright'
import { parseProgress } from './logic.mjs'

const dir = 'output/' + (process.env.SWARM || 'swarm')
mkdirSync(dir, { recursive: true })
const url = pathToFileURL('dist/问剑山海-归灯.html').href
const browser = await chromium.launch({ channel: 'chrome', headless: true })
const report = { errors: [], network: [], results: [] }
async function run(width, height, method) {
  const touch = method !== 'keyboard'
  const page = await browser.newPage({
    viewport: { width, height },
    offline: true,
    hasTouch: touch,
    reducedMotion: width === 320 ? 'reduce' : 'no-preference',
  })
  page.on('pageerror', e => report.errors.push(e.message.slice(0, 220)))
  page.on('console', m => {
    if (m.type() === 'error') report.errors.push(m.text().slice(0, 240))
  })
  page.on('request', r => {
    if (/^https?:/.test(r.url())) report.network.push(r.url().slice(0, 180))
  })
  page.setDefaultTimeout(7000)
  const tick = (ms = 0) =>
    page.evaluate(t => {
      window.advanceTime(t)
      return JSON.parse(window.render_game_to_text())
    }, ms)
  const snap = label => page.screenshot({ path: dir + '/' + width + '-' + label + '.jpg', quality: 93 })
  const read = async () => parseProgress(await page.evaluate(() => localStorage.getItem('wenjian.guideng.v2')))
  const click = async selector =>
    touch ? page.locator(selector).last().tap() : page.locator(selector).last().click()
  const enter = async () => {
    await page.goto(url)
    await page.waitForSelector('#start-btn')
    await tick()
    await click('#start-btn')
    await page.waitForSelector('#app.playing')
    const s = await tick(20)
    for (let i = 0; i < (s.story.scene?.pages || 0); i++) await click('#script [data-do=continue]')
    return tick(150)
  }
  // Start from a fresh slot. The fixed clock makes loot rolls reproducible on each device.
  await page.clock.setFixedTime(1798330000000 + width)
  const act = k => click('#screen [data-do="' + k + '"]:visible')
  const map = () => (touch ? click('.radar') : page.keyboard.press('g'))
  const close = () => (touch ? act('close') : page.keyboard.press('Escape'))
  const device = touch ? await page.context().newCDPSession(page) : null
  const holdJ = async ms => {
    if (!touch) await page.keyboard.down('j')
    else {
      const { x, y, width, height } = await page.locator('#belt [data-do=cast-0]').boundingBox()
      await device.send('Input.dispatchTouchEvent', {
        type: 'touchStart',
        touchPoints: [{ x: x + width / 2, y: y + height / 2, id: 1 }],
      })
    }
    const st = await tick(ms)
    if (!touch) await page.keyboard.up('j')
    else await device.send('Input.dispatchTouchEvent', { type: 'touchEnd', touchPoints: [] })
    return st
  }
  const strike = async id => {
    if (touch) await click('#belt [data-do=cast-' + id + ']')
    else await page.keyboard.press(id === 7 ? 'q' : String(id))
  }
  const discoveries = []
  async function afterBattle() {
    let st = await tick(1700)
    while (st.story.newSkill) {
      discoveries.push(st.story.newSkill)
      await click('#script [data-do=continue]')
      st = await tick(1650)
    }
    if (st.drops.length) st = await tick(1280)
    if (await page.locator('#gear-offer').isVisible()) {
      const gain = Number((await page.locator('#gear-gain').innerText()).split('+')[1])
      assert(gain > 0)
      if (st.kills === 18) await snap('offer')
      await click('#gear-offer')
      assert((await page.locator('#screen [data-do=best]').innerText()).includes('+' + gain))
      if (st.kills === 18) await snap('bag')
      await act('best')
      await close()
      const power = st.hero.power
      st = await tick(200)
      assert.equal(st.hero.power, power + gain)
      assert(!(await page.locator('#gear-offer').isVisible()))
    }
    return st
  }
  async function approach() {
    await act('soar')
    let st = await tick(80)
    assert(st.story.guide && st.world.flying)
    for (let i = 0; i < 32 && st.story.guide; i++) st = await tick(230)
    assert(!st.world.flying && !st.story.guide)
    return tick(450)
  }
  async function equipAndTrain() {
    const gates = []
    let first
    for (let i = 0; i < 4; i++) {
      await map()
      if (i === 0) {
        await act('province-0')
        await act('spot-5')
        assert(await page.locator('.hunt-rating.risk').isVisible())
        await snap('risk')
        await act('overview')
      }
      await act('recommend')
      if (i === 0) {
        const target = await page.locator('.region-ink strong').textContent()
        await act('recommend')
        assert.notEqual(await page.locator('.region-ink strong').textContent(), target)
        await act('overview')
        await act('recommend')
        await snap('recommend')
      }
      const title = await page.locator('.region-ink strong').textContent()
      assert(title.startsWith('照水镇') && !gates.includes(title), title)
      gates.push(title)
      assert((await page.locator('.hunt-rating').textContent()).includes('270'))
      let st = await approach()
      assert.equal(st.world.crowd, 18)
      assert(st.world.borrowed)
      assert(await page.locator('#threat-line').isVisible())
      if (!i) await snap('first')
      if (method === 'prompt') await click('#lightning-call')
      else await strike(2)
      st = await tick(550)
      if (!i) {
        first = st.kills
        assert(first < 18 && st.world.combat && st.world.surge.skill === 2)
        await snap('borrow')
      }
      if (st.world.combat && st.hero.level > 1) await strike(1)
      for (let t = 0; t < 20 && st.world.combat; t++) {
        assert.notEqual(st.mode, 'fallen')
        if (st.hero.hp < st.hero.max * 0.5 && st.hero.potions) await strike(7)
        st = await holdJ(840)
      }
      assert.equal(st.kills, (i + 1) * 18)
      assert(!st.world.combat)
      assert.equal((await read()).wild.cooling.filter(row => row[1] === (1 << 18) - 1).length, i + 1)
      st = await afterBattle()
      assert.equal(st.hero.level, [1, 2, 2, 3][i])
      assert(st.items.filter(Boolean).length >= Math.min(4, i + 2))
      await tick(3200)
    }
    assert.deepEqual(discoveries, ['流光剑雨', '紫霄神雷'])
    if (touch) await click('.menu [data-do=arts]')
    else await page.keyboard.press('k')
    await act('read-2')
    await act('train')
    await act('train')
    await close()
    await tick(120)
    const save = await read()
    assert.equal(save.talents[2], 2)
    assert.equal(save.kills, 72)
    assert(save.items.every(it => it && it.quality <= 2))
    return { gates, first, gateKills: save.kills }
  }
  try {
    const start = await enter()
    assert(start.world.shelter && !start.world.borrowed)
    assert.deepEqual(start.book, [])
    const earned = await equipAndTrain()
    await map()
    await act('province-0')
    await act('spot-5')
    await snap('den')
    let st = await approach()
    assert.equal(st.world.threat.level, 3)
    assert(!st.world.borrowed && st.world.crowd >= 30)
    await strike(2)
    st = await tick(520)
    assert(st.world.surge?.kills >= 18 && st.world.combat)
    await snap('captain')
    for (let i = 0; i < 30 && st.world.combat; i++) {
      assert.notEqual(st.mode, 'fallen')
      const can = id => st.spells.some(sk => sk.id === id && !sk.cd && sk.cost <= st.hero.mp)
      if (st.hero.hp < st.hero.max * 0.56 && st.hero.potions && can(7)) await strike(7)
      if (can(2)) await strike(2)
      else if (can(1)) await strike(1)
      st = await holdJ(660)
    }
    assert(st.world.sites[5] && !st.world.combat)
    st = await afterBattle()
    const equipped = await read()
    assert([...equipped.items, ...equipped.stash].some(it => it.slot === 0 && it.quality >= 3 && it.set === 0))
    assert(st.hero.level >= 3 && equipped.items[0].quality >= 3)
    if (touch) await click('.menu [data-do=bag]')
    else await page.keyboard.press('b')
    await act('inspect-' + equipped.items[0].uid)
    await act('refine')
    await snap('blade')
    await close()
    const beforeRefine = st.hero.attack
    st = await tick(220)
    assert(st.hero.attack > beforeRefine && st.hero.power > start.hero.power)
    assert.equal((await read()).items[0].plus, 1)
    await map()
    await act('province-0')
    await act('spot-0')
    await act('warp')
    await tick(38000)
    const baseline = await read()
    assert(baseline.kills > 72 && baseline.step === 0)
    const town = await enter()
    assert.equal(town.hero.power, st.hero.power)
    assert(town.world.shelter && !town.world.borrowed)
    if (touch) {
      const x = Math.floor(width * 0.18),
        y = Math.floor(height * 0.56)
      const drag = (type, offset) =>
        device.send('Input.dispatchTouchEvent', {
          type,
          touchPoints: offset === null ? [] : [{ x: x + offset, y: y + offset, id: 1 }],
        })
      await drag('touchStart', 0)
      await drag('touchMove', 48)
      await tick(3000)
      await drag('touchEnd', null)
      await device.detach()
    } else {
      await page.keyboard.down('s')
      await page.keyboard.down('d')
      await tick(3000)
      await page.keyboard.up('d')
      await page.keyboard.up('s')
    }
    const before = await tick(1850)
    assert.equal(before.hero.level, town.hero.level)
    assert(!before.world.borrowed && before.world.threat.packs === 3)
    const incoming = before.enemies.filter(e => e.roaming.state === 'chase')
    assert.equal(incoming.length, 58)
    assert.equal(new Set(incoming.map(e => e.roaming.id)).size, 3)
    assert.equal(before.world.crowd, 58)
    assert.deepEqual((await read()).spellbook, baseline.spellbook)
    await snap('encircled')
    const actionable = await page.evaluate(() => {
      return ['#lightning-call', '#belt .primed'].every(sel => {
        const button = document.querySelector(sel)
        const r = button.getBoundingClientRect()
        return (
          r.width > 0 &&
          r.left >= 0 &&
          r.right <= innerWidth &&
          button.contains(document.elementFromPoint(r.x + r.width / 2, r.y + r.height / 2))
        )
      })
    })
    assert(actionable)
    if (method === 'keyboard') await page.keyboard.press('2')
    else await click(method === 'prompt' ? '#lightning-call' : '#belt .primed')
    const impact = await tick(335)
    assert(impact.kills > 0 && impact.kills < 58)
    await snap('strike')
    const done = await tick(350)
    assert.equal(done.kills, 58)
    assert.equal(done.world.surge.kills, 58)
    assert.equal(done.world.surge.skill, 2)
    assert(!done.world.combat && !done.world.borrowed)
    assert(!done.story.newSkill)
    assert.deepEqual(done.book.slice(0, 2), [1, 2])
    assert(await page.locator('#storm-count').isVisible())
    assert.equal(await page.locator('#storm-total').innerText(), '58')
    await snap('clear')
    const save = await read()
    assert.equal(save.kills, baseline.kills + 58)
    assert.equal(save.wild.cooling.filter(row => !baseline.wild.cooling.some(x => x[0] === row[0])).length, 3)
    assert(save.stash.length > 0 && save.stones > 0)
    assert.equal(save.step, 0)
    assert.equal(save.v, 5)
    let next = await tick(2000)
    assert(next.hero.level >= 4)
    while (next.story.newSkill) {
      await click('#script [data-do=continue]')
      next = await tick(200)
    }
    await tick(3400)
    const back = await enter()
    assert.equal(back.hero.level, save.level)
    assert.equal(back.story.step, 0)
    assert.equal(back.bag, save.stash.length)
    assert.equal((await read()).kills, save.kills)
    assert(!back.world.borrowed && !back.world.surge)
    assert.deepEqual(back.book, save.spellbook)
    await tick(2600)
    await page.keyboard.press('2')
    const idle = await tick(720)
    assert.equal(idle.kills, 0)
    assert(!idle.world.surge && !idle.world.combat)
    assert.deepEqual((await read()).wild.visits, save.wild.visits)
    report.results.push({
      width,
      height,
      method,
      ...earned,
      power: before.hero.power,
      chasers: incoming.length,
      kills: done.kills,
      level: back.hero.level,
      gear: back.bag,
    })
  } catch (e) {
    await snap('failed').catch(() => {})
    throw e
  } finally {
    await page.close()
  }
}
try {
  for (const row of [
    [1440, 810, 'keyboard'],
    [390, 844, 'prompt'],
    [844, 390, 'belt'],
    [320, 568, 'prompt'],
  ])
    await run(...row)
  assert.deepEqual(report.errors, [])
  assert.deepEqual(report.network, [])
  report.ok = true
} finally {
  writeFileSync(dir + '/report.json', JSON.stringify(report, null, 2))
  console.log(JSON.stringify(report))
  await browser.close()
}
