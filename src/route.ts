import { clamp, dist, type Pos } from './common'
import { regions, type Obstacle, type Region } from './data'

export interface Site extends Pos {
  id: number
  name: string
  rx: number
  rz: number
  power: number
}
export interface Bridge {
  from: Site
  to: Site
  dx: number
  dz: number
  length: number
  half: number
  start: number
  end: number
}
export type Route = {
  sites: Site[]
  bridges: Bridge[]
  solids: Obstacle[]
  island: Region
  costs: number[][]
  next: number[][]
}

const names = [
  ['照水镇', '听枫汀', '系鹤林', '鹤鸣台', '纸鸢洲'],
  ['竹里驿', '笛音坳', '缫丝坡', '碧竹涧', '药篓坪'],
  ['煮雪庐', '雾凇滩', '照影池', '寒镜湖', '渔歌湾'],
  ['旧炉坊', '赤铜坡', '熄火窑', '烬火谷', '冷泉眼'],
  ['芦花埠', '无名津', '还魂台', '幽灯渡', '摆渡亭'],
  ['春风里', '绯雨径', '故人庭', '落樱原', '秋千下'],
  ['停云观', '洗剑池', '叩心崖', '沉剑墟', '无字碑'],
  ['天梯口', '风雷渚', '人间台', '九霄天阙', '望乡屿'],
]
const hinterland = [
  ['枫叶驿', '空桑丘', '托书台', '卷云坪', '鸣沙阵'],
  ['青篾坊', '紫筠海', '悬笛亭', '雨篁坪', '百节阵'],
  ['风雪关', '冻舟滩', '白鹿台', '裂冰坪', '听雪阵'],
  ['铸钟场', '铜骨窟', '息焰台', '流火坪', '熔心阵'],
  ['还书亭', '望川汀', '渡魂台', '迷津坪', '往生阵'],
  ['绣云坊', '旧学堂', '折花台', '惊梦坪', '万花阵'],
  ['断简阁', '锁剑关', '放鹤台', '问心坪', '七星阵'],
  ['云上驿', '雷池', '寄声台', '风眼坪', '九霆阵'],
]
// The road to each summit curves differently. The little island off the first crossing is optional.
const bends = [
  [-6, -11, 6, 1],
  [13, 8, -9, -1],
  [-14, 3, 10, -1],
  [-5, 12, -3, 1],
  [15, 10, -7, 1],
  [-8, -2, -13, 1],
  [12, -10, -6, -1],
  [0, 3, -4, 1],
]
export function reach(s: Pick<Site, 'rx' | 'rz' | 'power'>, dx: number, dz: number) {
  return (Math.abs(dx / s.rx) ** s.power + Math.abs(dz / s.rz) ** s.power) ** (-1 / s.power)
}
function road(m: Region, i: number): Route {
  const [a, b, c, side] = bends[i]
  const h = m.rz + 24
  const mainX = side * 52,
    farX = -side * 53
  const sites: Site[] = [
    [a, h + 80, 17.4, 16.1, 3.4],
    [b, h + 40, 16, 15, 2.3],
    [c, h, 16.7, 15.5, 2.8],
    [0, 0, m.rx, m.rz, m.power],
    [mainX + b * 0.48, h + 41, 12.86, 12, 2.28],
    [mainX + c * 0.39, h + 1, 16.74, 15.23, i % 2 ? 2.5 : 3.7],
    [mainX + side * 43, h - 9 + a * 0.38, 17.53, 16.17, i % 2 ? 3 : 2.08],
    [mainX + a * 0.35, -6, 16.1, 14.81, 2.83],
    [farX + c * 0.48, h + 6, 16.43, 15.92, 3.56],
    [farX + b * 0.42, -1, 17.08, 16.34, 2],
  ].map(([x, z, rx, rz, power], id) => ({ id, name: names[i][id] ?? hinterland[i][id - 5], x, z, rx, rz, power }))
  const bridges = [
    [0, 1],
    [1, 2],
    [2, 3],
    [1, 4],
    [4, 5],
    [2, 5],
    [5, 6],
    [6, 7],
    [7, 3],
    [2, 8],
    [8, 9],
    [9, 3],
  ].map(([l, r]) => {
    const from = sites[l],
      to = sites[r],
      length = dist(from, to),
      dx = (to.x - from.x) / length,
      dz = (to.z - from.z) / length
    return {
      from,
      to,
      length,
      dx,
      dz,
      half: r === 4 ? 2.03 : r >= 5 ? 2.49 : 2.61,
      start: reach(from, dx, dz) - 1.15,
      end: length - reach(to, dx, dz) + 1.15,
    }
  })
  const solids: Obstacle[] = [...m.objs]
  const place = (site: number, x: number, z: number, r: number, kind: Obstacle['kind']) => {
    solids.push({ x: x + sites[site].x, z: z + sites[site].z, r, kind })
  }
  for (const dir of [-1, 1]) {
    place(0, dir * 8.5, -4.3, 2.18, 'house')
    place(0, dir * 8.8, 4.9, 1.68, 'booth')
    place(0, dir * 5.9, 1.1, 0.55, 'lamp')
    place(0, dir * 4.4, 8.3, 0.66, i === 1 ? 'bamboo' : 'tree')
    place(
      2,
      dir * 9.3,
      -3.6,
      0.7,
      ['tree', 'bamboo', 'crystal', 'rock', 'lamp', 'tree', 'sword', 'column'][i] as Obstacle['kind']
    )
    place(2, dir * 8.4, 5, 0.77, 'rock')
  }
  place(1, -side * 8.65, -3.4, 0.84, i === 1 ? 'bamboo' : i === 0 || i === 5 ? 'tree' : i === 4 ? 'lamp' : 'crystal')
  place(1, side * 7.3, 5.73, 0.7, 'rock')
  place(4, side * 4, -4, 0.64, i === 1 ? 'bamboo' : i < 2 || i === 5 ? 'tree' : 'lamp')
  const env: Obstacle['kind'][] = ['tree', 'bamboo', 'crystal', 'rock', 'lamp', 'tree', 'sword', 'column']
  for (const d of [-1, 1]) {
    place(1, d * 8.4, -7.4, 0.73, d === side ? 'waystone' : env[i])
    place(2, d * 7.9, 8.5, 0.85, d === side ? 'flag' : env[i])
    place(4, d * 6.8, 3.6, 0.62, d === side ? 'shrine' : 'lamp')
    place(5, d * 8.68, -5.6, d === side ? 2.23 : 1.59, d === side ? 'house' : 'booth')
    place(5, d * 7.6, 5.8, 0.62, 'flag')
    place(5, d * 10.8, 3.26, 1.09, env[i])
    place(6, d * 9.33, -4.18, 1.48, d === side ? 'relic' : env[i])
    place(6, d * 8.6, 6.4, 0.82, d === side ? 'crystal' : 'waystone')
    place(6, d * 6.77, -9.65, 0.72, d === side ? env[i] : 'flag')
    place(7, d * 9.34, 3.73, 0.64, 'lamp')
    place(7, d * 7.8, -6.18, 1.29, 'chime')
    place(7, d * 10.68, 6.19, 0.86, env[i])
    place(8, d * 7.6, -4.73, 1.43, 'shrine')
    place(8, d * 8.65, 5.6, 0.82, 'flag')
    place(9, d * 9.6, -4.8, 1.07, 'totem')
    place(9, d * 9.6, 4.8, 1.07, 'totem')
    place(9, d * 5.6, -9.6, 0.81, 'flag')
  }
  // Keep clear corridors at the bridgeheads. The ring around a summit predates its two side approaches.
  for (let j = solids.length - 1; j >= 0; j--) {
    const o = solids[j]
    if (
      bridges.some(b => {
        const dx = o.x - b.from.x,
          dz = o.z - b.from.z,
          along = dx * b.dx + dz * b.dz
        return along >= b.start - 4 && along <= b.end + 4 && Math.abs(dx * b.dz - dz * b.dx) < o.r + 1.69
      })
    )
      solids.splice(j, 1)
  }
  // All branch weights are fixed. Compute the ten-by-ten table just once per chapter.
  const costs = sites.map(l => sites.map(r => (l === r ? 0 : Infinity))),
    next = sites.map(() => sites.map(s => s.id))
  for (const b of bridges) costs[b.from.id][b.to.id] = costs[b.to.id][b.from.id] = b.length
  for (let k = 0; k < sites.length; k++)
    for (let l = 0; l < sites.length; l++)
      for (let r = 0; r < sites.length; r++)
        if (costs[l][k] + costs[k][r] < costs[l][r]) {
          costs[l][r] = costs[l][k] + costs[k][r]
          next[l][r] = next[l][k]
        }
  return { sites, bridges, solids, island: m, costs, next }
}
export const roads = regions.map(road)
export function at(ch: number, id: number, x = 0, z = 0): Pos {
  const s = roads[ch].sites[id]
  return { x: s.x + x, z: s.z + z }
}
export function closestSite(q: Route, p: Pos) {
  return q.sites.reduce((a, b) => (dist(a, p) < dist(b, p) ? a : b))
}
export function onBridge(p: Pos, b: Bridge, r = 0) {
  const x = p.x - b.from.x,
    z = p.z - b.from.z,
    d = x * b.dx + z * b.dz
  return d >= b.start - 1.8 && d <= b.end + 1.8 && Math.abs(x * b.dz - z * b.dx) < b.half - r + 0.01
}
export function placeName(q: Route, p: Pos) {
  return q.bridges.find(b => onBridge(p, b))?.to.name.replace(/.$/, '桥') || closestSite(q, p).name
}
export function shore(p: Pos, q: Route, r = 0.45) {
  let best = Infinity,
    bx = p.x,
    bz = p.z
  for (const s of q.sites) {
    const x = p.x - s.x,
      z = p.z - s.z,
      v = (Math.abs(x) / (s.rx - r)) ** s.power + (Math.abs(z) / (s.rz - r)) ** s.power
    if (v <= 1) return
    const f = v ** (-1 / s.power),
      d = (x * x + z * z) * (1 - f) ** 2
    if (d < best) {
      best = d
      bx = s.x + x * f
      bz = s.z + z * f
    }
  }
  for (const b of q.bridges) {
    const x = p.x - b.from.x,
      z = p.z - b.from.z,
      d = x * b.dx + z * b.dz,
      h = x * b.dz - z * b.dx,
      w = Math.max(0.42, b.half - r)
    if (d < b.start - 2.6 || d > b.end + 2.6) continue
    if (Math.abs(h) <= w) return
    const err = h - clamp(h, -w, w)
    if (err ** 2 < best) {
      best = err ** 2
      bx = p.x - err * b.dz
      bz = p.z + err * b.dx
    }
  }
  p.x = bx
  p.z = bz
}
// Return a short polyline along bridge centerlines. Both the guide and companion follow it.
export function routeTo(q: Route, from: Pos, to: Pos): Pos[] {
  let a = closestSite(q, from).id
  const dest = closestSite(q, to).id,
    way: Pos[] = []
  const crossing = q.bridges.find(b => onBridge(from, b))
  if (crossing) {
    const via = (s: Site) => dist(from, s) + q.costs[s.id][dest]
    const outgoing = via(crossing.to) < via(crossing.from)
    a = outgoing ? crossing.to.id : crossing.from.id
    const d = outgoing ? crossing.end + 2 : crossing.start - 2
    way.push({ x: crossing.from.x + crossing.dx * d, z: crossing.from.z + crossing.dz * d })
  }
  for (let n = 0; n < q.sites.length && a !== dest; n++) {
    const next = q.next[a][dest]
    const b = q.bridges.find(b => (b.from.id === a && b.to.id === next) || (b.from.id === next && b.to.id === a))!
    const ds = a === b.from.id ? [b.start - 1.5, b.end + 1.5] : [b.end + 1.5, b.start - 1.5]
    for (const d of ds) way.push({ x: b.from.x + b.dx * d, z: b.from.z + b.dz * d })
    a = next
  }
  way.push({ x: to.x, z: to.z })
  return way
}
