// The same offline file is used on Pages and for downloads. Exercise both
// choices in one live session as well as on reload. Seed one pre-v5 save.
import { chromium } from 'playwright'
import { pathToFileURL } from 'node:url'
import { mkdirSync, writeFileSync } from 'node:fs'
import assert from 'node:assert/strict'
import { newSave, learned, parseProgress, displayGear } from './logic.mjs'

const url = pathToFileURL('dist/问剑山海-归灯.html').href
const dir = 'output/heroine'
mkdirSync(dir, { recursive: true })
const report = { errors: [], network: [], results: [] }
const browser = await chromium.launch({ channel: 'chrome', headless: true })
function oldSlot() {
  const s = newSave()
  s.v = 3
  delete s.wild
  s.level = 19
  s.step = 1
  s.stones = 413
  s.kills = 85
  s.spellbook = learned(s.level).slice(0, 5)
  s.items = s.items.map((_, slot) => ({
    slot,
    set: 2,
    level: 16,
    quality: 3,
    plus: 5,
    uid: s.next++,
    roll: 7,
    affix: 0,
    lock: false,
  }))
  s.stash = [{ ...s.items[0], uid: s.next++, set: 1, lock: true }]
  assert(parseProgress(JSON.stringify(s)))
  return s
}
async function check(width, height, touch = false, first = 'jianxian', saveData) {
  const name = width + 'x' + height
  const ctx = await browser.newContext({
    offline: true,
    hasTouch: touch,
    viewport: { width, height },
    reducedMotion: touch ? 'reduce' : 'no-preference',
  })
  const p = await ctx.newPage()
  await p.clock.setFixedTime(1800000000000 + width)
  p.on('request', r => /^https?:/.test(r.url()) && report.network.push(r.url().slice(0, 100)))
  p.on('pageerror', e => report.errors.push([name, e.message.slice(0, 160)]))
  p.on('console', m => m.type() === 'error' && report.errors.push([name, m.text().slice(0, 160)]))
  const tick = (ms = 0) =>
    p.evaluate(dt => {
      window.advanceTime(dt)
      return JSON.parse(window.render_game_to_text())
    }, ms)
  const click = k => {
    const target = p.locator('[data-do="' + k + '"]:visible').first()
    return touch ? target.tap() : target.click()
  }
  const snap = s => p.screenshot({ path: dir + '/' + name + '-' + s + '.jpg', quality: 95 })
  const pictures = () =>
    p.evaluate(() =>
      ['map0', 'map2', 'map7', 'end1', 'end2', 'end3'].map(name => {
        const url = getComputedStyle(document.documentElement).getPropertyValue('--' + name)
        return url.startsWith('url("data:image/webp') ? url.length : 0
      })
    )
  const status = async k => {
    assert.equal((await tick()).appearance, k)
    assert.equal(await p.locator('[data-do="' + k + '"]').getAttribute('aria-pressed'), 'true')
    assert.equal(await p.locator('#appearance button[aria-pressed="true"]').count(), 1)
    const blocked = await p.locator('#cover button:visible').evaluateAll(buttons =>
      buttons
        .filter(b => {
          const { x, y, width: w, height: h } = b.getBoundingClientRect()
          return (
            x < 0 ||
            y < 0 ||
            x + w > innerWidth + 1 ||
            y + h > innerHeight + 1 ||
            !b.contains(document.elementFromPoint(x + w / 2, y + h / 2))
          )
        })
        .map(b => b.dataset.do)
    )
    assert.deepEqual(blocked, [], name)
  }
  const play = async k => {
    await click('play')
    await p.waitForSelector('#app.playing')
    let s = await tick(60)
    assert.equal(s.appearance, k)
    if (s.story.scene) {
      assert.match(await p.locator('#script .words p').innerText(), k === 'jianxian' ? /师妹/ : /师弟/)
      await click('continue')
      await tick()
      const [portrait, icon] = await p.evaluate(() =>
        ['.script-portrait .speaker-image', '.portrait i'].map(
          sel => getComputedStyle(document.querySelector(sel)).backgroundImage
        )
      )
      assert(portrait.startsWith('url(') && portrait === icon)
      await snap(k + '-dialogue')
      await click('continue')
    }
    return tick(150)
  }
  const mirror = async k => {
    await click('bag')
    await click('mirror')
    if (k === 'jianxian' && !touch) {
      await tick(250)
      await snap('catalog')
      await click('closeup')
      await tick(140)
      await snap('detail')
      await click('closeup')
    }
    await click('tab-0')
    let s = await tick(165)
    assert.equal(s.mirror.closeUp, false)
    await snap(k + '-body')
    await click('closeup')
    s = await tick()
    assert.equal(s.mirror.closeUp, true)
    assert.equal(s.appearance, k)
    await snap(k + '-face')
    await click('reverse')
    assert.notEqual(s.mirror.angle, (await tick(200)).mirror.angle)
    await click('reverse')
    await click('closeup')
    await click('stance-1')
    assert.equal((await tick(162)).mirror.pose, '疾行')
    await click('stance-2')
    await tick(220)
    await click('close')
    await click('close')
    assert.equal((await tick()).panel, '')
  }
  const home = async () => {
    await click('pause')
    await click('home')
    await p.waitForSelector('#cover:visible')
  }
  const save = () => p.evaluate(() => localStorage.getItem('wenjian.guideng.v2'))
  try {
    if (saveData)
      await p.addInitScript(raw => {
        const key = 'wenjian.guideng.v2'
        if (localStorage.getItem(key) === null) localStorage.setItem(key, raw)
      }, JSON.stringify(saveData))
    await p.goto(url)
    await p.waitForSelector('#start-btn')
    await status('jianxian')
    await snap('cover')
    const originals = await pictures()
    assert(originals.every(n => n > 1000))
    const second = first === 'jianxian' ? 'swordsman' : 'jianxian'
    await click('swordsman')
    await status('swordsman')
    const male = await pictures()
    assert.deepEqual(
      male.map((v, i) => v === originals[i]),
      [true, false, false, false, false, false]
    )
    if (first === 'jianxian') await click(first)
    if (saveData) assert.equal(await save(), JSON.stringify(saveData))
    const start = await play(first)
    if (saveData) {
      assert.equal(start.hero.level, saveData.level)
      assert.deepEqual(start.glory, displayGear(saveData.items))
    }
    await snap('field')
    await mirror(first)
    await home()
    const before = await save()
    assert(before)
    await status(first)
    await click(second)
    await status(second)
    await snap('switch')
    assert.equal(await save(), before)
    const next = await play(second)
    assert.deepEqual(next.glory, start.glory)
    assert.equal(next.hero.level, start.hero.level)
    await mirror(second)
    await home()
    await p.reload()
    await p.waitForSelector('#start-btn')
    await status(second)
    assert.equal((await tick()).canResume, true)
    await click(first)
    await status(first)
    const again = await play(first)
    assert.deepEqual(again.glory, start.glory)
    assert.equal(again.hero.level, start.hero.level)
    if (saveData) {
      const stored = JSON.parse(await save())
      for (const field of ['items', 'stash', 'level', 'spellbook', 'stones', 'kills', 'step'])
        assert.deepEqual(stored[field], saveData[field], field)
      assert.equal(stored.v, 5)
      assert(!('appearance' in stored))
    }
    report.results.push({ name, first, second, touch, version: saveData?.v, level: start.hero.level })
    console.log('OK', name, first, second)
  } catch (e) {
    await snap('failure').catch(() => {})
    throw e
  } finally {
    await ctx.close()
  }
}
try {
  await check(1366, 768)
  await check(390, 844, true, 'swordsman')
  await check(568, 320, true, 'jianxian', oldSlot())
  assert.deepEqual(report.errors, [])
  assert.deepEqual(report.network, [])
} finally {
  writeFileSync(dir + '/report.json', JSON.stringify(report, null, 2))
  await browser.close()
}
