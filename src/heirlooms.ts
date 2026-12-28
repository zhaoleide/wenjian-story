import { Model, gold, red, dark, silk, jade, type V } from './geometry'
import { TAU } from './common'
const walnut = 0x864626,
  oak = 0xba7342,
  rim = 0xd5b177

export function kite(body: Model, glow: Model) {
  const top: V = [0, 2.19, -0.23],
    center: V = [0, 1.63, 0.13],
    foot: V = [0, 1.08, 0.035]
  for (const d of [-1, 1]) {
    const corner: V = [d * 0.91, 1.92, -0.09],
      tip: V = [d * 0.62, 1.36, -0.03]
    body.tri(red, top, corner, center).tri(0xf79c49, tip, corner, center).tri(0x089788, center, foot, tip)
    body.path(dark, [foot, tip, corner, top], [0.023, 0.026, 0.028, 0.019])
    glow.gem(gold, [d * 0.39, 1.73, 0.075], [0.115, 0.16, 0.055])
    body.rod(rim, [0, 0.035, 0.85], center, 0.009)
  }
  glow.rod(silk, top, foot, 0.017)
  body.path(
    red,
    [foot, [0.15, 0.91, 0.091], [0.22, 0.61, -0.02], [0.52, 0.38, 0.045], [0.41, 0.087, 0.099]],
    [0.035, 0.043, 0.04, 0.052, 0.014]
  )
}

export function swing(m: Model, b: Model) {
  m.rod(walnut, [-1.27, 2.33, 0], [1.27, 2.33, 0], 0.091)
  for (const d of [-1, 1]) {
    for (const s of [-1, 1]) {
      m.rod(walnut, [d, 0, s * 0.47], [d, 2.4, 0], 0.104, 0.07)
      m.rod(rim, [d * 0.58, 0.53, s * 0.28], [d * 0.58, 2.38, 0], 0.019)
    }
    m.torus(gold, [d * 0.58, 2.33, 0], 0.096, 0.026, [0, 1.57, 0])
    for (let i = 0; i < 12; i++) {
      const y = 1.07 + i * 0.105,
        x = d + 0.14 * Math.cos(2.19 * i),
        z = 0.47 * (1 - y / 2.47)
      m.gem(0x579465, [x, y, z], [0.16, 0.071, 0.086], [0, i, i * 0.2])
      if (i % 3 === 0) b.oval(i % 2 ? 0xfbd2bd : 0xfd8b92, [x, y + 0.07, z + 0.05], [0.093, 0.079, 0.077])
    }
  }
  m.box(oak, [0, 0.55, 0.035], [1.42, 0.126, 0.63])
  m.box(walnut, [0, 0.81, -0.23], [1.42, 0.49, 0.1], [-0.1, 0, 0])
  b.gem(gold, [0, 0.84, -0.154], [0.074, 0.105, 0.058])
}
export function herbBasket(m: Model, b: Model) {
  m.rod(oak, [0, 0.03, 0], [0, 0.76, 0], 0.44, 0.65, 16)
  for (let i = 0; i < 8; i++) {
    m.torus(i % 2 ? walnut : rim, [0, 0.09 + 0.09 * i, 0], 0.459 + i * 0.027, 0.034, [Math.PI / 2, 0, 0])
  }
  m.torus(walnut, [0, 0.74, 0], 0.61, 0.051)
  for (let k = 0; k < 12; k++) {
    const a = (k * TAU) / 12,
      x = 0.39 * Math.cos(a),
      z = 0.39 * Math.sin(a)
    m.gem(k % 2 ? 0x659c3b : 0x3e8045, [x, 1, z], [0.17, 0.41, 0.108], [x, a, -z])
    if (k % 3 === 0) b.oval(0xffde76, [x, 1.34, z], [0.106, 0.166, 0.105])
  }
  for (const d of [-1, 1]) {
    const x = d * 0.46
    m.oval(d === 1 ? 0x743619 : jade, [x, 0.263, 0.74], [0.23, 0.239, 0.224])
    m.rod(dark, [x, 0.422, 0.74], [x, 0.548, 0.74], 0.136)
    m.rod(gold, [x, 0.481, 0.74], [x, 0.523, 0.74], 0.16)
  }
}
export function desk(m: Model, b: Model, kind: 'tea' | 'letter' | 'noodles') {
  m.box(walnut, [0, 0.69, 0], [1.96, 0.16, 1.13]).box(oak, [0, 0.79, 0], [2.02, 0.075, 1.19])
  for (const i of [-1, 1])
    for (const d of [-1, 1]) {
      m.box(walnut, [i * 0.81, 0.32, d * 0.42], [0.11, 0.63, 0.12]).box(
        rim,
        [i * 0.81, 0.14, d * 0.42],
        [0.14, 0.09, 0.15]
      )
    }
  if (kind === 'letter') {
    m.box(silk, [-0.18, 0.843, 0.04], [1.11, 0.03, 0.72], [0, 0.075, 0])
    m.box(red, [0.177, 0.874, 0.28], [0.146, 0.032, 0.13])
    m.rod(dark, [0.63, 0.83, -0.2], [0.63, 1.17, -0.2], 0.141, 0.161, 11)
    for (let i = -1; i < 2; i++) {
      m.rod(oak, [0.64, 1, -0.21], [0.61 + i * 0.15, 1.59, -0.23], 0.025)
      m.rod(silk, [0.61 + i * 0.15, 1.56, -0.23], [0.611 + i * 0.18, 1.78, -0.24], 0.042, 0.003)
    }
    b.rod(gold, [0.63, 1.09, -0.2], [0.63, 1.12, -0.2], 0.16)
  } else {
    const big = kind === 'noodles'
    for (const d of [-1, 1]) {
      const x = d * 0.47,
        r = big ? 0.32 : 0.19
      m.rod(jade, [x, 0.838, 0], [x, 0.892, 0], r * 0.45)
      m.rod(silk, [x, 0.889, 0], [x, 1.09, 0], r * 0.45, r, 16)
      m.rod(big ? 0xb45c1c : 0x945116, [x, 1.09, 0], [x, 1.104, 0], r * 0.862)
      m.torus(0x4173ac, [x, 1.064, 0], r * 0.963, 0.016, [Math.PI / 2, 0, 0])
      if (big) {
        for (let i = 0; i < (d > 0 ? 2 : 1); i++) {
          const u = x + i * 0.21 - 0.102
          m.oval(silk, [u, 1.117, 0.02], [0.13, 0.015, 0.115])
          b.oval(0xffb62f, [u, 1.14, 0.02], [0.072, 0.037, 0.066])
        }
        for (const k of [0, 0.056]) m.rod(walnut, [x - 0.39, 0.886, k + 0.34], [x + 0.43, 0.893, k + 0.31], 0.016)
      }
    }
    if (!big) {
      m.oval(0x944120, [0, 1.013, -0.225], [0.24, 0.2, 0.212]).torus(walnut, [0.184, 1.054, -0.225], 0.129, 0.035)
      m.rod(oak, [-0.146, 1, -0.21], [-0.356, 1.156, -0.21], 0.07, 0.046)
      b.gem(gold, [0, 1.24, -0.225], [0.055, 0.067, 0.055])
    }
  }
}
