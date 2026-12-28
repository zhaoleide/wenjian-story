export type Pos = { x: number; z: number }
export const TAU = Math.PI * 2
export const clamp = (n: number, lo = 0, hi = 1) => Math.max(lo, Math.min(hi, n))
export const dist = (a: Pos, b: Pos) => Math.hypot(a.x - b.x, a.z - b.z)
export const angle = (a: Pos, b: Pos) => Math.atan2(b.x - a.x, b.z - a.z)
export const turn = (a: number, b: number) => Math.atan2(Math.sin(b - a), Math.cos(b - a))
export const along = (p: Pos, a: number, d: number) => ({ x: p.x + Math.sin(a) * d, z: p.z + Math.cos(a) * d })
export const rnd = (seed: number) => () => {
  seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0
  return seed / 4294967296
}
export const fmt = (n: number) => Math.round(n * 10) / 10
export const $ = <T extends HTMLElement = HTMLElement>(id: string) => document.getElementById(id) as T
export const reduced = typeof matchMedia === 'function' && matchMedia('(prefers-reduced-motion: reduce)').matches
