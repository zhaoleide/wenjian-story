import { clamp, dist, rnd, type Pos } from './common'
import { roads } from './route'

// All eight stories share the same physical terrain. A chapter only changes the origin
// used by its existing quest coordinates. Wildlife, maps and saves use absolute positions.
export const span = 480
export const edge = span * 1.5
export const cellSize = 24
export const lands = [
  {
    name: '丹枫原',
    town: '照水镇',
    lord: '九尾丹霞',
    level: 1,
    x: 0,
    z: 0,
    color: 0xb7ad59,
    leaf: 0xe75b24,
    air: 0xffbc65,
    set: 0,
  },
  {
    name: '千篁海',
    town: '竹里驿',
    lord: '万丝青母',
    level: 3,
    x: 1,
    z: 0,
    color: 0x6da670,
    leaf: 0x6bab42,
    air: 0x81ebb2,
    set: 2,
  },
  {
    name: '白鹿雪岭',
    town: '煮雪庐',
    lord: '冻川巨灵',
    level: 6,
    x: 1,
    z: -1,
    color: 0xb4d3dc,
    leaf: 0xbddfeb,
    air: 0xc1faff,
    set: 1,
  },
  {
    name: '赤砂谷',
    town: '旧炉坊',
    lord: '吞日火蟒',
    level: 9,
    x: 1,
    z: 1,
    color: 0xcf7853,
    leaf: 0xe26b20,
    air: 0xff7825,
    set: 3,
  },
  {
    name: '忘川泽',
    town: '芦花埠',
    lord: '千灯冥使',
    level: 12,
    x: 0,
    z: 1,
    color: 0x548d97,
    leaf: 0x57b8a9,
    air: 0x64e6ff,
    set: 1,
  },
  {
    name: '绯樱原',
    town: '春风里',
    lord: '逐花赤翼',
    level: 15,
    x: -1,
    z: 0,
    color: 0xe0a192,
    leaf: 0xfaa2c0,
    air: 0xffb4ec,
    set: 3,
  },
  {
    name: '藏剑峰',
    town: '停云观',
    lord: '百刃剑鬼',
    level: 18,
    x: -1,
    z: -1,
    color: 0x997cb8,
    leaf: 0xb384fd,
    air: 0xd792ff,
    set: 2,
  },
  {
    name: '九霄云台',
    town: '天梯口',
    lord: '金鳞云蛟',
    level: 21,
    x: 0,
    z: -1,
    color: 0xdbc58a,
    leaf: 0xffb73a,
    air: 0xffda6c,
    set: 0,
  },
  {
    name: '惊雷荒野',
    town: '听雷驿',
    lord: '紫霄雷龙',
    level: 5,
    x: -1,
    z: 1,
    color: 0x638fbc,
    leaf: 0x547fe7,
    air: 0x8ddfff,
    set: 4,
  },
]
const layout = [
  [6, 7, 2],
  [5, 0, 1],
  [8, 4, 3],
]
export const origins = lands.map(a => ({ x: a.x * span, z: a.z * span - 56 }))
export function globalPoint(i: number, p: Pos) {
  return { x: p.x + origins[i].x, z: p.z + origins[i].z }
}
export function fromGlobal(i: number, p: Pos) {
  return { x: p.x - origins[i].x, z: p.z - origins[i].z }
}
export const district = (x: number, z: number) =>
  layout[clamp(Math.round(z / span), -1, 1) + 1][clamp(Math.round(x / span), -1, 1) + 1]
export function biome(x: number, z: number) {
  return district(
    x + 15 * Math.sin(z * 0.027) + 10 * Math.sin((x + z) * 0.054),
    z + 21 * Math.sin(x * 0.021) + 8 * Math.sin((z - x) * 0.063)
  )
}
export function smooth(a: number, b: number, v: number) {
  const t = clamp((v - a) / (b - a))
  return t * t * (3 - 2 * t)
}
// The water beyond this continuous coast is the only limit on exploration.
export function radius(x: number, z: number) {
  return (x ** 8 + z ** 8) ** 0.125
}
export function coast(p: Pos, r = 0.45) {
  if (Math.abs(p.x) < 640 && Math.abs(p.z) < 640) return
  const d = radius(p.x, p.z)
  if (d > edge - r) {
    const t = (edge - r) / d
    p.x *= t
    p.z *= t
  }
}
export type PlaceKind = 'town' | 'beacon' | 'lord' | 'den' | 'cache'
export interface Place extends Pos {
  id: number
  zone: number
  name: string
  kind: PlaceKind
  slot: number
}
export const siteKinds: Record<PlaceKind, string> = {
  town: '驿镇',
  beacon: '传送碑',
  lord: '妖王',
  den: '妖寨',
  cache: '秘藏',
}
const titles = [
  ['青梧坡', '归雁崖', '寒鸦渡', '赤狐窟', '飞萤岗', '山匪营', '枫林寨'],
  ['绿绮台', '流泉坞', '百筠涧', '蛛网谷', '鸣蝠洞', '盘蛇坳', '断竹营'],
  ['照月岭', '鹤羽关', '卧雪石', '霜狼坞', '冰魂塔', '碎雪坡', '寒铁寨'],
  ['无烟塔', '炽川渡', '落日隘', '火翼营', '黑铁堡', '赤磷岗', '燃骨台'],
  ['离歌洲', '月钩渡', '白芦坪', '青灯巷', '浮魂岸', '禁军营', '黑水寨'],
  ['花隐亭', '燕归堤', '千蝶谷', '粉霞坞', '绮罗窟', '流光营', '折枝台'],
  ['惊鸿岭', '藏锋谷', '残星台', '剑魂营', '蛛丝崖', '巨石关', '埋剑坡'],
  ['望天阙', '垂星台', '流云道', '金甲营', '焰翎巢', '白龙池', '玄门寨'],
  ['听雷崖', '逐电台', '雷鸣坡', '震雷谷', '鸣电岗', '劫火营', '五雷寨'],
]
export const perLand = 15
export const places: Place[] = []
const treasureNames = ['古井', '残碑', '卧松', '石窟', '塔影', '荒祠']
for (const [i, l] of lands.entries()) {
  const anchor = origins[i]
  const put = (kind: PlaceKind, name: string, x: number, z: number, slot = 0) => {
    const pt = { x: anchor.x + x, z: anchor.z + z }
    coast(pt, 32)
    if (kind !== 'town') {
      const dz = river(pt.x, pt.z + 10) > river(pt.x, pt.z - 10) ? 1 : -1
      for (let step = 0; step < 13 && river(pt.x, pt.z) < 4; step++) pt.z += dz
      coast(pt, 26)
    }
    places.push({ ...pt, zone: i, kind, name, id: places.length, slot })
  }
  const town = roads[i]?.sites[0] ?? { x: 0, z: 116 }
  put('town', l.town, town.x, town.z)
  // Four paths leave the market in different directions. Remote landmarks vary by province.
  const mirror = i % 2 ? -1 : 1,
    jitter = rnd(1731 + i * 731)
  const vary = () => Math.round((jitter() - 0.5) * 32)
  put('beacon', titles[i][0], -61 * mirror + vary(), 150 + vary())
  put('beacon', titles[i][1], 149 * mirror + vary(), -51 + vary())
  put('beacon', titles[i][2], -150 * mirror + vary(), -76 + vary())
  put('lord', l.lord, ((i % 3) - 1) * 65 + vary(), -130 + vary() / 2)
  ;[
    [51, 131],
    [145, 59],
    [-144, 72],
    [54, 211],
  ].forEach(([x, z], k) => put('den', titles[i][k + 3], x * mirror + vary() / 2, z + vary() / 2, k))
  ;[
    [-110, 215],
    [-170, 139],
    [174, 191],
    [15, -72],
    [-72, -53],
    [108, -121],
  ].forEach(([x, z], k) => put('cache', l.name.slice(0, 2) + treasureNames[k], x * mirror + vary(), z + vary(), k))
}
export const waystone = (p: Place) => p.kind === 'beacon' || p.kind === 'town'
export const placeGroup = lands.map((_, i) => places.slice(i * perLand, (i + 1) * perLand))
export const villages = placeGroup.map(a => a[0])
// Clearings lie near the villages and outside the old quest roads.
const festivalOffsets=[[28,35],[-36,27],[36,37],[-20,29],[-18,35],[-18,33],[-36,25],[24,29],[-18,31]]
export const gatherings=villages.map((p,i)=>({x:p.x+festivalOffsets[i][0],z:p.z+festivalOffsets[i][1]}))
export const sanctuary = (p: Pos) => {
  const area = placeGroup[district(p.x, p.z)]
  return dist(area[0], p) < 12.8 || dist(area[1], p) < 4 || dist(area[2], p) < 4 || dist(area[3], p) < 4
}

// A gently meandering river can be crossed anywhere, including between bridges.
export function river(x: number, z: number) {
  const a = x - span * Math.round(x / span)
  const b = z - span * Math.round(z / span)
  const fold = (t: number) => Math.abs(t - span * Math.round(t / span))
  const w = 5.1 + 2.8 * Math.sin(x * 0.037 + z * 0.016)
  const east = fold(a - 108 - 31 * Math.sin((z * Math.PI) / 120) - 21 * Math.sin((z * Math.PI) / 80 + 0.5))
  const north = fold(b + 97 + 32 * Math.sin((x * Math.PI) / 120) + 18 * Math.sin((x * Math.PI) / 60))
  const oldRoad = smooth(18, 96, Math.abs(a))
  const brook = fold(b - 42 + oldRoad * (17 * Math.sin((x * Math.PI) / 80) + 9 * Math.sin((x * Math.PI) / 40)))
  return Math.min(
    east - w + 66 * (1 - smooth(107, 154, Math.abs(a))),
    north - w * 0.83 + 65 * (1 - smooth(87, 137, Math.abs(b))),
    brook - 2.54 - oldRoad * (w * 0.67)
  )
}
export function plateau(x: number, z: number) {
  // Keep every original quest set level, blending back to slopes away from town.
  const a = x - span * Math.round(x / span)
  const b = z - span * Math.round(z / span)
  return smooth(0, 46, Math.max(Math.abs(a) - 117, Math.abs(b) - 84))
}
export function upland(x: number, z: number) {
  return (
    1.9 +
    2.94 * Math.sin(0.038 * x + 0.018 * z) * Math.cos(0.026 * z + 0.21) +
    1.43 * Math.sin(0.072 * z - 0.015 * x) * Math.cos(0.035 * x) +
    0.48 * Math.cos(x * 0.107 + z * 0.061)
  )
}
export function landHeight(x: number, z: number) {
  const h = Math.max(-0.19, upland(x, z)) * plateau(x, z)
  const wet = smooth(-0.65, 5.4, river(x, z))
  const bank = Math.abs(x) > 636 || Math.abs(z) > 636 ? smooth(edge - 9, edge + 1, radius(x, z)) : 0
  return (h + 0.36) * wet * (1 - bank) - 0.36 - (bank > 0 ? Math.max(0, radius(x, z) - edge) * 0.5 : 0)
}
export function ford(x: number, z: number) {
  return river(x, z) < 1.5
}
export const cell = (n: number) => Math.floor(n / cellSize)
export const cellId = (x: number, z: number) => (z + 30) * 60 + x + 30
export const hash = (x: number, z: number, k = 0) => {
  let n = Math.imul(x, 374761393) + Math.imul(z, 668265263) + Math.imul(k, 182806151)
  n = Math.imul(n ^ (n >>> 13), 1274126177)
  return ((n ^ (n >>> 16)) >>> 0) / 4294967296
}

export type Monument = Pos & {
  r: number
  form: 'house' | 'shrine' | 'flag' | 'totem' | 'stone' | 'idol' | 'brazier' | 'camp'
}
export function monuments(s: Place) {
  const result: Monument[] = []
  const add = (form: Monument['form'], x: number, z: number, r: number) =>
    result.push({ form, x: s.x + x, z: s.z + z, r })
  if (s.kind === 'beacon') {
    add('shrine', 0, -2.38, 1.4)
    add('stone', 4.96, -3, 0.63)
    add('stone', -4.96, -3, 0.63)
  }
  if (s.kind === 'town' && s.zone === 8)
    for (const dir of [-1, 1]) {
      add('house', dir * 6.35, -4, 2.31)
      add('totem', dir * 4, 4, 0.94)
    }
  if (s.kind === 'cache') add(s.slot % 2 ? 'stone' : 'idol', 0, -2.8, 0.92)
  if (s.kind === 'den') {
    for (const dir of [-1, 1]) {
      add('flag', dir * 5.87, 3.93, 0.51)
      add(s.slot % 2 ? 'totem' : 'camp', dir * 4.58, -5.87, s.slot % 2 ? 0.99 : 1.72)
    }
    add('brazier', 0, -6.36, 1.14)
  }
  if (s.kind === 'lord') {
    for (let n = 0; n < 8; n++) {
      const a = (Math.PI * (n + 0.5)) / 4
      add(n % 4 < 2 ? 'idol' : 'totem', Math.sin(a) * 9.86, Math.cos(a) * 9.86, 1.09)
    }
  }
  return result
}
export const structures = places.map(monuments)
