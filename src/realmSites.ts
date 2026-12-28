import * as T from 'three'
import { TAU } from './common'
import { gold, type V } from './geometry'
import { flat, plate, pylon } from './realmArt'
import { domains } from './realms'
import { type Point } from './otherworld'
import { Sculpture, bronze, ivory, slate, wood, polar } from './realmNature'
import { lantern } from './settlement'

export type LandmarkKind = Point['kind'] | 'entrance'
const red = 0xbd2d29
function banner({ m, b }: Sculpture, x: number, z: number, h: number, c: number, side: number) {
  const point = (v: number, w = 0, d = 0): V => [x + w * side, h * v, z + d]
  m.rod(wood, point(-0.24), point(1), 0.112, 0.067)
    .rod(gold, point(0.937, -0.27), point(0.937, 1.48), 0.057)
    .gem(gold, point(1.034), [0.133, 0.39, 0.132])
  for (let i = 0; i < 6; i++) {
    const v = 0.922 - i * 0.085
    const u = (d: number, w: number): V => point(v - 0.085 * d, w, 0.168 * Math.sin((i + d) * 1.75))
    const a = u(0, 0.17),
      t = u(0, 1.29),
      e = u(1, 0.17),
      r = u(1, 1.29)
    m.tri(c, a, t, e).tri(c, e, r, t).rod(gold, a, e, 0.026).rod(gold, t, r, 0.026)
    if (i > 0 && i < 5) b.gem(ivory, u(0.52, 0.73), [i === 2 ? 0.31 : 0.082, 0.15, 0.063])
    if (i === 5) m.tri(c, e, r, point(0.262, 0.73))
  }
}
function portal(art: Sculpture, c: number) {
  const { m, b } = art
  for (const k of [-1, 1]) {
    pylon(m, b, k * 3.14, -1.46, 4.34, 0.548, c)
    m.path(
      gold,
      [
        [0, 5.2, -1.54],
        [k * 2.53, 4.84, -1.51],
        [k * 4.16, 5.68, -1.51],
      ],
      [0.25, 0.19, 0.008]
    )
    for (let j = 0; j < 4; j++)
      m.rod(
        0x6686a3,
        [k * (3.87 + j * 0.44), -0.88, -1.4],
        [k * (3.87 + j * 0.44), 3.66 - j * 0.68, -1.4],
        0.61,
        0.29
      )
  }
  for (let i = 0; i < 3; i++) m.torus(i % 2 ? gold : bronze, [0, 2.63, -1.56], 2.19 + i * 0.16, 0.059)
  b.torus(c, [0, 2.63, -1.54], 2.15, 0.062)
  for (let i = 0; i < 16; i++) {
    const a = (i * TAU) / 16
    b.gem(i % 2 ? c : ivory, [Math.sin(a) * 2.42, 2.63 + Math.cos(a) * 2.42, -1.44], [0.085, 0.24, 0.097], [0, 0, -a])
  }
}
export function buildLandmark(root: T.Group, zone: number, kind: LandmarkKind) {
  const art = new Sculpture(),
    { m, b } = art
  const c = domains[zone].light
  if (kind === 'canopy' || kind === 'cache') {
    const high = kind === 'canopy',
      y = high ? 4.41 : 0.17
    if (high) {
      m.rock(0x53597e, [0, 3.83, 0], [1.29, 0.46, 1.04]).gem(slate, [0, 3.64, 0], [0.93, 1.29, 0.77])
      for (let i = 0; i < 7; i++)
        b.gem(c, polar(0, 3.37 + 0.31 * Math.sin(i * 3), 0, 1.54, (i * TAU) / 7), [0.104, 0.222, 0.094])
      b.torus(c, [0, 3.6, 0], 1.57, 0.035, flat, 34)
    }
    plate(m, { x: 0, z: 0 }, y, 1.18, slate, gold)
    m.box(red, [0, y + 0.322, 0], [1.34, 0.659, 0.93]).box(wood, [0, y + 0.616, 0], [1.42, 0.17, 1.01])
    for (const k of [-1, 1]) m.box(gold, [k * 0.51, y + 0.36, 0], [0.084, 0.716, 1.03])
    m.box(gold, [0, y + 0.368, 0], [1.381, 0.068, 0.966])
    b.gem(0xffdc69, [0, y + 0.318, 0.516], [0.129, 0.19, 0.065])
    b.gem(0xffdc69, [0, y + 1.48, 0], [0.218, 0.436, 0.219])
    b.torus(0xfff6a0, [0, y + 1.48, 0], 0.49, 0.029)
  } else if (kind === 'entrance') portal(art, c)
  else if (kind === 'den') {
    for (const k of [-1, 1]) {
      banner(art, k * 5.74, -5.26, 4.1, red, k)
      for (let i = 0; i < 10; i++) {
        const x = k * (6.42 + i * 0.48)
        m.rod(wood, [x, -0.93, -5.47], [x + 0.41 * k, 2.51 - i * 0.18, -5.66], 0.28, 0.014)
      }
      lantern(m, b, 5.71 * k, 1.31, -5.22, 1.31)
    }
  } else if (kind === 'memory' || kind === 'shrine') {
    for (const k of [-1, 1]) pylon(m, b, 2.67 * k, -0.97, kind === 'memory' ? 2.14 : 3.66, 0.28, c)
    b.torus(c, [0, 2.8, -1.46], 1.026, 0.038)
    m.rod(gold, [-1.77, 2.84, -1.56], [1.77, 2.84, -1.56], 0.068)
  } else {
    const king = kind === 'lord',
      rift = kind === 'rift'
    for (const k of [-1, 1]) {
      if (king) {
        banner(art, k * 5.74, -4.23, 5.39, red, k)
        for (let i = 0; i < 3; i++) {
          const x = k * (4.46 - i * 0.63),
            h = 6.84 - i * 1.41
          m.path(
            i === 1 ? gold : ivory,
            [
              [x, -0.57, -4],
              [x * 0.95, h * 0.39, -4],
              [x * 0.69, h * 0.82, -4],
              [x * 0.22, h, -4],
            ],
            [0.64, 0.46, 0.249, 0.011]
          )
        }
      } else
        for (let i = 0; i < 3; i++)
          pylon(
            m,
            b,
            k * (2.14 + i * 2.38),
            -6.82 + i * i * 1.25,
            rift ? 4.35 : 3.68 - 0.72 * i,
            0.39,
            rift ? 0xff8176 : c
          )
    }
    const tint = king ? 0xff494b : rift ? 0xf897ff : c
    for (let i = 0; i < 2; i++) b.torus(tint, [0, 0.093, 0], 5.63 + 0.31 * i, 0.031, flat, 58)
    for (let i = 0; i < 12; i++) {
      const a = (i * TAU) / 12
      m.gem(gold, polar(0, 0.095, 0, 5.78, a), [0.19, 0.082, 0.42], [0, a, 0])
    }
    if (king) b.gem(tint, [0, 5.33, -4], [0.37, 1.04, 0.31])
  }
  art.build(root, 'decor')
}
