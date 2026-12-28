import { clamp, TAU, reduced, type Pos } from './common'
import type { V } from './geometry'
import { vec, polar, mix } from './paint'
import { Ink, type Flash, shift, screen, arc, out, hash, orbit, from, pearl, sun } from './fxShape'
import type { Enemy, Shot, Zone } from './sim'

const frost = 0x50dcff,
  blue = 0x1049c0,
  white = 0xdcffff
export class ElementArts extends Ink {
  // Two strands of cloud trail the feet, then unravel in place after the dodge.
  step(v: Flash) {
    const { f } = this,
      t = v.age,
      alpha = clamp((v.life - t) / 0.53),
      end = v.to ?? v
    const a = Math.atan2(end.x - v.x, end.z - v.z)
    const d = Math.hypot(end.x - v.x, end.z - v.z)
    f.band(v, 0.29 + out(t * 2.8) * 0.87, 0.085, v.hue, alpha * 0.72, 0, TAU, 0.081, 0)
    f.glow(vec(v, 0.11), 1.51, v.hue, alpha * 0.41, true)
    if (d < 0.09) return
    for (const side of [-1, 1]) {
      const band = (s: number, w: number) => {
        const u = s + (1 - s) * (1 - alpha) ** 1.65
        const angle = u * 4.9 - t * 4.5
        return orbit(
          v,
          a,
          side * ((0.25 + w * 0.21) * Math.cos(angle) + 0.44 * arc(u)),
          d * u,
          0.44 + 0.29 * side * Math.sin(angle) + 0.41 * w + 0.33 * u + 0.35 * t
        )
      }
      this.ribbon(
        u => band(u, 0),
        u => band(u, 0.87),
        side > 0 ? 0x38f4f7 : 0x35caff,
        alpha * 0.89,
        -t * 1.3,
        0.056,
        16,
        0x167589
      )
      for (let i = 0; i < (reduced ? 2 : 6); i++) {
        const u = hash(i * 7.2 + side),
          p = shift(band(u, 0), side * t * hash(i), t * hash(i * 3), 0)
        this.star(p, 0.09 + 0.14 * hash(i * 2.19), i % 3 ? 0x70fff1 : pearl, alpha ** 1.15, 0.72 + t)
      }
    }
    f.glow(vec(end, 0.71), 1.4, 0x65fbff, alpha * 0.6)
  }
  tonic(v: Flash, p: Pos) {
    const { f } = this,
      t = v.age,
      h = v.hue,
      k = clamp((v.life - t) / 0.86)
    const r = out(4.6 * t) * 1.04 * k ** 0.45
    f.glow(vec(p, 0.13), 2.3, h, k * 0.53, true)
    f.band(p, r, 0.14, h, k * 0.78, 0, TAU, 0.069, 0)
    for (let i = 0; i < 3; i++) {
      const helix = (s: number, j: number) =>
        polar(p, (i * TAU) / 3 + 4.7 * s + t * 3.11, r * (1 - 0.56 * s), 0.09 + (0.24 + out(t * 1.72) * 1.83) * s + j)
      this.ribbon(
        s => helix(s, 0),
        s => helix(s, 0.24),
        h,
        k * 0.72,
        t * 0.59,
        0.036,
        17,
        0x067158
      )
      for (let j = 0; j < (reduced ? 1 : 4); j++) {
        const u = (j * 0.25 + t * 0.79 + i * 0.06) % 1
        this.star(helix(u, 0.045), 0.2, h, k * arc(u), 0.68)
      }
    }
  }
  crystal(base: V, tip: V, w: number, k: number) {
    const { b, f } = this
    const core = mix(base, tip, 0.34),
      left = shift(core, -w, 0, 0),
      right = shift(core, w, 0, 0)
    const edge = shift(core, 0.26 * w, 0, w)
    b.quad(base, left, tip, right, 0x0b569d, 0.39 * k, 0.91 * k, 0.96 * k, 0.81 * k)
    f.quad(base, left, tip, edge, frost, 0.1 * k, 0.76 * k, 0.95 * k, 0.13 * k)
    f.quad(base, right, tip, edge, blue, 0.23 * k, 0.58 * k, 0.89 * k, 0.25 * k)
    f.line(left, tip, 0.061, white, 0.8 * k, k, 0.016)
    f.line(edge, tip, 0.051, white, k, 0.81 * k, 0.028)
    f.line(right, tip, 0.046, 0x4b85ff, k, 0.64 * k, 0.01)
    f.glow(tip, w * 2.41, frost, 0.64 * k)
  }
  snowflake(m: Pos, r: number, a: number, k: number) {
    const { f } = this
    for (let i = 0; i < 6; i++) {
      const th = a + (TAU * i) / 6,
        base = vec(m, 0.09),
        p = polar(m, th, r, 0.09)
      f.ray(base, p, 0.093, 0x288fff, k, k, 0.026)
      for (let j = 0; j < 3; j++) {
        const q = mix(base, p, 0.35 + 0.2 * j)
        for (const d of [-1, 1]) {
          const end = polar(from(q), th + d * 0.81, r * (0.29 - j * 0.068), 0.079)
          f.ray(q, end, 0.041, frost, k * 0.81, k, 0.021)
        }
      }
      this.star(p, 0.46, white, k * 0.8, 0.45)
    }
  }
  lotus(v: Flash) {
    const t = v.age,
      { f, b } = this
    const emerge = out(t / 0.37),
      r = v.size,
      k = clamp((v.life - t) / 1.03)
    const floor = r * emerge
    const clear = clamp((t - 0.38) / 0.73)
    b.glow(vec(v, 0.061), r * 1.58, 0x001443, k * emerge * 1.27, true)
    f.glow(vec(v, 0.081), r * 1.13, 0x148bff, k * emerge * 0.64, true)
    this.shock(v, t, r, 0x51dcff, 0.92)
    this.snowflake(v, floor, 0.17, k * (0.36 - 0.17 * clear))
    f.band(v, floor, r * 0.28, blue, k * 0.52, 0, TAU, 0.062, 0)
    // Each petal unfolds from the foot, with two folded faces, a bright ridge and a clear rim.
    for (let ring = 0; ring < 2; ring++) {
      const count = ring ? 8 : 12
      for (let i = 0; i < count; i++) {
        const a = (TAU * (i + 0.5)) / count + ring * 0.31
        const open = out((t - ring * 0.17 - 0.053 * hash(i)) / 0.66)
        if (open <= 0) continue
        const tilt = 1 - open
        const fade = clamp((v.life - t - 0.27 * hash(i + ring * 5)) / 0.96)
        const extent = (ring ? 0.53 : 0.901) * r * (0.19 + 0.81 * open)
        const lift = (ring ? 2.06 : 1.61) + tilt * 1.54
        const glow = fade * clamp(open * 3) * (0.72 + 0.11 * Math.sin(i + t * 4)) * (1 - clear * (ring ? 0.64 : 0.31))
        const petal = (s: number, d: number) => {
          const bulge = arc(s ** 1.17) ** 0.89
          const w = bulge * (ring ? 1.01 : 1.24) * Math.sqrt(open)
          const h = (s ** 2.57 * lift + 0.27 * bulge + 0.32 * Math.abs(d) * bulge) * (0.5 + 0.5 * fade)
          return orbit(v, a, w * d, 0.54 + extent * s, 0.083 + open * h + 0.31 * tilt)
        }
        for (const d of [-1, 1]) {
          let mid = petal(0, 0),
            edge = mid
          for (let j = 1; j <= 9; j++) {
            const u = j / 9,
              o = glow * (0.12 + 0.88 * u ** 1.33)
            const p = petal(u, 0),
              q = petal(u, d)
            b.quad(mid, edge, q, p, d > 0 ? 0x1f55bc : 0x09227b, o * 0.48, o * 0.79, o * 0.79, o * 0.48)
            f.quad(mid, edge, q, p, d > 0 ? 0x249aff : 0x156bf6, o * 0.21, o * 0.75, o * 0.75, o * 0.21)
            f.line(edge, q, 0.059, frost, o, o)
            f.line(edge, q, 0.019, white, o * 0.72, o * 0.9)
            if (d > 0) f.line(mid, p, 0.032, white, o * 0.7, o * 0.74)
            if (j === 4 || j === 6) f.line(p, petal(u + 0.17, d), 0.024, frost, o * 0.78, 0.02, 0.01)
            mid = p
            edge = q
          }
        }
        const tip = petal(1, 0)
        f.glow(tip, 0.96, frost, 0.76 * glow)
        this.star(tip, 0.57, white, glow, 0.27 * Math.sin(a))
      }
    }
    if (reduced) return
    for (let i = 0; i < 46; i++) {
      const a = 2.41 * i,
        r0 = hash(i + 54),
        u = (t * 0.54 + r0) % 1
      const p = polar(v, a + 0.13 * t, r * (0.3 + 0.7 * hash(i * 16)) * emerge, 0.23 + u * 3)
      this.star(p, 0.068 + 0.136 * r0, frost, arc(u) * k, t + a)
    }
  }
  frozen(e: Enemy, time: number) {
    const amount = clamp(e.frozen * 3)
    const size = e.r * (e.boss ? 1.25 : 1.68)
    for (let j = 0; j < 5; j++) {
      const a = (TAU * j) / 5 + e.uid
      const h = amount * (0.81 + 0.32 * Math.sin(j * 4 + e.uid)) * size
      const tip = polar(e, a, size * 0.86, 0.12 + h)
      this.crystal(polar(e, a, size * 0.39, 0.054), tip, 0.2 * size, amount * 0.83)
      this.star(tip, 0.186, white, amount * 0.51, time * 2)
    }
    this.f.glow(vec(e, 0.11), size * 1.5, frost, 0.63 * amount, true)
  }
  wind(z: Zone) {
    const { f, b } = this,
      { r } = z
    const t = z.duration - z.life,
      o = out(t / 0.35) * clamp(z.life * 2.8)
    const force = clamp(1 - (t % 0.36) / 0.33)
    this.shock(z, t, r, 0x91ffb1, 0.64)
    b.glow(vec(z, 0.05), r * 1.33, 0x07382c, 0.7 * o, true)
    f.band(z, r, 0.43, 0x20df62, o * 0.54, 0, TAU, 0.06, 0)
    for (let j = 0; j < 4; j++) {
      const a = (j * TAU) / 4 + t * 4.36
      const path = (s: number, w: number) => {
        const radius = (0.71 + 0.29 * out(s)) * (r - 0.23 * (j % 2)) * (0.77 + 0.23 * o)
        const theta = a + (s - 1) * (j % 2 ? 2.34 : 3.25)
        const y = 0.16 + 1.67 * s ** 1.6 + 0.21 * Math.cos(2 * theta + t)
        return polar(z, theta, radius - w * 0.52, y - w * 0.67 + 0.1)
      }
      this.ribbon(
        s => path(s, 0),
        s => path(s, 0.72 * arc(s)),
        j % 2 ? 0x4bff9d : 0x7effc3,
        (0.72 + force * 0.33) * o,
        -t * 1.33,
        0.074,
        24,
        0x046448
      )
      const tip = path(0.93, 0),
        end = path(0.72, 0.42)
      f.line(tip, end, 0.04, pearl, 0.84 * o, 0.13 * o, 0.145)
      this.star(tip, 0.56, 0xadff85, o, 0.74)
    }
    for (let i = 0; i < (reduced ? 7 : 37); i++) {
      const age = (i * 0.269 + t * (0.66 + 0.51 * hash(i))) % 1,
        w = arc(age)
      const a = i * 2.4 + t * (3.2 + 1.43 * hash(i * 31)),
        d = r * (0.52 + age * 0.56)
      const y = 0.1 + age * age * 2.81
      const p = polar(z, a, d, y),
        tail = polar(z, a - 0.113, d, y - 0.06)
      const s = 0.116 * Math.sin(a + i)
      const color = i % 3 ? 0x86ff9b : 0xffec74
      b.tri(p, shift(tail, 0.031, s, 0.023), shift(tail, -0.031, -s, -0.023), 0x14805e, 0.87 * o * w)
      f.tri(p, shift(tail, 0.031, s, 0.023), tail, color, o * w, 0, o * w * 0.7)
      f.line(p, polar(z, a - 0.42, d - 0.13, y - 0.11), 0.027, color, w * o, 0, 0.004)
      f.glow(p, 0.23, color, o * w * 0.67)
    }
  }
  vortex(z: Zone) {
    const { f, b } = this,
      t = z.duration - z.life,
      r = z.r
    const collapse = 1 - clamp(z.life / 0.46) ** 0.52
    const flare = out(t / 0.26),
      o = (1 - 0.68 * collapse) * flare
    const d = r * flare * (1 - collapse * 0.84),
      speed = t * 2.33 + collapse * 3.4
    b.glow(vec(z, 0.073), d * 1.65, 0x08021a, o * 2.63, true)
    b.band(z, d * 0.86, d * 0.86, 0x180627, 0.63 * o, 0, TAU, 0.053, 0.98 * o)
    for (let j = 0; j < 5; j++) {
      const base = (j * TAU) / 5 + speed
      const path = (s: number, w: number) => {
        const radius = d * (1.05 - 0.91 * s) - w
        return polar(z, base + s * 3.61 + 0.91 * s * s, radius, 0.091 + 0.49 * s * s)
      }
      const hue = j % 2 ? 0xbe39ff : 0x5041ff
      this.ribbon(
        s => path(s, 0),
        s => path(s, arc(s) * 1.29),
        hue,
        0.79 * o,
        -speed,
        0.04,
        32,
        0x280250
      )
      for (let i = 0; i < 11; i++) {
        const u = (i * 0.187 + t * (0.51 + 0.18 * hash(i))) % 1,
          k = arc(u) * o
        const pt = path(u, (hash(i + j * 17) - 0.5) * 0.98)
        const q = path(Math.min(1, u + 0.046), 0)
        f.line(pt, q, 0.035, j % 2 ? 0x9fc2ff : 0xe572ff, 0.1 * k, k, 0.063)
        if (i % 3 === 0) this.star(q, 0.19, 0xa795ff, k, j)
        else f.glow(q, 0.21, hue, k)
      }
    }
    // A tilted accretion disk feeds into a small, genuinely dark centre.
    const center = vec(z, 1.06 + Math.sin(t * 4) * 0.13)
    const core = (0.61 + 0.055 * Math.cos(t * 8)) * flare * (1 - collapse * 0.64)
    const rim = (a: number, l: number) => screen(center, a, l * core)
    for (let i = 0; i < 40; i++) {
      const a = (i / 40) * TAU,
        h = a + TAU / 40
      b.tri(center, rim(a, 1.22), rim(h, 1.22), 0x09031d, o, o, o)
      f.line(rim(a, 1.06), rim(h, 1.06), 0.125, 0x8227ff, o * 0.56)
      f.line(rim(a, 1.08), rim(h, 1.08), 0.032, 0xffb4fc, o * 0.93)
      f.line(rim(a, 1.09), rim(a, 1.68), 0.138, 0x801dff, 0.72 * o, 0, 0.211)
    }
    for (let j = 0; j < 2; j++) {
      const path = (u: number, w: number) => {
        const a = u * 3.59 + speed * 2 + j * Math.PI,
          l = (2.73 - 1.65 * u) * core + w
        return shift(center, Math.cos(a) * l, Math.sin(a) * l * 0.37 + Math.cos(a) * l * 0.32, Math.sin(a) * l * 0.79)
      }
      this.ribbon(
        s => path(s, 0),
        s => path(s, 0.33 * arc(s)),
        0xe759ff,
        o * 1.13,
        -speed,
        0.064,
        28
      )
    }
    if (z.life < 0.53) {
      this.star(center, 2.43 * collapse, 0xff76ed, collapse * 1.08, 0.42)
      f.band(z, d, 0.131, 0x9367ff, collapse * 0.89)
    }
  }
  collapse(v: Flash) {
    const { f, b } = this,
      t = v.age,
      k = 1 - t / v.life
    const center = vec(v, 0.96)
    b.glow(center, 3.6 * k, 0x12021d, k * 1.51)
    this.star(center, 4.71, 0xb33aff, clamp(1 - t / 0.51), 0.23)
    this.fractures(v, t, v.size, v.seed, 0x8f38ff, 13, 0.81 * k)
    this.shock(v, t, v.size, 0x9e30ff, 0.95)
    this.chips(v, t, 4.6, v.seed, 28, 0xb883ff, 0x170b29)
    for (let i = 0; i < 34; i++) {
      const a = i * 2.41,
        w = hash(i + 34),
        d = v.size * (0.44 + 0.56 * w)
      const u = clamp(t * (1.1 + w)),
        p = polar(v, a, d * out(u), 1 + Math.sin(i) * 0.83)
      const tail = polar(v, a, d * out(u * 0.65), 0.93 + Math.sin(i) * 0.69)
      f.line(tail, p, 0.014, 0xe5a2ff, 0, k * 0.91, 0.083)
      f.glow(p, 0.24, 0xde85ff, k)
    }
  }
  drain(v: Flash, p: Pos) {
    const { f } = this,
      t = v.age,
      k = 1 - t / v.life
    const a = v.angle ?? 0
    const start = vec(v, 1.04),
      end = vec(p, 1.17)
    // Each tether starts at a real victim and follows the player if they dodge away.
    for (const d of [-1, 1]) {
      const u = clamp((t - 0.13 - 0.17 * (d + 1) - 0.04 * Math.sin(v.seed)) / 0.69)
      if (u <= 0 || u >= 1) continue
      const at = (s: number) => {
        const m = mix(start, end, s ** 1.44),
          h = arc(s)
        return shift(m, Math.cos(a) * d * h * 1.16, h * (0.6 + d * 0.81), -Math.sin(a) * d * h * 1.16)
      }
      const bright = arc(u) ** 0.53
      const path = (s: number) => at(Math.max(0, u - 0.46 * (1 - s)))
      this.ribbon(
        path,
        s => shift(path(s), 0.08 * d, 0.29 * arc(s), 0),
        0xff122b,
        bright,
        t,
        0.091,
        18,
        0x810014,
        s => s
      )
      this.star(at(u), 0.53, 0xff465d, bright, 0.27 + d * t)
    }
    f.glow(start, 0.91, 0xff073c, k ** 3)
    this.b.glow(vec(v, 0.06), 1.43, 0x780321, k * k, true)
  }
  guard(z: Zone, hit: number) {
    const { b, f } = this,
      t = z.duration - z.life
    const form = out(t / 0.36),
      r = z.r * (0.33 + 0.67 * form)
    const k = clamp(0.81 + 0.12 * Math.sin(t * 3) + 0.3 * clamp(1 - t)) * form
    if (hit > 0) {
      f.glow(vec(z, 1.31), 2.4, sun, hit * 1.31)
      f.band(z, r, 0.18, 0xffb124, hit, 0, TAU, 0.18 + 1.81 * (1 - hit), 0)
    }
    this.shock(z, t, r * 1.7, sun, 0.64)
    f.glow(vec(z, 1.16), r * 1.91, 0xff8303, k * 0.32)
    f.seal(z, r, sun, k * 0.74, -t * 0.74, 0.06, false)
    const pt = (th: number, v: number) => polar(z, th, r * Math.cos(v), 1.18 + r * Math.sin(v))
    const bands = 10
    // Hinged panels around a transparent dome, brightest on the silhouette.
    for (let j = 0; j < bands; j++) {
      const a = (TAU * j) / bands + 0.57 * t,
        span = Math.PI / bands
      const h = clamp(1 - 0.64 * Math.cos(a)) * k
      for (let i = 0; i < 3; i++) {
        const theta = a + (i % 2) * span,
          v = -0.49 + i * 0.69
        const top = pt(theta, v + 0.52),
          bottom = pt(theta, v - 0.51)
        const right = pt(theta + span * 0.97, v),
          left = pt(theta - span * 0.97, v)
        b.quad(top, right, bottom, left, 0xff780d, 0.037 * h, 0.111 * h, 0.023 * h, 0.07 * h)
        for (const side of [left, right]) {
          f.line(side, top, 0.02, sun, 0.69 * h, 0.29 * h)
          f.line(side, bottom, 0.014, 0xffce6a, 0.37 * h, 0.18 * h)
        }
        f.glow(top, 0.25, 0xffd36a, h * 0.6)
      }
      if (j % 2) continue
      const p = polar(z, a, r + 0.089, 1.17 + 0.16 * Math.sin(a * 3 - t * 4))
      const rune = (x: number, y: number) => orbit(from(p), a, x, 0, p[1] + y)
      const glow = clamp(h + 0.32)
      b.quad(rune(0, 0.59), rune(0.26, 0), rune(0, -0.59), rune(-0.26, 0), 0x8c3606, 0.49 * glow)
      for (const s of [-1, 1]) {
        for (const d of [-1, 1]) f.line(rune(0, 0.59 * s), rune(0.26 * d, 0), 0.046, 0xffcf42, glow, 0.67 * glow)
        f.line(rune(0, 0.12 * s), rune(0.135 * s, 0), 0.035, pearl, glow)
      }
      f.ray(rune(0, 0.37), rune(0, -0.37), 0.046, 0xffb514, glow)
      this.star(p, 0.32, pearl, glow * 0.64, 0.3)
    }
    this.star(vec(z, 1.18 + r), 0.56, sun, 0.75 * k, 0.3)
  }
  shatter(v: Flash) {
    const k = 1 - v.age / v.life
    this.shock(v, v.age, 3.5, sun)
    this.shock(v, v.age - 0.13, 2.95, pearl, 0.74)
    this.chips(v, v.age, 3.7, v.seed, 19, 0xffdb6e, 0x975113)
    for (let i = 0; i < 20; i++) {
      const a = (TAU * i) / 20
      const pt = polar(v, a, 1.24 + out(v.age * 1.72) * 2.66, k * (0.71 + 1.52 * hash(i + 17)))
      this.f.line(pt, shift(pt, Math.cos(i) * 0.23, 0.54 * k, 0), 0.116, sun, k, 0.1 * k, 0.023)
      this.star(pt, 0.27, pearl, k, 0.39)
    }
  }
  spear(q: Shot) {
    const p = vec(q, 1.08),
      h = q.a + Math.PI
    const end = polar(q, h, 2.27, 0.84)
    this.crystal(end, p, 0.201, 0.92)
    for (const s of [-1, 1]) {
      const wing = orbit(q, h, 0.278 * s, 1.81, 0.91 + 0.11 * s)
      this.f.tri(mix(p, end, 0.33), end, wing, 0x2aa4ff, 0.9, 0.25, 0.81)
      this.f.line(p, wing, 0.066, white, 0.51, 0.73, 0.016)
    }
    this.star(p, 0.74, frost, 0.96, 0.28)
    this.f.line(p, end, 0.81, 0x36c7ff, 0.29, 0, 0.41)
  }
  icePath(v: Flash) {
    const t = v.age,
      k = 1 - t / v.life
    for (let j = -2; j <= 2; j++) {
      const a = (v.angle ?? 0) + j * 0.266,
        len = Math.min(t, 0.83) * 17
      const p = polar(v, a, len, 1.08)
      const start = polar(v, a, 1, 0.63)
      this.f.line(start, p, 0.13, 0x35baff, 0, 0.84 * k, 0.041)
      this.f.line(start, p, 0.52, 0x2793ff, 0, 0.53 * k, 0.12)
      this.b.line(vec(v, 0.079), polar(v, a, len, 0.079), 0.374, 0x133685, 0.26 * k, 0, 0.61)
      for (let i = 0; i < 12; i++) {
        const d = (i + 1) * 0.96,
          e = t - d / 17
        if (e < 0) break
        const off = hash(j * 19 + i) - 0.5,
          sz = 0.27 + Math.abs(off) * 0.83
        const q = polar(v, a, d, 0.07)
        const fade = clamp(1 - e / 1.13)
        const tip = shift(q, off * 0.37, sz * out(e / 0.31) * fade, off * 0.44)
        if (i % 2 === 0) this.crystal(q, tip, sz * 0.17, fade * 0.85)
        this.f.glow(tip, 0.44, frost, fade * 0.74)
        this.f.line(q, polar(v, a, d + 0.77, 0.077), 0.075, frost, fade, 0, 0.02)
      }
    }
  }
}
