import { strict as assert } from 'node:assert'
import { pathToFileURL } from 'node:url'
import { chromium } from 'playwright'

import { trial } from './balance.mjs'
import { places, parseProgress } from './logic.mjs'

// Measure only real-time play. Start from the first chapter's actual rewards.
const { game } = trial(17, { side: true, thunder: true, stop: 1 })
assert(game.enter(0) && game.wild.warp(places[0]) && game.bind(2, 1))
const data = parseProgress(JSON.stringify(game.snapshot()))
assert(data && data.level >= 3 && data.items.every(Boolean))
const url = pathToFileURL('dist/问剑山海-归灯.html').href
const browser = await chromium.launch({ channel: 'chrome', headless: true })
const errors = []
try {
  for (const dpr of [1, 2]) {
    const page = await browser.newPage({
      viewport: { width: 1440, height: 900 },
      deviceScaleFactor: dpr,
      offline: true,
    })
    page.on('pageerror', e => errors.push(e.message.slice(0, 180)))
    page.on('console', m => {
      if (m.type() === 'error') errors.push(m.text().slice(0, 180))
    })
    const read = () => page.evaluate(() => JSON.parse(window.render_game_to_text()))
    const key = page.keyboard
    await page.addInitScript(save => localStorage.setItem('wenjian.guideng.v2', JSON.stringify(save)), data)
    await page.goto(url)
    await page.locator('#start-btn').click()
    await page.waitForSelector('#app.playing')
    const start = await read()
    assert(start.hero.level === data.level && start.world.shelter && start.book[1] === 2)
    await page.waitForTimeout(650)
    await page.evaluate(() => {
      window.framesMs = []
      window.learnAt = null
      const probe = new MutationObserver(() => {
        if (document.querySelector('.discovery')) {
          window.learnAt = performance.now()
          probe.disconnect()
        }
      })
      probe.observe(document.getElementById('script'), { childList: true })
      const record = () => {
        if (!window.framesMs) return
        window.framesMs.push(performance.now())
        requestAnimationFrame(record)
      }
      requestAnimationFrame(record)
    })
    await key.down('s')
    await key.down('d')
    await page.waitForFunction(() => JSON.parse(window.render_game_to_text()).world.z >= 76.4, undefined, {
      timeout: 8200,
      polling: 52,
    })
    await key.up('d')
    await key.up('s')
    await page.waitForTimeout(1850)
    const before = await read()
    assert(before.world.threat?.packs === 3 && !before.world.borrowed)
    const impact = await page.evaluate(() => performance.now())
    await key.press('2')
    await page.waitForFunction(() => JSON.parse(window.render_game_to_text()).kills >= 40, undefined, {
      timeout: 4500,
    })
    await page.waitForTimeout(1730)
    const result = await read()
    const profile = await page.evaluate(t => {
      const times = window.framesMs
      window.framesMs = null
      function measure(frames) {
        const diffs = frames
          .slice(1)
          .map((at, i) => at - frames[i])
          .sort((a, b) => a - b)
        const q = v => +diffs[Math.floor(diffs.length * v)].toFixed(1)
        return {
          fps: Math.round((10000 * diffs.length) / (frames.at(-1) - frames[0])) / 10,
          p95: q(0.95),
          p99: q(0.99),
          worst: Math.round(diffs.at(-1)),
          over50ms: diffs.filter(x => x > 50).length,
        }
      }
      return {
        run: measure(times),
        cast: measure(times.filter(at => at > t - 50 && at < t + 1160)),
        keyMs: Math.round(t - times[0]),
        learnMs: window.learnAt && Math.round(window.learnAt - times[0]),
        slow: times
          .slice(1)
          .flatMap((at, i) => (at - times[i] > 50 ? [[Math.round(at - times[0]), Math.round(at - times[i])]] : []))
          .slice(0, 8),
      }
    }, impact)
    const chasers = before.enemies.filter(e => e.roaming?.state === 'chase').length
    console.log(
      JSON.stringify({
        dpr,
        level: start.hero.level,
        power: start.hero.power,
        loaded: before.enemies.length,
        chasers,
        kills: result.kills,
        ...profile,
      })
    )
    assert(chasers >= 50 && result.kills >= 50 && result.world.surge.kills === result.kills)
    assert.deepEqual(errors, [])
    await page.close()
  }
} finally {
  await browser.close()
}
