import * as T from 'three'
import { rnd, TAU } from './common'
import { gold, type V } from './geometry'
import { lantern } from './settlement'
import { Sculpture, jade, wood, lotus, spring, pavilion, crystal, conch, polar } from './realmNature'

function oldTree({ m, b }: Sculpture, x: number, z: number, s: number, seed: number, branches: number) {
  const rand = rnd(seed)
  const p = (a: number, h: number, k: number): V => [x + s * a, h * s, z + k * s]
  const bark = 0x584031
  m.path(
    bark,
    [p(0, -0.87, 0), p(-0.36, 2, 0), p(0.31, 4, -0.22), p(0, 6, 0)],
    [1.62 * s, 0.93 * s, 0.73 * s, 0.46 * s],
    9
  )
  for (let i = 0; i < branches; i++) {
    const a = (i * TAU) / branches,
      dx = Math.cos(a),
      dz = Math.sin(a)
    m.path(
      i % 2 ? 0x724631 : 0x553637,
      [
        p(dx * 2.31, -0.23, dz * 2.31),
        p(dx * 1.03, 0.68, dz * 1.03),
        p(dx * 0.52 - 0.33, 2.1, dz * 0.52),
        p(0.39, 4.64, 0),
      ],
      [0.089 * s, 0.462 * s, 0.52 * s, 0.31 * s]
    )
    const w = 2.17 + rand() * 1.72,
      h = 4.64 + rand() * 2.43
    const tip = p(w * dx, h, dz * w)
    m.path(bark, [p(0.07, 3.45, 0), p(dx * 1.22, h - 0.66, dz * 1.22), tip], [0.45 * s, 0.29 * s, 0.096 * s])
    m.rock(i % 2 ? 0x228168 : 0x20553a, tip, [1.96 * s, 0.88 * s, 1.73 * s], [0, a, 0.21])
    m.rock(
      i % 2 ? 0x76b64f : 0x3e9962,
      p((w + 0.47) * dx, h + 0.46, dz * w),
      [1.64 * s, 0.69 * s, 1.39 * s],
      [0, a, 0.24]
    )
    const end = p(dx * w - 0.18, h - 1.4 - rand() * 1.7, dz * w)
    m.rod(0x527436, tip, end, s * 0.039, s * 0.018, 4)
    b.gem(i % 2 ? jade : 0xffda69, end, [0.086 * s, 0.167 * s, 0.084 * s])
    if (branches >= 8)
      for (let j = 0; j < 7; j++) {
        const size = 0.29 + rand() * 0.47
        m.rock(
          j % 3 ? 0x508937 : 0x8bb94c,
          p(w * dx + rand() * 3 - 1.5, h + rand() - 0.14, w * dz + rand() * 3 - 1.5),
          [size * s, 0.59 * size * s, 0.84 * size * s]
        )
      }
  }
}
function forest(root: T.Group) {
  const trees = new Sculpture(),
    homes = new Sculpture(),
    bridge = new Sculpture()
  for (const k of [-1, 1]) {
    oldTree(trees, k * 7.6, -7.54, k < 0 ? 1.53 : 1.34, k * 13, 9)
    oldTree(trees, k * 11.56, 1.98, 0.93, k * 371, 6)
    const x = k * 6.19,
      z = -5.74
    pavilion(homes, x, 2.5, z, 1.36, k < 0 ? 0x18685b : 0x186054)
    homes.m.rod(wood, [x, 2.13, z], [x, 2.51, z], 2.12, 2.56, 12)
    for (const sign of [-1, 1]) {
      homes.m.rod(wood, [x, -0.24, z], [x + sign * 1.51, 2.27, z + 1.33], 0.16, 0.108)
      homes.m.rod(gold, [x + sign * 1.42, 2.36, z + 1.56], [x + sign * 1.42, 3.34, z + 1.56], 0.057)
      lantern(homes.m, homes.b, x + sign * 1.42, 3.43, z + 1.56, 0.84, 0xff7f36)
    }
    for (let j = 0; j < 12; j++) {
      homes.m.box(j % 2 ? wood : 0x925d36, [x, 2.33 - j * 0.211, z + 2.02 + j * 0.326], [1.83, 0.241, 0.4])
      for (const sign of [-1, 1])
        if (j % 3 === 0)
          homes.m.rod(
            wood,
            [x + sign * 0.92, 2.22 - j * 0.211, z + 2.02 + j * 0.326],
            [x + sign * 0.92, 3 - j * 0.211, z + 2.02 + j * 0.326],
            0.066
          )
    }
    for (const d of [-1, 1]) homes.m.rod(wood, [x + 0.92 * d, 3, z + 2.02], [x + 0.92 * d, 0.49, z + 5.94], 0.056)
  }
  trees.build(root, 'ancients')
  homes.build(root, 'treehouse')
  const { m, b } = bridge
  const walk = (i: number, h = 0, k = 0): V => [i * 0.441, 1.43 + 1.05 * (i / 11) ** 2 + h, -6.28 + k * 0.82]
  for (let j = -11; j <= 11; j++) {
    m.box(j % 3 ? 0x985837 : 0xb87f51, walk(j), [0.421, 0.118, 1.56], [0, 0, j * 0.036])
    for (const k of [-1, 1]) {
      if (j % 3 === 0) {
        m.rod(0x605536, walk(j, -0.19, k), walk(j, 0.79, k), 0.064, 0.041)
        b.gem(0xfde680, walk(j, 0.85, k), [0.085, 0.152, 0.085])
      }
      if (j < 11) {
        for (const h of [-0.11, 0.69]) m.rod(0x59712c, walk(j, h, k), walk(j + 1, h, k), 0.055)
        m.gem(0x70b437, walk(j, 0.56, k), [0.133, 0.264, 0.077], [0, 0, 0.96 * j])
      }
    }
  }
  bridge.build(root, 'bridge')
  const water = new Sculpture()
  spring(water, 0, -3, 1.91, 0x40e5b0)
  for (let j = 0; j < 4; j++) lotus(water, -1.1 + j * 0.69, 0.18, -2.27 + 0.26 * Math.sin(j * 2), 0.52)
  water.build(root, 'spring')
}
// An actual basin below the walkable waterline. The banks are feathered back
// to the flat camp, and the submerged halls are seen through the water.
export function lakeBed(x: number, z: number) {
  const r = Math.hypot(x / 9.8, (z + 5.95) / 5.72)
  return -4.4 * Math.min(1, Math.max(0, (1 - r) * 3.1))
}
const waterGlass = new T.MeshStandardMaterial({
  color: 0x409fdf,
  metalness: 0.18,
  roughness: 0.22,
  transparent: true,
  opacity: 0.43,
  depthWrite: false,
})
function lake(root: T.Group) {
  const fall = new Sculpture(),
    lilies = new Sculpture(),
    palace = new Sculpture(),
    bank = new Sculpture()
  for (const k of [-1, 1]) {
    for (let j = 0; j < 5; j++)
      fall.m.rock(
        j % 2 ? 0x547ba0 : 0x314567,
        [k * (3.47 + j * 1.68), 1.23, -10.59 + Math.sin(j)],
        [1.71, 4.5 - j * 0.58, 1.61],
        [0, j, k * 0.31]
      )
    pavilion(bank, k * 8.12, 0.267, -4.7, 1.31, 0x285a92)
    bank.m.rod(0x8caed4, [k * 8.12, -3, -4.7], [k * 8.12, 0.19, -4.7], 2.42, 2.46, 12)
    pavilion(palace, k * 2.42, -3.37, -5.04, 0.87, 0x3067be, 0x457ab4, 0x77ebff)
    pavilion(palace, k * 4.91, -3.62, -4.71, 0.62, 0x29638e, 0x335991, 0xaef1ff)
  }
  pavilion(palace, 0, -3.53, -5.33, 1.11, 0x4f70dc, 0x255889, 0x93e9ff)
  palace.build(root, 'submerged')
  bank.build(root, 'banks')
  for (let i = -13; i <= 13; i++) {
    const s = 5.45 - 0.72 * Math.abs(i / 13)
    const x = i * 0.224
    fall.b.rod(i % 2 ? 0x6cd8fc : 0xacfbff, [x, s, -10.4], [x, -1.39, -9.28], 0.113, 0.179, 5)
    fall.b.oval(0xdbfcff, [x, 0.1, -9.44 + Math.sin(i) * 0.32], [0.52, 0.22, 0.42], undefined, 6)
  }
  fall.b.oval(0xfffada, [0, 5.1, -10.92], [2.61, 2.61, 0.29], undefined, 28)
  fall.m.torus(gold, [0, 5.1, -10.94], 2.89, 0.051, [0, 0, 0], 44)
  fall.build(root, 'moonfall')
  const mirror = new Sculpture()
  mirror.b.oval(0x7cc3db, [0, -0.16, -7.64], [2.01, 0.047, 1.33], undefined, 22)
  for (let i = 0; i < 14; i++) {
    const w = Math.sin(i * 0.216) * 2.04,
      x = 0.17 * Math.cos(i * 2.4)
    mirror.b.rod(
      i % 2 ? 0x99e8f6 : 0xc4f1ff,
      [x - w, -0.11, -8.88 + i * 0.184],
      [x + w, -0.11, -8.88 + i * 0.184],
      0.04
    )
  }
  for (const k of [-1, 1]) {
    const echo = new Sculpture()
    pavilion(echo, 0, 0, 0, 0.85, 0x2c72a2, 0x366596, 0x7cc3f0)
    const silhouette = echo.build(root, 'mirror-eaves')
    silhouette.scale.set(1, -0.64, 1)
    silhouette.position.set(5.89 * k, -0.18, -4.31)
    silhouette.rotation.z = 0.33 * k
  }
  mirror.build(root, 'reflection')
  const pool = new T.Mesh(new T.CircleGeometry(1, 60), waterGlass)
  pool.rotation.x = -Math.PI / 2
  pool.position.set(0, 0.012, -5.95)
  pool.scale.set(10.1, 5.93, 1)
  root.add(pool)
  for (let i = 0; i < 27; i++) {
    const a = i * 2.4,
      r = 0.88 - 0.14 * Math.sin(i * 0.47)
    lotus(lilies, Math.sin(a) * 8.63 * r, 0.064, -5.74 + Math.cos(a) * 5.2 * r, 0.52 + 0.29 * Math.cos(i * 3))
  }
  lilies.build(root, 'lotus')
}

function grotto(root: T.Group) {
  const fungi = new Sculpture(),
    stones = new Sculpture(),
    water = new Sculpture(),
    rand = rnd(775)
  for (const k of [-1, 1]) {
    for (let i = 0; i < 14; i++) {
      const x = k * (4.1 + rand() * 7.4),
        z = rand() * 15 - 10
      const h = (x * k < 7 ? 0.88 : 1.87) + rand() * 3.2
      conch(fungi, x, z, h, i % 3 ? 0xd976ff : 0x5df3ec)
    }
    for (let i = 0; i < 9; i++)
      crystal(
        stones,
        k * (0.68 + rand() * 3.86),
        0,
        -6.5 + rand() * 2.21,
        1 + rand() * 2.49,
        i % 2 ? 0xbd85ff : 0x73d5ff,
        k * rand() * 0.61
      )
    for (let i = 0; i < 16; i++)
      crystal(stones, k * (4 + rand() * 3.32), 0, -2 + rand() * 7, 0.43 + rand() * 0.68, 0x82c8fc, k * 0.32)
    pavilion(stones, k * 4.51, 0.17, -3.31, 0.96, 0x713ab7, 0x294065, 0x97ffff)
  }
  for (let i = -21; i < 21; i++) {
    const q = (n: number, w: number, h: number): V => [n * 0.66, h, -3.16 + Math.sin(n * 0.33) * 0.51 + w]
    const a = q(i, -1.26, 0.05),
      b = q(i, 1.26, 0.05),
      c = q(i + 1, -1.26, 0.05),
      d = q(i + 1, 1.26, 0.05)
    water.b.tri(0x172357, a, b, c).tri(0x212761, b, c, d)
    for (const k of [-1, 1]) {
      water.b.rod(0x3abdda, q(i, k * 1.26, 0.06), q(i + 1, k * 1.26, 0.06), 0.039)
      water.m.rock(0x4e5383, q(i, k * 1.61, -0.11), [0.55, rand() * 0.42 + 0.21, 0.5])
    }
    water.b.rod(0x537fcd, q(i, 0.32, 0.07), q(i + 1, 0.32, 0.07), 0.023)
  }
  fungi.build(root, 'caps')
  stones.build(root, 'crystals')
  water.build(root, 'river')
}
export function spiritCamp(root: T.Group, id: number) {
  ;[forest, lake, grotto][id](root)
}
export function spiritWild(art: Sculpture, id: number, variant: number) {
  if (id === 0) {
    if (variant === 0) oldTree(art, 0, 0, 0.84, 4, 4)
    else if (variant === 1) oldTree(art, 0, 0, 1.16, 12, 5)
    else {
      art.m.rock(0x547361, [0, 0.38, 0], [1.89, 1.16, 1.23])
      for (let i = 0; i < 13; i++) {
        const a = i * 2.4
        art.m.gem(i % 2 ? 0x67a745 : 0xa0c050, polar(0, 0.65, 0, 1.29, a), [0.26, 0.98, 0.28], [0.68, a, 0])
        if (i % 2) art.b.gem(0xffbf63, polar(0, 1.13, 0, 1.63, a), [0.08, 0.19, 0.08])
      }
    }
  } else if (id === 1) {
    if (variant === 1) {
      art.m.rock(0x80a6c1, [0, 0.69, 0], [1.61, 1.23, 1.27])
      crystal(art, 0, 0.7, 0, 1.91, 0xcafff7)
      art.b.torus(0xd9ffff, [0, 3.31, 0], 0.96, 0.058)
    } else
      for (let i = 0; i < 4; i++)
        lotus(art, Math.sin(i * 2) * 1.82, 0.16, Math.cos(i * 2) * 1.41, i % 2 ? 0.67 : 1.24)
  } else if (variant < 2) {
    conch(art, 0, 0, variant ? 4.6 : 2.35, variant ? 0xb182ff : 0x40efda)
    conch(art, 1.08, 0.66, 1.35, 0xf295f8)
  } else
    for (let i = -2; i < 3; i++)
      crystal(art, 0.42 * i, 0, Math.cos(i * 1.9), i ? 1.13 : 2.12, i % 2 ? 0xc76dff : 0x8ceaff, i * 0.28)
}
