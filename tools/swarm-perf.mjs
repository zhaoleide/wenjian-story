import { strict as assert } from 'node:assert'
import { pathToFileURL } from 'node:url'
import { chromium } from 'playwright'

import { trial } from './balance.mjs'
import { places, parseProgress } from './logic.mjs'

// Measure only real-time play. Start from the first chapter's actual rewards.
// The game caps time advanced per frame. In software-rendered sessions,
// optionally use game time to reach the same fight, timing actual rAF calls.
const gameClock = process.env.PERF_CLOCK === 'game'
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
    const wait = async (ms, afterCast = false) => {
      if (!gameClock) return page.waitForTimeout(ms)
      const goal = (await read()).elapsed + ms / 1000
      // A new skill pauses simulation immediately after combat. The result
      // is final at this point, and the elapsed clock can no longer advance.
      await page.waitForFunction(
        ({ goal, afterCast }) => {
          const s = JSON.parse(window.render_game_to_text())
          return s.elapsed >= goal || (afterCast && !s.world.combat && s.story.newSkill)
        },
        { goal, afterCast },
        { timeout: 300000 }
      )
    }
    await page.addInitScript(save => localStorage.setItem('wenjian.guideng.v2', JSON.stringify(save)), data)
    await page.goto(url)
    await page.locator('#start-btn').click()
    await page.waitForSelector('#app.playing')
    const start = await read()
    assert(start.hero.level === data.level && start.world.shelter && start.book[1] === 2)
    await wait(650)
    await page.evaluate(gameClock => {
      window.framesMs = []
      window.gameSeconds = []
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
        if (gameClock) window.gameSeconds.push(JSON.parse(window.render_game_to_text()).elapsed)
        requestAnimationFrame(record)
      }
      requestAnimationFrame(record)
    }, gameClock)
    await key.down('s')
    await key.down('d')
    await page.waitForFunction(() => JSON.parse(window.render_game_to_text()).world.z >= 76.4, undefined, {
      timeout: gameClock ? 600000 : 8200,
      polling: gameClock ? 'raf' : 52,
    })
    await key.up('d')
    await key.up('s')
    await wait(1850)
    const before = await read()
    assert(before.world.threat?.packs === 3 && !before.world.borrowed)
    const impact = await page.evaluate(() => performance.now())
    await key.press('2')
    await page.waitForFunction(() => JSON.parse(window.render_game_to_text()).kills >= 40, undefined, {
      timeout: gameClock ? 300000 : 4500,
    })
    await wait(1730, true)
    const result = await read()
    const profile = await page.evaluate(
      ({ t, sim }) => {
        const times = window.framesMs
        window.framesMs = null
        function measure(frames) {
          if (frames.length < 2) throw Error('Insufficient frames in this interval')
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
          cast: measure(
            times.filter(
              (at, i) => at > t - 50 && (sim === null ? at < t + 1160 : window.gameSeconds[i] < sim + 1.16)
            )
          ),
          keyMs: Math.round(t - times[0]),
          learnMs: window.learnAt && Math.round(window.learnAt - times[0]),
          slow: times
            .slice(1)
            .flatMap((at, i) => (at - times[i] > 50 ? [[Math.round(at - times[0]), Math.round(at - times[i])]] : []))
            .slice(0, 8),
        }
      },
      { t: impact, sim: gameClock ? before.elapsed : null }
    )
    const chasers = before.enemies.filter(e => e.roaming?.state === 'chase').length
    console.log(
      JSON.stringify({
        dpr,
        clock: gameClock ? 'game' : 'wall',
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
