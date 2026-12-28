import { TAU, clamp, dist, reduced, type Pos } from './common'
import { orbit, shift, hash, from, type Flash } from './fxShape'
import { type V } from './geometry'
import { type Mount } from './mounts'
import { Brush, polar, vec } from './paint'

// Two plumes at the hindquarters. They are attached to the saddle even when
// the trail is stationary or the player is inspecting a steed in the gallery.
export function spiritFire(f: Brush, p: Pos, a: number, h: number, time: number, moving: boolean, color: number) {
  const t = reduced ? 0 : time
  for (const side of [-1, 1]) {
    const base = orbit(p, a, side * .63, -.56, h + .6)
    f.glow(base, 1.38, color, .85)
    for (let plume = 0; plume < 3; plume++) {
      let prev = base
      for (let j = 1; j <= 7; j++) {
        const u = j / 7
        const pulse = Math.sin(6 * t + 3 * plume + side - 6 * u)
        const pt = orbit(p, a, side * (.63 + u * (.65 + .24 * pulse - .19 * plume)),
          -.56 - u * ((moving ? 3 : 1.5) - .34 * plume), h + .6 + u * (1.04 - .32 * plume + .18 * pulse))
        f.ray(prev, pt, .29 * (1.08 - u), plume === 1 ? 0xfffadd : color, 1.09 - u, 1 - u)
        prev = pt
      }
      f.glow(prev, .18, color, .56)
    }
  }
}

// The flight ribbons follow actual turns. Drop old samples on teleports and on a change of steed.
type Step = Pos & { t: number; h: number; a: number; seed: number }
export class MountTrail {
  private kind?: Mount
  private steps: Step[] = []
  private since = 0
  clear() {
    this.kind = undefined
    this.steps.length = 0
  }
  draw(f: Brush, m: Mount, p: Pos, a: number, h: number, t: number, moving: boolean, preview = false) {
    const c = m.tint,
      light = m.light
    const old = this.steps[0]
    if (this.kind !== m || (old && dist(old, p) > 7)) {
      this.clear()
      this.kind = m
      this.since = t
    }
    const y = h + 0.084,
      age = t - this.since
    f.glow(vec(p, y), 2.25, c, 0.55, true)
    if (!moving || preview) {
      for (let d = 0; d < 3; d++) {
        const u = (TAU * d) / 3 + (reduced ? 0.7 : t * 0.63)
        f.band(p, 1.43, 0.034, c, 0.63, u, 1.72, y, 0.31, 24)
        f.glow(polar(p, u, 1.421, y), 0.27, light, 0.85)
      }
    }
    if (!reduced && age < 0.92) {
      const q = age / 0.92,
        fade = (1 - q) ** 1.46,
        r = 0.78 + 2.4 * (1 - (1 - q) ** 3)
      f.band(p, r, 0.24, c, 0.8 * fade, 0, TAU, y + 0.025, 0.01)
      for (let j = 0; j < 18; j++) {
        const theta = j * 2.4 + q * 2.52,
          size = hash(j + 13)
        const pt = polar(p, theta, 0.82 + q * (0.3 + size * 2.13), y + q * (0.89 + size * 3.67))
        f.ray(pt, shift(pt, -0.12 * Math.cos(theta), -0.23, 0.12 * Math.sin(theta)), 0.061, light, fade, 0)
        f.glow(pt, 0.46, c, fade)
      }
      for (let j = 0; j < 3; j++) {
        let prev: V | undefined
        for (let i = 0; i <= 16; i++) {
          const s = i / 16,
            pt = polar(p, (TAU * j) / 3 + 4.6 * q + s * 2.38, 1.88 - 0.56 * s, y + s * (0.43 + q * 2.9))
          if (prev) f.ray(prev, pt, 0.083, c, fade * s)
          prev = pt
        }
      }
    }
    if (reduced) return
    const wings = m.kind === 'bird',
      dragon = m.kind === 'dragon',
      tiger = m.kind === 'tiger'
    if (tiger || dragon) {
      const tick = Math.floor(t * 11)
      for (const side of [-1, 1]) {
        const height = y + (dragon ? 1.89 : 1.42)
        let tip = orbit(p, a, side * 0.33, dragon ? 2.31 : 1.46, height)
        f.glow(tip, 0.65, c, 0.76)
        for (let j = 1; j <= 10; j++) {
          const u = j / 10,
            seed = tick * 15 + side * 31 + j
          const next = orbit(
            p,
            a,
            side * (0.48 + 0.55 * Math.sin(Math.PI * u) + 0.47 * hash(seed)),
            (dragon ? 2.31 : 1.46) - u * (dragon ? 4.4 : 2.95),
            height * (1 - u) + y * u + hash(seed + 44) * 0.56
          )
          f.ray(tip, next, 0.034, c, 0.76 * (1 - u))
          tip = next
        }
      }
    }
    for (let j = 0; j < 13; j++) {
      const u = (t * (0.47 + 0.24 * hash(j + 1)) + hash(j + 4)) % 1
      const pt = orbit(
        p,
        a,
        (hash(j + 3) - 0.5) * (wings ? 6 : 2.44),
        1.38 - 2.67 * hash(j + 5) - u * (moving ? 2.27 : 0.14),
        y + 0.07 + u * (dragon || wings ? 2.41 : 1.77)
      )
      const alpha = Math.sin(u * Math.PI)
      f.glow(pt, 0.23, c, alpha)
      f.line(pt, shift(pt, 0.042, 0.146, 0), 0.085, light, alpha, 0.18 * alpha, 0.012)
    }
    if (preview) return
    if (moving && (!this.steps.length || dist(this.steps[0], p) > 0.27 || Math.abs(this.steps[0].h - h) > 0.19)) {
      this.steps.unshift({ x: p.x, z: p.z, a, h, t, seed: Math.floor(t * 53) })
    }
    const duration = wings ? 0.416 : dragon ? 0.49 : 0.69
    while (this.steps.length > 30 || (this.steps.length && this.steps[this.steps.length - 1].t < t - duration))
      this.steps.pop()
    const path = this.steps
    for (let i = 0; i < path.length; i++) {
      const b = path[i],
        q = clamp((t - b.t) / duration),
        alpha = (1 - q) ** 1.37
      if (wings || dragon || tiger) {
        const prev = path[i - 1]
        if (!prev) continue
        for (const d of [-1, 1]) {
          const point = (v: Step) =>
            orbit(
              v,
              v.a,
              d *
                (wings
                  ? 2.11 + 0.41 * Math.sin(v.t * 6.3)
                  : dragon
                    ? 0.88 + 0.45 * Math.sin(v.t * 7)
                    : 0.46 + hash(v.seed) * 0.41),
              -0.55,
              v.h +
                (wings
                  ? 1.37 + 0.46 * Math.sin(v.t * 7.3)
                  : dragon
                    ? 1.06 + 0.42 * Math.cos(v.t * 7)
                    : 0.19 + hash(v.seed + 3) * 0.42)
            )
          const pt = point(b)
          f.ray(pt, point(prev), (0.06 + 0.08 * alpha) * (wings ? 1 : 0.76), wings && d > 0 ? light : c, 0.87 * alpha)
          f.glow(pt, 0.51, c, 0.77 * alpha)
        }
      } else {
        const d = b.seed % 2 ? 1 : -1,
          pt = orbit(b, b.a, 0.44 * d, -0.61, b.h + 0.079)
        if (m.kind === 'horse') {
          f.glow(pt, 0.893, c, alpha, true)
          const tip = shift(pt, 0.18 * Math.sin(b.seed), (0.28 + hash(b.seed)) * (1 - q), 0.16)
          f.ray(pt, tip, 0.32, c, alpha, 0.032, 0.014)
          f.line(shift(tip, 0, 0.14, 0), shift(tip, 0, 0.26, 0), 0.126, light, alpha, 0, 0.026)
        } else {
          f.glow(pt, 0.84, c, alpha, true)
          for (let j = 0; j < 5; j++) {
            const u = (j * TAU) / 5 + b.a,
              leaf = from(pt),
              r = 0.185 + 0.24 * q
            f.tri(
              pt,
              polar(leaf, u - 0.42, r * 0.56, pt[1] + 0.088),
              polar(leaf, u, r, pt[1] + q * 0.56),
              light,
              alpha,
              alpha,
              0.25 * alpha
            )
          }
        }
      }
    }
  }
}

// Mark the skill that actually used the talent. Capture its mount at cast time,
// so swapping later cannot repaint an attack still on screen.
export function mountGift(f: Brush, v: Flash, m: Mount) {
  if (reduced) return
  const a = v.angle ?? 0,
    c = m.tint,
    light = m.light
  const u = clamp(v.age / v.life),
    fade = (1 - u) ** 1.32
  if (m.kind === 'deer' && v.kind === 'hit') {
    for (let j = 0; j < 10; j++) {
      const w = (TAU * j) / 10 + u * 0.76
      const root = polar(v, w, 0.59, 0.13),
        tip = polar(v, w + 0.22, 1.17 + 0.32 * u, 1.27 + u * 0.84)
      for (const d of [-1, 1]) {
        const side = polar(v, w + 0.2 * d, 1.28, 0.67 + u * 0.55)
        f.tri(root, side, tip, d < 0 ? light : c, 0.26 * fade, 0.63 * fade, 0.03)
        f.line(side, tip, 0.038, light, fade, 0.09)
      }
      f.glow(tip, 0.41, c, fade)
    }
  } else if (m.kind === 'horse' && v.kind === 'slash') {
    for (let j = 0; j < 17; j++) {
      const w = a + (j / 16 - 0.5) * 2.87,
        ember = hash(j + v.seed)
      const pt = polar(v, w, v.size * (0.62 + 0.39 * u + 0.18 * ember), 0.15)
      f.glow(pt, 0.74, c, fade)
      f.ray(
        pt,
        shift(pt, 0.24 * Math.cos(w), 0.2 + ember * (0.57 + u), -0.24 * Math.sin(w)),
        0.176,
        c,
        0.93 * fade,
        0.02,
        0.013
      )
    }
  } else if (m.kind === 'tiger' && v.kind === 'cast') {
    for (let j = -1; j <= 1; j++) {
      let previous = orbit(v, a, j * 0.43 - 0.67, 1.04, 2.26)
      for (let i = 1; i <= 12; i++) {
        const q = i / 12
        const pt = orbit(
          v,
          a,
          j * 0.43 - 0.67 + q * 1.39,
          1.04 + 1.84 * Math.sin(q * 1.86) + u * 1.34,
          2.26 - q * 2.14
        )
        f.ray(previous, pt, 0.117 * Math.sin(q * Math.PI) + 0.018, c, fade)
        previous = pt
      }
    }
  } else if (m.kind === 'bird' && v.kind === 'cloud') {
    for (const d of [-1, 1])
      for (let j = 0; j < 8; j++) {
        const h = 0.47 + u * 1.38
        const start = orbit(v, a, 0.11 * d, -0.31, h)
        const end = orbit(v, a, d * (1.29 + j * 0.121), -1.62 + j * 0.231, h + 0.06 + j * 0.169)
        f.tri(
          start,
          orbit(v, a, d * 1.2, -1.02 + j * 0.14, h + j * 0.09),
          end,
          j % 2 ? light : c,
          0.044,
          0.69 * fade,
          0.32 * fade
        )
        f.ray(start, end, 0.044, c, fade * 0.42, fade * 0.68)
      }
  } else if (m.kind === 'dragon' && v.kind === 'bolt') {
    const r = 4 * (1 - (1 - clamp(u * 5)) ** 3)
    for (let j = 0; j < 3; j++) {
      const base = (TAU * j) / 3 - u * 5.2
      f.band(v, r, 0.108, c, 0.78 * fade, base, 1.72, 0.117, 0.04, 37)
      let prev = polar(v, base, 3.63, 0)
      for (let i = 1; i <= 26; i++) {
        const q = i / 26,
          w = base + q * 4.94
        const pt = polar(v, w, 3.63 * (1 - q) + 0.13, q * q * (3.94 + 0.91 * u) + 0.19)
        f.ray(prev, pt, 0.124 * (1 - q) + 0.052, j ? c : light, fade * (1 - q * 0.79))
        prev = pt
      }
    }
  }
}
