import assert from 'node:assert/strict'
import { markersByDomain } from './logic.mjs'

// Measure actual WebGL allocations. Count successful creates/deletes rather
// than retaining handles, which would itself change the lifetime under test.
export function watchGL(page) {
  return page.addInitScript(() => {
    const gl = WebGL2RenderingContext.prototype
    const counts = { buffer: 0, released: 0, texture: 0, calls: 0 }
    for (const type of ['Buffer', 'Texture']) {
      const key = type.toLowerCase()
      const make = gl['create' + type]
      const drop = gl['delete' + type]
      gl['create' + type] = function () {
        const resource = make.call(this)
        if (resource) counts[key]++
        return resource
      }
      gl['delete' + type] = function (resource) {
        if (resource) {
          counts[key]--
          if (key === 'buffer') counts.released++
        }
        return drop.call(this, resource)
      }
    }
    for (const method of ['drawElements', 'drawArrays', 'drawArraysInstanced', 'drawElementsInstanced']) {
      const draw = gl[method]
      gl[method] = function (...args) {
        counts.calls++
        return draw.apply(this, args)
      }
    }
    window.flightStats = counts
  })
}

export async function crossRealm(api, realm) {
  const { page, click, initial, step, raw, shot, state } = api
  const west = 3 * (realm - 1)
  const report = await page.evaluate(() => {
    const canvas = document.getElementById('game'),
      gl = canvas.getContext('webgl2')
    const extension = gl.getExtension('WEBGL_debug_renderer_info')
    return {
      resolution: [canvas.width, canvas.height],
      renderer: gl.getParameter(extension?.UNMASKED_RENDERER_WEBGL ?? gl.RENDERER),
      legs: [],
    }
  })
  const start = markersByDomain[west][4]
  assert.equal(initial.world.zone, west)
  assert(initial.world.flying)
  for (const sign of [1, -1]) {
    const target = markersByDomain[west + (sign === 1 ? 2 : 0)][4]
    for (const k of ['realm', 'rb-1', 'rmark-' + target.id, 'rgo-' + target.id]) await click(k)
    assert((await state()).story.guide, '御剑引路未开始')
    const samples = []
    // Advance by larger fixed timesteps in the open field. At each seam
    // render a continuous burst at 60 Hz simulation time. Measure rAF
    // intervals with no Playwright calls or screenshots between the frames.
    for (const x of [-256 * sign, 256 * sign, target.x]) {
      const burst = await page.evaluate(
        async ({ x, sign, end }) => {
          const read = () => JSON.parse(window.render_game_to_text())
          let s = read()
          const stats = window.flightStats
          const out = []
          let then
          for (let i = 0; i < 64; i++) {
            if (!s.story.guide) break
            const distance = sign * (x - s.world.x)
            if (!end && distance < 1) break
            const dt = distance > 30 ? 850 : distance > 5 ? 110 : 1000 / 60
            await new Promise(resolve => requestAnimationFrame(resolve))
            const now = performance.now(),
              calls = stats.calls
            window.advanceTime(dt)
            s = read()
            out.push({
              x: s.world.x,
              z: s.world.z,
              zone: s.world.zone,
              flying: s.world.flying,
              wind: s.world.wind,
              combat: s.world.combat,
              interval: then === undefined ? null : now - then,
              dt,
              buffer: stats.buffer,
              released: stats.released,
              texture: stats.texture,
              calls: stats.calls - calls,
            })
            then = now
          }
          return out
        },
        { x, sign, end: x === target.x }
      )
      samples.push(...burst)
      if (x !== target.x) {
        assert(Math.abs(samples.at(-1).x - x) < 2, '错过边界 ' + x + '，位置为 ' + samples.at(-1).x)
        await shot('seam-' + realm + '-' + x + '-' + (sign > 0 ? 'east' : 'west'))
      }
    }
    const s = await state()
    const zones = [...new Set(samples.map(q => q.zone))]
    assert.deepEqual(
      zones,
      [west, west + 1, west + 2].sort((a, b) => sign * (a - b))
    )
    assert(!s.story.guide && s.world.flying)
    assert(Math.hypot(s.world.x - target.x, s.world.z - target.z) < 1.6)
    assert.equal(s.world.near.id, 'site' + target.id)
    assert(samples.every(q => q.flying && !q.combat && q.calls > 0 && q.buffer > 0))
    if (realm === 3) assert(samples.some(q => q.wind > 1.6))
    assert(samples.at(-1).released > samples[0].released)
    const metric = { zones, ...statsOf(samples) }
    console.log('FLIGHT', realm, JSON.stringify(metric))
    report.legs.push(metric)
    if (sign === 1) {
      await shot('flight-canopy-' + realm)
      await click('interact')
      const taken = await step(200)
      assert(taken.world.flying)
      assert.notEqual(taken.world.near?.id, 'site' + target.id)
      assert.equal((await raw()).sky.marks[target.id], 1)
    }
  }
  assert(Math.abs((await state()).world.x - start.x) < 1.6)
  return report
}

function statsOf(samples) {
  const timing = samples
    .map(q => q.interval)
    .filter(ms => ms > 0)
    .sort((a, b) => a - b)
  const quantile = q => Math.round(timing[Math.floor(q * (timing.length - 1))])
  return {
    frames: samples.length,
    median: quantile(0.5),
    p95: quantile(0.95),
    max: quantile(1),
    renderedFPS: +((1000 * timing.length) / timing.reduce((sum, t) => sum + t, 0)).toFixed(2),
    maxCalls: Math.max(...samples.map(q => q.calls)),
    maxBuffers: Math.max(...samples.map(q => q.buffer)),
    buffers: samples.at(-1).buffer,
    released: samples.at(-1).released,
    textures: samples.at(-1).texture,
  }
}

// One cast from a late-game character should clear a full den. Use the
// game's keyboard binding, fixed simulation steps and the real rAF clock.
export async function denStorm({ page, key, shot, step, state }) {
  const measure = count =>
    page.evaluate(async frames => {
      const samples = []
      const stats = window.flightStats
      for (let i = 0; i < frames; i++) {
        await new Promise(resolve => requestAnimationFrame(resolve))
        const time = performance.now(),
          calls = stats.calls
        window.advanceTime(50)
        samples.push({
          time,
          calls: stats.calls - calls,
          buffer: stats.buffer,
          released: stats.released,
          texture: stats.texture,
        })
      }
      return samples.map(({ time, ...sample }, i) => ({ ...sample, interval: i ? time - samples[i - 1].time : null }))
    }, count)
  await step(2850)
  const approach = await measure(30)
  const before = await state()
  assert.equal(before.enemies.length, 30)
  assert(before.world.combat && before.book[4] === 22)
  await shot('swarm-ready')
  await key('r')
  const cast = await measure(8)
  const storm = await state()
  assert(storm.spells[5].cd > 0 && storm.zones.some(z => z.kind === 'storm'))
  await shot('swarm-storm')
  cast.push(...(await measure(32)))
  const result = await state()
  assert.equal(result.kills - before.kills, 30)
  assert(!result.enemies.length && !result.world.combat)
  assert([...approach, ...cast].every(q => q.calls > 0 && q.buffer > 0))
  await shot('swarm-cleared')
  const perf = { kills: result.kills - before.kills, approach: statsOf(approach), cast: statsOf(cast) }
  console.log('STORM', JSON.stringify(perf))
  return perf
}
