import { clamp, reduced, turn, TAU, type Pos } from './common'
import { swingAt } from './swing'
import { mix, polar, vec } from './paint'
import type { V } from './geometry'
import type { Zone, Shot } from './sim'
import { type Flash, Ink, arc, hash, out, pearl, screen, shift, sun, orbit, turquoise } from './fxShape'

const side = (i: number) => (1 - 2 * (i % 2)) * (3 - Math.floor(i / 2))
export class SwordArts extends Ink {
  hit(v: Flash) {
    const t = v.age,
      k = 1 - t / v.life,
      force = Math.min(1.45, v.weight ?? 0.61)
    const center = vec(v, Math.min(1.85, 0.43 + 0.72 * v.size)),
      { f, b } = this
    const h = v.hue
    if (force < 0.3) {
      f.glow(center, 0.52, h, 0.46 * k)
      return
    }
    const local = v.art === 5 || v.art === 11 || v.art === 10 || v.art === 9 || v.art === 15
    const r = (local ? Math.min(0.76, force) : force) * (v.critical ? 1.29 : 1.08)
    const angle = (v.angle ?? 0) + ((v.beat ?? 0) % 2 ? 0.56 : -0.59)
    const opening = clamp(1 - t / 0.205)
    if (opening > 0) {
      b.glow(center, r * 1.56, 0x180421, opening * 0.86)
      this.star(center, r * (0.92 + 0.84 * out(t * 7)), h, opening, angle)
      f.line(screen(center, angle + Math.PI, r * 0.66), screen(center, angle, r * 1.67), 0.04, h, opening, 0, 0.006)
    }
    if (!local && force > 0.82) this.shock(v, t, r * 1.45, h, 0.57)
    // A few long, angled chips give the strike direction even on a bright floor.
    for (let i = 0; i < (reduced ? 3 : 6 + force * 5); i++) {
      const a = angle + (i % 2 ? Math.PI : 0) + (hash(i + v.seed) - 0.5) * 1.83
      const s = (0.53 + hash(i * 6.1 + v.seed) * 1.19) * r
      const p = screen(center, a, s * (0.16 + out(t * 2.65)))
      p[1] += t * (1.24 - 4.1 * t)
      const color = i % 3 ? h : pearl
      const prev = screen(p, a, -(0.065 + 0.49 * k) * r)
      f.line(prev, p, 0.017, color, 0, k, 0.049)
      f.glow(p, 0.12 + 0.05 * k, color, k * 0.87)
    }
  }
  slash(v: Flash) {
    const t = v.age,
      a = v.angle ?? 0,
      heavy = v.beat === 2,
      blood = v.art === 13
    const sign = v.beat === 1 ? -1 : 1,
      h = v.hue
    const pose = swingAt(v.beat ?? 0, t, !!v.contact)
    const wind = blood ? out(t / 0.31) : pose.sweep
    const k = (1 - t / v.life) ** 1.41
    const span = blood ? 3.51 : pose.span
    const radius = v.size * ((blood ? 0.69 : 0.74) + wind * 0.245 + 0.124 * out(t * 2))
    const path = (u: number, inset: number, up = 0) => {
      const q = u * (0.39 + 0.61 * wind)
      const phase = (q - 0.55) * span - 0.43 + wind * 0.68 + sign * 0.092 * t
      return polar(
        v,
        a + (blood ? phase * sign : pose.theta(u)),
        radius * (0.77 + 0.23 * Math.sin(Math.PI * u)) - inset,
        0.98 + (u - 0.5) * (blood ? 1.68 : heavy ? -1.46 : 1.17) * sign + up + 0.125 * Math.sin(Math.PI * u)
      )
    }
    const thick = radius * (blood ? 0.46 : heavy ? 0.44 : 0.324)
    if (k > 0.025) {
      this.ribbon(
        s => path(s, 0),
        s => path(s, thick * arc(s)),
        h,
        k * 1.26,
        t * 2,
        0.128,
        36,
        blood ? 0x74001f : 0x0b2744
      )
      for (const d of [-1, 1]) {
        const line = (s: number, u: number) =>
          path(s * 0.9 + d * 0.066 + 0.06, d * (0.14 + 0.19 * s) + u, 0.19 * d * arc(s))
        this.ribbon(
          s => line(s, 0),
          s => line(s, 0.21 * arc(s)),
          d < 0 ? pearl : h,
          0.71 * k,
          t * 3 + 0.1 * d,
          0.034,
          22
        )
      }
      this.star(path(pose.crest, 0), heavy || blood ? 1.46 : 0.81, h, k, a)
    }
    for (let i = 0; i < (blood ? 37 : heavy ? 25 : 12); i++) {
      const p = path(hash(i + 8), -0.51 * hash(i * 11) * out(t * 3))
      const head = shift(p, 0.2 * t, t * (hash(i + 4) * 2 - 0.88), -0.36 * t)
      this.f.line(p, head, 0.018, h, 0, k * 0.81, 0.042)
      this.f.glow(head, 0.19, h, k)
    }
    if (blood) {
      const dusk = clamp(1 - t / 1.35)
      for (const d of [-1, 1]) {
        const trace = (s: number, w: number) =>
          polar(v, a + (s - 0.5) * 2.88, (0.84 + 0.18 * wind) * v.size - w, 0.91 - (s - 0.5) * d * 1.44 + 0.29 * t)
        this.ribbon(
          s => trace(s, 0),
          s => trace(s, arc(s) * 1.18),
          0xff0c32,
          dusk * 0.82,
          t,
          0.067,
          30,
          0x761336
        )
      }
    }
  }
  wave(q: Shot) {
    const back = q.a + Math.PI,
      tip = vec(q, 1),
      strong = q.pierce,
      r = strong ? 1.23 : 0.69
    const h = q.hue
    this.star(tip, r * 0.73, h, 0.79, back)
    this.f.ray(tip, polar(q, back, 2.38, 1.08), 0.118, h, 0.7, 0, 0.017)
    if (!strong) this.blade(tip, polar(q, back, 1.58, 0.95), 0.178, h, 1)
    const path = (s: number, w: number) =>
      orbit(q, q.a, (s - 0.5) * r * 2.42, -(Math.abs(2 * s - 1) ** 1.62) * 1.03 - w, 1 + (s - 0.5) * 0.73)
    this.ribbon(
      s => path(s, 0),
      s => path(s, 2.38 * arc(s)),
      h,
      0.83,
      -q.path * 0.25,
      0.074,
      17,
      0x12305d
    )
  }
  tribunal(m: Pos, elapsed: number) {
    // Zero is the frame the sword makes contact. The cast and the embedded sword share a pose.
    const { b, f } = this,
      c = sun
    const t = elapsed,
      k = clamp(1 - t / 2.16),
      rise = out((t + 0.69) / 0.32),
      drop = clamp((t + 0.29) / 0.29) ** 3
    const fade = t < 0 ? rise : clamp((1.76 - t) / 0.92)
    const y = (1 - drop) * (1.19 + 1.49 * rise) - 0.27 * drop
    const height = 5.92
    const head = vec(m, y),
      tail = shift(head, 0.48 + (1 - drop) * 1.1, height, 0.39 + (1 - drop) * 2.14)
    b.glow(vec(m, 0.08), 6.04, 0x1e0619, (t >= 0 ? 0.92 * k : rise) * 1.45, true)
    if (t < 0) {
      const r = 4.5 * (0.46 + 0.54 * rise)
      f.band(m, r, 0.84, 0xff700d, 0.57 * rise, 0, TAU, 0.083, 0)
      f.seal(m, r, c, 0.66 * rise, -t * 0.6)
      for (const d of [-1, 1]) {
        const gate = 1.36 + (0.5 + Math.sin(t * 8 + d) * 0.21) * rise
        const high = clamp(0.63 + t + 0.69) * (0.42 + d * 0.25)
        f.band(m, gate, 0.082, sun, 0.91 * fade, t * d * 2, TAU, high + y * 0.66)
        f.band(m, gate + 0.12, 0.035, pearl, 0.71 * fade, 0, TAU, high + y * 0.66)
        for (let i = 0; i < 6; i++) {
          const a = d * t * 2 + (i * Math.PI) / 3
          const p = polar(m, a, gate, high + y * 0.66)
          f.line(p, polar(m, a + d * 0.46, gate, high + y * 0.66), 0.033, pearl, fade)
          f.line(p, polar(m, a, gate, 0.074), 0.065, sun, fade * 0.59, 0.03)
          this.star(p, 0.38, pearl, fade * 0.74)
        }
      }
      for (let j = 0; j < 26; j++) {
        const a = (TAU * j) / 26 + t * 0.27,
          rad = 3.8 - 0.89 * hash(j + 22),
          s = hash(j) * 0.89
        const u = (s + (t + 0.69) * 1.65) % 1
        const base = polar(m, a, rad * (1 - u * 0.54), u * 3.83)
        f.line(base, shift(base, 0, -0.75, 0), 0.043, sun, arc(u) * fade, 0, 0.013)
        f.glow(base, 0.21, pearl, arc(u) * fade)
      }
    } else {
      this.fractures(m, t, 4.8, 2.16, 0xff660c, 14, k)
      this.shock(m, t, 4.72, sun)
      this.shock(m, t - 0.194, 3.9, 0xff6106, 0.68)
      this.chips(m, t, 5, 56, 39, sun, 0x461d1a, 1.31)
      this.star(vec(m, 0.48), 3.74, c, clamp(1 - t * 5) * 0.76, -0.04)
      for (let i = 0; i < 19; i++) {
        const a = (TAU * i) / 19,
          l = hash(i + 61)
        const life = clamp(1 - t / (0.65 + 0.65 * l))
        const r = (0.17 + out(t * 3.56) * 0.83) * (1.74 + 2.71 * l)
        const start = polar(m, a, r, 0.07)
        const p = polar(m, a, r + 0.45, (0.74 + l * 4.32) * life)
        f.line(start, p, 0.51, 0xff7109, life * 0.75, 0.015, 0.068)
        f.line(start, p, 0.105, pearl, life, 0, 0.006)
        f.glow(start, 0.69, c, life)
      }
      f.band(m, 4.45 * clamp(1 - t * 1.11), 0.068, sun, clamp(0.65 - t))
    }
    if (fade > 0) {
      for (const d of [-1, 1]) {
        const trail = shift(tail, 0.95 * d, 1.16, 0)
        f.line(head, trail, 0.35, c, 0.38 * fade, 0, 0.6)
        f.line(head, shift(tail, 1.64 * d, -0.27, 0), 0.157, 0xff650a, 0.56 * fade, 0, 0.031)
      }
      this.blade(head, tail, 0.71, c, fade, true)
      this.star(mix(head, tail, 0.719), 1.04, c, fade * 0.56, -0.16)
      f.glow(head, 2.73, c, fade)
    }
    if (t > 0.51 && !reduced) {
      for (let i = 0; i < 26; i++) {
        const u = clamp(t - 0.51 - hash(i) * 0.73)
        const start = mix(head, tail, hash(i + 9))
        const p = shift(start, Math.sin(i * 34.9) * u * 2.36, u * 1.47, Math.cos(i * 5) * u)
        f.glow(p, 0.27, pearl, arc(u))
        f.line(p, shift(p, 0.06, -0.35, 0), 0.059, sun, arc(u), 0, 0.01)
      }
    }
  }
  crown(m: Pos, i: number, age: number) {
    const wave = Math.floor(i / 8),
      a = (TAU * ((i % 8) * 3 + wave)) / 24 + age * 0.29
    const h = 1.27 + 0.23 * Math.sin(i * 6.43 + age * 3.62)
    const r = 5.17
    const start = polar(m, a, r, h)
    const grip = polar(m, a + 0.018, r + 0.45, h + (wave === 2 ? 2.69 : 1.93))
    return { start, grip, a }
  }
  rain(z: Zone) {
    const t = z.duration - z.life,
      r = z.r,
      { f, b } = this
    const o = out(t / 0.31) * clamp(z.life / 0.56)
    const rad = r * (0.32 + 0.68 * out(t / 0.42))
    b.band(z, rad, rad * 0.82, 0x320d1c, o * 0.63, 0, TAU, 0.045, 0)
    b.glow(vec(z, 0.073), r * 1.36, 0x290b1a, 0.87 * o, true)
    f.band(z, rad, rad * 0.31, 0xff6904, o * 0.46, 0, TAU, 0.061, 0)
    f.seal(z, rad, sun, o * 0.68, t * 0.21, 0.07)
    f.band(z, rad * 0.747, 0.04, pearl, 0.68 * o, 0, TAU, 0.1)
    // Each orbiting sword leaves its own empty place when summoned.
    for (let i = z.beat ?? 0; i < 24; i++) {
      const { start, grip } = this.crown(z, i, t)
      const birth = out((t - 0.012 * (i % 8)) / 0.225)
      const fade = clamp((0.12 + i / 6 - t) * 9)
      if (!birth) continue
      const pos = mix(vec(z, 0.17), start, 0.54 + 0.46 * birth)
      const blade = mix(pos, grip, birth)
      this.blade(pos, blade, i < 16 ? 0.157 : 0.209, sun, (0.63 + 0.37 * fade) * birth)
      f.glow(pos, 0.64, sun, 0.39 * birth)
      if (i >= 16) this.star(blade, 0.52, pearl, (0.51 + 0.32 * Math.sin(i + t * 4)) * birth, 0.37)
    }
    for (let j = 0; j < 8; j++) {
      const a = (j * Math.PI) / 4 - t * 0.59
      f.band(z, rad * 0.84, 0.043, sun, 0.58 * o, a, 0.51, 1.25, 0, 11)
      f.band(z, rad * 0.91, 0.018, 0xfff0ad, 0.74 * o, a + 0.08, 0.56, 1.46, 0, 12)
      for (let i = 0; i < 4; i++) {
        const u = (t * 0.64 + i * 0.25 + j * 0.125) % 1
        const pt = polar(z, a + i * 0.18, rad * (0.94 - 0.16 * u), u * 3.23)
        f.line(pt, shift(pt, 0, -0.45, 0), 0.035, 0xffab12, o * arc(u), 0, 0.016)
        f.glow(pt, 0.19, pearl, o * arc(u))
      }
    }
  }
  flight(m: Pos, origin: Pos | undefined, i: number, a: number, warm: number, grow: number, altar?: Pos) {
    const d = side(i),
      sky = !origin,
      final = i === (sky ? 23 : 6)
    const root = orbit(origin ?? m, a, 0, -0.42, 1.03)
    let start: V, grip: V
    if (origin) {
      const lift = 1.49 + 0.38 * (3 - Math.abs(d)) + 0.07 * Math.sin(warm * 5 + i)
      const depth = -1.78 + 0.114 * d * d
      // Open the fan across the screen even when aiming directly left or right.
      const span = (x: number, back: number, y: number) =>
        shift(orbit(origin, Math.sin(a) * 0.41, x, 0, y), Math.sin(a) * back, 0, (0.54 * Math.cos(a) - 0.46) * back)
      const p = span(d * 0.95, depth, lift - 0.42)
      const tip = span(d * 1.61, depth + 0.55, lift + 2.13)
      // Raise the keystone above the caster's head while the wings fire.
      if (final) {
        p[1] = 3.29 + 0.06 * Math.sin(warm * 6)
        p[2] = origin.z + 0.18
        tip[1] = 4.97
        tip[2] = origin.z + 0.12
      }
      if (final) {
        const sway = 0.76 * out((warm - 0.18) / 0.26)
        p[0] += sway
        tip[0] += sway * 1.03
      }
      grip = mix(root, p, grow)
      start = mix(root, tip, grow)
    } else {
      const crown = this.crown(altar ?? m, i, 0.12 + i / 6)
      start = crown.start
      grip = crown.grip
    }
    const end = vec(m, 0.46)
    const point = (s: number) => {
      const v = mix(start, end, s ** (sky ? 1.48 : 1.63))
      if (sky) v[1] += arc(s) * (final ? 3.58 : 1.85)
      if (!sky) {
        v[1] += arc(s) * 0.91
        v[0] += Math.cos(Math.sin(a) * 0.41) * d * 0.33 * arc(s)
        v[2] -= Math.sin(a) * d * 0.33 * arc(s)
      }
      return v
    }
    return { root, grip, start, point }
  }
  trail(point: (s: number) => V, progress: number, c: number, flow: number, o: number) {
    const edge = (s: number) => point(s * progress)
    this.ribbon(edge, s => shift(edge(s), 0.38 * arc(s), 0.72 * arc(s), 0), c, 0.92 * o, flow, 0.108, 18)
    for (let j = 0; j < 8; j++) {
      const s = hash(j + 16),
        v = edge(s)
      const p = shift(v, 0.45 * Math.cos(j * 61) * arc(s), 0.54 * Math.sin(j * 4) * arc(s), 0)
      this.f.glow(p, 0.17, c, o * 0.83)
      this.f.line(p, edge(Math.min(1, s + 0.16)), 0.028, c, o * 0.67, 0, 0.004)
    }
  }
  flying(z: Zone) {
    const { f, b } = this
    const i = z.beat ?? 0,
      a = z.heading ?? 0,
      d = side(i)
    const sky = !z.from,
      final = i === (sky ? 23 : 6),
      h = sky ? sun : turquoise
    const t = z.duration - z.life,
      warm = (z.wait ?? 0) - z.delay,
      flight = clamp(t / z.duration)
    const born = sky ? 1 : out((warm + t - 0.014 * Math.abs(d)) / 0.194)
    if (born < 0.01) return
    const { root, grip, start, point } = this.flight(z, z.from, i, a, warm, born, z.altar)
    if (z.from) {
      f.glow(grip, 1.11, h, 0.47 * born)
      if (!flight) {
        const erupt = clamp(1 - warm * 2.67)
        f.ray(grip, root, 0.133, h, erupt, 0, 0.014)
        this.star(start, 0.62, h, 0.34 + erupt * 0.63, i * 0.34)
        f.line(start, grip, 0.37, h, 0.36, 0.17)
      }
    }
    const head = point(flight)
    let tail = grip
    if (flight > 0) {
      // Turn the blade through the arc instead of interpolating two opposite endpoints.
      const axis = (p: V, q: V) => Math.atan2(0.707 * (q[1] - p[1] - q[2] + p[2]), q[0] - p[0])
      const theta = axis(start, grip),
        target = axis(head, point(Math.max(0, flight - 0.26)))
      const spin = out(flight * (sky ? 1.28 : 1.62))
      const len = Math.hypot(grip[0] - start[0], (grip[1] - grip[2] - start[1] + start[2]) * 0.707)
      tail = screen(head, theta + turn(theta, target) * spin, len * (1 + (sky && final ? 0.79 : -0.14) * flight))
      this.trail(point, flight, h, flight, born)
      f.glow(head, 0.91, h, 0.64)
      f.line(head, tail, 0.77, h, 0.24, 0, 0.123)
      b.glow(head, 0.75, 0x081127, 0.54)
    }
    this.blade(head, tail, (final ? (sky ? 0.61 : 0.29) : 0.22) * born, h, born, sky && final)
  }
  lightning(v: Flash) {
    const { f, b } = this,
      t = v.age,
      chain = !!v.to
    const u = t / v.life,
      k = 1 - u
    const flash = clamp(1 - t * 3.5)
    const echo = Math.exp(-Math.abs(t - 0.31) * 12) + 0.57 * Math.exp(-Math.abs(t - 0.63) * 9)
    const voltage = reduced ? k * 0.84 : 0.58 * k * k + 0.56 * flash + 0.57 * echo
    const beat = Math.floor((reduced ? 1 : Math.min(0.69, t)) * 13)
    const top = v.to ? vec(v.to, 0.92) : shift(vec(v, 11.3), 1.85, 0, -0.71)
    const end = vec(v, chain ? 0.91 : 0.09)
    const raw = (start: V, finish: V, width: number, energy: number, seed: number, steps: number, spread: number) => {
      let prev = start
      for (let j = 1; j <= steps; j++) {
        const s = j / steps,
          offset = arc(s) ** 0.53 * spread
        const point = mix(start, finish, s)
        const idx = seed + j * 1.583 + beat * 71.1
        const node = shift(
          point,
          (hash(idx) - 0.51) * offset,
          (hash(idx + 1) - 0.51) * offset * 0.58,
          (hash(idx + 75) - 0.5) * offset
        )
        const size = width * (0.53 + 0.74 * hash(idx + 9))
        if (width > 0.058) b.line(prev, node, size * 3.6, 0x28155a, 0.51 * energy)
        f.line(prev, node, size * 5, 0x5909fc, 0.34 * energy)
        f.line(prev, node, size * 2.41, 0x8a3aff, 0.59 * energy)
        f.line(prev, node, size * 1.24, 0xd78cff, 0.77 * energy)
        f.line(prev, node, size * 0.67, 0xfcffff, 1.51 * energy)
        f.glow(node, size * 6, 0x8641ff, 0.47 * energy)
        prev = node
      }
    }
    if (chain) {
      raw(top, end, 0.075, voltage * 0.94, v.seed, 11, 0.49)
      for (const d of [-1, 1]) {
        const pt = mix(top, end, 0.53)
        raw(pt, shift(pt, d * 0.81, 0.26 + hash(v.seed), 0.49), 0.031, voltage, v.seed + d, 6, 0.37)
      }
      return
    }
    b.glow(vec(v, 0.076), 5.36, 0x150531, 1.33 * k, true)
    this.fractures(v, t, 3.89, v.seed, 0x854aff, 9, k)
    f.glow(end, 3.13, 0x590aff, 0.62 * voltage, true)
    if (t < 0.96) raw(top, end, 0.19, voltage, v.seed, 22, 1.46)
    for (let j = 0; j < 6; j++) {
      const theta = (j * TAU) / 6 + v.seed,
        off = hash(j * 8 + v.seed)
      const start = mix(end, top, 0.11 + off * 0.26)
      const fork = polar(v, theta, 1.53 + off * 2.04, 0.08)
      if (t < 0.85) raw(start, fork, 0.041 + off * 0.03, voltage * 0.81, v.seed + j * 43, 11, 0.98)
      const limb = polar(v, theta, out(t * 4.2) * 2.9, 0.11)
      raw(end, limb, 0.036, k * 0.88, v.seed * 12 + j, 9, 0.57)
      if (!reduced) this.star(limb, 0.31, 0x763aff, k * 0.69, off * 3)
    }
    this.star(vec(v, 0.53), 2.86, 0xaf70ff, 0.69 * voltage, 0.057)
    this.shock(v, t, 3.25, 0x7d25ff, 0.89)
    if (!reduced) this.shock(v, t - 0.325, 2.36, 0x9b51ff, 0.6)
    this.chips(v, t, 3.53, v.seed, 23, 0xe07fff, 0x1e0c37)
  }
  landed(v: Flash) {
    const sky = v.art === 15,
      heavy = (v.weight ?? 0) > 1
    const c = sky ? sun : turquoise,
      k = 1 - v.age / v.life,
      t = v.age
    const s = sky ? Math.sin(v.angle ?? 0) : -side(v.beat ?? 0) / 3
    const pt = vec(v, 0.028)
    if (t < 0.42 && (v.to || sky)) {
      const { point } = this.flight(
        v,
        sky ? undefined : v.to,
        v.beat ?? 0,
        v.angle ?? 0,
        0.6,
        1,
        sky ? v.to : undefined
      )
      this.trail(point, 1, c, 1 + t * 1.7, (1 - t / 0.42) ** 2)
    }
    this.shock(v, t, v.size, c, heavy ? 0.84 : 0.44)
    this.f.glow(pt, v.size * 1.37, c, k * k * 0.69, true)
    if (heavy) {
      this.fractures(v, t, v.size, v.seed, c, sky ? 11 : 6, k)
      this.chips(v, t, v.size, v.seed, sky ? 24 : 16, c, sky ? 0x812310 : 0x063870, sky ? 1.22 : 0.9)
      this.star(vec(v, 0.57), v.size, pearl, clamp(1 - t * 4), 0.16)
    }
    const m = sky && heavy ? 3.2 : heavy ? 1.97 : 1.06
    const fall = 1 - clamp((t - (heavy ? 0.32 : 0.08)) / (v.life - 0.25))
    if (fall > 0) {
      const tip = shift(pt, 0.38 * s * m * fall, (0.91 + 0.25 * fall) * m * fall, -0.21 * m)
      this.blade(pt, tip, m * 0.102, c, fall * 0.81, heavy)
      this.f.line(pt, tip, m * 0.45, c, fall * 0.46, 0, 0.013)
    }
  }
}
