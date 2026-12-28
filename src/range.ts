import { clamp, dist, type Pos } from './common'
import {
  cell,
  cellSize,
  coast,
  district,
  ford,
  fromGlobal,
  globalPoint,
  hash,
  gatherings,
  origins,
  placeGroup,
  structures,
  radius,
  edge,
} from './land'
import { roads } from './route'
import { separate } from './bounds'

export type Cover = 'grove' | 'crag' | 'obelisk'
export interface Tree extends Pos {
  r: number
  size: number
  type: Cover
  rot: number
}
const grid = new Map<number, Tree[]>()
const address = (i: number, k: number) => (i + 64) * 128 + k

// Distance to the village roads and to the winding paths between provinces.
export function highway(x: number, z: number) {
  const east = 70 + 19 * Math.sin((x * Math.PI) / 120) + 8 * Math.sin((x * Math.PI) / 48)
  const north = -9 + 14 * Math.sin((z * Math.PI) / 120) + 6 * Math.sin((z * Math.PI) / 60)
  const bend = (d: number) => Math.abs(d - 480 * Math.round(d / 480))
  return Math.min(bend(z - east), bend(x - north))
}
export function lane(x: number, z: number) {
  const i = district(x, z),
    o = origins[i],
    r = roads[i],
    a = x - o.x,
    b = z - o.z
  let near = highway(x, z)
  if (!r || Math.abs(a) > 110 || b < -12 || b > 148) return near
  for (const bridge of r.bridges) {
    const dx = a - bridge.from.x,
      dz = b - bridge.from.z,
      u = dx * bridge.dx + dz * bridge.dz
    if (u < 0 || u > bridge.length) continue
    near = Math.min(near, Math.abs(dx * bridge.dz - dz * bridge.dx))
  }
  return near
}

export function nearGround(x: number, z: number, margin = 0) {
  const i = district(x, z),
    o = origins[i],
    r = roads[i],
    a = x - o.x,
    b = z - o.z
  if (!r || Math.abs(a) > 130 + margin || b < -35 - margin || b > 151 + margin) return false
  return r.sites.some(s => (a - s.x) ** 2 + (b - s.z) ** 2 < (Math.max(s.rx, s.rz) + margin) ** 2)
}
export function woodland(i: number, k: number) {
  const key = address(i, k)
  let batch = grid.get(key)
  if (batch) return batch
  batch = []
  for (let n = 0; n < 16; n++) {
    const a = i * 4 + (n % 4),
      b = k * 4 + Math.floor(n / 4)
    const f = (l: number) => hash(a, b, l)
    const x = ((a + 0.18 + 0.64 * f(1)) * cellSize) / 4,
      z = ((b + 0.18 + 0.64 * f(2)) * cellSize) / 4
    const forest = Math.sin(0.059 * x + 0.076 * z) * 0.24 + Math.sin(0.12 * z - 0.02 * x) * 0.16
    if (f(3) > 0.59 + forest || radius(x, z) > edge - 2 || nearGround(x, z, -0.08) || lane(x, z) < 3.5 || ford(x, z))
      continue
    const land = district(x, z)
    const field=gatherings[land]
    if((x-field.x)**2+(z-field.z)**2<14.9**2)continue
    if (
      placeGroup[land].some(
        s =>
          (x - s.x) ** 2 + (z - s.z) ** 2 <
          (s.kind === 'cache' ? 3.2 : s.kind === 'town' ? 14 : s.kind === 'lord' ? 11 : 8) ** 2
      )
    )
      continue
    const size = 0.64 + f(4) * 0.76,
      type = f(5) < 0.67 ? 'grove' : f(6) > 0.92 ? 'obelisk' : 'crag'
    batch.push({
      type,
      x,
      z,
      r: (type === 'grove' ? 0.34 : type === 'crag' ? 0.76 : 0.55) * size,
      size,
      rot: f(7) * 6.283,
    })
  }
  grid.set(key, batch)
  return batch
}

const walls = new Map<number, (Pos & { r: number })[]>()
for (const [i, r] of roads.entries()) {
  for (const stone of r.solids) {
    const pt = { ...globalPoint(i, stone), r: stone.r }
    const k = address(cell(pt.x), cell(pt.z))
    if (!walls.has(k)) walls.set(k, [])
    walls.get(k)!.push(pt)
  }
}
for (const chunk of structures)
  for (const prop of chunk) {
    const k = address(cell(prop.x), cell(prop.z))
    if (!walls.has(k)) walls.set(k, [])
    walls.get(k)!.push(prop)
  }
// Geometry and collision are read from the same fixed cells across chapter boundaries.
export function confineToLand(p: Pos, anchor: number, r = 0.45, flying = false) {
  const v = globalPoint(anchor, p)
  coast(v, r)
  if (!flying) {
    const width = r + 2.35
    const xl = cell(v.x - width),
      xr = cell(v.x + width),
      zt = cell(v.z - width),
      zb = cell(v.z + width)
    for (let a = xl; a <= xr; a++)
      for (let b = zt; b <= zb; b++) {
        const objects = walls.get(address(a, b))
        if (objects) for (const o of objects) separate(v, o, r + o.r)
        for (const tree of woodland(a, b)) separate(v, tree, tree.r + r)
      }
    coast(v, r)
  }
  const o = origins[anchor]
  p.x = v.x - o.x
  p.z = v.z - o.z
}

export function nearbySolids(anchor: number, p: Pos, size: number) {
  const v = globalPoint(anchor, p)
  const out: (Pos & { r: number })[] = []
  for (let i = cell(v.x - size); i <= cell(v.x + size); i++)
    for (let j = cell(v.z - size); j <= cell(v.z + size); j++) {
      for (const t of [...(walls.get(address(i, j)) ?? []), ...woodland(i, j)]) {
        if (dist(v, t) < size) out.push({ ...fromGlobal(anchor, t), r: t.r })
      }
    }
  return out
}
export function trackOffset(p: Pos, anchor: number) {
  const v = globalPoint(anchor, p),
    i = district(v.x, v.z),
    r = roads[i]
  if (i !== anchor || !r) return Infinity
  let near = Infinity
  for (const q of r.bridges) {
    const x = p.x - q.from.x,
      z = p.z - q.from.z,
      along = clamp(x * q.dx + z * q.dz, 0, q.length)
    near = Math.min(near, (x - q.dx * along) ** 2 + (z - q.dz * along) ** 2)
  }
  return Math.sqrt(near)
}
