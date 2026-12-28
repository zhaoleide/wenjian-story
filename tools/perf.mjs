import { chromium } from 'playwright'
import { pathToFileURL } from 'node:url'
import { mkdirSync, writeFileSync } from 'node:fs'
import { strict as assert } from 'node:assert'
import { trial } from './balance.mjs'
import { parseProgress } from './logic.mjs'
let finale
trial(17, {
  record(g) {
    if (g.index === 7 && g.journey.q?.type === 'boss' && !finale) finale = parseProgress(JSON.stringify(g.snapshot()))
  },
})
assert(finale)
finale.spellbook = process.env.THUNDER ? [16, 17, 19, 21, 22] : [1, 2, 3, 12, 15]
assert(parseProgress(JSON.stringify(finale)))
const browser = await chromium.launch({ channel: 'chrome', headless: true })
const url = process.env.URL || pathToFileURL('dist/问剑山海-归灯.html').href
mkdirSync('output', { recursive: true })
const report = []
const errors = []
try {
  for (const dpr of [1, 2]) {
    const page = await browser.newPage({
      viewport: { width: 1440, height: 900 },
      deviceScaleFactor: dpr,
      offline: true,
    })
    page.on('pageerror', e => errors.push(e.message.slice(0, 200)))
    page.on('console', m => {
      if (m.type() === 'error') errors.push(m.text().slice(0, 200))
    })
    await page.addInitScript(() => {
      window.trackAudit = []
      window.audioAudit = { oscillators: 0 }
      const originalPlay = HTMLMediaElement.prototype.play
      HTMLMediaElement.prototype.play = function () {
        window.trackAudit.push(this)
        return originalPlay.call(this)
      }
      const start = OscillatorNode.prototype.start
      OscillatorNode.prototype.start = function (...args) {
        window.audioAudit.oscillators++
        window.audioAudit.ctx = this.context.state
        return start.apply(this, args)
      }
    })
    await page.addInitScript(s => localStorage.setItem('wenjian.guideng.v2', JSON.stringify(s)), finale)
    await page.goto(url)
    await page.locator('#start-btn').click()
    await page.waitForSelector('#app.playing')
    await page.keyboard.press('v')
    await page.waitForFunction(() => JSON.parse(render_game_to_text()).story.point === 'main')
    await page.keyboard.press('e')
    await page.waitForSelector('#script')
    await page.waitForTimeout(1200)
    assert(await page.evaluate(() => !window.trackAudit[0].paused && window.trackAudit[0].currentTime > 0.5))
    await page.keyboard.press('e')
    await page.waitForFunction(() => JSON.parse(render_game_to_text()).boss)
    await page.waitForTimeout(600)
    await page.keyboard.down('j')
    await page.evaluate(() => {
      window.frames = []
      const f = t => {
        window.frames.push(t)
        requestAnimationFrame(f)
      }
      requestAnimationFrame(f)
    })
    for (const k of ['4', 'r', '3', '2', '1', 'q', '1', '2']) {
      await page.keyboard.press(k)
      await page.waitForTimeout(840)
    }
    await page.keyboard.up('j')
    const data = await page.evaluate(() => {
      const state = JSON.parse(window.render_game_to_text()),
        track = window.trackAudit.at(-1),
        canvas = document.querySelector('#game')
      const gl = canvas.getContext('webgl2'),
        gpu = gl.getExtension('WEBGL_debug_renderer_info')
      const times = window.frames,
        span = times.at(-1) - times[0]
      const sorted = times
        .slice(1)
        .map((e, i) => e - times[i])
        .sort((a, b) => a - b)
      return {
        dpr: devicePixelRatio,
        res: [canvas.width, canvas.height],
        rate: Math.round(((times.length - 1) * 10000) / span) / 10,
        gpu: gpu && gl.getParameter(gpu.UNMASKED_RENDERER_WEBGL),
        delta95: Math.round(sorted[Math.floor(sorted.length * 0.95)]),
        seconds: Math.round(span) / 1e3,
        elapsed: state.elapsed,
        kills: state.kills,
        level: state.hero.level,
        stage: state.stage,
        bossDamage: state.enemies.filter(m => m.boss).reduce((n, e) => n + e.max - e.hp, 0),
        themeSwitched: window.trackAudit.length >= 2 && window.trackAudit[0].paused,
        running: !track?.paused,
        playback: track?.currentTime,
        loop: track?.loop,
        ...window.audioAudit,
      }
    })
    await page.locator('[data-do=mute]').click()
    data.mute = await page.evaluate(() => window.trackAudit.every(t => t.paused))
    console.log(JSON.stringify(data))
    report.push(data)
    assert(
      data.running && data.playback > 1 && data.mute && data.loop && data.oscillators >= 4 && data.ctx === 'running'
    )
    assert(data.themeSwitched && data.stage === 7 && data.bossDamage > 0 && data.level >= 22 && data.elapsed > 3)
    await page.close()
  }
  assert.deepEqual(errors, [])
} finally {
  writeFileSync(
    process.env.THUNDER ? 'output/perf-thunder.json' : 'output/perf.json',
    JSON.stringify({ report, errors }, null, 2)
  )
  await browser.close()
}
