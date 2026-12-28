import * as T from 'three'
import { TAU, rnd } from './common'
import { gold, type V } from './geometry'
import { flat, pylon, spikeSword } from './realmArt'
import { Sculpture, bronze, ivory, lotus, spring, pavilion, polar, slate } from './realmNature'

const pearl = 0xc0deda,
  lacquer = 0x944635,
  gilt = 0xe6a438,
  sky = 0x65ddff,
  indigo = 0x3f5a92,
  violet = 0x935aff

function islet({ m, b }: Sculpture, x: number, y: number, z: number, r: number, h: number, hue: number) {
  const p = (v: number): V => [x, y + h * v, z]
  m.rod(0x46578b, p(-1), p(-0.46), 0.15 * r, 0.68 * r, 7)
    .rod(0x7589b6, p(-0.5), p(-0.07), r * 0.62, r, 7)
    .rod(pearl, p(-0.091), p(0), r * 1.03, r * 0.89, 7)
  b.rod(hue, p(-0.19), p(-0.159), 0.91 * r, 0.95 * r, 7)
  for (let i = 0; i < 6; i++) {
    const a = (i * TAU) / 6
    m.gem(
      i % 2 ? 0x8ba4c7 : 0x617faa,
      polar(x, y - 0.4 * h, z, r * 0.61, a),
      [r * 0.27, h * (0.61 + 0.12 * Math.sin(i)), r * 0.22],
      [0, a, -0.28]
    )
  }
}
function clouds({ m }: Sculpture, x: number, y: number, z: number, r: number, storm: boolean) {
  for (let i = 0; i < 9; i++) {
    const a = i * 2.41
    m.rock(
      storm ? (i % 2 ? 0x445381 : 0x283359) : i % 2 ? 0xe5f1ff : 0xa3d4f3,
      polar(x, y + r * Math.cos(i * 3) * 0.12, z, r * i * 0.074, a),
      [r * 0.68, r * 0.26, r * 0.5],
      [0, a, 0.14]
    )
  }
}
function court(root: T.Group) {
  const temple = new Sculpture(),
    steps = new Sculpture(),
    pool = new Sculpture()
  for (const k of [-1, 1]) {
    const x = 6.74 * k
    temple.m.box(pearl, [x, 0.91, -5.77], [5.81, 2.42, 4.66])
    for (let j = 0; j < 2; j++) pavilion(temple, x, 2.11 + j * 2.27, -5.77, j ? 1.18 : 1.81, gilt, lacquer, 0xfff4b4)
    for (let j = 0; j < 5; j++)
      pylon(temple.m, temple.b, x + 4.75 * k, -7.82 + j * 2.98, 3.25 - 0.29 * j, 0.34, sky, pearl, gold)
    for (let i = 0; i < 11; i++) {
      const y = 2 - i * 0.181,
        z = -3.47 + i * 0.323
      steps.m.box(ivory, [x, y, z], [3.74, 0.21, 0.43]).box(gold, [x, y + 0.071, z + 0.201], [3.77, 0.046, 0.033])
      if (i % 2 === 0)
        for (const d of [-1, 1]) {
          const q = x + 1.86 * d
          steps.m.rod(pearl, [q, y, z], [q, y + 0.66, z], 0.114, 0.089)
          steps.m.gem(gold, [q, y + 0.81, z], [0.13, 0.24, 0.13])
          if (i) steps.m.rod(ivory, [q, y + 0.64, z], [q, y + 1.01, z - 0.646], 0.085)
        }
    }
    clouds(temple, x + k * 4.65, 1.11, -9.86, 3.65, false)
  }
  spring(pool, 0, -4.79, 3.16, 0x63d4dd)
  for (let i = 0; i < 13; i++) {
    const a = (i * TAU) / 13
    lotus(pool, Math.sin(a) * 2.19, 0.181, -4.79 + Math.cos(a) * 2.19, 0.71)
  }
  for (const k of [-1, 1]) pool.m.torus(gold, [0, 2.6, -5.69], 1.95, 0.058, [0, k * 0.61, 0], 48)
  pool.b.gem(0xffeed5, [0, 2.6, -5.69], [0.331, 1.28, 0.33])
  temple.build(root, 'golden-roofs')
  steps.build(root, 'jade-stairs')
  pool.build(root, 'heaven-pool')
}
function blades(root: T.Group) {
  const rocks = new Sculpture(),
    swords = new Sculpture(),
    forge = new Sculpture()
  const random = rnd(321)
  for (const k of [-1, 1]) {
    for (let j = 0; j < 5; j++) {
      const x = k * (4.6 + random() * 6.9),
        z = -8.61 + j * 2.36,
        y = 1.96 + random() * 2.91
      islet(rocks, x, y, z, 1.44 + 0.5 * random(), y * 0.81, sky)
      spikeSword(swords.m, swords.b, x, y, z, 3.51 + random() * 2.01, sky, k * (0.37 + random() * 0.24))
    }
    clouds(rocks, k * 8.6, 0.21, -7.8, 4.53, false)
    for (let j = 0; j < 7; j++)
      spikeSword(
        swords.m,
        swords.b,
        k * (0.81 + j * 0.298),
        -0.12,
        -7.74 + Math.cos(j) * 0.66,
        3 + j * 0.42,
        sky,
        k * (j * 0.15 - 0.23)
      )
  }
  pylon(forge.m, forge.b, 0, -4.33, 1.44, 0.99, sky, slate, gold)
  for (let j = 0; j < 7; j++)
    forge.b.torus(j % 2 ? sky : 0x8d90ff, [0, 0.46 + j * 0.27, -4.33], 1.11 + j * 0.19, 0.021, flat)
  spikeSword(forge.m, forge.b, 0, 1.24, -4.33, 6.01, 0xadffff, 0.15)
  rocks.build(root, 'split-peaks')
  swords.build(root, 'blade-storm')
  forge.build(root, 'forge')
}
function tempest(root: T.Group) {
  const cloud = new Sculpture(),
    towers = new Sculpture(),
    hub = new Sculpture()
  for (const k of [-1, 1]) {
    clouds(cloud, k * 8.63, 0.82, -5.22, 5.91, true)
    for (let j = 0; j < 2; j++) {
      const x = k * (6.52 + 4.84 * j),
        z = -5.18 + 5.86 * j,
        y = j ? 3.57 : 2.72
      islet(towers, x, y, z, 2.04, 2.27, sky)
      for (let i = 0; i < 3; i++) pavilion(towers, x, y + 1.41 * i, z, 1.04 - i * 0.174, indigo, slate, sky)
      towers.b.gem(sky, [x, y + 5, z], [0.132, 0.94, 0.13])
      towers.m.torus(gold, [x, y - 0.84, z], 2.33, 0.061, flat)
      for (let i = 0; i < 3; i++)
        towers.b.torus(i % 2 ? sky : violet, [x, y - 0.61 - i * 0.43, z], 1.92 - 0.198 * i, 0.047, flat)
    }
    pylon(hub.m, hub.b, k * 2.41, -4.1, 3.01, 0.43, sky, slate, bronze)
  }
  hub.b.oval(0xcafcff, [0, 2.71, -4.59], [0.54, 0.54, 0.54])
  for (let j = 0; j < 5; j++) {
    const rot: V = [0.79, j * 1.26, 0]
    hub.m.torus(bronze, [0, 2.71, -4.59], 1.64, 0.062, rot)
    hub.b.torus(sky, [0, 2.71, -4.59], 1.46, 0.033, rot)
  }
  cloud.build(root, 'thunderhead')
  towers.build(root, 'sky-towers')
  hub.build(root, 'inductor')
}
export function immortalCamp(root: T.Group, zone: number) {
  ;[court, blades, tempest][zone - 6](root)
}
export function immortalWild(art: Sculpture, zone: number, variant: number) {
  const { m, b } = art
  if (zone === 6) {
    if (variant === 0) pylon(m, b, 0, 0, 2.67, 0.38, sky, pearl, gilt)
    if (variant === 1) {
      clouds(art, 0, 0.12, 0, 1.61, false)
      m.rod(ivory, [0, -0.23, 0], [0, 2.17, 0], 0.24, 0.14, 6)
      m.rock(0xf1b351, [0, 2.57, 0], [1.91, 0.95, 1.35])
      m.rock(0xffcf75, [0.75, 2.36, 0.49], [1.15, 0.83, 1.09])
    }
    if (variant === 2) {
      m.torus(gilt, [0, 1.43, 0], 1.61, 0.14)
      b.torus(0xfff1a0, [0, 1.43, 0], 1.38, 0.048)
      for (let i = 0; i < 3; i++) lotus(art, 0.77 * i - 0.87, 0.19, 0.76, 0.57)
    }
  } else if (zone === 7) {
    if (variant === 1) islet(art, 0, 2.71, 0, 1.29, 2.18, sky)
    for (let j = -1; j <= 1; j++)
      spikeSword(m, b, 0.46 * j, variant === 1 ? 2.42 : -0.51, Math.sin(j), j ? 2.78 : 4.91, sky, j * 0.54)
  } else {
    islet(art, 0, 2.23, 0, 1.26, 1.86, violet)
    if (variant === 1) pylon(m, b, 0, 0, 3.46, 0.44, violet, indigo, gold, 2.22)
    else {
      clouds(art, 0, 2.57, 0, 2.42, true)
      b.path(
        sky,
        [
          [-0.74, 2.61, 0],
          [0.32, 1.41, 0.73],
          [-0.36, 1.3, 1.04],
          [0.54, 0.08, 1.62],
        ],
        [0.13, 0.077, 0.052, 0.003]
      )
    }
  }
}
