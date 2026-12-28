import { clamp, rnd, type Pos } from './common'
import { biome, edge, hash, lands, origins, radius, river, span, upland, plateau, district } from './land'
import { lane, woodland } from './range'
import { roads } from './route'

// Both charts use the same rivers, passes and relief as the meshes. A low-contrast
// ink wash keeps the bright interactive markers distinct from the terrain.
const stone = [0xad9460, 0x548069, 0xa7c5c8, 0xb46544, 0x417674, 0xb78079, 0x817992, 0xbca16e, 0x5a7093]
const shade = (c: number) => [(c >> 16) & 255, (c >> 8) & 255, c & 255]
const rgb = stone.map(shade)
const atlasCache = new Map<number, HTMLCanvasElement>()
type Frame = Pos & { width: number }
export function sector(i: number): Frame {
  return i < 0
    ? { x: -edge - 25, z: -edge - 25, width: 2 * edge + 50 }
    : { x: (lands[i].x - 0.5) * span, z: (lands[i].z - 0.5) * span, width: span }
}
function paint(frame: Frame, n: number, small = false) {
  const canvas = document.createElement('canvas')
  canvas.width = canvas.height = n
  const ctx = canvas.getContext('2d')!
  const block = ctx.createImageData(n, n),
    px = block.data
  const k = frame.width / n
  const heights = new Float32Array(n * n)
  for (let j = 0; j < n; j++) {
    const z = frame.z + k * j
    for (let i = 0; i < n; i++) {
      const x = frame.x + k * i,
        idx = j * n + i,
        q = 4 * idx
      const coast = Math.max(Math.abs(x), Math.abs(z)) > 640 ? edge - radius(x, z) : 100
      const w = Math.min(river(x, z), coast)
      const d = biome(x, z),
        c = rgb[d],
        h = Math.max(-1, upland(x, z)) * plateau(x, z)
      heights[idx] = h
      const slope = h - (i > 0 ? heights[idx - 1] : h) + (h - (j > 0 ? heights[idx - n] : h))
      const paper = (hash(i, j, 98) - 0.5) * 14 + Math.sin(z * 0.075 + x * 0.012) * 4
      const bright = (h - 1) * 6 + paper + clamp((84 * slope) / k, -55, 59)
      if (w < 0) {
        const b =
          clamp(1 + w * 0.28) * 41 + paper * 0.55 + Math.sin(z * 0.92 + Math.sin(x * 0.36)) * (coast > 0 ? 3 : 8)
        px[q] = 15 + b
        px[q + 1] = 62 + b
        px[q + 2] = 69 + b
      } else {
        const shore = Math.max(0, 1 - w / (k * 1.2)) * 38
        const track = lane(x, z)
        const road = track < (small ? 1.65 : Math.max(0.95, k * 0.56)) ? (small ? 44 : 28) : 0
        px[q] = c[0] + bright + road + shore
        px[q + 1] = c[1] + bright + road * 0.85 + shore
        px[q + 2] = c[2] + bright * 0.83 + road * 0.6 + shore * 0.55
      }
      px[q + 3] = 255
    }
  }
  ctx.putImageData(block, 0, 0)
  const xy = (p: Pos) => [(p.x - frame.x) / k, (p.z - frame.z) / k] as const
  if (small) {
    for (let x = Math.floor(frame.x / 24); x <= (frame.x + frame.width) / 24; x++)
      for (let z = Math.floor(frame.z / 24); z <= (frame.z + frame.width) / 24; z++)
        for (const t of woodland(x, z)) {
          ctx.fillStyle = t.type === 'grove' ? '#112f2eaa' : '#30282277'
          ctx.beginPath()
          ctx.arc(...xy(t), 1.75 * t.size, 0, Math.PI * 2)
          ctx.fill()
        }
  } else {
    const roll = rnd(8145 + district(frame.x, frame.z))
    const count = frame.width > 600 ? 3200 : 1500
    for (let j = 0; j < count; j++) {
      const x = roll() * n,
        y = roll() * n,
        wx = frame.x + k * x,
        wz = frame.z + k * y
      const h = heights[Math.floor(y) * n + Math.floor(x)]
      if (river(wx, wz) < 2 || radius(wx, wz) > edge - 3 || h < 0.8) continue
      const u = frame.width > 600 ? 0.65 : 1
      ctx.save()
      ctx.translate(x, y)
      ctx.scale(u, u)
      if (h > 3.2) {
        const r = h * (1 + roll() * 1.6)
        ctx.fillStyle = '#10282a59'
        ctx.beginPath()
        ctx.moveTo(-r * 1.25, r * 0.3)
        ctx.lineTo(-r * 0.33, -r * 0.61)
        ctx.lineTo(0, -r * 1.24)
        ctx.lineTo(r * 1.23, r * 0.27)
        ctx.lineTo(0, 0)
        ctx.fill()
        ctx.fillStyle = '#ffeec971'
        ctx.beginPath()
        ctx.moveTo(-r * 1.25, r * 0.3)
        ctx.lineTo(0, -r * 1.24)
        ctx.lineTo(-r * 0.14, -r * 0.19)
        ctx.lineTo(-r * 0.35, -r * 0.36)
        ctx.fill()
        ctx.strokeStyle = '#1b2d2f90'
        ctx.lineWidth = 0.9
        ctx.beginPath()
        ctx.moveTo(-r * 1.22, r * 0.3)
        ctx.lineTo(0, -r * 1.27)
        ctx.lineTo(r * 1.24, r * 0.28)
        ctx.stroke()
      } else {
        ctx.fillStyle = '#102d2b88'
        for (let s = 0; s < 3; s++) {
          const tx = s * 3,
            ty = roll() * 4,
            r = 2.5 + roll() * 3
          ctx.beginPath()
          ctx.moveTo(tx - r * 0.5, ty)
          ctx.lineTo(tx, ty - r * 1.65)
          ctx.lineTo(tx + r * 0.5, ty)
          ctx.fill()
          ctx.fillRect(tx - 0.47, ty - 1, 0.94, 2.1)
        }
      }
      ctx.restore()
    }
  }
  for (const [i, route] of roads.entries()) {
    const o = origins[i]
    if (
      o.x < frame.x - 125 ||
      o.x > frame.x + frame.width + 125 ||
      o.z < frame.z - 160 ||
      o.z > frame.z + frame.width + 40
    )
      continue
    const spot = (p: Pos) => xy({ x: o.x + p.x, z: o.z + p.z })
    ctx.lineCap = 'round'
    for (const b of route.bridges) {
      ctx.strokeStyle = small ? '#ffe5a6b0' : '#f9e5b98f'
      ctx.lineWidth = small ? 2.8 : 1.55
      ctx.beginPath()
      ctx.moveTo(...spot(b.from))
      ctx.lineTo(...spot(b.to))
      ctx.stroke()
    }
    for (const s of route.sites) {
      ctx.fillStyle = '#ffefca9c'
      ctx.beginPath()
      ctx.arc(...spot(s), small ? 5 : 2.36, 0, Math.PI * 2)
      ctx.fill()
    }
    if (small)
      for (const t of route.solids) {
        ctx.fillStyle = '#292627bd'
        ctx.beginPath()
        ctx.arc(...spot(t), t.r / k, 0, Math.PI * 2)
        ctx.fill()
      }
  }
  return canvas
}
export function basemap(i: number) {
  let tile = atlasCache.get(i)
  if (!tile) {
    tile = paint(sector(i), i < 0 ? 850 : 672)
    atlasCache.set(i, tile)
  }
  return tile
}
export class Compass {
  private tile?: HTMLCanvasElement
  private at: Pos = { x: 0, z: 0 }
  draw(canvas: HTMLCanvasElement, p: Pos, distance: number) {
    const side = 144,
      n = canvas.width
    if (!this.tile || Math.abs(this.at.x - p.x) > 17 || Math.abs(this.at.z - p.z) > 17) {
      this.at = p
      this.tile = paint({ x: p.x - side / 2, z: p.z - side / 2, width: side }, side, true)
    }
    const ctx = canvas.getContext('2d')!,
      r = this.tile.width / side
    const span = distance * 2 * r
    ctx.drawImage(
      this.tile,
      (p.x - this.at.x + side / 2) * r - span / 2,
      (p.z - this.at.z + side / 2) * r - span / 2,
      span,
      span,
      0,
      0,
      n,
      n
    )
  }
}
