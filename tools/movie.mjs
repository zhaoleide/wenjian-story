import { once } from 'node:events'
import { spawn } from 'node:child_process'
import { strict as assert } from 'node:assert'

// Drive the game's own Web Audio nodes from the same clock as the captured frames.
// Skipping through a menu must never rewind an earlier attack or its reverb.
export const rate = 48000
export const prepareSound = (page, channels = 2) =>
  page.addInitScript(
    ({ rate, channels }) => {
      window.fxTime = 0
      window.audible = false
      window.AudioContext = class {
        constructor() {
          const ctx = (window.sfx = new OfflineAudioContext(channels, 104 * rate, rate))
          return new Proxy(ctx, {
            get(t, k) {
              if (k === 'currentTime') return window.fxTime
              if (k === 'state') return window.audible ? 'running' : 'inactive'
              const v = t[k]
              return typeof v === 'function' ? v.bind(t) : v
            },
          })
        }
      }
    },
    { rate, channels }
  )
export const advance = (page, ms, seconds = -1) =>
  page.evaluate(
    ([ms, seconds]) => {
      window.fxTime = Math.max(window.fxTime, seconds)
      window.audible = seconds >= 0
      window.advanceTime(ms)
      return JSON.parse(window.render_game_to_text())
    },
    [ms, seconds]
  )
export async function soundtrack(page, duration, channels = 2) {
  const samples = Math.round(duration * rate)
  const data = await page.evaluate(async n => {
    const audio = await window.sfx.startRendering()
    const interleaved = new Float32Array(n * audio.numberOfChannels)
    if (audio.length < n) throw Error('capture too long')
    for (let c = 0; c < audio.numberOfChannels; c++) {
      const channel = audio.getChannelData(c)
      for (let k = 0; k < n; k++) interleaved[k * audio.numberOfChannels + c] = channel[k]
    }
    const bytes = new Uint8Array(interleaved.buffer)
    const slices = []
    for (let i = 0; i < bytes.length; i += 0x6000)
      slices.push(btoa(String.fromCharCode(...bytes.subarray(i, i + 0x6000))))
    return slices.join('')
  }, samples)
  const pcm = Buffer.from(data, 'base64')
  assert.equal(pcm.length, samples * channels * 4)
  return pcm
}
export function writer(path, fps) {
  const enc = spawn(
    'ffmpeg',
    [
      '-v',
      'error',
      '-y',
      '-f',
      'image2pipe',
      '-framerate',
      String(fps),
      '-vcodec',
      'mjpeg',
      '-i',
      'pipe:0',
      '-vf',
      'scale=out_color_matrix=bt709:out_range=tv,format=yuv420p',
      '-colorspace',
      'bt709',
      '-color_primaries',
      'bt709',
      '-color_trc',
      'bt709',
      '-c:v',
      'libx264',
      '-preset',
      'fast',
      '-crf',
      '18',
      path,
    ],
    { stdio: ['pipe', 'inherit', 'inherit'] }
  )
  const done = once(enc, 'close')
  return {
    async write(photo) {
      if (!enc.stdin.write(photo)) await once(enc.stdin, 'drain')
    },
    async finish() {
      enc.stdin.end()
      assert.equal((await done)[0], 0)
    },
    close() {
      enc.stdin.end()
    },
  }
}
