import { TAU } from './common'
import { Model, dark, gold, silk, type V } from './geometry'
import { type Obstacle } from './data'
import { lantern } from './settlement'

const vermilion = 0x9a3327,
  stone = 0x5a6c75,
  bronze = 0x94703d,
  jade = 0x317776
const flags = [0xab3625, 0x148477, 0x3564ad, 0xb32f14, 0x1d6971, 0xba4165, 0x633490, 0x264879, 0x2c66a6]
export function landmark(m: Model, b: Model, o: Obstacle, i: number, hue: number) {
  const { x, z, kind } = o,
    cloth = flags[i]
  const p = (dx: number, y: number, dz = 0): V => [x + dx, y, z + dz]
  const base = (w: number) => {
    m.rod(stone, p(0, -0.16), p(0, 0.26), w, w * 0.91, 8)
    m.rod(bronze, p(0, 0.26), p(0, 0.33), w * 0.91, w * 0.9, 8)
    m.rod(dark, p(0, 0.33), p(0, 0.49), w * 0.87, w * 0.75, 8)
  }
  const rune = (v: V, r: number) => {
    m.torus(gold, v, r, 0.059, [0, 0, 0], 20)
    for (let j = 0; j < 8; j++) {
      const a = (TAU * j) / 8
      m.box(bronze, [v[0] + Math.cos(a) * r, v[1] + Math.sin(a) * r, v[2]], [0.23, 0.18, 0.17], [0, 0, a])
    }
    b.gem(hue, v, [0.31 * r, 0.59 * r, 0.27 * r])
  }
  const pennant = (dx: number, y: number, s: number, size = 1) => {
    const start = p(dx, y),
      end = p(dx, y - 3.04 * size)
    m.rod(vermilion, end, start, 0.062, 0.052)
    m.rod(gold, p(dx - s * 0.16, y - 0.11), p(dx + 1.21 * s * size, y - 0.11), 0.046)
    m.gem(gold, start, [0.137, 0.32, 0.137])
    for (let k = 0; k < 8; k++) {
      const at = (u: number, r: number) =>
        p(
          dx + size * s * (0.16 + r + 0.14 * Math.sin(u * 6.12)),
          y - size * (0.15 + u * 2.38),
          0.21 * Math.sin(u * 8.47 + r)
        )
      const v = k / 8,
        next = (k + 1) / 8
      m.tri(cloth, at(v, 0), at(next, 0), at(v, 0.94)).tri(cloth, at(next, 0), at(next, 0.94), at(v, 0.94))
      for (const border of [0.04, 0.91]) m.rod(gold, at(v, border), at(next, border), 0.022)
      if (k === 7)
        for (let j = 0; j < 3; j++) m.tri(cloth, at(1, j * 0.31), at(1, (j + 1) * 0.31), at(1.18, (j + 0.5) * 0.31))
    }
    m.gem(gold, p(dx + s * 0.64 * size, y - size, 0), [0.21 * size, 0.4 * size, 0.08])
  }
  if (kind === 'flag') {
    base(0.58)
    const side = Math.round(x) % 2 === 0 ? 1 : -1
    m.rod(vermilion, p(0, 0.36), p(0, 4.83), 0.088, 0.069)
    pennant(0, 4.73, side, 1.11)
    lantern(m, b, x - side * 0.02, 1.38, z + 0.06, 0.64, hue)
  } else if (kind === 'waystone') {
    base(0.96)
    m.box(stone, p(0, 1.41), [1.25, 2.13, 0.57]).box(dark, p(0, 1.51, 0.305), [0.95, 1.76, 0.04])
    for (let j = 0; j < 3; j++) m.gem(gold, p(0, 0.99 + j * 0.51, 0.35), [0.16, 0.2, 0.057], [0, 0, j * 0.34 - 0.32])
    m.box(bronze, p(0, 2.5), [1.4, 0.16, 0.72]).rod(dark, p(0, 2.58), p(0, 2.91), 0.98, 0.42, 4)
    b.gem(hue, p(0, 3.04), [0.12, 0.21, 0.12])
  } else if (kind === 'chime') {
    base(1.66)
    for (const s of [-1, 1]) {
      m.rod(vermilion, p(s, 0.31), p(s, 3.81), 0.175)
      for (const y of [0.52, 2.94, 3.63]) m.rod(gold, p(s, y), p(s, y + 0.14), 0.216)
      lantern(m, b, x + s * 1.49, 2.96, z, 0.82, hue)
    }
    m.box(dark, p(0, 3.66), [3.9, 0.31, 0.48])
    m.torus(gold, p(0, 3.05), 0.34, 0.081)
    m.loft(
      bronze,
      [
        [1.1, 1, 1, z, x],
        [1.25, 0.81, 0.81, z, x],
        [2.43, 0.65, 0.65, z, x],
        [2.71, 0.32, 0.32, z, x],
        [2.78, 0.064, 0.064, z, x],
      ],
      22,
      0.025
    )
    for (const [y, r] of [
      [1.1, 1],
      [1.32, 0.82],
      [2.16, 0.71],
      [2.39, 0.68],
    ])
      m.torus(gold, p(0, y), r, 0.048, [Math.PI / 2, 0, 0])
    for (let j = 0; j < 10; j++) {
      const a = (j * TAU) / 10
      m.gem(j % 2 ? gold : jade, p(0.75 * Math.sin(a), 1.71, 0.75 * Math.cos(a)), [0.144, 0.286, 0.144])
    }
    b.gem(hue, p(0, 0.9), [0.16, 0.29, 0.16])
  } else if (kind === 'shrine') {
    base(1.57)
    m.rod(stone, p(0, 0.47), p(0, 1.03), 0.97, 0.79, 8)
    m.rod(dark, p(0, 1.03), p(0, 1.14), 1.21, 1.27, 8)
    rune(p(0, 2.32), 1.19)
    m.torus(gold, p(0, 2.32), 1.36, 0.045, [0, 0.78, 0.34], 24)
    m.torus(jade, p(0, 2.32), 1.34, 0.074, [0.31, -0.72, 0], 24)
    for (const s of [-1, 1]) lantern(m, b, x + s * 1.22, 1.49, z + 0.39, 0.59, hue)
  } else if (kind === 'totem') {
    base(1.29)
    const color = [0x668ecb, 0x84deff, 0x37264f]
    for (let j = 0; j < 3; j++) {
      const a = (j * TAU) / 3
      m.rod(
        color[j],
        p(0.52 * Math.sin(a), 0.4, 0.52 * Math.cos(a)),
        p(0.93 * Math.sin(a), 2.4 + j * 0.43, 0.93 * Math.cos(a)),
        0.33,
        0.017,
        5
      )
    }
    m.rod(dark, p(0, 0.44), p(0, 3.1), 0.624, 0.43, 6)
    for (const y of [1.21, 2.76, 3.1]) m.rod(gold, p(0, y), p(0, y + 0.1), 0.67, 0.67, 6)
    m.torus(bronze, p(0, 4), 0.81, 0.076)
    b.gem(0x83e1ff, p(0, 4), [0.34, 0.62, 0.34])
    b.path(
      0x88e2ff,
      [p(0.067, 2.7, 0.45), p(-0.19, 2.1, 0.52), p(0.15, 2.19, 0.52), p(-0.17, 1.41, 0.65)],
      [0.029, 0.066, 0.069, 0.01]
    )
  } else if (kind === 'relic') {
    if (i === 0 || i === 1 || i === 5) {
      // A wayside rack with visitors' notes, a different silhouette from the trial shrine.
      for (const s of [-1, 1]) {
        m.rod(vermilion, p(1.63 * s, 0), p(1.63 * s, 3), 0.124)
        m.rod(stone, p(1.63 * s, 0), p(1.63 * s, 0.4), 0.38)
        lantern(m, b, x + s * 2.09, 2.42, z, 0.92, hue)
      }
      m.box(wood, p(0, 3.11), [4.95, 0.23, 0.44])
      for (let j = 0; j < 2; j++) {
        const y = 2.57 - j * 1.16
        m.rod(gold, p(-1.71, y), p(1.71, y), 0.038)
        for (let k = -3; k <= 3; k++) {
          const d = k * 0.435
          m.rod(cloth, p(d, y), p(d, y - 0.36), 0.03)
          m.box((j + k) % 3 ? silk : 0xf7785a, p(d, y - 0.53), [0.32, 0.59, 0.076], [0.11, 0, k * 0.088])
          m.box(cloth, p(d, y - 0.54, 0.064), [0.044, 0.31, 0.013])
        }
      }
    } else if (i === 3) {
      m.rod(stone, p(0, 0), p(0, 1.38), 1.82, 1.14, 10)
      m.rod(bronze, p(0, 1.36), p(0, 2.46), 1.07, 1.66, 10)
      b.rod(0xff9624, p(0, 2.44), p(0, 2.49), 1.54)
      for (let j = 0; j < 12; j++)
        b.gem(
          j % 2 ? hue : 0xffaf33,
          p(0.9 * Math.sin(j * 1.72), 2.61, 0.91 * Math.cos(j * 1.72)),
          [0.33, 0.59 + 0.31 * Math.sin(j), 0.25],
          [0.48, j, 0]
        )
    } else {
      base(1.74)
      for (let j = -2; j <= 2; j++) {
        const v = 1 - Math.abs(j) * 0.23
        m.gem(
          i === 2 ? 0xb2d7ec : 0x514668,
          p(0.83 * j, 1.89 * v),
          [0.62, 2.86 * v, 0.69],
          [0.03, j * 0.37, -j * 0.17]
        )
        b.gem(hue, p(1.16 * j, 4.88 * v), [0.16, 0.28, 0.16])
      }
      rune(p(0, 2.37, 0.63), 1.33)
    }
  }
}
const wood = 0x6a372a
