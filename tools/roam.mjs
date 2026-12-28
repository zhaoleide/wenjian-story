// Offline smoke run for the open world, using only the controls a player has.
import { strict as assert } from 'node:assert'
import { chromium } from 'playwright'
import { pathToFileURL } from 'node:url'
import { mkdirSync, writeFileSync } from 'node:fs'
import { parseProgress, places, district } from './logic.mjs'
const url = pathToFileURL('dist/问剑山海-归灯.html').href
const dir = 'output/' + (process.env.ROAM || 'roam')
mkdirSync(dir, { recursive: true })
const browser = await chromium.launch({ channel: 'chrome', headless: true })
const report = { errors: [], network: [], tests: [], visits: [] }
async function play(width, height) {
  const ctx = await browser.newContext({ viewport: { width, height }, offline: true, hasTouch: width < 1000 })
  const page = await ctx.newPage()
  page.setDefaultTimeout(8000)
  page.on('pageerror', e => report.errors.push(e.message.slice(0, 280)))
  page.on('console', m => {
    if (m.type() === 'error') report.errors.push(m.text().slice(0, 280))
  })
  page.on('request', r => {
    if (/^https?:/.test(r.url())) report.network.push(r.url().slice(0, 190))
  })
  const key = k => page.keyboard.press(k)
  const btn = k => page.locator('[data-do="' + k + '"]:visible').last()
  const click = k => (width < 1000 ? btn(k).tap() : btn(k).click())
  const tick = (ms = 0) =>
    page.evaluate(t => {
      window.advanceTime(t)
      return JSON.parse(window.render_game_to_text())
    }, ms)
  const shot = label => page.screenshot({ path: dir + '/' + width + '-' + label + '.jpg', quality: 93 })
  const hold = async (k, ms) => {
    await page.keyboard.down(k)
    const s = await tick(ms)
    await page.keyboard.up(k)
    return s
  }
  const read = async () => {
    const v = parseProgress(await page.evaluate(() => localStorage.getItem('wenjian.guideng.v2')))
    assert(v)
    return v
  }
  async function start() {
    await page.goto(url)
    await page.waitForSelector('#start-btn')
    await tick()
    await click('play')
    await page.waitForSelector('#app.playing')
    const st = await tick(20)
    if (st.story.scene) for (let n = 0; n < st.story.scene.pages; n++) await click('continue')
    return tick(160)
  }
  const open = async () => {
    if (width >= 1000) await key('g')
    else await click('world')
    assert.equal((await tick()).panel, 'world')
    const layout = await page
      .locator('.roam-layout')
      .evaluate(el => ({ overflow: el.parentElement.scrollWidth - el.parentElement.clientWidth }))
    assert(layout.overflow < 3)
  }
  const select = async id => {
    await open()
    await click('province-' + places[id].zone)
    await click('spot-' + id)
    assert((await page.locator('.region-ink strong').textContent()) === places[id].name)
  }
  const travel = async (id, warp = false) => {
    await select(id)
    if (id === 1) await shot('first-marker')
    await click(warp ? 'warp' : 'soar')
    let st = await tick(50)
    if (!warp) {
      assert(st.world.flying && st.story.guide)
      const d = Math.hypot(st.world.x - places[id].x, st.world.z - places[id].z)
      st = await tick((d / 21) * 1000 + 420)
    }
    assert(!st.world.flying && !st.story.guide)
    assert(Math.hypot(st.world.x - places[id].x, st.world.z - places[id].z) < 1.8)
    assert.equal(st.stage, 0)
    assert.equal(st.story.step, 0)
    return st
  }
  try {
    let s = await start()
    assert.equal(s.hero.level, 1)
    assert(!s.world.combat && s.enemies.length > 0 && s.world.shelter)
    await shot('village')
    await open()
    await shot('continent')
    await click('close')
    if (width < 1000) {
      await click('ride')
      s = await tick(330)
      assert(s.world.flying)
      await click('ride')
      assert(!(await tick()).world.flying)
      await select(1)
      await click('pin')
      s = await tick(70)
      assert(!s.story.guide && !s.world.flying && s.world.pin.label === places[1].name)
      await shot('pointer')
      await click('fly-pin')
      s = await tick(3550)
      assert(!s.world.pin && !s.story.guide && !s.world.flying)
      assert.equal(s.world.home, 1)
      await shot('stone')
      await travel(0, true)
      report.tests.push('触屏与布局 ' + width + '×' + height)
      return
    }
    await select(5)
    await click('pin')
    s = await tick(230)
    assert.equal(s.world.pin.label, places[5].name)
    assert(!s.world.flying && !s.story.guide)
    await shot('pointer')
    s = await hold('d', 2210)
    assert(s.world.combat && s.mode === 'ready')
    assert(s.enemies.filter(e => e.roaming?.state === 'chase').length === 18)
    await shot('engage')
    await key('Shift')
    assert(!(await tick()).world.flying)
    await open()
    await click('province-0')
    await click('spot-1')
    assert(await btn('soar').isDisabled())
    await click('close')
    await key('2')
    s = await hold('j', 11100)
    assert(!s.world.combat && s.kills === 18 && s.hero.xp > 0 && s.bag >= 1)
    s = await tick(890)
    await shot('loot')
    assert(s.world.pin.label === places[5].name && (await btn('fly-pin').isVisible()))
    await key('v')
    s = await tick()
    assert(!s.world.pin && !s.story.guide)
    report.tests.push('地标标记、自由走位、战后继续显示距离、取消标记')
    await key('b')
    await click('best')
    await key('Escape')
    const save = await read()
    assert(save.items.some(Boolean))
    assert(save.wild.cooling.some(row => row[1] === (1 << 18) - 1))
    s = await start()
    assert(s.items.some(Boolean))
    assert(s.hero.xp === save.exp && Math.hypot(s.world.x - save.wild.pos[0], s.world.z - save.wild.pos[1]) < 0.2)
    report.tests.push('一级步行、清怪、获得首件装备和原地续玩')
    s = await travel(1)
    assert(s.world.sites[1] && s.world.shelter && s.world.home === 1)
    await shot('sanctuary')
    s = await travel(9)
    assert(s.world.sites[9])
    const cache = await read()
    assert.equal(cache.wild.visits[9], 1)
    assert.equal(cache.next, save.next + 1)
    s = await start()
    assert(s.world.sites[9])
    assert.equal((await read()).next, cache.next)
    await travel(1, true)
    report.tests.push('石碑点亮、秘藏、重读去重和传送')
    await open()
    await click('province-8')
    const board = await page.locator('#wild-board').boundingBox()
    await page.mouse.click(board.x + board.width * 0.19, board.y + board.height * 0.36)
    assert(await page.locator('.own-mark').isVisible())
    await shot('custom')
    await click('soar')
    s = await tick(20900)
    assert(s.world.flying && s.story.guide && s.world.zone === 8)
    const aerial = await hold('w', 650)
    assert(aerial.world.flying && !aerial.story.guide)
    await shot('frontier')
    await key('Escape')
    await click('home')
    s = await start()
    assert(s.world.flying && !s.story.guide)
    assert(Math.hypot(s.world.x - aerial.world.x, s.world.z - aerial.world.z) < 0.2)
    assert.equal(s.hero.hp, s.hero.max)
    report.tests.push('自选落点、跨界、途中接手、空中续玩')
    for (const zone of [8, 4, 3, 1, 2, 7, 6, 5, 0]) {
      s = await travel(zone * 15)
      assert.equal(s.world.zone, zone)
      assert.equal(s.world.home, zone * 15)
      assert(!s.world.combat && s.world.shelter)
      assert(s.enemies.length > 0)
      report.visits.push([s.world.name, s.enemies.length])
      if (zone === 2 || zone === 8) await shot('town-' + zone)
    }
    report.tests.push('一级连续飞到全部九域，遇到当地怪群，主线未推进')
    await key('Shift')
    s = await hold('d', ((230 - s.world.x) * 1000) / 21)
    assert.equal(s.world.zone, 1)
    assert.notEqual(s.world.zone, district(s.world.x, s.world.z))
    await open()
    await page.getByRole('button', { name: '我的位置' }).click()
    assert(await page.locator('#here-now').isVisible())
    await shot('edge')
    await click('close')
    report.tests.push('地貌交界处用“我的位置”定位到人物所在的图幅')
    await travel(1, true)
    s = await travel(124)
    assert(s.world.combat)
    assert(s.enemies.some(m => m.roaming.lord && m.name === '紫霄雷龙'))
    assert(await page.locator('#boss').isVisible())
    assert(await page.locator('#threat-line.risk').isVisible())
    await shot('dragon')
    s = await tick(36000)
    assert.equal(s.mode, 'fallen')
    assert((await page.locator('.panel .story').textContent()).includes('此战建议'))
    await shot('recover')
    assert((await btn('retry').textContent()).includes('青梧坡'))
    await click('retry')
    s = await tick(300)
    assert(s.world.shelter && s.world.home === 1 && !s.world.combat)
    assert.equal(s.hero.hp, s.hero.max)
    assert.equal(s.story.step, 0)
    assert.equal((await read()).next, cache.next)
    report.tests.push('妖王交战、死亡、回到最近落脚点并保留装备进度')
    await key('v')
    s = await tick(5400)
    assert(!s.world.flying && !s.world.combat)
    assert.equal(s.story.point, 'main')
    await key('e')
    s = await tick(400)
    assert.equal(s.story.scene.speaker, '唐梨')
    report.tests.push('远距离一键归队、进入原剧情')
  } catch (e) {
    await shot('failure').catch(() => {})
    writeFileSync(dir + '/last-' + width + '.json', JSON.stringify(await tick(), null, 2))
    throw e
  } finally {
    await ctx.close()
  }
}
try {
  for (const [w, h] of [
    [1440, 810],
    [390, 844],
    [844, 390],
    [320, 568],
  ])
    await play(w, h)
  assert.deepEqual(report.errors, [])
  assert.deepEqual(report.network, [])
  report.ok = true
} finally {
  writeFileSync(dir + '/report.json', JSON.stringify(report, null, 2))
  console.log(JSON.stringify(report))
  await browser.close()
}
