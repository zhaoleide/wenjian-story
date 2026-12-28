import { clamp, reduced } from './common'
import { anchorOf } from './realms'
import { currents } from './otherworld'
import type { Game } from './sim'
import type { Brush } from './paint'
import type { V } from './geometry'

// Use exactly the same two curves and half-widths as the movement bonus.
// Wind blows along the rider's heading. Both directions accelerate flight.
export function slipstreams(g: Game, f: Brush, t: number) {
  const p = g.player,
    cx = anchorOf(g.voyage.zone).x
  const x = p.x - cx
  const lift = g.voyage.lift
  const riding = g.wild.flying
  const c = riding ? 0x74edff : 0xb3eeff
  const strength = riding ? 0.68 : 0.26
  for (const [axis, lane] of currents.entries()) {
    const here = axis ? p.z : x,
      cross = axis ? x : p.z
    if (Math.abs(cross - lane.curve(here)) > 25) continue
    const on = Math.abs(cross - lane.curve(here)) < lane.width
    const dir = (axis ? Math.cos(p.a) : Math.sin(p.a)) < 0 ? -1 : 1
    const start = Math.floor(here / 4) * 4
    const point = (u: number, v: number, h: number): V =>
      axis ? [cx + lane.curve(u) + v, h, u] : [cx + u, h, lane.curve(u) + v]
    const inside = (u: number) => (axis ? Math.abs(u) < 320 : Math.abs(u) < 256)
    const y = riding ? 0.18 : 0.15
    for (let j = -12; j < 12; j++) {
      const u = start + j * 2
      if (!inside(u + 1)) continue
      const alpha = clamp(1 - Math.abs(u - here) / 22) * strength
      for (const k of [-1, 1]) {
        f.line(point(u, k * lane.width, y), point(u + 2, k * lane.width, y), 0.079, c, alpha)
        if (riding && j % 2 === 0) f.glow(point(u, k * lane.width, y), 0.47, c, alpha)
      }
    }
    const anim = dir * (reduced ? 0 : (t * 3.9) % 4)
    for (let j = -5; j < 6; j++) {
      const u = start + 4 * j + anim
      if (!inside(u)) continue
      const alpha = strength * clamp(1 - Math.abs(here - u) / 18)
      const hue = on && riding ? 0xffdf8f : c
      for (const k of [-1, 1]) {
        f.ray(point(u - dir, k * 1.1, y + 0.05), point(u, 0, y + 0.05), 0.084, hue, 0.14 * alpha, alpha)
        if (lift > 0)
          f.line(
            point(u, k * lane.width * 0.71, y + 0.52),
            point(u + 1.89 * dir, k * lane.width * 0.71, y + 0.52),
            0.036,
            c,
            0,
            alpha
          )
      }
    }
  }
}
