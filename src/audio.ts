import { clamp, type Pos } from './common'
import type { Visual } from './sim'
import music from '../assets/shanhai.mp3'
import travel from '../assets/guideng.mp3'
export class AudioScene {
  muted = false
  ctx?: AudioContext
  track = new Audio(travel)
  battle = new Audio(music)
  fighting = false
  fade?: number
  mood(fighting: boolean) {
    if (this.fighting === fighting) return
    this.fighting = fighting
    clearInterval(this.fade)
    if (this.muted || document.hidden) return
    const current = fighting ? this.battle : this.track,
      other = fighting ? this.track : this.battle
    if (current.paused) void current.play().catch(() => {})
    this.fade = window.setInterval(() => {
      current.volume = Math.min(0.55, current.volume + 0.022)
      other.volume = Math.max(0, other.volume - 0.022)
      if (current.volume >= 0.55 && other.volume === 0) {
        other.pause()
        clearInterval(this.fade)
      }
    }, 46)
  }
  pause() {
    clearInterval(this.fade)
    this.track.pause()
    this.battle.pause()
    this.resetEffects()
  }
  output?: GainNode
  private master?: GainNode
  private impulse?: AudioBuffer
  // A fresh bus cuts off old reverberation when replaying a drill, leaving the music alone.
  resetEffects() {
    if (this.master && this.ctx) {
      // Fade after the reverb, so the last hit cannot ring through mute or into the next drill.
      this.master.gain.setTargetAtTime(0, this.ctx.currentTime, 0.004)
      this.master = this.output = undefined
    }
    this.last = {}
  }
  bus(c: AudioContext) {
    if (this.output) return this.output
    const input = (this.output = c.createGain())
    const limit = c.createDynamicsCompressor()
    limit.threshold.value = -13
    limit.ratio.value = 5
    limit.attack.value = 0.003
    limit.release.value = 0.18
    limit.knee.value = 8
    const end = (this.master = c.createGain())
    end.gain.value = 0.71
    limit.connect(end).connect(c.destination)
    input.connect(limit)
    if (!this.impulse) {
      const impulse = (this.impulse = c.createBuffer(2, Math.floor(c.sampleRate * 1.47), c.sampleRate))
      for (let channel = 0; channel < 2; channel++) {
        const wave = impulse.getChannelData(channel)
        let filtered = 0
        for (let i = Math.floor(c.sampleRate * 0.023); i < wave.length; i++) {
          filtered = filtered * 0.59 + (Math.random() - 0.5) * 0.82
          wave[i] = filtered * (1 - i / wave.length) ** 3.6
        }
      }
    }
    const room = c.createConvolver(),
      wet = c.createGain()
    room.buffer = this.impulse
    wet.gain.value = 0.26
    input.connect(room).connect(wet).connect(limit)
    // Early reflections and one diffuse tail. Finite taps avoid feedback after muting.
    for (const [lag, level, cut] of [
      [0.039, 0.113, 4900],
      [0.087, 0.084, 2700],
      [0.152, 0.061, 2100],
    ]) {
      const delay = c.createDelay(0.3),
        filter = c.createBiquadFilter(),
        gain = c.createGain()
      delay.delayTime.value = lag
      gain.gain.value = level
      filter.frequency.value = cut
      input.connect(delay).connect(filter).connect(gain).connect(limit)
    }
    return input
  }
  wind?: AudioBuffer
  last: Record<string, number> = {}
  constructor() {
    this.battle.loop = this.track.loop = true
    this.battle.volume = 0
    this.track.preload = 'auto'
    this.track.volume = 0.52
    try {
      this.muted = localStorage.getItem('wenjian.sound') === 'off'
    } catch {}
  }
  start() {
    if (this.muted) return
    const current = this.fighting ? this.battle : this.track
    if (current.paused && !document.hidden) {
      current.volume = 0.55
      void current.play().catch(() => {})
    }
    if (!this.ctx && window.AudioContext) {
      const c = (this.ctx = new AudioContext())
      const wind = (this.wind = c.createBuffer(1, 3 * c.sampleRate, c.sampleRate))
      const data = wind.getChannelData(0)
      for (let i = 0; i < data.length; i++) data[i] = Math.random() * 2 - 1
    }
    if (this.ctx?.state === 'suspended') void this.ctx.resume().catch(() => {})
  }
  toggle() {
    this.muted = !this.muted
    if (this.muted) this.pause()
    else this.start()
    try {
      localStorage.setItem('wenjian.sound', this.muted ? 'off' : 'on')
    } catch {}
  }
  strike(events: Visual[], player: Pos) {
    let impact: Visual | undefined
    for (const v of events) {
      if (v.kind === 'hit' && v.uid !== undefined && (!impact || (v.weight ?? 0) > (impact.weight ?? 0))) impact = v
    }
    if (!impact) return
    const force = impact.weight ?? 0.4
    const blade = impact.art === 1 || impact.art === 15 || impact.art === 0 || impact.art === 13
    const sweep = impact.art === 12 || impact.art === 8
    const style = force < 0.28 ? 'simmer' : force >= 1 ? 'smash' : sweep ? 'sweep' : blade ? 'cut' : 'hit'
    this.sound(style, force, clamp((impact.x - player.x) / 8, -0.66, 0.66), blade)
  }
  sound(which: string, weight = 1, pan = 0, edge = false) {
    if (this.muted || !this.ctx || this.ctx.state !== 'running') return
    const c = this.ctx,
      t = c.currentTime
    const gap =
      which === 'simmer' ? 0.31 : which === 'sweep' ? 0.272 : which === 'hit' || which === 'cut' ? 0.083 : 0.065
    if (t - (this.last[which] ?? -1) < gap) return
    this.last[which] = t
    const output = this.bus(c)
    let node: AudioNode = output
    if (pan) {
      const stereo = c.createStereoPanner()
      stereo.pan.value = pan
      stereo.connect(output)
      node = stereo
    }
    const envelope = (gain: number, dur: number, delay: number, attack = 0.004) => {
      const vol = c.createGain(),
        at = t + delay
      vol.gain.setValueAtTime(0, at)
      vol.gain.linearRampToValueAtTime(gain, at + Math.min(attack, dur * 0.68))
      vol.gain.exponentialRampToValueAtTime(0.158 * gain, at + attack * 0.57 + dur * 0.43)
      vol.gain.exponentialRampToValueAtTime(0.0001, at + dur)
      vol.connect(node)
      return vol
    }
    const ping = (
      start: number,
      stop: number,
      dur: number,
      gain: number,
      delay = 0,
      type: OscillatorType = 'sine',
      attack = 0.003
    ) => {
      const s = c.createOscillator()
      s.type = type
      s.frequency.setValueAtTime(start, t + delay)
      s.frequency.exponentialRampToValueAtTime(stop, t + delay + dur)
      s.connect(envelope(gain, dur, delay, attack))
      s.start(t + delay)
      s.stop(t + delay + dur + 0.015)
    }
    const rush = (start: number, stop: number, dur: number, gain: number, delay = 0, attack = 0.009, q = 0.91) => {
      const s = c.createBufferSource(),
        b = c.createBiquadFilter()
      s.buffer = this.wind!
      b.type = 'bandpass'
      b.Q.value = q
      b.frequency.setValueAtTime(start, t + delay)
      b.frequency.exponentialRampToValueAtTime(stop, t + delay + dur)
      s.connect(b)
      b.connect(envelope(gain, dur, delay, attack))
      s.start(t + delay, Math.random() * 0.72)
      s.stop(t + delay + dur + 0.01)
    }
    const jitter = 0.92 + Math.random() * 0.16
    const steel = (power: number, delay = 0) => {
      // A brief inharmonic ring on the sharp front of an impact.
      for (const [f, amp, life] of [
        [957, 0.026, 0.46],
        [1348, 0.029, 0.56],
        [2335, 0.018, 0.64],
        [3496, 0.009, 0.31],
        [4115, 0.005, 0.24],
      ]) {
        const hz = f * jitter
        ping(hz * 1.027, hz, life, power * amp, delay)
      }
      rush(8300, 2430, 0.18, 0.09 * power, delay, 0.003, 2.3)
    }
    const thump = (power: number, delay = 0) => {
      ping(153 * jitter, 43, 0.14, 0.158 * power, delay, 'triangle')
      ping(95 * jitter, 39, 0.36, 0.162 * power, delay + 0.011)
      rush(974, 170, 0.18, 0.172 * power, delay, 0.004, 0.89)
      rush(378, 95, 0.313, 0.334 * power, delay + 0.018, 0.015, 0.72)
    }
    const glass = (n: number, power: number) => {
      for (let j = 0; j < n; j++) {
        const d = j * 0.035 + Math.random() * 0.038,
          f = (1724 + Math.random() * 3327) * jitter
        ping(f, f * 0.86, 0.19 + Math.random() * 0.34, power * 0.024, d)
        rush(7900, 3341, 0.134, 0.083 * power, d, 0.003, 2.06)
      }
    }
    if (which === 'ride-horse') {
      for (const d of [0, 0.091, 0.281, 0.369]) {
        thump(0.53, d)
        rush(1920, 444, 0.104, 0.29, d, 0.003, 2.09)
      }
      rush(341, 3461, 0.48, 0.157, 0.167, 0.108)
    } else if (which === 'ride-deer') {
      glass(7, 0.81)
      rush(574, 2545, 0.74, 0.104, 0.031, 0.21, 1.54)
    } else if (which === 'ride-tiger') {
      rush(562, 114, 0.84, 0.51, 0, 0.094, 2.08)
      ping(139, 47, 0.59, 0.049, 0.031, 'sawtooth', 0.083)
      for (let i = 0; i < 6; i++) rush(6200, 318, 0.122, 0.18, i * 0.058, 0.004)
    } else if (which === 'ride-bird') {
      for (const d of [0, 0.269, 0.492]) rush(2624, 117, 0.311, 0.394, d, 0.068, 0.85)
      ping(1560, 2917, 0.376, 0.027, 0.22, 'sine', 0.059)
    } else if (which === 'ride-dragon') {
      for (const d of [0, 0.079, 0.176]) rush(8344, 387, 0.208, 0.21, d, 0.006)
      thump(1.35, 0.172)
      rush(297, 44, 1.17, 0.617, 0.215, 0.063, 0.64)
    } else if (which === 'simmer') {
      rush(1594 * jitter, 317, 0.21, 0.052, 0, 0.044, 1.68)
      ping(87, 49, 0.115, 0.024)
    } else if (which === 'sweep') {
      rush(1439 * jitter, 278, 0.29, 0.139, 0, 0.076, 1.11)
      rush(378, 87, 0.31, 0.207, 0.018, 0.035, 0.67)
      ping(152, 55, 0.179, 0.042, 0.039, 'triangle', 0.011)
    } else if (which === 'hit' || which === 'cut' || which === 'smash') {
      thump(Math.min(weight, 1.17))
      rush(3947, 357, 0.115, 0.123 * weight, 0, 0.002)
      if (edge) {
        steel(Math.min(1.24, 0.46 + 0.73 * weight), 0.004)
        rush(6281, 841, 0.22, 0.094, 0.007, 0.011, 2.1)
      }
      if (which === 'smash') {
        rush(166, 39, 0.76, 0.53, 0.024, 0.045, 0.43)
        rush(3200, 257, 0.55, 0.21, 0.062, 0.019)
        ping(62, 33, 0.74, 0.119, 0.053)
      }
    } else if (which === 'slash' || which === 'heavySlash' || which === 'dash' || which === 'skill13') {
      const heavy = which === 'heavySlash' || which === 'skill13'
      rush(542, 3460, 0.27, heavy ? 0.33 : 0.246, 0, 0.048, 0.92)
      rush(3273, 137, 0.374, heavy ? 0.224 : 0.194, 0.045, 0.026)
      if (which === 'dash') {
        rush(283, 97, 0.47, 0.21, 0, 0.062, 0.55)
        rush(5908, 821, 0.39, 0.106, 0.089, 0.054, 3.2)
      } else {
        steel(heavy ? 0.59 : 0.37, 0.035)
        rush(455, 53, heavy ? 0.69 : 0.32, heavy ? 0.69 : 0.39, 0, 0.043, 0.46)
      }
      if (which === 'skill13') {
        rush(97, 2954, 1.13, 0.38, 0.11, 0.37, 1.35)
        rush(3200, 276, 0.69, 0.19, 0.62, 0.025)
      }
    } else if (which === 'block') {
      steel(0.78)
      rush(620, 117, 0.29, 0.21)
    } else if (which === 'pull') {
      rush(177, 3711, 0.57, 0.36, 0, 0.348, 1.53)
    } else if (which === 'turn') {
      rush(1460, 194, 0.98, 0.39, 0.021, 0.147, 1.86)
      rush(501, 83, 1.01, 0.57, 0, 0.12, 2.63)
    } else if (which === 'hurt') {
      rush(1330, 97, 0.21, 0.24)
      ping(123, 46, 0.19, 0.092, 0, 'triangle')
    } else if (which === 'menu' || which === 'loot') {
      ping(which === 'menu' ? 1060 : 1560, which === 'menu' ? 726 : 1776, 0.21, 0.038)
      ping(2457, 2340, 0.28, 0.012, 0.046)
    } else if (which === 'heal' || which === 'level' || which === 'victory') {
      ping(420, 1280, 0.7, 0.051)
      ping(1480, 1580, 0.84, 0.036, 0.15)
      rush(860, 2600, 0.73, 0.086)
    } else if (which === 'draw' || which === 'whistle') {
      const amount = which === 'draw' ? 1 : 0.73
      rush(476, 3782 * jitter, 0.245, 0.225 * amount, 0, 0.094, 3.72)
      rush(3269, 643, 0.36, 0.14 * amount, 0, 0.065, 5.24)
      rush(3600 * jitter, 598, 0.194, 0.139 * amount, 0.099, 0.04, 2.3)
      rush(360, 171, 0.185, 0.165 * amount, 0.036, 0.043, 0.72)
    } else if (which === 'skill1' || which === 'skill15' || which === 'skill5') {
      const great = which === 'skill5',
        wide = which === 'skill15'
      steel(0.82)
      rush(227, 3201, 0.48, 0.33, 0.014, 0.083)
      rush(1537, 5476, 0.78, 0.122, 0.08, 0.17, 4.72)
      rush(247, 68, wide ? 1.53 : 0.85, 0.42, 0.042, 0.076, 0.52)
      if (wide) {
        rush(744, 94, 1.38, 0.35, 0.22, 0.19)
        glass(8, 0.43)
      }
      if (great) {
        rush(113, 974, 0.691, 0.42, 0, 0.48, 1.21)
        rush(4307, 186, 0.34, 0.41, 0.445, 0.091)
      }
    } else if (
      which === 'arc' ||
      which === 'cage' ||
      which === 'discharge' ||
      which === 'peal' ||
      which === 'judgement'
    ) {
      const power =
        which === 'arc'
          ? 0.28
          : which === 'cage'
            ? 0.47
            : which === 'discharge'
              ? 0.43
              : which === 'peal'
                ? 0.78
                : 1.42
      for (let i = 0; i < 6; i++) {
        const d = Math.random() * 0.143
        rush(7900 * jitter, 730, 0.06 + Math.random() * 0.11, 0.146 * power, d, 0.002, 0.63)
      }
      rush(4200, 135, 0.33, 0.38 * power, 0, 0.002, 0.61)
      rush(370, 68, 0.92 * power, 0.57 * power, 0.038, 0.059, 0.46)
      ping(182, 46, 0.34, 0.13 * power, 0.005, 'triangle')
      if (which === 'judgement') {
        thump(1.12, 0.075)
        rush(286, 55, 2.41, 1.07, 0.19, 0.16, 0.35)
        rush(1180, 96, 1.86, 0.52, 0.29, 0.052, 0.58)
        steel(0.78, 0.09)
      }
    } else if (which === 'drum') {
      ping(211, 85, 0.123, 0.243, 0, 'triangle')
      ping(111, 68, 0.81, 0.28, 0.014)
      ping(178, 138, 0.61, 0.087, 0.024)
      rush(1080, 236, 0.134, 0.32, 0, 0.002, 0.73)
      rush(230, 76, 1.14, 0.56, 0.065, 0.075, 0.65)
    } else if (which === 'stamp') {
      for (let i = 0; i < 8; i++) {
        const d = i * 0.181 + (i % 2) * 0.033
        thump(i % 2 ? 0.41 : 0.73, d)
        rush(4336, 210, 0.194, 0.137, d, 0.002, 0.6)
      }
    } else if (which === 'reel' || which === 'skill16' || which === 'skill18') {
      const length = which === 'reel' ? 0.61 : 0.32
      rush(248, 4177, length, 0.38, 0, length * 0.69, 0.92)
      rush(3518, 172, 0.52, 0.41, length * 0.65, 0.008, 0.6)
      steel(0.77, length * 0.74)
      ping(591, 135, 0.21, 0.052, length * 0.4, 'sawtooth')
    } else if (which === 'skill19' || which === 'skill17') {
      glass(9, 0.67)
      ping(324, 1223, 0.41, 0.062, 0.02, 'triangle')
      rush(318, 3700, 0.57, 0.38, 0, 0.27, 1.17)
      rush(578, 121, 1.15, 0.35, 0.34, 0.01, 0.68)
    } else if (which === 'skill20' || which === 'skill21' || which === 'skill22') {
      const grand = which === 'skill22'
      rush(117, 919, grand ? 1.64 : 0.61, 0.71, 0, 0.38, 0.66)
      rush(631, 83, grand ? 3.82 : 1.47, 0.62, 0.26, 0.083, 0.43)
      if (which === 'skill21') {
        ping(73, 318, 0.67, 0.073, 0, 'sawtooth', 0.25)
        ping(287, 72, 0.76, 0.064, 0.53, 'triangle')
      }
      if (which === 'skill20') steel(1)
    } else if (which === 'surge') {
      // The body lands as the second rank is hit. One shared tail for the whole pack.
      rush(314, 3800, 0.224, 0.29, 0, 0.153, 0.67)
      rush(7800, 350, 0.19, 0.44, 0.19, 0.003, 0.51)
      thump(1.04, 0.205)
      rush(323, 53, 1.42, 0.66, 0.224, 0.063, 0.48)
      rush(890, 93, 1.17, 0.28, 0.31, 0.052, 0.52)
      for (let j = 0; j < 5; j++) rush(4850 * jitter, 530, 0.112, 0.091, 0.236 + j * 0.044, 0.002)
    } else if (which === 'skill2') {
      for (let j = 0; j < 9; j++) {
        const d = 0.075 * j * Math.random()
        rush(4300, 124, 0.17, 0.154, d, 0.001, 0.68)
      }
      rush(2737, 92, 0.66, 0.323, 0, 0.001, 0.76)
      rush(317, 64, 1.32, 0.73, 0.079, 0.073, 0.43)
      rush(223, 72, 1.4, 0.61, 0.335, 0.05, 0.56)
      rush(188, 51, 1.21, 0.54, 0.58, 0.073, 0.41)
      rush(2292, 533, 0.28, 0.214, 0.302, 0.004)
      ping(69, 43, 0.88, 0.175, 0.011)
    } else if (which === 'skill4' || which === 'skill14' || which === 'shatter') {
      const bloom = which === 'skill4'
      rush(327, 5908, 0.32, 0.28, 0.005, 0.037)
      rush(4627, 853, bloom ? 0.94 : 0.57, 0.246, 0.033, 0.033)
      glass(bloom ? 17 : 9, bloom ? 1 : 0.76)
      if (bloom) {
        rush(345, 74, 1.12, 0.51, 0.081, 0.061, 0.56)
        // The crystal petals and the last few snowflakes separate after the initial crack.
        rush(5350, 2100, 1.48, 0.056, 0.55, 0.37, 2.3)
        for (let i = 0; i < 6; i++) {
          const hz = 2281 + Math.random() * 1479
          ping(hz, hz * 0.91, 0.5, 0.009, 0.93 + i * 0.139 + Math.random() * 0.12)
        }
      }
      if (which === 'shatter') steel(0.86)
    } else if (which === 'skill8' || which === 'skill12') {
      rush(149, 1380, 0.83, 0.38, 0, 0.076, 0.67)
      rush(196, 1260, 1.8, 0.39, 0.05, 0.38, 2.27)
      rush(1392, 243, 1.47, 0.23, 0.48, 0.21, 1.78)
      if (which === 'skill12') {
        rush(91, 487, 0.84, 0.79, 0, 0.063, 0.61)
        rush(633, 87, 1.31, 0.68, 0.12, 0.042, 3.77)
        ping(144, 61, 0.77, 0.071, 0.04, 'sawtooth', 0.074)
      }
    } else if (which === 'gust') {
      rush(312, 1387 * jitter, 1.36, 0.24, 0, 0.27, 1.36)
      rush(1094, 291, 1.11, 0.175, 0.16, 0.19, 1.85)
    } else if (which === 'ward') {
      // A short resonant pulse only while a shield is actually present.
      rush(843, 431, 1.1, 0.087, 0, 0.337, 2.7)
      ping(668, 664, 0.93, 0.009, 0.061, 'sine', 0.18)
      ping(1174, 1169, 0.83, 0.006, 0.08, 'sine', 0.24)
    } else if (which === 'skill9') {
      steel(0.94)
      rush(178, 2199, 0.73, 0.36, 0, 0.064)
      rush(2938, 889, 0.89, 0.154, 0.13, 0.19, 3.55)
      ping(672, 668, 2, 0.023, 0.07)
      ping(1836, 1856, 1.47, 0.013, 0.12)
    } else if (which === 'skill10') {
      rush(1957, 61, 1.36, 0.47, 0, 0.113, 1.36)
      rush(632, 98, 1.96, 0.66, 0.266, 0.28, 2.21)
      ping(86, 42, 1.32, 0.17, 0.065)
    } else if (which === 'fall') {
      rush(1387, 135, 0.62, 0.41, 0, 0.33, 1.15)
    } else if (which === 'skill3' || which === 'skill11') {
      rush(132, 2999, 0.79, 0.37, 0, 0.119, 0.87)
      rush(703, 152, 1.42, 0.69, 0.077, 0.081, 0.66)
      if (which === 'skill3') {
        rush(1772, 501, 1.38, 0.55, 0.084, 0.093, 6.12)
        rush(2429, 974, 1.17, 0.34, 0.11, 0.185, 13.26)
        rush(311, 98, 1.96, 0.41, 0.28, 0.21, 0.85)
      }
    } else if (which === 'great' || which === 'void' || which === 'meteor') {
      const power = which === 'meteor' ? 0.78 : 1.23
      if (which === 'great') steel(1.31)
      rush(2370, 91, 0.89, power * 0.32, 0, 0.001, 0.54)
      rush(315, 76, 1.44, 0.73 * power, 0.048, 0.043, 0.57)
      ping(106, 37, 0.521, 0.17 * power)
      for (let j = 0; j < 8; j++)
        rush(2730 * jitter, 167, 0.186, power * 0.142, 0.066 + j * 0.058 * Math.random(), 0.002)
    } else if (which === 'boom' || which === 'boss') {
      rush(2314, 98, 0.74, 0.31)
      ping(157, 41, 0.71, 0.163)
      rush(481, 134, 0.58, 0.276, 0.22)
    }
  }
}
