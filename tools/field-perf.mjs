import { strict as assert } from 'node:assert'
import { chromium } from 'playwright'
import { pathToFileURL } from 'node:url'

// Wall-clock flight. Cross the province seam, streaming new ground, patrols and a new settlement.
// Opt in on slow renderers to keep flying until the same amount of game
// time has elapsed. All frame intervals still use performance.now().
const gameClock = process.env.PERF_CLOCK === 'game'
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
    page.on('pageerror', e => errors.push(e.message.slice(0, 160)))
    page.on('console', m => {
      if (m.type() === 'error') errors.push(m.text().slice(0, 160))
    })
    await page.goto(url)
    await page.locator('#start-btn').click()
    await page.waitForSelector('#app.playing')
    await page.keyboard.press('e')
    await page.keyboard.press('e')
    await page.keyboard.press('Shift')
    await page.waitForTimeout(700)
    await page.keyboard.down('d')
    const metrics = await page.evaluate(async gameClock => {
      const start = performance.now()
      const frames = [],
        samples = []
      const state = () => JSON.parse(window.render_game_to_text())
      const began = state().elapsed
      let sampling = 0
      while (performance.now() - start < (gameClock ? 1800000 : 23400)) {
        await new Promise(resolve => requestAnimationFrame(resolve))
        const at = performance.now()
        frames.push(at)
        if (at > sampling) {
          const s = state()
          samples.push([s.world.x, s.world.z, s.world.zone, s.enemies.length, s.hero.hp])
          if (gameClock && s.elapsed - began >= 23.4) break
          sampling = at + 250
        }
      }
      const ds = frames.slice(1).map((v, i) => v - frames[i])
      const slow = ds.flatMap((v, k) => (v > 50 ? [[Math.round(frames[k] - start), Math.round(v)]] : []))
      ds.sort((a, b) => a - b)
      const s = state(),
        canvas = document.getElementById('game')
      return {
        res: [canvas.width, canvas.height],
        clock: gameClock ? 'game' : 'wall',
        simulatedSeconds: +(s.elapsed - began).toFixed(1),
        seconds: (frames.at(-1) - frames[0]) / 1000,
        fps: Math.round((ds.length * 10000) / (frames.at(-1) - frames[0])) / 10,
        p95: Math.round(ds[Math.floor(ds.length * 0.95)]),
        p99: Math.round(ds[Math.floor(ds.length * 0.99)]),
        max: Math.round(ds.at(-1)),
        slow: slow.slice(0, 10),
        over50: slow.length,
        loaded: Math.max(...samples.map(s => s[3])),
        x: s.world.x,
        regions: [...new Set(samples.map(s => s[2]))],
        hp: s.hero.hp,
      }
    }, gameClock)
    await page.keyboard.up('d')
    if (gameClock) assert(metrics.simulatedSeconds >= 23.4)
    console.log(JSON.stringify(metrics))
    assert.equal(metrics.hp, 268)
    assert.deepEqual(metrics.regions, [0, 1])
    assert(metrics.x > 420 && metrics.loaded > 8)
    assert.deepEqual(errors, [])
    await page.close()
  }
} finally {
  await browser.close()
}
