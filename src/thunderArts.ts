import { along, clamp, TAU, reduced } from './common'
import { Ink, type Flash, arc, hash, shift, screen, sun, pearl, from } from './fxShape'
import { vec, mix, polar } from './paint'
import { ageOf, aftershock, pearl as orb, track, travel, waveRadius } from './thunder'
import type { Enemy, Zone } from './sim'
import type { V } from './geometry'

const violet = 0x9b38ff,
  blue = 0x356bff,
  ink = 0x130e35,
  white = 0xefffff
const frame = (t: number) => Math.floor(t * (reduced ? 4 : 14))

export class ThunderArts extends Ink {
  // A sharply broken leader, intermittent hairline branches and a cool penumbra.
  spark(a: V, b: V, h: number, w: number, k: number, seed: number, jitter = 0.24, n = 9, forks = 1) {
    if (k < 0.014) return
    const f = this.f
    let p = a
    for (let j = 1; j <= n; j++) {
      const u = j / n,
        x = seed + j * 2.41
      const q =
        j === n
          ? b
          : shift(
              mix(a, b, u),
              (hash(x) - 0.5) * 2 * jitter,
              (hash(x + 17) - 0.5) * 1.56 * jitter,
              (hash(x + 8) - 0.5) * 1.63 * jitter
            )
      const width = w * (0.62 + 0.7 * hash(x + 4))
      this.b.line(p, q, width * 2.14, ink, 0.46 * k)
      f.line(p, q, width * 5.9, h, 0.23 * k)
      f.line(p, q, width * 2.5, h, 0.72 * k)
      f.line(p, q, width, white, 1.44 * k)
      if (forks && j % n > 0 && j % 4 === 2) {
        const tip = shift(
          mix(q, b, 0.34),
          (hash(x + 6) - 0.5) * jitter * 7,
          (hash(x + 11) - 0.5) * jitter * 3,
          (hash(x + 2) - 0.5) * jitter * 6
        )
        this.spark(q, tip, h, w * 0.44, k * 0.67, x + 4, jitter * 0.44, 4, 0)
      }
      p = q
    }
  }
  mark(e: Enemy, time: number) {
    const s = clamp((e.chargedUntil - time) * 3)
    for (let j = 0; j < e.charges; j++) {
      const a = time * 3 + j * Math.PI
      const v = polar(e, a, e.r * 1.32, 0.56 + 0.19 * Math.sin(a * 3))
      this.f.glow(v, 0.45, 0x3d9aff, s)
      this.f.line(shift(v, -0.02, 0.18, 0), shift(v, -0.086, 0, 0), 0.034, white, s)
      this.f.line(shift(v, -0.086, 0, 0), shift(v, 0.068, 0.039, 0), 0.049, 0x7cceff, s)
      this.f.line(shift(v, 0.068, 0.039, 0), shift(v, -0.013, -0.13, 0), 0.035, white, s)
    }
  }
  ring(z: Zone, t: number, k: number) {
    const back = t >= 1.02,
      r = waveRadius(t),
      h = z.hue,
      spin = t * (back ? -3 : 3)
    const o = k * clamp(r * 1.2)
    this.f.seal(z, 1.3 + 0.36 * Math.sin(t * 3), h, 0.53 * k, spin, 0.057, false)
    if (o < 0.02) return
    for (let j = 0; j < 2; j++) {
      const y = 0.14 + j * 0.98,
        d = r * (j ? 0.93 : 1),
        a = spin * (j ? -1 : 1)
      const pos = (s: number, l = 0) =>
        polar(
          z,
          a + s * TAU,
          d + 0.14 * Math.sin(9 * TAU * s + t * 8) + l * (back ? 0.7 : -0.7),
          y + 0.21 * Math.sin(TAU * s * 3 + t * 7) + (j ? -l * 0.61 : l * 0.56)
        )
      this.ribbon(
        u => pos(u),
        u => pos(u, 1),
        j ? 0x0877ff : h,
        0.91 * o,
        t * 1.9,
        0.112,
        78,
        0x0c226a,
        () => 1
      )
      for (let i = 0; i < 12; i++) {
        const u = i / 12
        this.spark(pos(u), pos(u + 1 / 12), h, 0.035, 0.85 * o, i * 61 + frame(t), 0.17, 6, 0)
        if (j && i % 2 === 0) {
          this.spark(
            pos(u),
            polar(z, a + TAU * u - 0.26, d * 1.06, 0.12),
            blue,
            0.032,
            0.83 * o,
            i + frame(t),
            0.19,
            7,
            1
          )
          this.star(pos(u), 0.6, h, o, a)
        }
      }
    }
    this.b.band(z, r, 0.36, ink, o * 0.6, 0, TAU, 0.046, 0)
    this.f.band(z, r, 0.46, h, o * 0.59, 0, TAU, 0.082, 0)
    if (back) this.shock(z, t - 1.76, 2.56, h, k)
  }
  cage(z: Zone, t: number, k: number) {
    const f = this.f,
      r = z.r,
      h = z.hue,
      rot = z.heading! + 0.23
    const beat = clamp(1 - ((t + 0.52) % 0.81) * 2.6) * Number(t >= 0.29 && t < 3.95)
    this.b.band(z, r, r, ink, 0.34 * k, 0, TAU, 0.048, 0.19 * k)
    f.seal(z, r, h, 0.56 * k, t * 0.32, 0.076, true)
    for (let j = 0; j < 5; j++) {
      const a = rot + (j * TAU) / 5,
        v = along(z, a, r - 0.18)
      const rise = clamp((t - j * 0.042) * 7) * k
      const y = (2.82 + 0.38 * Math.sin(j + t * 4) + 1.24 * beat) * rise
      const p = vec(v, 0.093),
        top = vec(v, y)
      const next = polar(z, a + TAU / 5, r - 0.18, 0.25)
      this.b.line(p, top, 0.44, ink, 0.62 * rise)
      f.glow(p, 2.43, h, rise)
      f.band(v, 0.77, 0.054, 0xf0bbff, k, 0, TAU, 0.082, k, 20)
      f.band(v, 0.52, 0.19, h, k, 0, TAU, 0.079, 0, 19)
      f.ray(p, top, 0.33, h, (0.77 + beat) * rise, 0.24 * rise, 0.21)
      this.spark(p, top, h, 0.069 + beat * 0.06, rise, j + frame(t) * 2.2, 0.23, 13, 1)
      this.star(top, 0.78 + beat * 0.63, h, rise, a)
      for (let n = 0; n < 2; n++) {
        const path = (u: number, l: number) =>
          polar(v, t * 4 + u * 6 + n * 3.14, 0.12 + l + 0.28 * Math.sin(u * 3.14), y * u)
        this.ribbon(
          u => path(u, 0.13),
          u => path(u, 0),
          h,
          rise * 0.74,
          t,
          0.034,
          14
        )
      }
      this.spark(p, next, h, 0.029, 0.65 * rise, j * 7.2 + frame(t), 0.21, 12, 0)
      const other = polar(z, a + (TAU * 2) / 5, r - 0.18, 0.078)
      f.line(p, other, 0.043, h, rise * (0.42 + 0.52 * beat))
      if (beat > 0.02) this.spark(top, vec(z, 0.24), h, 0.033, beat * 0.81, j + frame(t), 0.34, 10, 0)
    }
  }
  sweep(z: Zone, t: number, k: number) {
    const rush = z.art === 21,
      h = z.hue,
      d = aftershock(z, t)
    for (let j = -1; j <= 1; j++) {
      const s = travel(z, j),
        key = frame(t) + j * 11
      const at = (dist: number, y = 0.089) => vec(track(z, j, dist), y)
      const min = rush ? -2.4 : 0
      if (s <= min) continue
      const o = k * clamp((s - min) * 2)
      const trail = (u: number) => at(s - (s - min) * u)
      this.b.line(trail(0), trail(1), rush ? 0.78 : 0.44, ink, 0.69 * o, 0.24 * o, 0.08)
      this.spark(trail(0), trail(1), h, 0.049, o * 0.84, key, 0.25, Math.ceil((s - min) * 1.74), 1)
      const fade = o * clamp((rush ? 12.4 - s : 11.8 - s) * 0.51)
      if (!rush && fade > 0.01) {
        this.blade(at(s, 1.33), at(s - 2.86, 0.83), 0.35, h, 1.5 * fade)
        this.star(at(s, 1.33), 1.25, white, fade, j * 0.19)
        for (let side = -1; side <= 1; side += 2) {
          const path = (u: number, inner: number) =>
            shift(
              at(s - u * 4.73, 1.33 - u * 0.76),
              Math.cos(z.heading!) * u * side * (0.71 - inner),
              0.22 * Math.sin(6 * u),
              -Math.sin(z.heading!) * u * side * (0.71 - inner)
            )
          this.ribbon(
            u => path(u, 0),
            u => path(u, 0.48),
            h,
            fade,
            t,
            0.106,
            21,
            0x17155b
          )
          this.spark(at(s, 1.33), path(0.96, 0), blue, 0.061, fade, key + side, 0.28, 14)
        }
      } else if (rush && fade > 0.01) {
        this.f.glow(at(s, 1.1), 2.9, h, 0.95 * fade)
        for (const side of [-1, 1]) {
          const path = (u: number, l: number) =>
            shift(
              at(s - 0.27 - 4 * u, 1.1 + 0.48 * Math.sin(t * 16 + u * 8 + j) + l),
              Math.cos(z.heading!) * side * (0.42 + 0.54 * u),
              0,
              -Math.sin(z.heading!) * side * (0.42 + 0.54 * u)
            )
          this.ribbon(
            u => path(u, 0.44),
            u => path(u, 0),
            h,
            0.89 * fade,
            t,
            0.078,
            17
          )
          this.spark(path(0.02, 0.57), path(0.89, 0.21), h, 0.043, fade, key + side, 0.33, 14)
        }
      }
      const echo = rush ? t > 0.78 && t < 2.5 : t > 1.09 && t < 2.08
      if (echo) {
        const pos = track(z, j, d)
        this.spark(at(d), at(d, 1.6 + hash(key) * 1.8), rush ? sun : h, 0.107, o, key, 0.33, 9)
        this.star(at(d, 0.29), 1.68, rush ? sun : h, o, key * 0.12)
        this.f.glow(at(d), 3.1, h, o, true)
        this.chips(pos, (t * 1.51) % 0.49, 1.32, key * 0.17, 6, h, ink)
      }
    }
  }
  orbs(z: Zone, t: number, k: number) {
    const h = z.hue,
      f = this.f
    for (let j = 0; j < 2; j++) {
      const path = (u: number) => {
        const p = orb(z, t - u * 0.51, j)
        return vec(p, p.y)
      }
      const v = path(0)
      this.ribbon(
        path,
        u => shift(path(u), 0, -0.5 * (1 - u), 0),
        h,
        k * 1.04,
        t,
        0.13,
        30,
        0x035f7a,
        u => 1 - u
      )
      this.spark(v, path(0.54), h, 0.03, 0.83 * k, j + frame(t), 0.19, 11)
      this.b.glow(v, 1.25, 0x02253d, 1.8 * k)
      f.glow(v, 1.54, h, 1.09 * k)
      for (let n = 0; n < 3; n++) {
        const track = (u: number, l: number) => screen(v, t * 4 + u * 5.1 + (n * TAU) / 3, (0.16 + l + u * 0.29) * k)
        this.ribbon(
          u => track(u, 0),
          u => track(u, -0.17),
          h,
          1.36 * k,
          -t,
          0.071,
          23
        )
      }
      this.star(v, 0.73, pearl, 0.87 * k, t * 1.5)
      f.glow(vec(from(v), 0.067), 1.67, h, 0.67 * k, true)
    }
  }
  drum(z: Zone, t: number, k: number) {
    const f = this.f,
      h = z.hue
    f.seal(z, 2.16, h, 0.54 * k, -t, 0.07, false)
    for (let j = 0; j < 6; j++) {
      const a = t * 1.33 + (TAU * j) / 6
      const path = (u: number, l: number) =>
        polar(z, a - u * 0.81, 1.39 + u * 0.92, 0.14 + 0.77 * Math.sin(u * 3 - t * 8) * u + 0.2 + l)
      this.ribbon(
        u => path(u, 0.31),
        u => path(u, 0),
        j % 2 ? h : sun,
        k * 0.9,
        t,
        0.058,
        16,
        0x7f130b
      )
      if (j % 2 === 0) this.spark(path(0.2, 0.37), path(1, 0.2), h, 0.049, k, j + frame(t), 0.164, 7)
    }
  }
  cloud(z: Zone, t: number, k: number) {
    const f = this.f,
      u = clamp((t - 3.47) / 0.73),
      r = z.r
    const y = 5.16,
      spin = t * 1.57,
      s = k * clamp((4.92 - t) * 1.61)
    this.b.band(z, r, r, ink, 0.36 * s, 0, TAU, 0.042, 0.14 * s)
    f.seal(z, r, u > 0.4 ? sun : violet, 0.61 * s, -t * 0.34, 0.065)
    f.band(z, r * 0.9, 0.072, sun, 0.58 * s)
    for (let j = 0; j < 9; j++) {
      const a = (TAU * j) / 9
      const q = polar(z, a - t * 0.34, r * 0.84, 0.092)
      this.star(q, 0.45, sun, s * (j < z.beat! ? 1.25 : 0.35), a)
      const h = j % 3 === 0 || u > 0.43 ? sun : violet
      const path = (v: number, i: number) =>
        polar(
          z,
          a + spin + v * 2.95,
          (0.39 + v * 3.76 - i) * (1 - u * 0.48),
          y + v * 0.73 - 0.52 * Math.sin(v * 3.74 + t + j)
        )
      this.ribbon(
        v => path(v, 0.01),
        v => path(v, 0.73),
        h,
        (0.44 + u * 0.29) * s,
        t,
        0.076,
        26,
        ink
      )
      this.b.glow(path(0.75, 0.18), 2.81, ink, 0.42 * s)
      f.glow(path(0.61, 0), 1.78, h, 0.27 * s)
      if (j % 3 === 0) this.spark(path(0.53, 0.02), path(0.86, 0.15), h, 0.056, 0.86 * s, frame(t) + j, 0.28, 12)
    }
    f.glow(vec(z, y), 2.21, sun, s * (0.51 + u))
    if (t > 3.49 && t < 4.22) {
      this.star(vec(z, y), 3.19 * u, sun, s, spin)
      for (let j = 0; j < 3; j++)
        this.spark(polar(z, spin + j * 2, 4.1, 0.08), vec(z, y), sun, 0.055, u * s, frame(t) + j, 0.47, 16)
    }
  }
  zone(z: Zone) {
    const t = ageOf(z),
      k = clamp(t * 7) * clamp(z.life * 3)
    switch (z.art) {
      case 16:
        return this.ring(z, t, k)
      case 17:
        return this.cage(z, t, k)
      case 18:
      case 21:
        return this.sweep(z, t, k)
      case 19:
        return this.orbs(z, t, k)
      case 20:
        return this.drum(z, t, k)
      case 22:
        return this.cloud(z, t, k)
    }
  }
  // A single moving front with short, individually timed forks to the hit positions.
  surge(v: Flash) {
    const { f, b } = this
    const t = v.age,
      u = t / v.life,
      k = 1 - u
    const h = v.hue,
      seed = v.seed + frame(t),
      ice = 0x6eeaff
    if (v.to) {
      const n = v.beat ?? 0,
        end = vec(v.to, 0.72)
      const a = Math.atan2(v.to.x - v.x, v.to.z - v.z)
      const root = polar(v, a + 0.24, 0.85, 0.81)
      const strong = n % 5 === 2
      const energy = k * k * (reduced ? 0.46 : 0.92)
      this.spark(root, end, n % 3 ? h : ice, strong ? 0.065 : 0.041, energy, seed, 0.22, 7, 0)
      if (strong) {
        const sky = polar(v.to, a, 1.68, 7.74)
        this.spark(sky, end, h, 0.087, energy, seed + n, 0.42, 14)
        f.ray(end, sky, 0.33, h, 0.43 * energy, 0, 0.09)
      }
      f.glow(end, 1.59, ice, 0.92 * energy)
      const out = polar(v.to, a, 0.51 + 2.1 * u, 0.76 + Math.sin(u * Math.PI) * 0.89)
      f.ray(end, out, 0.09, h, energy, 0, 0.027)
      return
    }
    const r = v.size
    const pulse = clamp((t - 0.085) / 0.43)
    const d = 0.89 + r * (1 - (1 - pulse) ** 1.42)
    const edge = clamp(1 - Math.abs(0.44 - pulse) * 1.66) * (reduced ? 0.49 : 1)
    b.glow(vec(v, 0.05), d * 2.42, ink, 1.07 * k, true)
    this.fractures(v, t * 0.72, r, v.seed, blue, 13, 0.87 * k)
    this.chips(v, t, r * 0.8, v.seed, 27, h, ink, 1.29)
    this.shock(v, t - 0.13, r * 1.16, ice, 0.87)
    f.seal(v, 1.44 + 0.34 * pulse, ice, 0.83 * k, -0.94 * t, 0.073, false)
    f.band(v, d, 0.12, h, edge, 0, TAU, 0.085)
    f.band(v, d, 0.87, h, 0.55 * edge, 0, TAU, 0.092, 0)
    if (pulse < 1) {
      for (let j = 0; j < 18; j++) {
        const a = (j * TAU) / 18 + 0.33 * t
        const tip = (offset: number) => polar(v, a + offset, d, 0.18 + 0.13 * Math.sin(3 * (a + offset)))
        this.spark(tip(0), tip(TAU / 18), j % 3 ? h : ice, 0.047, edge, seed + j, 0.23, 6, 0)
      }
    }
    const fade = clamp((0.94 - t) * 2.15)
    for (let j = 0; j < 8; j++) {
      const a = (j * TAU) / 8 + 0.26 * t
      f.band(v, d * 0.93, 0.046, ice, fade * 0.76, a, 0.46, 0.14, 0.09, 12)
      f.band(v, d * 0.88, 0.024, h, fade * 0.68, a + 0.082, 0.22, 0.12, 0, 7)
    }
  }
  flash(v: Flash) {
    const h = v.hue,
      t = v.age,
      u = t / v.life,
      k = 1 - u,
      seed = frame(t) + v.seed,
      f = this.f
    if (v.to) {
      const a = vec(v, v.height ?? 1),
        b = vec(v.to, 0.87)
      this.spark(a, b, h, v.size * 0.098, k, seed, 0.24, 11)
      this.star(b, 0.69, h, k, u)
      return
    }
    if (v.art === 22) {
      const grand = v.beat === 8,
        w = grand ? 0.31 : 0.115,
        top = vec(v, grand ? 9.7 : 6.59),
        bottom = vec(v, 0.08)
      const opacity = clamp(1 - u * 1.61)
      f.ray(bottom, top, w * 5.31, h, opacity * 0.94, opacity * 0.33, w * 2)
      for (let j = -1; j <= 1; j++) {
        const p = shift(top, j * (grand ? 2.65 : 1.17), 0, j * 0.4)
        this.spark(p, bottom, h, w * (j ? 0.44 : 1), opacity, seed + j * 21, grand ? 0.69 : 0.43, 19)
      }
      this.star(vec(v, 0.41), grand ? 5.3 : 2.39, h, k * 1.13, u * 0.45)
      this.fractures(v, t, v.size, v.seed, h, grand ? 16 : 6, k)
      this.shock(v, t, v.size, h, k)
      this.chips(v, t, v.size * 0.92, v.seed, grand ? 42 : 13, h, ink, grand ? 1.46 : 1)
      if (grand) {
        const r = v.size * (1 - k ** 3)
        for (let i = 0; i < 12; i++) {
          const a = (i * TAU) / 12,
            p = polar(v, a, r, 0.06)
          this.spark(p, polar(v, a + 0.26, r * 0.85, arc(u) * 3.13), sun, 0.081, k, seed + i, 0.34, 9)
          f.line(p, polar(v, a, r * 1.12, arc(u) * 2), 0.43, h, k, 0)
        }
      }
      return
    }
    if (v.art === 17 || v.art === 20) {
      const drum = v.art === 20
      this.shock(v, t, v.size, h, 1.09)
      if (drum) {
        const d = v.size * (1 - k ** 3)
        f.band(v, d, 0.154, sun, k, 0, TAU, 0.19)
        this.chips(v, t, v.size, v.seed, 19, h, 0x461928)
        for (let j = 0; j < 8; j++)
          this.spark(
            polar(v, (j * TAU) / 8, d, 0.19),
            polar(v, ((j + 1) * TAU) / 8, d, 0.19),
            sun,
            0.061,
            k,
            seed + j,
            0.36,
            8
          )
      }
      return
    }
    this.star(vec(v, 0.89), 1.08, h, k, v.seed)
    f.band(v, v.size * (1 - k * k), 0.112, h, 0.74 * k)
    for (let i = 0; i < 4; i++) {
      const a = v.seed + (i * TAU) / 4
      this.spark(vec(v, 0.83), polar(v, a, v.size * (1 - k ** 3), 0.12), blue, 0.047, k, seed + i, 0.24, 6, 0)
    }
  }
}
