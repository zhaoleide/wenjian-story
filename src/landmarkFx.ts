import { slipstreams } from './skyWays'
import { dist, reduced, TAU } from './common'
import { type Brush, polar, vec } from './paint'
import { anchorOf, domains, dungeonGate, trials } from './realms'
import { magmaZ, markersByDomain, spiritTide } from './otherworld'
import type { Game } from './sim'

const warm = 0xffd66a,
  mint = 0x5aefbb,
  sky = 0x84e3ff,
  orchid = 0xd582ff
export function landmarkFx(g: Game, f: Brush, t: number) {
  const v = g.voyage,
    p = g.player,
    id = v.zone,
    c = domains[id].light,
    center = anchorOf(id)
  const dy = -v.lift
  if (v.realm === 3 && !g.inCombat) slipstreams(g, f, t)
  for (const point of markersByDomain[id]) {
    const d = dist(p, point)
    if (d > 37) continue
    const k = point.kind
    if ((k === 'canopy' || k === 'cache') && v.sky!.marks[point.id]) continue
    if (
      k === 'camp' ||
      k === 'ward' ||
      k === 'lord' ||
      k === 'rift' ||
      k === 'den' ||
      k === 'shrine' ||
      k === 'canopy' ||
      k === 'cache'
    ) {
      const high = k === 'canopy',
        hue = high || k === 'cache' ? warm : k === 'lord' || k === 'den' ? 0xff4935 : c
      const height = dy + (high ? 5.88 : k === 'cache' ? 1.58 : k === 'lord' ? 5.3 : 1.98)
      if (d > 8 || high || k === 'cache') f.glow(vec(point, height), 1.84, hue, 0.57)
      if (d > 13) f.ray(vec(point, height), vec(point, height + 8.4), 0.21, hue, 0.86, 0, 0.54)
      if (high) f.band(point, 1.47, 0.063, hue, 0.8, t * 1.34, 5.42, 4.09 + dy)
    }
  }
  if (id === 0 && dist(p, center) < 22) {
    const spring = { x: center.x, z: -3 }
    f.glow(vec(spring, 0.63), 3.43, mint, 0.49)
    for (let i = 0; i < 9; i++) {
      const a = i * 2.4,
        u = ((reduced ? 0 : t) * 0.76 + i * 0.37) % 1
      f.ray(vec(spring, 1), polar(spring, a, 1.45, 0.17), 0.016, mint, 0.67, 0.12)
      f.glow(polar(spring, a, u * 1.55, 0.99 + Math.sin(u * Math.PI) * 0.93 - u * 0.88), 0.079, mint, 1.1)
    }
    for (let i = 0; i < 3; i++) {
      const w = (t * 0.39 + i * 0.333) % 1
      f.band(spring, 0.24 + 1.55 * w, 0.041, 0xe5ffdb, 1 - w, 0, TAU, 0.208)
    }
    for (const k of [-1, 1]) f.glow([center.x + 6.19 * k, 3.48, -4.66], 2.54, 0xffae37, 0.54)
  } else if (id === 1 && dist(p, center) < 22) {
    f.glow([0, 3.86, -10.26], 4.51, 0xfff0cb, 0.49)
    for (let j = 0; j < 37; j++) {
      const a = j * 2.47,
        u = ((reduced ? 0 : t) * 0.73 + j * 0.382) % 1,
        x = Math.sin(a) * 2.81
      const y = 5.1 * (1 - u),
        z = -10 + u
      f.ray([x, y, z], [x, y + 0.87, z - 0.21], 0.056, sky, 0.91, 0.03)
      f.glow([x, 0.23 + 0.4 * Math.sin(u * 3.14), -9.17 + u * 0.91], 0.47, 0xefedff, 1 - u)
    }
    for (let j = 0; j < 29; j++) {
      const u = (t * 0.19 + j * 0.32) % 1
      f.glow(
        [Math.sin(j * 1.42) * 6.83, 0.089, -5.91 + 3.09 * Math.cos(j * 4.64 + u * 0.7)],
        0.44,
        0xdfefff,
        0.73 * Math.sin(u * 3.14),
        false,
        0.21
      )
    }
  } else if (id === 2) {
    if (dist(p, center) < 22) {
      for (let j = 0; j < 37; j++) {
        const u = (t * 0.12 + j * 0.368) % 1,
          x = u * 26 - 13
        f.ray(
          [center.x + x, 0.12, -3.16 + Math.sin(x * 0.5) * 0.51 + Math.cos(j)],
          [center.x + x + 0.76, 0.12, -3.16 + Math.sin((x + 0.76) * 0.5) * 0.51 + Math.cos(j)],
          0.087,
          j % 2 ? orchid : sky,
          0.11,
          0.82
        )
      }
      for (const k of [-1, 1]) f.glow([center.x + 3 * k, 2.21, -5.34], 3.68, orchid, 0.46)
    }
    if (spiritTide(g.time)) {
      for (let i = 0; i < 3; i++) {
        const u = (t * 0.24 + 0.333 * i) % 1
        f.band(p, 1 + 13 * u, 0.62, orchid, 0.26 * (1 - u), 0, TAU, 0.07, 0.01)
      }
    }
  }
  if (id >= 3 && id < 6 && dist(p, center) < 23) {
    const a = reduced ? 0 : t
    if (id === 3) {
      f.glow([center.x, 3.58, -6.31], 6.71, c, 0.68 + 0.137 * Math.sin(a * 0.74))
      for (const k of [-1, 1]) {
        const fire = { x: center.x + 3.95 * k, z: -2.21 }
        f.glow(vec(fire, 1.32), 2.46, 0xff4937, 0.61)
      }
    } else if (id === 4) {
      for (const k of [-1, 1]) {
        f.glow([center.x + k * 0.94, 2.17, -3.11], 1.72, mint, 0.87)
        for (let i = 0; i < 13; i++) {
          const u = (a * 0.19 + i * 0.32) % 1
          f.glow(
            [center.x + k * (6.46 + 2 * Math.cos(u * 9 + i)), u * 8.1, -4.76 + 2 * Math.sin(u * 9 + i)],
            0.26,
            mint,
            1 - u
          )
        }
      }
    } else
      for (let i = 0; i < 57; i++) {
        const u = (a * (0.33 + (i % 3) * 0.087) + i * 0.46) % 1,
          x = i * 0.42 - 11.66,
          z = magmaZ(x) + Math.cos(i) * 0.81
        if (Math.abs(x) < 1.8) continue
        f.glow([center.x + x, 0.18, z], 1.16, i % 2 ? 0xff8d26 : c, 0.65 - u * 0.32)
        f.glow([center.x + x + 0.4 * u, u * u * 2.86, z], 0.126, 0xffc454, 1 - u)
      }
  }
  if (id >= 9 && dist(p, center) < 24) {
    const a = reduced ? 0 : t
    if (id === 9) {
      f.glow([center.x, 2.92, -4.8], 4.29, warm, 0.78)
      for (let i = 0; i < 19; i++) {
        const u = (a * 0.34 + i * 0.391) % 1
        const x = center.x + 11.2 * Math.sin(i * 1.74) + (1 - u) * 5.61
        const y = 0.31 + (1 - u) * 6.16,
          z = -4.1 + 5.38 * Math.sin(i * 8) + 1.32 * u
        const color = i % 3 ? sky : warm
        f.glow([x, y, z], 0.38, color, 1 - u)
        f.ray([x, y, z], [x + 1.9, y + 2.1, z - 0.43], 0.092, color, 1 - u, 0)
      }
    } else if (id === 10) {
      for (const k of [-1, 1]) f.glow([center.x + k * 0.47, 4.04, -4.095], 1.27, warm, 0.82)
      for (let i = 0; i < 39; i++) {
        const u = (a * 0.16 + i * 0.39) % 1
        f.glow(
          [center.x + 11 * Math.cos(i * 5) + u * 2, u * 4.36, -2.64 + 5 * Math.sin(i * 2.18)],
          0.15,
          warm,
          Math.sin(u * Math.PI)
        )
      }
    } else {
      for (let i = 0; i < 5; i++)
        f.glow(
          [center.x - 1.42 + 0.71 * i, 1.47 - 0.42 * Math.sin(i * 0.76), -3],
          0.91,
          0xffdfba,
          0.72 + 0.16 * Math.sin(a * 3 + i)
        )
      for (let i = 0; i < 36; i++) {
        const u = (a * 0.19 + i * 0.431) % 1,
          theta = i * 2.399 + a * 0.51
        const r = 3.1 - 2.56 * u
        f.glow(
          [center.x + Math.sin(theta) * r, 3.23 + Math.cos(theta) * r, -4.06 + Math.cos(i + a) * 0.41],
          0.23,
          i % 2 ? orchid : sky,
          Math.sin(u * Math.PI)
        )
      }
    }
  }
  for (let i = 5; i < trials.length; i++) {
    const d = trials[i]
    if (d.realm !== v.realm) continue
    const q = dungeonGate(i)
    if (dist(q, p) > 31) continue
    const gate = { x: q.x, z: q.z - 1.55 }
    f.glow(vec(gate, 2.63 + dy), 3.42, c, 0.5)
    for (let j = 0; j < 18; j++) {
      const a = t * 0.88 + j * 2.4,
        r = 1.94 + 0.14 * Math.sin(j + t)
      f.glow([gate.x + Math.sin(a) * r, dy + 2.63 + r * Math.cos(a), gate.z], 0.16, c, 0.87)
    }
  }
}
