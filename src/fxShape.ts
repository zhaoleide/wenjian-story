import { type Pos, TAU, clamp, reduced } from './common'
import type { V } from './geometry'
import type { Visual } from './sim'
import { Brush, vec, mix, polar } from './paint'

export type Flash = Visual & { age: number; life: number; seed: number }
export const out = (t: number) => 1 - (1 - clamp(t)) ** 3
export const arc = (t: number) => Math.sin(Math.PI * clamp(t))
export const hash = (i: number) => {
  const x = Math.sin(i * 7.7913) * 13813.34
  return x - Math.floor(x)
}
export const shift = (p: V, x: number, y: number, z: number): V => [p[0] + x, p[1] + y, p[2] + z]
export const screen = (p: V, a: number, r: number): V =>
  shift(p, r * Math.cos(a), 0.707 * r * Math.sin(a), -0.707 * r * Math.sin(a))
export const orbit = (m: Pos, a: number, x: number, z: number, y: number): V => [
  m.x + Math.sin(a) * z + Math.cos(a) * x,
  y,
  m.z + Math.cos(a) * z - Math.sin(a) * x,
]
export const from = (p: V): Pos => ({ x: p[0], z: p[2] })
export const pearl = 0xfff2cf
export const sun = 0xffae27
export const turquoise = 0x17e7d6

// World-space strokes, forged blades, splinters and pressure waves. No new draw calls per particle.
export class Ink {
  constructor(
    public f: Brush,
    public b: Brush
  ) {}
  star(at: V, r: number, c: number, o: number, theta = 0) {
    if (o <= 0.012) return
    const f = this.f
    f.glow(at, r * 1.15, c, 0.63 * o)
    f.glow(at, r * 0.43, 0xffffef, 1.12 * o)
    for (let i = 0; i < 4; i++) {
      const a = theta + (i * Math.PI) / 2,
        tip = screen(at, a, r * (i % 2 ? 0.48 : 1))
      f.line(at, tip, 0.14 * r, c, 0.83 * o, 0, 0.003)
      f.line(at, tip, 0.041 * r, 0xfffee7, 1.42 * o, 0, 0.002)
    }
  }
  // The two paths form the lit lip and the broken, translucent body of the stroke.
  ribbon(
    edge: (u: number) => V,
    inner: (u: number) => V,
    hue: number,
    alpha: number,
    flow: number,
    width: number,
    samples = 26,
    shadow = 0,
    fade = (u: number) => arc(u) ** 0.55
  ) {
    if (alpha < 0.012) return
    const { f, b } = this
    let a = edge(0),
      d = inner(0),
      o = alpha * fade(0)
    for (let j = 1; j <= samples; j++) {
      const u = j / samples,
        k = alpha * fade(u),
        p = edge(u),
        q = inner(u)
      if (shadow) b.quad(a, p, q, d, shadow, o * 0.79, k * 0.79, 0, 0)
      f.stroke(a, p, q, d, hue, o, k, flow + (j - 1) / samples, flow + u)
      if (width > 0) {
        f.line(a, p, width * 3.5, hue, 0.25 * o, 0.25 * k)
        f.line(a, p, width, hue, 0.87 * o, 0.87 * k)
        f.line(a, p, width * 0.36, 0xfff8ea, 0.96 * o, 0.96 * k)
      }
      a = p
      d = q
      o = k
    }
  }
  blade(head: V, tail: V, w: number, c: number, o: number, grand = false) {
    if (o < 0.015) return
    const { f, b } = this
    const x = tail[0] - head[0],
      v = 0.707 * (tail[1] - head[1] - tail[2] + head[2]),
      r = w / Math.max(0.001, Math.hypot(x, v))
    const pt = (k: number, d = 0): V => shift(mix(head, tail, k), -v * d * r, 0.707 * x * d * r, -0.707 * x * d * r)
    const gold = c === sun || c === 0xffdb73 || c === 0xffcd42
    const shade = gold ? 0x652212 : 0x06264b,
      tone = gold ? 0xff9630 : 0x16fee7
    f.line(head, pt(0.74), w * 0.31, c, 0.33 * o, 0.11 * o, w * 4)
    b.line(pt(0.73), tail, w * 0.34, 0x260f25, o)
    for (const d of [-1, 1]) {
      const tip = pt(0.143, 0.42 * d),
        top = pt(0.68, 0.58 * d),
        mid = pt(0.73)
      b.tri(head, tip, pt(0.143), d === 1 ? shade : tone, o)
      b.quad(pt(0.143), tip, top, mid, d === 1 ? shade : tone, o)
      b.tri(pt(0.55), top, mid, shade, o)
      f.tri(head, tip, pt(0.143), c, 0.81 * o, 0.46 * o, 0.19 * o)
      f.quad(pt(0.143), tip, top, mid, c, 0.15 * o, 0.61 * o, 0.36 * o, 0.07 * o)
      f.line(head, tip, w * 0.066, 0xffffd9, 0.9 * o, 0.86 * o, w * 0.128)
      f.line(tip, top, w * 0.128, 0xfffae2, 0.97 * o, 0.52 * o, w * 0.042)
      const crest = pt(0.628, d * 1.64),
        corner = pt(0.75, d * 1.06)
      b.tri(mid, crest, corner, 0xb85315, o)
      b.tri(pt(0.83), crest, pt(0.685), 0xeb9f29, o)
      f.tri(crest, pt(0.735, d * 0.51), pt(0.662), pearl, 0.97 * o, 0.25 * o, 0.39 * o)
      f.line(corner, crest, 0.12 * w, 0xffdb5c, 0.61 * o, o, 0.017 * w)
      f.line(pt(0.694), crest, 0.133 * w, pearl, o, 0.79 * o, 0.066 * w)
      if (grand) {
        for (let j = 0; j < 3; j++) {
          const a = pt(0.735 + j * 0.022, d * (0.44 + j * 0.12)),
            p = pt(0.52 + j * 0.045, d * (0.71 + j * 0.38))
          b.tri(a, p, pt(0.629, d * (0.69 + j * 0.24)), shade, o)
          f.line(a, p, 0.066 * w, sun, 0.46 * o, o, 0.021 * w)
        }
        f.line(pt(0.15), pt(0.51, d * 0.24), 0.034 * w, pearl, 0.9 * o, 0.71 * o)
        f.line(pt(0.51, d * 0.24), pt(0.624), 0.034 * w, pearl, 0.71 * o, 0.43 * o)
        for (let j = 1; j < 7; j++)
          f.line(pt(0.762 + j * 0.027, -0.122), pt(0.77 + j * 0.027, 0.122), w * 0.032, pearl, 0.63 * o)
      }
    }
    f.line(head, pt(0.64), 0.011, 0xfffee4, 0.67 * o, 0.89 * o, w * 0.093)
    b.quad(pt(0.58), pt(0.713, 0.53), pt(0.823), pt(0.713, -0.53), shade, o)
    f.quad(
      pt(0.64),
      pt(0.716, 0.32),
      pt(0.793),
      pt(0.716, -0.32),
      gold ? 0xff4509 : turquoise,
      0.81 * o,
      0.73 * o,
      0.61 * o,
      0.87 * o
    )
    f.line(pt(0.77), tail, w * 0.064, 0xffbd48, 0.77 * o)
    f.glow(pt(0.713), w * 0.56, pearl, o)
    f.glow(tail, w * 0.73, 0xffda63, o)
    this.star(pt(0.71), w * (grand ? 1.67 : 1.23), c, o * 0.88, 0.37)
  }
  // Rock and ice chips move ballistically, tumbling on the way down.
  chips(m: Pos, t: number, r: number, seed: number, n: number, c: number, dark: number, size = 1) {
    if (t > 1.25 || reduced) return
    for (let i = 0; i < n; i++) {
      const a = i * 2.4 + seed,
        h = hash(seed + i * 1.28),
        v = hash(seed + i + 88),
        s = t - 0.067 * v
      if (s < 0) continue
      const y = 0.095 + s * ((3.6 + 5.72 * h) * Math.sqrt(size) - 10.5 * s)
      if (y < 0) continue
      const k = clamp(y * 3),
        scale = size * (0.055 + 0.148 * v) * k
      const p = polar(m, a, r * (0.28 + 0.8 * v) * (0.06 + 0.97 * out(s * 0.83)), y)
      const q = screen(p, a + s * (h - 0.5) * 27, scale * 1.4)
      const a0 = screen(p, a - 1, scale),
        b = screen(p, a + 2.4, scale)
      this.b.tri(a0, b, q, dark, 0.95 * k)
      this.f.tri(a0, b, p, c, 0.21 * k, 0.07 * k, 0.83 * k)
      this.f.line(b, q, 0.029, c, k, 0, 0.005)
    }
  }
  shock(m: Pos, t: number, r: number, c: number, o = 1) {
    if (t < 0 || t > 0.66) return
    const d = r * (0.08 + 0.92 * out(t / 0.59)),
      k = (1 - clamp(t / 0.66)) ** 1.55 * o
    this.b.band(m, d, d * 0.22, 0x160b30, 0.39 * k, 0, TAU, 0.064, 0)
    this.f.band(m, d, d * 0.28, c, 0.76 * k, 0, TAU, 0.076, 0)
    this.f.band(m, d, 0.062, c, 0.98 * k, 0, TAU, 0.076, 0)
    for (let j = 0; j < 6; j++) {
      const a = j * 2.4
      this.f.band(m, d * (1 + 0.046 * (j % 3)), 0.04, c, k, a, 0.59, 0.085 + j * 0.023, 0, 10)
    }
  }
  fractures(m: Pos, t: number, r: number, seed: number, c: number, n: number, o: number) {
    const { f, b } = this
    if (o < 0.02) return
    b.glow(vec(m, 0.052), r * 1.1, 0x120c24, o * 1.69, true)
    for (let j = 0; j < n; j++) {
      const theta = seed + ((j + 0.48 * hash(j + seed)) * TAU) / n
      const length = r * (0.65 + 0.4 * hash(j * 11.36 + seed)) * out(t * 3.1)
      let start = vec(m, 0.07)
      for (let i = 1; i <= 6; i++) {
        const a = theta + ((hash(j * 5.1 + i + seed) - 0.5) * 0.57) / i ** 0.41,
          p = polar(m, a, (i / 6) * length, 0.087)
        const w = (7 - i) * 0.0048 * r
        b.line(start, p, w * 2.8, 0x210f21, o * 0.87, o * 0.91, w * 2)
        f.line(start, p, w * 2.7, c, 0.32 * o, 0.27 * o, w * 1.34)
        f.line(start, p, w * 0.53, c, 0.95 * o, 0.83 * o, w * 0.35)
        if (i === 4) {
          const branch = polar(m, theta + 0.21, length * 0.89, 0.081)
          b.line(start, branch, w, 0x1d0d21, o, 0, 0)
          f.line(start, branch, w * 0.32, c, o, 0, 0.001)
        }
        start = p
      }
    }
  }
}
