import { clamp, TAU, reduced, type Pos } from './common'
import type { V } from './geometry'
import { vec, polar, mix } from './paint'
import { Ink, type Flash, arc, shift, hash, out, orbit, pearl, sun, turquoise } from './fxShape'
import { dragonPath, phoenixPose } from './spirits'
import type { Shot, Zone } from './sim'

const ember = 0xff3409
export class SpiritArts extends Ink {
  wings(v: Flash) {
    const t = v.age,
      a = v.angle ?? 0,
      { f, b } = this
    const open = out(t / 0.47),
      k = clamp(1 - (t - 0.28) / 1.17)
    for (const d of [-1, 1]) {
      // Two sheaves of incandescent feathers peel away from the flight path.
      for (let i = 0; i < 13; i++) {
        const s = i / 12,
          w = clamp(open * 1.55 - s * 0.51)
        const high = 3.36 - 1.89 * s + Math.sin(t * 6 + s * 2.31) * 0.24
        const tip = orbit(v, a, d * (4.36 - 2.24 * s * s) * open, 1.79 - 3.88 * s + t * 1.54, 0.46 + high * w)
        const root = orbit(v, a, 0.23 * d * (1 + s), s * 0.32 - 0.12, 0.87)
        const mid = mix(root, tip, 0.63)
        const left = shift(mid, 0, 0.12, -0.24),
          right = shift(mid, 0, -0.17, 0.18)
        const o = (1 - 0.42 * s) * k * w
        b.quad(root, left, tip, right, 0xab1807, 0.05 * o, 0.66 * o, o, 0.54 * o)
        f.quad(root, left, tip, right, ember, 0.1 * o, 0.85 * o, 0.52 * o, 0.77 * o)
        f.line(root, tip, 0.027, i % 3 ? 0xff7112 : 0xffcf3b, 0.03 * o, 0.72 * o, 0.067)
        f.line(left, tip, 0.051, sun, o, 0, 0.021)
        f.glow(tip, 0.59, 0xff4708, 0.65 * o)
        f.glow(mid, 0.44, 0xff2303, 0.42 * o)
        const drift = shift(tip, d * t * 0.75, t * t * 0.94, Math.sin(t * 3 + i) * 0.57)
        f.line(tip, drift, 0.045, sun, 0, k, 0.017)
        f.glow(drift, 0.21, 0xffbe56, 0.97 * k)
      }
    }
    this.shock(v, t, 2.49, 0xff5400, 0.76)
  }
  bird(q: Shot) {
    const { wing, y, scale, age } = phoenixPose(q)
    const { f } = this,
      bright = clamp(scale)
    const root = vec(q, y)
    f.glow(root, 2.33, 0xff4500, 0.51 * bright)
    for (const d of [-1, 1]) {
      const path = (s: number, w: number) => {
        const flap = Math.sin(wing) * 1.97 * Math.cos(s * 3.1)
        return orbit(
          q,
          q.a,
          d * (2.12 * Math.cos(wing) + s * 0.69 + arc(s) * 0.42 - w) * scale,
          (0.53 - s * 5.42) * scale,
          y + (0.32 + flap - s * 0.69) * scale
        )
      }
      this.ribbon(
        s => path(s, 0),
        s => path(s, 0.96 * arc(s)),
        0xff7014,
        0.89 * bright,
        age * 3,
        0.117,
        21,
        0xab2409
      )
      this.star(path(0, 0), 0.63, pearl, 0.91 * bright, 0.23)
      for (let i = 0; i < 5; i++) {
        const pt = path(i * 0.21, 0.15)
        f.glow(pt, 0.74, i % 2 ? 0xffaa0a : 0xff4702, bright * 0.62)
      }
    }
    for (let i = -2; i <= 2; i++) {
      const line = (u: number, h: number) =>
        orbit(
          q,
          q.a,
          i * (0.29 + 0.35 * u) * scale,
          -0.91 - 5.53 * u,
          y - u + Math.sin(age * 18 - u * 6 + i * 1.5) * 0.36 + h
        )
      this.ribbon(
        u => line(u, 0),
        u => line(u, 0.49 * arc(u)),
        i % 2 ? ember : sun,
        bright * 0.76,
        age * 4,
        0.072,
        15
      )
    }
  }
  fire(z: Zone) {
    const { f, b } = this,
      t = z.duration - z.life,
      o = clamp(z.life * 1.53) * out(t / 0.162)
    const a = z.heading ?? 0,
      r = z.r
    const core = vec(z, 0.05)
    b.glow(core, r * 1.46, 0x470515, o * 1.41, true)
    f.glow(core, r * 1.25, 0xff2501, 0.69 * o, true)
    for (let i = 0; i < (reduced ? 5 : 12); i++) {
      const s = z.id * 18 + i,
        seed = hash(s),
        base = orbit(z, a, (hash(s + 112) - 0.5) * 2.17, (hash(s + 16) - 0.5) * 1.71, 0.081)
      const age = (t * (1.13 + seed * 0.86) + seed * 13) % 1
      const k = o * arc(age) ** 0.56,
        high = (0.31 + seed * 0.71) * age
      const tip = shift(base, (Math.sin(age * 6 + s) * 0.22 + 0.12) * age, high, 0.12 * Math.cos(s))
      const mid = mix(base, tip, 0.44)
      const w = 0.13 + 0.15 * seed
      b.tri(shift(base, -w, 0, 0), shift(base, w, 0, 0), tip, 0xd32800, 0.31 * k, 0.34 * k, 0.48 * k)
      f.line(base, tip, w * 1.79, ember, 0.92 * k, 0.23 * k, 0.02)
      f.line(base, mid, w * 0.69, sun, k, 0.35 * k, 0.02)
      f.glow(mid, 0.51, 0xff4600, 0.67 * k)
      f.line(tip, shift(tip, 0.05, 0.157, 0), 0.041, sun, 0.85 * k, 0, 0.029)
    }
  }
  meteor(z: Zone) {
    const t = z.duration - z.life,
      u = t / z.duration,
      i = z.beat ?? 0
    const { b, f } = this
    const c = Math.sin(i * 4 + 1) * 0.54 - 0.33
    const r = z.r * out(u * 2.37),
      rise = out(u * 3)
    const altitude = 0.09 + 5.66 * (1 - u ** 1.84)
    const m = shift(vec(z, altitude), c * altitude, 0, -0.21 * altitude)
    const size = i === 4 ? 0.81 : 0.61
    b.glow(vec(z, 0.063), r * 1.39, 0x511012, rise, true)
    f.glow(vec(z, 0.063), r * 1.13, ember, 0.71 * rise, true)
    for (let j = 0; j < 5; j++) {
      const a = (TAU * j) / 5 + t * 2
      f.band(z, r, 0.041, sun, 0.88 * rise, a, 0.87, 0.074, 0, 12)
      f.line(polar(z, a, r, 0.084), polar(z, a, r * 0.64, 0.083), 0.081, ember, rise, 0, 0.006)
    }
    f.glow(m, size * 2.46, ember, 1.52)
    for (let j = 0; j < 8; j++) {
      const az = j * 2.4
      const path = (s: number, w: number) => {
        const angle = az + u * 2.7 + s * 3.64
        const h = s * (2 + 2.23 * hash(i + j))
        const w0 = size * (1.13 - 0.69 * s - w)
        return shift(m, c * h + Math.cos(angle) * w0, h, -0.21 * h + Math.sin(angle) * w0)
      }
      this.ribbon(
        s => path(s, 0),
        s => path(s, 0.65),
        j % 2 ? 0xff4402 : 0xff9110,
        0.79,
        u * 6,
        0.057,
        12,
        0xa01501,
        s => 1 - s
      )
    }
    // Rotating mineral plates separated by bright, widening veins.
    const vertex = (a: number, y: number, r: number): V =>
      shift(m, size * r * Math.cos(a), size * y, size * r * Math.sin(a))
    for (let j = 0; j < 9; j++) {
      const th = t * 5.4 + (j * TAU) / 9,
        w = 0.74 + 0.27 * hash(i * 5 + j)
      const p = vertex(th, 0, w),
        q = vertex(th + 0.69, 0, 1.02),
        cap = vertex(th + 0.28, 0.91, 0.16)
      const ridge = vertex(th + 0.23, -0.69, 0.47)
      b.tri(p, q, cap, j % 2 ? 0x62120a : 0x321027, 1)
      b.tri(p, q, ridge, 0xb62502, 1)
      f.line(p, q, 0.086, sun, 1)
      f.line(p, cap, 0.047, ember, 0.8, 1, 0.19)
      f.line(p, ridge, 0.042, sun, 0.94, 0.56, 0.022)
      f.glow(p, 0.42, ember, 0.62)
    }
    f.glow(shift(m, 0, 0.18, 0.31), size * 0.99, sun, 0.85)
  }
  crater(v: Flash) {
    const k = 1 - v.age / v.life,
      t = v.age,
      { f, b } = this
    const last = v.beat === 4
    b.glow(vec(v, 0.06), v.size, 0x20071b, 1.13 * k, true)
    this.shock(v, t, v.size, ember, 0.76)
    this.fractures(v, t, v.size, v.seed, 0xff5a05, last ? 10 : 7, k)
    this.chips(v, t, 2.64, v.seed, last ? 23 : 15, 0xff7607, 0x35132a, last ? 1.27 : 1.07)
    this.star(vec(v, 0.28), v.size, 0xff6a09, clamp(1 - t * 4.66), t)
    for (let i = 0; i < 13; i++) {
      const a = v.seed + (i * TAU) / 13,
        s = hash(i + v.seed)
      const d = 1.92 * out(t * 4) * (0.35 + 0.65 * s)
      const high = clamp(1 - 1.21 * t) * (0.5 + s * 1.84)
      const base = polar(v, a, d, 0.08),
        tip = polar(v, a, d + 0.21, high)
      f.line(base, tip, 0.34, ember, k * 0.77, 0, 0.089)
      f.line(base, tip, 0.083, sun, 0.64 * k, 0, 0.02)
      f.glow(base, 0.78, ember, 0.92 * k * k)
      f.glow(shift(tip, 0, t * 2, 0), 0.15, sun, k)
    }
  }
  dragon(z: Zone, p: Pos) {
    const { f, b } = this,
      t = z.duration - z.life
    const { a, scale, pos } = dragonPath(p, z, 0)
    const head = polar(p, a + 0.28, z.r, pos[1] + 0.11)
    this.star(head, 0.66, sun, scale, 0.34)
    f.glow(pos, 1.72, turquoise, 0.49 * scale)
    const tail = (u: number, w: number) => {
      const { a, r, pos } = dragonPath(p, z, u * 25)
      const d = r + w + 0.2 * Math.sin(u * 21 + t * 7)
      return polar(p, a, d, pos[1] - 0.13)
    }
    const dive = clamp(z.life * 2.76)
    for (const d of [-1, 1]) {
      this.ribbon(
        s => tail(s, d * (0.75 - s * 0.44)),
        s => tail(s, d * (0.29 - s * 0.32)),
        turquoise,
        dive,
        -t * 2.31,
        0.054,
        34,
        0x075965,
        s => clamp((t - s * 0.73) * 4) * (0.86 - 0.62 * s)
      )
      // Fine whiskers trail the dragon pearl ahead of the muzzle.
      const w = (s: number) =>
        polar(
          p,
          a + 0.31 - 0.56 * s,
          z.r + d * (0.25 + 0.83 * arc(s)),
          pos[1] + 0.31 * Math.sin(s * 6.28) + 0.095 * Math.cos(t * 10 + s * 4)
        )
      for (let j = 1; j <= 11; j++) f.line(w((j - 1) / 11), w(j / 11), 0.031, pearl, scale * (1 - j * 0.061))
    }
    for (let i = 0; i < 26; i++) {
      const { pos, scale, a, r } = dragonPath(p, z, i)
      const size = scale * (1 - i * 0.032)
      b.glow(polar(p, a, r, 0.04), 0.93, 0x062938, 0.87 * size, true)
      f.glow(pos, 0.94, turquoise, size * 0.3)
      if (!reduced) {
        const v = polar(p, a, r + Math.sin(i * 19 + t * 5), pos[1] + Math.cos(i + t * 5) * 0.61)
        f.glow(v, 0.27, i % 3 ? turquoise : pearl, size)
        f.line(v, polar(p, a - 0.17, r, pos[1]), 0.039, i % 3 ? turquoise : pearl, size, 0, 0.007)
      }
    }
    for (let j = 0; j < 5; j++) {
      const p0 = a - j * 0.46 - 0.26
      f.band(p, z.r - 0.2 * j, 0.14 + j * 0.041, turquoise, 0.58 * scale, p0, 0.32, 0.06, 0, 8)
    }
    this.shock(p, t, z.r, turquoise, 0.67)
    this.shock(p, t - 2, z.r, 0xffd744, 0.67)
  }
}
