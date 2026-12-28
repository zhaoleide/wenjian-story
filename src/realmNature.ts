import * as T from 'three'
import { Model, gold, unlit, type V } from './geometry'
import { flat } from './realmArt'
import { TAU } from './common'
import { lantern } from './settlement'

export const jade = 0x41dfac,
  ivory = 0xfff6ce,
  wood = 0x834333,
  slate = 0x263354,
  bronze = 0xc78348
export const polar = (x: number, y: number, z: number, r: number, a: number): V => [
  x + Math.sin(a) * r,
  y,
  z + Math.cos(a) * r,
]

// Merge coloured faces by light response. Landmark pieces may be animated
// independently but hundreds of individual leaves share one draw call.
export class Sculpture {
  readonly m = new Model()
  readonly b = new Model()
  build(parent: T.Object3D, name: string) {
    const group = new T.Group()
    group.name = name
    if (this.m.indices.length) this.m.mesh(group)
    if (this.b.indices.length) this.b.mesh(group, unlit)
    parent.add(group)
    return group
  }
}
export function pavilion(
  { m, b }: Sculpture,
  x: number,
  y: number,
  z: number,
  s: number,
  roof: number,
  frame = wood,
  window = 0xffc359
) {
  const p = (a: number, h: number, k: number): V => [x + a * s, y + h * s, z + k * s]
  m.box(frame, p(0, 0, 0), [s * 2.65, s * 0.17, s * 2.21])
  m.box(roof, p(0, 0.72, 0), [s * 1.82, s * 1.34, s * 1.52])
  for (const k of [-1, 1]) {
    for (const d of [-1, 1]) m.rod(frame, p(k, 0.02, 0.88 * d), p(k, 1.64, 0.88 * d), 0.081 * s)
    b.box(window, p(k * 0.47, 0.76, 0.77), [s * 0.66, s * 0.78, s * 0.038])
    b.box(window, p(k * 0.915, 0.76, 0), [s * 0.036, s * 0.78, s * 0.92])
    for (const i of [-1, 0, 1]) {
      m.box(frame, p(k * 0.47 + i * 0.174, 0.76, 0.807), [s * 0.038, s * 0.79, s * 0.04])
      m.box(frame, p(k * 0.943, 0.76, 0.235 * i), [0.034 * s, 0.79 * s, 0.043 * s])
    }
    for (const i of [0.48, 0.96]) m.box(frame, p(k * 0.47, i, 0.807), [s * 0.67, s * 0.04, s * 0.044])
    m.rod(gold, p(0, 2.42, 0), p(k * 0.85, 2.52, 0), s * 0.062)
    m.gem(gold, p(k * 0.85, 2.57, 0), [s * 0.075, s * 0.195, s * 0.072])
  }
  // Curved eaves, tiled roof and upswept brass tips.
  for (let i = 0; i < 4; i++) {
    const a = (i * Math.PI) / 2
    const edge = (u: number, t: number): V => {
      const w = (1.55 * t + 0.53 * (1 - t)) * u,
        r = 1.4 * t
      return p(
        w * Math.cos(a) + r * Math.sin(a),
        1.37 + 1.02 * (1 - t) ** 2 + 0.33 * t * u ** 4,
        r * Math.cos(a) - w * Math.sin(a)
      )
    }
    for (let j = -5; j < 5; j++) {
      const u = j / 5,
        v = (j + 1) / 5
      for (let n = 0; n < 3; n++) {
        const q = edge(u, n / 3),
          r = edge(u, (n + 1) / 3),
          t = edge(v, n / 3),
          h = edge(v, (n + 1) / 3)
        m.tri(roof, q, r, t).tri(roof, r, h, t)
        if (j % 2 === 0) m.rod(j === -5 ? gold : frame, q, r, 0.018 * s, 0.026 * s, 4)
      }
      m.rod(gold, edge(u, 1), edge(v, 1), s * 0.031, s * 0.031, 4)
    }
  }
  lantern(m, b, x + s * 1.17, y + s * 1.13, z + s * 1.11, 0.68 * s)
}

export function lotus({ m, b }: Sculpture, x: number, y: number, z: number, s: number) {
  m.oval(0x33897c, [x, y, z], [0.69 * s, 0.039 * s, 0.61 * s], undefined, 8)
  m.oval(0x5caf88, [x - 0.54 * s, y + 0.015, z - 0.23 * s], [0.43 * s, 0.028 * s, 0.46 * s], undefined, 7)
  for (let i = 0; i < 9; i++) {
    const a = (i * TAU) / 9
    m.gem(
      i % 2 ? 0xffb6d5 : 0xfff6f7,
      polar(x, y + s * 0.133, z, s * 0.173, a),
      [0.125 * s, 0.24 * s, 0.096 * s],
      [1.04, a, 0]
    )
  }
  b.oval(0xffe174, [x, y + s * 0.18, z], [0.13 * s, 0.1 * s, 0.13 * s], undefined, 6)
}

export function crystal({ m, b }: Sculpture, x: number, y: number, z: number, s: number, color: number, lean = 0.26) {
  const tip: V = [x + lean * s, y + 1.62 * s, z + 0.07 * s],
    base: V = [x, y - 0.31 * s, z]
  for (let i = 0; i < 5; i++) {
    const a = (i * TAU) / 5,
      at = (t: number) => polar(x + 0.71 * lean * s, y + s * 1.11, z, 0.265 * s, t)
    const q = at(a),
      v = at(a + TAU / 5)
    m.tri(i % 2 ? color : 0x7087cb, base, q, v)
    b.tri(i % 2 ? 0xd6fcff : color, q, v, tip)
    if (i % 2) b.rod(color, base, q, s * 0.014)
  }
}

export function conch({ m, b }: Sculpture, x: number, z: number, h: number, color: number) {
  const s = h * 0.25
  m.path(
    0x8ea5be,
    [
      [x, -0.42, z],
      [x - 0.34 * s, h * 0.42, z],
      [x, h * 0.88, z],
    ],
    [s * 0.38, s * 0.25, s * 0.44]
  )
  b.oval(color, [x, h * 0.82, z], [1.17 * s, 0.28 * s, 1.17 * s], undefined, 12)
  m.oval(0x59329e, [x, h * 0.88, z], [1.21 * s, 0.59 * s, 1.21 * s], undefined, 12)
  for (let i = 0; i < 10; i++) {
    const a = (i * TAU) / 10
    b.rod(i % 2 ? 0xcbb5ff : color, [x, h * 0.717, z], polar(x, h * 0.826, z, s * 1.21, a), 0.013 * s, 0.029 * s, 4)
    b.gem(color, polar(x, h * 0.976, z, s * (i % 2 ? 0.89 : 0.7), a), [0.081 * s, 0.08 * s, 0.139 * s], [0.68, a, 0])
  }
}

export function spring({ m, b }: Sculpture, x: number, z: number, r: number, color: number) {
  m.rod(0x416779, [x, -0.32, z], [x, 0.124, z], r * 1.04, r, 24)
  m.torus(gold, [x, 0.139, z], r, 0.066, flat, 30)
  b.oval(color, [x, 0.127, z], [r * 0.97, 0.033, r * 0.97], undefined, 20)
  for (let j = 0; j < 2; j++) b.torus(ivory, [x, 0.17, z], r * (0.52 + 0.28 * j), 0.013, flat, 24)
  for (let i = 0; i < 8; i++) {
    const a = (i * TAU) / 8
    m.gem(i % 2 ? 0x40bdae : ivory, polar(x, 0.394, z, r * 0.287, a), [0.29, 0.55, 0.22], [0.89, a, 0])
  }
  b.gem(ivory, [x, 1.13, z], [0.167, 0.415, 0.167])
}
