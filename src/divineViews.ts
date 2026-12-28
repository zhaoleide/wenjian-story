import type * as T from 'three'
import { TAU, rnd } from './common'
import { gold, type V } from './geometry'
import { flat, pylon } from './realmArt'
import { Sculpture, bronze, ivory, slate, polar } from './realmNature'

const night = 0x202052,
  azure = 0x78caff,
  violet = 0x957dff,
  rose = 0xf75cff
const ochre = 0xa47750,
  sand = 0xe4c792,
  basalt = 0x564441,
  patina = 0x437771
const sides = [-1, 1]

function meteor({ m, b }: Sculpture, x: number, y: number, z: number, r: number) {
  m.rock(0x575896, [x, y, z], [r * 1.2, r, r * 0.9], [0.29, 1.4, 0.15], 1)
  for (let j = 0; j < 5; j++) {
    const a = j * 2.4
    const q = polar(x, y + r * 0.22, z, r * 0.85, a)
    m.rock(night, q, [0.37 * r, 0.51 * r, 0.43 * r], [0, a, 0.2])
    b.gem(
      j % 2 ? 0xffb653 : azure,
      polar(x, y + 0.25 * r, z, r * 1.17, a),
      [0.09 * r, 0.29 * r, 0.15 * r],
      [0, a, 0.34]
    )
  }
}

function stars(root: T.Group) {
  const deck = new Sculpture(),
    cloud = new Sculpture(),
    rocks = new Sculpture(),
    random = rnd(149)
  // The bronze rings of an armillary sphere share a centre with the sun.
  const focus: V = [0, 2.92, -4.8]
  for (let j = 0; j < 4; j++) {
    deck.m.rod(
      j % 2 ? slate : night,
      [0, j * 0.18 - 0.13, -4.8],
      [0, j * 0.18 + 0.07, -4.8],
      3.94 - j * 0.32,
      3.91 - j * 0.32,
      24
    )
    deck.b.torus(j % 2 ? azure : gold, [0, j * 0.18 + 0.07, -4.8], 3.87 - j * 0.32, 0.032, flat, 48)
    deck.m.torus(gold, focus, 1.26 + j * 0.23, 0.072, [j * 0.59 + 0.12, j * 0.37 - 0.77, -0.36], 48)
  }
  for (let i = 0; i < 24; i++) {
    const a = (i * TAU) / 24
    const q = polar(0, 0.64, -4.8, 2.73, a)
    deck.m.rod(gold, q, polar(0, 0.64, -4.8, i % 3 ? 2.52 : 2.24, a), 0.043)
    if (i % 3 === 0) deck.b.gem(ivory, polar(0, 0.78, -4.8, 2.77, a), [0.098, 0.23, 0.098])
  }
  deck.b.oval(0xffc466, focus, [0.67, 0.67, 0.67], undefined, 18)
  deck.m.rod(bronze, [0, 0.51, -4.8], [0, 1.17, -4.8], 1.32, 0.52, 12)
  for (const side of sides) pylon(deck.m, deck.b, side * 4.07, -3.43, 2.87, 0.41, azure, night, gold)
  // Spiral arms built from individual stars and short filaments. The luminous
  // figure behind the sphere stays clear of the footpath and the compass.
  for (let i = 0; i < 3; i++) {
    let prev: V | undefined
    for (let j = 0; j < 67; j++) {
      const u = j / 66,
        r = 0.86 + u * 10.2,
        a = (i * TAU) / 3 + u * 5.04
      const x = Math.sin(a) * r,
        z = Math.cos(a) * r
      const p: V = [x, 3.08 + 0.15 * x + 0.09 * z, -5.21 + 0.55 * z]
      if (prev) cloud.b.rod(i === 0 ? azure : violet, prev, p, 0.039 * (1 - u) + 0.005, 0.032 * (1 - u) + 0.005, 3)
      prev = p
      for (let k = 0; k < 3; k++) {
        const w = random() * 0.067 + 0.017
        cloud.b.gem(
          k === 0 ? ivory : k === 1 ? azure : violet,
          [x + (random() - 0.5) * 1.1, p[1] + random() - 0.5, p[2] + random() * 1.34],
          [w, 1.17 * w, w]
        )
      }
    }
  }
  for (const s of sides)
    for (let i = 0; i < 9; i++) {
      const x = s * (5.81 + random() * 5.42),
        y = 0.7 + random() * 3.71,
        z = -9.4 + i * 1.41
      meteor(rocks, x, y, z, 0.32 + random() * 0.94)
      if (i % 2 === 0)
        rocks.b.rod(i % 4 ? azure : 0xffbf63, [x, y, z], [x + 2.74, y + 2.37, z - 1.67], 0.09, 0.008, 5)
    }
  deck.build(root, 'observatory')
  cloud.build(root, 'galaxy')
  rocks.build(root, 'meteorites')
}

function stele({ m, b }: Sculpture, x: number, z: number, h: number) {
  m.box(basalt, [x, 0.15, z], [1.21, 0.43, 0.94])
    .box(ochre, [x, h * 0.49, z], [0.85, h, 0.52])
    .box(patina, [x, h, z], [1.02, 0.24, 0.73])
    .gem(sand, [x, h + 0.19, z], [0.55, 0.29, 0.38])
  for (let i = 0; i < 4; i++) {
    const y = h * (0.33 + 0.147 * i)
    b.rod(gold, [x - 0.154, y, z + 0.27], [x + 0.16, y + 0.068, z + 0.27], 0.027)
    b.rod(gold, [x, y - 0.071, z + 0.27], [x + 0.043, y + 0.16, z + 0.27], 0.022)
  }
}

function ruins(root: T.Group) {
  const giant = new Sculpture(),
    court = new Sculpture(),
    row = new Sculpture(),
    random = rnd(427)
  const { m, b } = giant
  // Buried sentinel in lamellar armour with a split crown, a blindfold
  // and a broken chain at each wrist.
  m.rod(basalt, [0, -1, -5.3], [0, 3.24, -5.3], 1.92, 2.23, 9)
    .rock(ochre, [0, 3.87, -5.31], [1.27, 1.33, 1.16], [0, 0.13, 0.03], 1)
    .rod(patina, [0, 4.54, -5.31], [0, 5.14, -5.31], 1.32, 1.48, 9)
    .gem(sand, [0, 3.72, -4.21], [0.23, 0.52, 0.26])
    .torus(bronze, [0, 3.72, -6.55], 3.04, 0.21, undefined, 42)
    .torus(gold, [0, 1.81, -3.08], 0.76, 0.13)
  b.gem(0xffb745, [0, 1.81, -3.05], [0.59, 0.61, 0.29])
  for (const s of sides) {
    m.box(basalt, [s * 0.5, 4.07, -4.29], [1, 0.3, 0.27], [0, s * 0.31, 0.19 * s])
      .rod(gold, [0, 4.63, -4.06], [1.11 * s, 4.82, -4.73], 0.11, 0.085)
      .rod(basalt, [s * 0.75, 4.86, -5.46], [s * 1.52, s === 1 ? 6.61 : 5.86, -5.91], 0.45, 0.13, 5)
      .rock(sand, [2.04 * s, 2.93, -5.41], [1.23, 0.9, 1.48], [0.22, 0.5, s * 0.24], 1)
      .rod(ochre, [2.34 * s, 2.79, -5.12], [2.87 * s, 0.79, -3.63], 0.86, 0.56)
      .rock(ochre, [s * 2.66, 0.61, -3.02], [0.92, 0.69, 1.18], [0, 0.26, 0], 1)
    b.gem(0xffd986, [s * 0.47, 4.04, -4.095], [0.31, 0.054, 0.095], [0, 0.33 * s, 0.23 * s])
    for (let j = 0; j < 4; j++) {
      m.box(
        j % 2 ? patina : basalt,
        [s * 1.15, 2.74 - 0.54 * j, -3.45],
        [1.31, 0.68, 0.31],
        [0.18, -s * 0.55, s * 0.21]
      )
      m.box(gold, [s * 1.15, 2.5 - 0.54 * j, -3.31], [1.32, 0.064, 0.074], [0.18, -s * 0.55, s * 0.21])
      m.rod(sand, [s * (2.11 + j * 0.33), 0.68, -2.79], [s * (2.11 + j * 0.33), 0.46, -1.92], 0.19, 0.14)
    }
    for (let j = 0; j < 8; j++)
      m.torus(
        bronze,
        [s * (3.02 + j * 0.32), 0.97 - j * 0.119, -3.09 + j * 0.11],
        0.245,
        0.058,
        [j % 2 ? 1.24 : 0, -0.36 * s, 0.11],
        10
      )
    for (let i = 0; i < 5; i++) {
      const x = s * (8.85 + random() * 1.78),
        z = i * 2.7 - 8.86
      pylon(court.m, court.b, x, z, i % 3 === 0 ? 5.01 : 1.44 + random() * 1.9, 0.72, gold, ochre, patina)
      stele(row, s * (5.79 + random() * 1.22), z + 0.82, 1.53 + random() * 1.65)
      court.m.rock(basalt, [x + random(), 0.24, z + 1], [0.92, 0.54, 1.06], [0.31, random(), 0.14])
    }
    court.m.box(sand, [s * 7.51, 2.79, -8.3], [5.97, 0.94, 1.79], [0, 0.15, 0.83 * s])
  }
  giant.build(root, 'colossus')
  court.build(root, 'fallen-shrine')
  row.build(root, 'steles')
}
function fragment({ m, b }: Sculpture, x: number, y: number, z: number, s: number) {
  const p = (h: number): V => [x, y + h * s, z]
  m.rod(0x372257, p(-1.87), p(-0.32), 0.07 * s, s, 5)
    .rod(0x714d93, p(-0.31), p(-0.06), s, 1.13 * s, 5)
    .rod(slate, p(-0.06), p(0), 1.17 * s, 1.1 * s, 5)
  b.rod(rose, p(-0.35), p(-0.28), s, 1.03 * s, 5)
  for (let i = 0; i < 4; i++)
    m.gem(
      violet,
      polar(x, y - 0.81 * s, z, 0.76 * s, i * 1.57),
      [s * 0.21, s * 0.63, s * 0.22],
      [0.25, i * 1.57, 0.06]
    )
}
// The rift tears through the centre of the ring and branches into two thin
// threads. Keep the guide point on the near side so a rider remains visible.
function fissure({ b }: Sculpture, x: number, y: number, z: number, s: number) {
  const p = (i: number, k: number): V => [
    x + s * (0.36 * Math.sin(i * 2.54) + k * Math.sin((i * Math.PI) / 8)),
    y + i * 0.69 * s,
    z - 0.13 * s * i,
  ]
  for (let i = 0; i < 8; i++) {
    const l = p(i, -0.74),
      r = p(i, 0.74),
      u = p(i + 1, -0.74),
      v = p(i + 1, 0.74)
    b.tri(0x10082c, l, r, u)
      .tri(0x10082c, u, v, r)
      .rod(rose, l, u, 0.077 * s)
      .rod(azure, r, v, 0.071 * s)
    if (i === 4 || i === 6) {
      const k = i === 4 ? -1 : 1,
        a = k < 0 ? l : r
      const q: V = [a[0] + k * 0.91 * s, a[1] + s * 0.73, z - 0.11 * i * s]
      b.rod(violet, a, q, s * 0.072, 0.03 * s).rod(
        rose,
        q,
        [q[0] + 0.38 * k * s, q[1] + s * 1.04, z - 0.73 * s],
        0.03 * s,
        0.003
      )
    }
  }
}
function voidGate(root: T.Group) {
  const rock = new Sculpture(),
    ring = new Sculpture(),
    gate = new Sculpture(),
    random = rnd(879)
  for (const side of sides)
    for (let j = 0; j < 6; j++) {
      const x = side * (5.22 + random() * 6.82),
        y = 1.94 + random() * 3.93,
        z = -9.47 + j * 2.4
      fragment(rock, x, y, z, 0.87 + random() * 0.99)
      if (!(j % 2)) pylon(rock.m, rock.b, x, z, 1.06 + random() * 1.63, 0.33, azure, slate, gold, y)
    }
  for (let i = 0; i < 36; i++) {
    if ([4, 5, 12, 19, 23, 24, 25, 32].includes(i)) continue
    const delta = random() ** 4 * 0.54
    const at = (q: number, r: number): V => [
      Math.sin((q * TAU) / 36) * (r + delta),
      3.23 + Math.cos((q * TAU) / 36) * (r + delta),
      -5.62 + delta,
    ]
    ring.m.rod(i % 2 ? slate : night, at(i, 3.2), at(i + 0.96, 3.2), 0.35, 0.35, 6)
    ring.b.rod(i % 3 ? rose : azure, at(i, 2.84), at(i + 0.98, 2.84), 0.05)
    ring.m.rod(gold, at(i, 3.49), at(i + 0.92, 3.49), 0.084)
    if (i % 3 === 0) ring.b.gem(ivory, at(i, 3.28), [0.15, 0.31, 0.43], [0, 0, (-i * TAU) / 36])
  }
  fissure(gate, 0, 0.53, -4.21, 1)
  for (let j = 0; j < 5; j++)
    gate.b.gem(
      [0xffac69, 0x7affc0, 0xff435e, 0x79eaff, 0xe5a8ff][j],
      [-1.42 + 0.71 * j, 1.47 - 0.42 * Math.sin(j * 0.76), -3],
      [0.14, 0.34, 0.14]
    )
  rock.build(root, 'sky-isles')
  ring.build(root, 'broken-halo')
  gate.build(root, 'void-rift')
}

export function divineCamp(root: T.Group, zone: number) {
  if (zone === 9) stars(root)
  else if (zone === 10) ruins(root)
  else voidGate(root)
}
export function divineWild(art: Sculpture, zone: number, variant: number) {
  const { m, b } = art
  if (zone === 9) {
    meteor(art, 0, variant === 1 ? 0.33 : 2.49, 0, 1.09)
    if (variant === 0) b.torus(azure, [0, 2.56, 0], 1.59, 0.036, [0.92, 0.21, 0.11])
    if (variant === 2) b.rod(gold, [0, 2.48, 0], [3.62, 6.97, -1.45], 0.22, 0.004)
  } else if (zone === 10) {
    if (variant === 0) stele(art, 0, 0, 3.36)
    else if (variant === 1) pylon(m, b, 0, 0, 4.32, 0.61, gold, ochre, patina)
    else
      m.rod(sand, [-1.91, 1, 0], [1.73, 0.25, 0.73], 0.69, 0.74, 8).rock(
        basalt,
        [-1.26, 0.28, 0.47],
        [1.19, 0.86, 1.21]
      )
  } else if (variant === 0) fissure(art, 0, 0.03, 0, 0.58)
  else {
    fragment(art, 0, variant === 1 ? 3.81 : 1.43, 0, 1.26)
    if (variant === 1) m.torus(gold, [0, 4.55, 0], 1.04, 0.08)
    else b.gem(azure, [0, 2.31, 0], [0.31, 1.12, 0.24], [0, 0, 0.26])
  }
}
