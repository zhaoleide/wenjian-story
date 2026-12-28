import { type Region } from './data'
import { type Pos } from './common'
import { roads, shore, type Site } from './route'
// The visible shoreline and gameplay use the same superellipse.
export function confine(p: Pos, m: Region, r = 0.45) {
  const v = (Math.abs(p.x) / (m.rx - r)) ** m.power + (Math.abs(p.z) / (m.rz - r)) ** m.power
  if (v > 1) {
    const f = v ** (-1 / m.power)
    p.x *= f
    p.z *= f
  }
}
export function separate(p: Pos, o: Pos, r: number) {
  const x = p.x - o.x,
    z = p.z - o.z,
    l = x * x + z * z
  if (l >= r * r) return
  if (l < 1e-9) {
    p.x = o.x + r
    return
  }
  const f = r / Math.sqrt(l)
  p.x = o.x + x * f
  p.z = o.z + z * f
}
export function wall(p: Pos, m: Region, r = 0.45) {
  const route = roads.find(q => q.island === m)
  if (!route) {
    confine(p, m, r)
    return
  }
  shore(p, route, r)
  for (const b of route.solids)
    if (Math.abs(p.x - b.x) < r + b.r && Math.abs(p.z - b.z) < r + b.r) separate(p, b, r + b.r)
  shore(p, route, r)
}
// Combat stays on the current landing so enemies cannot camp across a river.
export function fieldLimit(p: Pos, s: Site, r: number) {
  const x = p.x - s.x,
    z = p.z - s.z
  const d = (Math.abs(x) / (s.rx - r)) ** s.power + (Math.abs(z) / (s.rz - r)) ** s.power
  if (d > 1) {
    const t = d ** (-1 / s.power)
    p.x = s.x + x * t
    p.z = s.z + z * t
  }
}
