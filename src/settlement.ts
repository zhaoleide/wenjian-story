import { Model, gold, red, jade, silk, type V } from './geometry'
import { type Bridge } from './route'
import { TAU } from './common'

const wood = 0x793624,
  rose = 0xb13821,
  ink = 0x192d3b,
  stone = 0x778584
export function lantern(m: Model, b: Model, x: number, y: number, z: number, s = 1, lit = 0xff491d) {
  const p = (v: number): V => [x, y + v * s, z]
  b.oval(lit, p(0), [0.27 * s, 0.35 * s, 0.27 * s], [0, 0, 0], 12)
  for (const i of [-1, 1]) {
    m.rod(wood, p(i * 0.27), p(i * 0.36), 0.19 * s, 0.17 * s, 10)
    b.rod(0xffc351, p(i * 0.212), p(i * 0.25), 0.226 * s, 0.213 * s, 10)
  }
  for (let i = 0; i < 8; i++) {
    const a = (i * TAU) / 8,
      dx = Math.sin(a) * s,
      dz = Math.cos(a) * s
    m.path(
      rose,
      [
        [x + 0.165 * dx, y + 0.29 * s, z + 0.165 * dz],
        [x + 0.275 * dx, y, z + 0.275 * dz],
        [x + 0.165 * dx, y - 0.29 * s, z + 0.165 * dz],
      ],
      [0.012 * s, 0.012 * s, 0.012 * s],
      4
    )
  }
  m.rod(gold, p(-0.35), p(-0.53), 0.022 * s)
    .rod(0xc52b15, p(-0.5), p(-0.84), 0.045 * s, 0.086 * s)
    .rod(wood, p(0.36), p(0.62), 0.018 * s)
}
export function home(m: Model, b: Model, x: number, z: number, small: boolean, i: number) {
  const w = small ? 1.49 : 2.37,
    h = small ? 2.31 : 3.34,
    d = small ? 1.13 : 1.87,
    side = x < 0 ? -1 : 1
  const trim = small
    ? [0xc74728, 0x1a7063, 0xe5f4f9, 0xa34921, 0x207086, 0xb03a52, 0x4a3668, 0x254567][i]
    : [ink, 0x205550, 0xc9dbe6, 0x462723, 0x143b46, 0x563043, 0x342443, 0x244769][i]
  m.box(0x574333, [x, 0.1, z], [w * 2 + 0.23, 0.23, 2 * d + 0.37])
  if (!small) {
    m.box(
      [0xedd1a0, 0xe9dfbb, 0xcadce2, 0x8f5548, 0x76a2a0, 0xefd4bc, 0x8e8c99, 0xe0d5b8][i],
      [x, h * 0.49, z],
      [w * 2, h, 2 * d]
    )
    for (const s of [-1, 1]) {
      b.box(
        [0xffbd63, 0xffe590, 0xffd174, 0xff7820, 0x66f0ce, 0xffd6af, 0xd4b4ff, 0xffebbb][i],
        [x + s * 1.4, 1.8, z + d + 0.06],
        [1.28, 1.46, 0.13]
      )
      for (let col = -3; col <= 3; col++)
        m.box(wood, [x + s * 1.4 + col * 0.217, 1.8, z + d + 0.16], [0.063, 1.58, 0.068])
      for (const y of [1.1, 2.16, 2.52]) m.box(wood, [x + s * 1.4, y, z + d + 0.171], [1.45, 0.084, 0.085])
      m.box(wood, [x + s * 0.36, 1.23, z + d + 0.04], [0.701, 2.29, 0.2])
      m.box(ink, [x + s * 0.36, 1.53, z + d + 0.16], [0.46, 1.29, 0.03])
      m.torus(gold, [x + s * 0.19, 1.23, z + d + 0.23], 0.098, 0.022)
    }
    m.box(ink, [x, 2.86, z + d + 0.19], [2.17, 0.58, 0.14])
    for (let j = -1; j <= 1; j++) m.gem(gold, [x + j * 0.55, 2.86, z + d + 0.27], [0.136, 0.186, 0.062])
  } else {
    m.box(wood, [x, 0.48, z], [w * 2, 0.8, d * 2]).box(gold, [x, 0.9, z], [w * 2 + 0.1, 0.075, d * 2 + 0.1])
    for (let j = 0; j < 7; j++) {
      const xx = x - w * 0.78 + j * w * 0.26,
        zz = z + 0.29 * Math.sin(j)
      m.rod([red, jade, ink][j % 3], [xx, 0.93, zz], [xx, 1.17, zz], 0.091, 0.142).rod(
        gold,
        [xx, 1.17, zz],
        [xx, 1.23, zz],
        0.075
      )
      m.oval(j % 2 ? silk : 0xee8648, [xx, 1, zz + 0.45], [0.166, 0.17, 0.164])
    }
  }
  for (const sign of [-1, 1]) {
    for (const zz of [-1, 1]) {
      const xx = x + sign * w * 0.957
      m.rod(rose, [xx, 0.14, z + zz * d], [xx, h + 0.1, z + zz * d], 0.12, 0.105)
      for (const y of [0.29, h - 0.21]) m.rod(gold, [xx, y, z + zz * d], [xx, y + 0.09, z + zz * d], 0.14)
    }
    m.box(rose, [x, h - 0.037, z + sign * d], [w * 2 + 0.41, 0.18, 0.22])
    lantern(m, b, x + sign * (w - 0.34), h - 0.59, z + d + 0.49, small ? 0.74 : 1, small ? 0xff9f3a : 0xff3416)
    const width = w + 0.57,
      deep = d + 0.57,
      top = small ? 0.52 : 1.24
    const surf = (u: number, v: number): V => [
      x + width * u,
      h + top * (1 - v) ** 1.68 + 0.44 * v * Math.abs(u) ** 3,
      z + sign * v * deep,
    ]
    for (let k = 0; k < 22; k++) {
      const u = k / 11 - 1
      for (let j = 0; j < 4; j++) {
        const v = j / 4,
          l = surf(u, v),
          r = surf(u + 1 / 11, v),
          a = surf(u, v + 0.25),
          c = surf(u + 1 / 11, v + 0.25)
        m.tri(trim, l, r, a)
          .tri(trim, a, c, r)
          .rod(small ? (k % 3 ? trim : 0xffda80) : i === 2 ? 0xf1faff : 0x3a5965, l, a, 0.046, 0.045, 5)
      }
      m.rod(small ? gold : 0x62848b, surf(u, 1), surf(u + 1 / 11, 1), 0.071)
    }
    const base = surf(sign, 1)
    m.rod(gold, base, [base[0] + sign * 0.235, base[1] + 0.32, base[2]], 0.11, 0.018)
    const post = surf(sign, 0)
    m.rod(gold, post, [post[0], post[1] + 0.41, post[2]], 0.085, 0.012)
    if (!small) {
      m.box(wood, [x + sign * w, 1.67, z], [0.12, 2.38, 2 * d])
      b.box(0xfeba50, [x + sign * (w + 0.1), 1.9, z], [0.065, 1.42, d * 1.62])
      for (let k = -4; k <= 4; k++) m.box(wood, [x + sign * (w + 0.17), 1.9, z + k * d * 0.2], [0.093, 1.49, 0.067])
    }
  }
  m.rod(0x354956, [x - w - 0.65, h + (small ? 0.53 : 1.25), z], [x + w + 0.65, h + (small ? 0.53 : 1.25), z], 0.11)
  if (!small) {
    const pole = x - side * (w + 0.39)
    m.rod(wood, [pole, 0.1, z + 1.6], [pole, 3.35, z + 1.6], 0.066)
    m.box(rose, [pole, 2, z + 1.61], [0.74, 1.64, 0.07])
    m.gem(gold, [pole, 2, z + 1.66], [0.23, 0.48, 0.043])
  }
}
export function span(m: Model, b: Model, road: Bridge, i: number) {
  const { dx, dz, half, start, end, from } = road
  const a = Math.atan2(dx, dz),
    n = Math.ceil((end - start) * 2.52)
  const p = (t: number, x: number, y: number): V => [from.x + dx * t + dz * x, y, from.z + dz * t - dx * x]
  const cold = i === 2 || i === 7 || i === 6
  const deck = cold ? [0xb2c3c6, 0x91a3ad, 0x8795a4] : [0x9c6242, 0xac774f, 0x975739]
  for (let j = 0; j < n; j++) {
    const stride = (end - start) / n,
      t = start + (j + 0.5) * stride
    m.box(deck[j % 3], p(t, 0, -0.081), [half * 2 + 0.27, 0.19, stride - 0.019], [0, a, 0])
  }
  const sections = Math.max(3, Math.round((end - start) / 2.49))
  for (const d of [-1, 1]) {
    m.rod(cold ? ink : wood, p(start, d * half, -0.12), p(end, d * half, -0.12), 0.23, 0.23, 6)
    for (const y of [0.52, 0.9]) m.rod(cold ? stone : rose, p(start, d * half, y), p(end, d * half, y), y * 0.087)
    for (let j = 0; j <= sections; j++) {
      const t = start + ((end - start) * j) / sections
      const k = d * half
      m.box(cold ? stone : wood, p(t, k, 0.02), [0.18, 2.13, 0.2], [0, a, 0])
      m.box(gold, p(t, k, 1.1), [0.29, 0.096, 0.3], [0, a, 0])
      if (j === 0 || j === sections) {
        m.rod(cold ? ink : rose, p(t, k, 0.99), p(t, k, 2.67), 0.072)
        m.rod(gold, p(t, k, 2.67), p(t, k + d * 0.67, 2.67), 0.04)
        const v = p(t, k + d * 0.49, 2.24)
        lantern(m, b, ...v, 0.71, cold ? 0x8bf6ff : 0xff7335)
      } else b.gem(0xffc060, p(t, k, 1.22), [0.096, 0.157, 0.096])
    }
  }
}
