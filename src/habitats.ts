import { dist, type Pos } from './common'
import {
  waystone,
  biome,
  cell,
  cellId,
  cellSize,
  district,
  edge,
  hash,
  places,
  placeGroup,
  radius,
  villages,
  type Place,
} from './land'

// Stable, continent-wide addresses keep a slain pack dead across streaming boundaries.
// A habitat is only a seed. The actual enemies exist near the player.
export type Habitat = Pos & { id: number; zone: number; core: number; size: number; site?: Place; variant: number }
export const habitats: Habitat[] = []
const cells = new Map<number, Habitat[]>()
function register(p: Pos, core: number, variant: number, site?: Place) {
  // Keep the original slots first. 30 fits in a positive JS bit mask, including a full den.
  const size = site?.kind === 'lord' ? core : site ? 30 : 12 + 2 * core
  const h: Habitat = {
    x: p.x,
    z: p.z,
    id: habitats.length,
    zone: site?.zone ?? biome(p.x, p.z),
    core,
    size,
    site,
    variant,
  }
  habitats.push(h)
  const key = cellId(cell(p.x), cell(p.z))
  if (!cells.has(key)) cells.set(key, [])
  cells.get(key)!.push(h)
}
export function around(p: Pos, r: number) {
  const result: Habitat[] = []
  for (let z = Math.max(-30, cell(p.z - r)); z <= Math.min(29, cell(p.z + r)); z++)
    for (let x = Math.max(-30, cell(p.x - r)); x <= Math.min(29, cell(p.x + r)); x++) {
      const list = cells.get(cellId(x, z))
      if (list) for (const h of list) if ((h.x - p.x) ** 2 + (h.z - p.z) ** 2 <= r * r) result.push(h)
    }
  return result
}
for (const s of places) {
  if (s.kind === 'den' || s.kind === 'lord') register(s, s.kind === 'lord' ? 3 : 8, s.slot % 3, s)
}
// A hunting pack outside each gate. Safe inside the lanterns, no quest prerequisite.
for (const v of villages) {
  for (const [x, z, t] of [
    [18, 3, 0],
    [-18, 1, 2],
    [1, 19, 0],
    [-1, -19, 1],
  ]) {
    const p = { x: v.x + x, z: v.z + z }
    if (!around(p, 14).length) register(p, v.zone === 0 ? 3 : 4, t)
  }
}
export const firstDeepPack = habitats.length
for (let z = -30; z < 30; z++)
  for (let x = -30; x < 30; x++) {
    const p = { x: (x + 0.31 + 0.38 * hash(x, z, 71)) * cellSize, z: (z + 0.31 + 0.38 * hash(x, z, 72)) * cellSize }
    if (radius(p.x, p.z) > edge - 5 || around(p, 14).length) continue
    const group = placeGroup[district(p.x, p.z)]
    if (
      group.some(
        s =>
          dist(s, p) <
          (s.kind === 'town' || s.kind === 'lord' ? 19 : s.kind === 'beacon' ? 10 : s.kind === 'cache' ? 5 : 14)
      )
    )
      continue
    register(p, 3 + Math.floor(hash(x, z, 73) * 4), Math.floor(hash(x, z, 74) * 3))
  }
export const respawnTime = (h: Habitat) => (h.site?.kind === 'lord' ? 150 : h.site ? 75 : 36)
export const groupAt = (s: Place) => habitats.find(h => h.site === s)

export type Expedition = {
  visits: number[]
  home: number
  pos: [number, number, boolean] | null
  cooling: [number, number, number][] // habitat, slain mask, remaining seconds of active play
}
export function expedition(): Expedition {
  return { visits: places.map(s => (s.id === 0 ? 1 : 0)), home: 0, pos: null, cooling: [] }
}
export function validExpedition(v: Expedition, oldPacks = false) {
  if (
    !v ||
    Object.keys(v).length !== 4 ||
    !Array.isArray(v.visits) ||
    v.visits.length !== places.length ||
    v.visits[0] !== 1
  )
    return false
  if (
    !v.visits.every(
      (n, i) => Number.isSafeInteger(n) && n >= 0 && n <= (['lord', 'den'].includes(places[i].kind) ? 999999999 : 1)
    )
  )
    return false
  if (!Number.isInteger(v.home) || !v.visits[v.home] || !waystone(places[v.home])) return false
  const p = v.pos
  if (
    p !== null &&
    (!Array.isArray(p) ||
      p.length !== 3 ||
      !Number.isFinite(p[0]) ||
      !Number.isFinite(p[1]) ||
      typeof p[2] !== 'boolean' ||
      radius(p[0], p[1]) > edge)
  )
    return false
  if (!Array.isArray(v.cooling) || v.cooling.length > habitats.length) return false
  const ids = new Set<number>()
  for (const row of v.cooling) {
    if (!Array.isArray(row) || row.length !== 3) return false
    const [id, mask, sec] = row
    const h = habitats[id]
    if (
      !Number.isInteger(id) ||
      !h ||
      ids.has(id) ||
      !Number.isInteger(mask) ||
      mask < 1 ||
      mask >= 1 << (oldPacks ? h.core : h.size) ||
      !Number.isFinite(sec) ||
      sec <= 0 ||
      sec > respawnTime(h)
    )
      return false
    ids.add(id)
  }
  return true
}
