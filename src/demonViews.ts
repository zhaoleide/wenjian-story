import { magmaZ } from './otherworld'
import * as T from 'three'
import { rnd, TAU } from './common'
import { gold, type V } from './geometry'
import { flat, pylon, skeleton } from './realmArt'
import { lantern } from './settlement'
import { Sculpture, bronze, ivory, slate, pavilion, polar } from './realmNature'
const char = 0x311d29,
  scarlet = 0xe83c29,
  bone = 0xd8bc9c,
  jade = 0x6affca,
  basalt = 0x241a2b,
  lava = 0xff621e

function deadTree({ m, b }: Sculpture, x: number, z: number, s: number, seed: number) {
  const rand = rnd(seed)
  const point = (dx: number, y: number, dz: number): V => [x + dx * s, y * s, z + dz * s]
  m.path(
    char,
    [
      point(0, -0.42, 0),
      point(-0.35, 1.64, 0.18),
      point(0.32, 3.44, 0),
      point(-0.24, 4.42, 0.14),
      point(0.11, 5.32, -0.34),
    ],
    [0.55 * s, 0.41 * s, 0.29 * s, 0.137 * s, 0.003]
  )
  for (let i = 0; i < 5; i++) {
    const a = i * 2.4 + seed,
      u = Math.sin(a),
      v = Math.cos(a),
      y = 2.28 + i * 0.43
    const mid = point(1.24 * u, y, 0.97 * v)
    const tip = point(u * 2.13, y + rand() * 1.38, 1.86 * v)
    m.rod(0x50252c, point(-0.2, 1, 0), point(1.48 * u, -0.17, 1.32 * v), 0.31 * s, 0.026 * s)
      .path(
        char,
        [point(i < 2 ? -0.21 : 0.26, y - 0.57, 0), mid, tip, point(1.92 * u, y + 1.41, 1.62 * v)],
        [0.169 * s, 0.111 * s, 0.057 * s, 0.004]
      )
      .rod(0x492125, mid, point(1.74 * u, y + 1.17, 0.36 * v), 0.075 * s, 0)
    if (i % 2 === 0) {
      const end: V = [tip[0], tip[1] - 0.88 * s, tip[2]]
      m.rod(char, tip, end, 0.016 * s)
      b.gem(0xff6440, end, [0.096 * s, 0.168 * s, 0.099 * s])
      m.tri(scarlet, mid, [mid[0], mid[1] - 1.31 * s, mid[2]], [mid[0] + 0.44 * s, mid[1] - 0.14 * s, mid[2]])
    }
  }
}

function skull({ m, b }: Sculpture, x: number, y: number, z: number, s: number) {
  const p = (u: number, h: number, v: number): V => [x + s * u, y + s * h, z + s * v]
  m.rock(bone, p(0, 1, 0), [1.14 * s, 1.04 * s, 0.9 * s]).rock(ivory, p(0, 0.63, 0.54), [
    0.62 * s,
    0.47 * s,
    0.76 * s,
  ])
  for (const k of [-1, 1]) {
    m.oval(0x2b212c, p(0.48 * k, 1.11, 0.79), [0.315 * s, 0.36 * s, 0.151 * s], [0, 0.27 * k, 0.21 * k], 8)
      .path(
        ivory,
        [p(k * 0.78, 1.13, -0.17), p(k * 1.46, 1.54, -0.46), p(k * 1.63, 2.34, -0.71), p(k * 1.29, 2.81, -0.32)],
        [0.31 * s, 0.241 * s, 0.149 * s, 0.004]
      )
      .rod(bone, p(0.41 * k, 0.52, 1.04), p(0.48 * k, -0.18, 1.18), 0.155 * s, 0.01)
    b.gem(jade, p(0.49 * k, 1.09, 0.91), [0.124 * s, 0.157 * s, 0.081 * s])
  }
  m.gem(0x453443, p(0, 0.63, 1.28), [0.14 * s, 0.18 * s, 0.082 * s])
  for (let j = -2; j < 3; j++) m.box(bone, p(j * 0.133, 0.227, 1.063), [0.102 * s, 0.247 * s, 0.158 * s])
}

function waste(root: T.Group) {
  const moon = new Sculpture(),
    trees = new Sculpture(),
    camp = new Sculpture()
  const { m, b } = moon
  b.oval(0xff4738, [0, 3.49, -6.76], [3.21, 3.21, 0.42], undefined, 36)
  for (let i = 0; i < 3; i++)
    b.torus(i ? 0xff8941 : 0xffc484, [0, 3.49, -6.76], 3.24 + 0.14 * i, 0.026, [0, 0, 0], 42)
  for (let i = 0; i < 14; i++) {
    const w = (i % 2 ? 1 : -1) * (0.85 + Math.sin(i * 1.38) * 2.1)
    m.rock(0x4a242f, [w * 1.43, 1.72 + Math.sin(i * 0.51) * 1.24, -6.26], [0.67 + 0.41 * Math.sin(i), 0.08, 0.26])
  }
  moon.build(root, 'blood-moon')
  for (const k of [-1, 1]) {
    for (let i = 0; i < 6; i++)
      deadTree(trees, k * (i % 2 ? 10 : 5.11 + i * 0.94), -7.65 + i * 2.91, 1.36 - i * 0.113, k * (i + 61))
    const x = k * 5.86
    for (const q of [-1, 1]) camp.m.rod(char, [x + q * 2.23, -0.27, -3.42], [x, 2.55, -3.42], 0.123)
    camp.m.rod(0x64222a, [x, -0.36, -4.01], [x, 2.62, -4.01], 2.38, 0.08, 7)
    camp.m.tri(char, [x - 1.06, 0.04, -1.84], [x + 1.06, 0.04, -1.84], [x, 1.94, -3.21])
    camp.m.rod(bronze, [x, 2.15, -4], [x, 4.47, -4], 0.088)
    camp.m.tri(scarlet, [x, 4.31, -4], [x, 3.39, -4], [x + k * 1.98, 4.03, -4.2])
    for (let j = 0; j < 7; j++)
      camp.m.rod(
        0x513032,
        [k * (8 + j * 0.69), -0.33, -1.24],
        [k * (8.41 + j * 0.68), 1.6 + Math.sin(j) * 0.53, -1.48],
        0.411,
        0.016
      )
    lantern(camp.m, camp.b, x - 1.9 * k, 1.23, -2.21, 1.01)
    skull(camp, k * 3.71, -0.03, -1.12, 0.41)
  }
  trees.build(root, 'dead-grove')
  camp.build(root, 'barracks')
}
function pit(root: T.Group) {
  const tower = new Sculpture(),
    titan = new Sculpture(),
    cage = new Sculpture()
  skull(titan, 0, 0.07, -4.94, 1.95)
  for (const k of [-1, 1]) {
    const x = k * 6.62,
      z = -4.85
    skeleton(cage.m, x + k * 3.16, -0.38, -2.25, 1.27, -k)
    for (let i = 0; i < 4; i++) {
      const y = i * 1.92,
        r = 1.86 - i * 0.28
      tower.m.rod(slate, [x, y - 0.42, z], [x, y + 1.84, z], r, 0.78 * r, 8)
      tower.m.rod(bone, [x, y + 1.42, z], [x, y + 1.67, z], r * 1.14, r, 8)
      tower.b.torus(jade, [x, y + 1.69, z], r * 0.97, 0.035, flat)
      for (let n = 0; n < 8; n++) {
        const a = (n * TAU) / 8
        tower.m.rod(ivory, polar(x, y, z, r, a), polar(x, y + 1.84, z, r * 0.96, a), 0.168, 0.056)
        tower.m.gem(ivory, polar(x, y + 1.83, z, r * 1.12, a), [0.225, 0.66, 0.22], [0.46, a, 0])
        tower.b.gem(jade, polar(x, y + 0.77, z, 0.89 * r, a + 0.39), [0.089, 0.35, 0.096])
      }
    }
    tower.b.gem(jade, [x, 8.26, z], [0.29, 1.33, 0.27])
    skull(cage, x, 0.25, z + 1.9, 0.77)
  }
  titan.build(root, 'titan')
  tower.build(root, 'bone-tower')
  cage.build(root, 'ribs')
}
function citadel(root: T.Group) {
  const palace = new Sculpture(),
    walls = new Sculpture(),
    river = new Sculpture()
  for (const k of [-1, 1]) {
    const x = k * 7
    walls.m.box(basalt, [x, 0.77, -6.91], [9.26, 4.43, 2.14])
    for (let i = 0; i < 8; i++) {
      const u = k * (2.94 + i * 1.16)
      walls.m.box(basalt, [u, 3.43, -6.91], [0.76, 0.95, 1.88])
      walls.m.box(gold, [u, 3.94, -6.91], [0.81, 0.11, 1.96])
      walls.b.gem(lava, [u, 1.35, -5.79], [0.22, 0.78, 0.13])
    }
    for (const y of [0.63, 2.88]) walls.m.box(bronze, [x, y, -5.84], [9.21, 0.174, 0.14])
    for (const j of [0, 1]) {
      const w = k * (2.57 + 6.8 * j)
      pylon(walls.m, walls.b, w, -5.48, 4.43, 0.59, lava, basalt, gold)
      pavilion(palace, w, 3.89, -6.26, 1.45, 0x23172e, 0x812228, 0xff6a2c)
      pylon(walls.m, walls.b, w, -0.03, 2.06, 0.47, lava, basalt, gold)
    }
  }
  palace.m.box(0x511c29, [0, 1.97, -6.38], [4.71, 4.09, 0.42])
  const { m, b } = palace
  for (let j = -3; j <= 3; j++) {
    m.box(gold, [0.56 * j, 1.96, -6.15], [0.06, 3.89, 0.06])
    for (let i = 0; i < 6; i++) m.gem(gold, [j * 0.56, 0.48 + i * 0.53, -6.08], [0.116, 0.111, 0.072])
  }
  b.torus(lava, [0, 2.16, -5.91], 1.28, 0.087)
  b.gem(0xffc750, [0, 2.16, -5.8], [0.45, 1.06, 0.24])
  palace.m.box(basalt, [0, 4.11, -6.62], [5.69, 0.55, 2.91])
  pavilion(palace, 0, 4.4, -7.16, 1.76, basalt, bronze, lava)
  for (let i = -26; i < 26; i++) {
    const edge = (x: number, k: number): V => [x * 0.51, 0.054, magmaZ(x * 0.51) + k * 1.14]
    const a = edge(i, 1),
      q = edge(i, -1),
      r = edge(i + 1, -1),
      d = edge(i + 1, 1)
    river.b.tri(lava, a, q, d).tri(0xe53b0d, d, q, r).rod(0xffc933, a, d, 0.08)
    for (const k of [-1, 1]) river.m.rock(0x3c2035, edge(i, k * 1.21), [0.49, 0.19 + 0.1 * Math.sin(i), 0.29])
    river.m.rock(basalt, edge(i, 0.68 * Math.cos(i * 1.7)), [0.35, 0.084, 0.44])
  }
  m.box(basalt, [0, 0.168, -3.52], [3.42, 0.19, 4.59])
  for (let i = 0; i < 8; i++) m.box(bronze, [0, 0.27, -5.4 + 0.52 * i], [3.36, 0.018, 0.046])
  walls.build(root, 'ramparts')
  river.build(root, 'molten')
  palace.build(root, 'black-palace')
}
export function demonCamp(root: T.Group, zone: number) {
  ;[waste, pit, citadel][zone - 3](root)
}
export function demonWild(art: Sculpture, id: number, variant: number) {
  const { m, b } = art
  if (id === 3) {
    if (variant !== 2) deadTree(art, 0, 0, variant ? 0.83 : 1.14, variant * 482 + 17)
    else {
      skull(art, 0, -0.13, 0, 0.68)
      for (const k of [-1, 1]) m.rod(char, [1.21 * k, -0.25, 0], [1.68 * k, 1.98, 0], 0.34, 0.016)
    }
  } else if (id === 4) {
    if (variant === 0) skull(art, 0, -0.22, 0, 1.22)
    else skeleton(m, -0.41, -0.27, -1.48, variant === 1 ? 1.11 : 0.62, variant === 1 ? -1 : 1)
  } else if (variant === 1) pylon(m, b, 0, 0, 3.8, 0.61, lava, basalt, bronze)
  else {
    for (let i = -2; i <= 2; i++) {
      const z = Math.sin(i * 2.41),
        h = 1.2 + (variant === 0 ? 2.36 : 1.23) * Math.cos(i)
      m.rod(basalt, [i * 0.63, -0.82, z], [i * 0.56, h, z], 0.88, 0.4, 5)
      b.rod(lava, [i * 0.56, h, z], [i * 0.55, h + 0.22, z], 0.42, 0.156, 5)
    }
  }
}
