import { Model, type V } from './geometry'
import type { Finish } from './regalia'

// A folded, two-tone plate. The raised centre catches the key light as the wearer turns.
function plate(m: Model, a: V, b: V, w: number, face: number, rim: number, lift = 0.04) {
  const dx = b[0] - a[0],
    dy = b[1] - a[1],
    length = Math.hypot(dx, dy) || 1
  const at = (s: number, o: number, z: number): V => [
    a[0] + dx * s - (dy * o) / length,
    a[1] + dy * s + (dx * o) / length,
    a[2] + (b[2] - a[2]) * s + z,
  ]
  const mid = at(0.41, 0, lift),
    left = at(0.34, w, 0),
    right = at(0.34, -w, 0)
  m.tri(face, a, mid, left).tri(face, left, mid, b).tri(rim, a, right, mid).tri(rim, mid, right, b)
}

export function forge(s: Finish) {
  const m = new Model(),
    { ink, edge, glow, trim, gem, depth: d } = s
  const width = 0.067 + 0.013 * d
  m.rod(ink, [0, -0.57, 0], [0, 0.02, 0], 0.045, 0.064, 9)
    .gem(trim, [0, -0.59, 0], [0.087, 0.135, 0.092])
    .gem(gem, [0, -0.59, 0], [0.094, 0.082, 0.095])
  for (let i = 0; i < 5; i++) m.rod(trim, [0, -0.07 - i * 0.095, 0], [0, -0.094 - i * 0.095, 0], 0.059)
  // Keep the point at the same reach as the original sword and the melee contact curve.
  for (const side of [-1, 1]) {
    const point: V = [0, 2, 0]
    for (const sign of [-1, 1]) {
      const x = width * sign
      const v: V = [0, 0.07, 0.064 * side],
        root: V = [x, 0.085, 0],
        shoulder: V = [x * 0.89, 1.57, 0],
        crest: V = [0, 1.59, 0.041 * side]
      m.tri(sign === side ? glow : ink, v, root, crest)
        .tri(sign === side ? gem : ink, crest, root, shoulder)
        .tri(edge, crest, shoulder, point)
        .path(edge, [root, shoulder, point], [0.017, 0.018, 0.002], 4)
    }
    m.rod(edge, [0, 0.08, 0.071 * side], [0, 1.84, 0.024 * side], 0.019 + 0.002 * d, 0.004, 4)
    for (let j = 0; j < 1 + Math.floor(d); j++) {
      const y = 0.26 + j * 0.146,
        z = side * (0.063 - 0.019 * y)
      m.gem(j % 2 ? glow : 0xfff7df, [0, y, z], [0.023 + 0.005 * d, 0.064, 0.016])
    }
    if(s.seal===2){
      const x=side*(width+.11)
      m.path(0x89ffff,[[0,.023,0],[x*1.7,.35,0],[x,.33,0],[x*1.27,.88,0],[x,.74,0],[0,1.91,0]],[.045,.017,.035,.009,.029,.002],5)
      for(let i=0;i<3;i++) m.gem(i===1?0xf4ffff:0x7f88ff,[x*(1.05-i*.2),1.03+.255*i,side*.025],[.055,.156,.04],[0,0,side*.28])
    }
    const span = 0.26 + 0.044 * d
    plate(m, [0, 0.008, 0], [side * span, 0.08 + 0.029 * d, 0], 0.078 + 0.009 * d, ink, trim)
    m.rod(trim, [0, -0.049, 0], [side * span * 0.78, 0.008 + 0.019 * d, 0], 0.034, 0.016)
    if (d >= 1)
      plate(m, [side * 0.117, 0.091, 0.03], [side * span * 0.68, 0.29 + 0.027 * d, 0.037], 0.057, edge, glow)
    for (let k = 0; k < Math.floor(d / 2); k++) {
      const h = 0.31 + k * 0.38,
        x = side * width
      plate(m, [x * 1.32, h, 0], [x * 1.62, h + 0.285, 0], 0.028 + 0.004 * d, edge, k % 2 ? gem : glow)
    }
    if (s.tier >= 6) {
      // Split the high-level guard into two additional prongs along the fuller.
      const far = 0.31 + 0.025 * d
      const a: V = [0.18 * side, 0.201, 0.018],
        b: V = [far * side, 0.938 + 0.106 * (s.tier - 6), 0.023]
      plate(m, a, b, 0.046, trim, ink)
      m.path(s.tier === 9 ? 0xfa4326 : glow, [a, [far * 0.84 * side, 0.577, 0.064], b], [0.028, 0.021, 0.001], 4)
    }
    if (d >= 4) plate(m, [side * 0.06, 0.006, -0.04], [side * span * 0.85, -0.16, -0.05], 0.042, trim, ink)
  }
  m.gem(trim, [0, 0.08, 0], [0.125 + 0.01 * d, 0.211 + 0.02 * d, 0.107])
    .gem(gem, [0, 0.086, 0], [0.073 + 0.008 * d, 0.141 + 0.012 * d, 0.127])
    .gem(edge, [0, 0.09, 0], [0.041, 0.065, 0.131])
  return m
}

export function mantle(s: Finish) {
  const m = new Model(),
    { trim, glow, edge, ink, gem, depth: d } = s
  const height = 0.04 + d * 0.032
  m.gem(trim, [0, 1.151, 0.072], [0.11, 0.18 + height, 0.058])
    .gem(ink, [0, 1.157, 0.114], [0.081, 0.125 + height, 0.035])
    .gem(glow, [0, 1.173, 0.141], [0.043, 0.087 + height * 0.83, 0.017])
    .gem(gem, [0, 0.378, 0.212], [0.061, 0.091, 0.036])
  for (const sign of [-1, 1]) {
    const p = (x: number, y: number, z: number): V => [sign * x, y, z]
    for (let i = 0; i < 1 + Math.floor(d * 0.44); i++) {
      const f = i * 0.084
      plate(
        m,
        p(0.035, 1.068, 0.073),
        p(0.112 + f + 0.013 * d, 1.228 + height * 0.88 - f, 0.023 - f),
        0.046,
        trim,
        i % 2 ? glow : ink
      )
    }
    // Overlapping lamellae over the collar, both shoulders and the nape.
    m.path(
      trim,
      [p(0.01, 0.33, 0.219), p(0.177, 0.562, 0.153), p(0.2, 0.571, -0.108), p(0.069, 0.287, -0.217)],
      [0.013, 0.026, 0.019, 0.008]
    )
    for (const side of [-1, 1]) {
      for (let j = 0; j < 1 + Math.floor(d * 0.41); j++) {
        const h = j * 0.087,
          z = side * (0.148 - h * 0.029)
        const tip = p(0.44 + 0.042 * d - j * 0.044, 0.57 + 0.038 * d - h * 1.26, -0.044 - j * 0.041)
        plate(m, p(0.134, 0.522 - h, z), tip, 0.081 + 0.007 * d, j % 2 ? glow : ink, trim, side * 0.084)
        m.path(j % 2 ? edge : trim, [p(0.146, 0.5 - h, z), p(0.341, 0.489 - h, z * 1.36), tip], [0.014, 0.026, 0.004])
      }
    }
    m.gem(trim, p(0.333, 0.565, 0.168), [0.096 + 0.007 * d, 0.097, 0.062]).gem(
      gem,
      p(0.333, 0.57, 0.206),
      [0.058, 0.084, 0.045]
    )
    if (d > 2) {
      plate(m, p(0.175, 0.482, -0.192), p(0.388 + 0.054 * d, 0.8 + 0.04 * d, -0.399), 0.096, ink, glow)
      m.gem(edge, p(0.376, 0.615, -0.24), [0.061, 0.102, 0.061])
    }
  }
  return m
}

export function pleats(s: Finish) {
  const m = new Model(),
    { trim, glow, ink, gem, depth: d } = s
  for (const sign of [-1, 1]) {
    // Embroidered split overskirt follows the animated hem rather than the torso.
    const folds = 1 + Math.floor(d * 0.6)
    for (let j = 0; j < folds; j++) {
      const a = 0.342 + (j * 2.72) / folds
      const at = (ang: number, w: number, y: number): V => [
        sign * Math.sin(ang) * w,
        y,
        Math.cos(ang) * w * 1.09 - (0.12 - 0.132 * y),
      ]
      const v = at(a, 0.257, 0.078),
        left = at(a - 0.236, 0.554, -0.644),
        right = at(a + 0.236, 0.554, -0.644),
        tip = at(a, 0.546, -0.78 - 0.144 * (j % 2)),
        mid = at(a, 0.566, -0.577)
      const tone = j % 2 ? ink : s.silk
      m.tri(tone, v, left, mid)
        .tri(j % 2 ? ink : gem, mid, right, v)
        .tri(ink, left, tip, mid)
        .tri(j % 2 ? gem : ink, mid, tip, right)
      m.path(trim, [v, left, tip, right], [0.009, 0.013, 0.017, 0.009], 4)
      m.gem(j % 2 ? gem : glow, at(a, 0.576, -0.618), [0.034, 0.093, 0.034])
    }
  }
  return m
}

export function cuff(s: Finish) {
  const { ink, glow, gem, trim, depth: d } = s
  return new Model()
    .rod(trim, [0, -0.642, 0.037], [0, -0.783, 0.103], 0.144, 0.127)
    .rod(ink, [0, -0.657, 0.044], [0, -0.766, 0.096], 0.151, 0.135)
    .rod(glow, [0, -0.69, 0.055], [0, -0.706, 0.062], 0.156, 0.147)
    .gem(trim, [0.095, -0.706, 0.168], [0.082, 0.084, 0.053])
    .gem(gem, [0.115, -0.7, 0.19], [0.05, 0.052, 0.064])
    .torus(glow, [0, -0.788, 0.109], 0.135 + 0.011 * d, 0.012 + 0.0025 * d, [1.18, 0, 0])
}

export function talisman(s: Finish) {
  const m = new Model(),
    { ink, gem, glow, edge, trim, depth: d } = s
  m.torus(trim, [0, 0.088, 0.221], 0.111 + 0.004 * d, 0.018)
    .gem(ink, [0, 0.088, 0.228], [0.111, 0.148, 0.048])
    .gem(glow, [0, 0.088, 0.256], [0.068, 0.101, 0.039])
    .gem(edge, [0, 0.091, 0.288], [0.029, 0.046, 0.018])
  for (const u of [-1, 1]) {
    m.path(
      trim,
      [
        [0, 0.085, 0.225],
        [0.143 * u, 0.011, 0.222],
        [0.235 * u, 0.147, 0.055],
      ],
      [0.008, 0.014, 0.01],
      5
    )
    m.rod(gem, [0.034 * u, 0.021, 0.255], [0.13 * u, -0.363, 0.371], 0.015, 0.024)
    m.gem(trim, [0.13 * u, -0.36, 0.372], [0.042, 0.065, 0.042])
    m.rod(glow, [0.13 * u, -0.387, 0.369], [0.15 * u, -0.523, 0.407], 0.023, 0.039)
  }
  return m
}

// Feather vanes leave gaps for the background, hair and nearby silhouettes.
// The points also drive the filaments of light, so they stay attached during a swing.
export function plumage(s: Finish, sign: number) {
  const { depth: d, trim, glow, edge, ink, gem } = s,
    m = new Model(),
    tips: V[] = []
  const span = 0.36 + 0.258 * Math.min(d, 6) + 0.129 * Math.max(0, d - 6)
  const count = Math.min(10, 1 + Math.floor(d))
  const feather = (u: number, layer: number, lower = false) => {
    const reach = span * (1 - 0.41 * layer) * (1 - 0.235 * u + 0.08 * Math.sin(Math.PI * u))
    const start: V = [sign * (0.086 + 0.19 * (1 - u)), 0.04 - 0.07 * u, -0.12 + 0.12 * layer]
    const tip: V = [
      sign * (0.19 + reach),
      reach * (0.76 - 1.34 * u) + 0.157 * (1 - layer),
      -0.045 - reach * (0.36 + u * 0.42) + layer * 0.21,
    ]
    if (lower) {
      tip[0] = sign * (0.63 + 0.72 * reach)
      tip[1] = -0.274 - reach * (0.139 + u * 0.313)
      tip[2] = -0.37 - reach * (0.44 - u * 0.269)
      start[1] -= 0.23
    } else if (s.tier >= 5) {
      tip[0] += sign * (u < 0.3 ? 0.018 : 0.085) * Math.sin(u * 16.1)
      tip[1] += 0.17 * Math.sin(u * 8.3)
    }
    const points = (p: number, w = 0, bulge = 0): V => {
      const dip = Math.sin(p * Math.PI)
      const y = tip[1] * p + start[1] * (1 - p)
      return [
        start[0] + (tip[0] - start[0]) * p + sign * (dip * 0.063 - w * (0.5 - u)),
        y - dip * (0.142 + 0.132 * u) * reach + w,
        start[2] + (tip[2] - start[2]) * p + bulge + dip * 0.16 + w * 0.28,
      ]
    }
    const color = lower ? (s.tier === 9 ? 0xff5824 : gem) : layer ? ink : glow
    const high = lower ? trim : layer ? gem : edge
    const width = (0.076 + 0.012 * d) * (1 - layer * 0.17)
    let last = start,
      a = start,
      b = start
    for (let j = 1; j <= 6; j++) {
      const v = j / 6
      const r = width * (1 - v) ** 0.67 * Math.sin(v * Math.PI) ** 0.55 * 1.55
      const k = points(v, 0, r * 0.376),
        l = points(v, r),
        h = points(v, -r)
      m.tri(color, last, k, a)
        .tri(color, k, l, a)
        .tri(j > 4 ? high : ink, last, b, k)
        .tri(j > 3 ? glow : layer ? gem : ink, k, b, h)
      m.rod(j > 3 ? high : trim, a, l, 0.012 + width * 0.032, 0.011, 4).rod(
        j > 3 ? edge : glow,
        k,
        last,
        0.012,
        0.006,
        4
      )
      if (j >= 3) m.rod(j > 4 ? high : trim, h, b, 0.01, 0.006, 4)
      a = l
      b = h
      last = k
    }
    if (!layer) tips.push(tip)
    if (d >= 4 && layer) m.gem(edge, points(0.51, 0, width * 0.38), [0.032, 0.066, 0.021], [0, 0, -sign * 0.49])
  }
  for (let j = 0; j < count; j++) feather(j / Math.max(1, count - 1), 0)
  if (d >= 3) for (let j = 0; j < count - 1; j++) feather((j + 0.36) / (count - 1), 1)
  if (s.tier >= 6) {
    const layers = s.tier - 3
    for (let j = 0; j < layers; j++) feather(j / (layers - 1), 0, true)
  }
  if (d >= 5) {
    for (const u of [0, 1]) {
      const start = tips[u * (count - 1)]
      plate(
        m,
        [start[0] + sign * 0.031, start[1], start[2]],
        [start[0] + sign * 0.189, start[1] + 0.19 * (1 - 2 * u), start[2] - 0.13],
        0.046,
        glow,
        edge
      )
    }
  }
  m.gem(trim, [0.275 * sign, 0.078, 0.008], [0.179, 0.19, 0.096]).gem(
    gem,
    [0.288 * sign, 0.105, 0.049],
    [0.135, 0.126, 0.085]
  )
  return { m, tips }
}

// At the high realms the backpiece gains a recognisable silhouette even at field-camera scale.
export function crest(s: Finish) {
  const m = new Model(),
    { glow, ink, edge, gem, trim, tier } = s
  const r = 0.42 + 0.054 * s.depth
  const radial = (a: number, k: number, z = 0): V => [r * k * Math.sin(a), r * k * Math.cos(a), z]
  if (tier === 7) {
    // Two tapered rims trace a crescent that opens towards the crown.
    const point = (j: number, outer: boolean) => {
      const u = j / 32
      return radial(-3.27 + u * 4.23, 1.15 + (outer ? 0.58 : 0.026) * Math.sin(u * Math.PI), outer ? 0 : 0.066)
    }
    for (let j = 0; j < 32; j++) {
      const a = point(j, true),
        b = point(j + 1, true),
        c = point(j, false),
        e = point(j + 1, false)
      m.tri(0xfe4666, a, b, c).tri(glow, b, c, e).rod(edge, a, b, 0.022, 0.022, 4).rod(trim, c, e, 0.017, 0.017, 4)
      if (j % 4 === 0 && j > 0) {
        const v = -3.27 + (j / 32) * 4.23
        const k = 1.15 + 0.287 * Math.sin((j / 32) * Math.PI)
        m.gem(0xffc65b, radial(v, k, 0.052), [0.059, 0.133, 0.052], [0, 0, -v])
      }
    }
    for (let i = 0; i < 4; i++) m.gem(edge, radial(1.02 + i * 0.39, 1.31), [0.041, 0.082, 0.048])
  } else if (tier === 8) {
    for (let i = 0; i < 8; i++) {
      const a = (i * Math.PI) / 4
      const u = radial(a, 1.12),
        v = radial(a, 1.68),
        w = radial(a, 1.96)
      plate(m, u, w, 0.148, glow, gem)
      for (const sign of [-1, 1]) {
        m.path(edge, [u, radial(a + 0.22 * sign, 1.42), w], [0.02, 0.013, 0.004], 4)
        m.rod(glow, v, radial(a + (sign * Math.PI) / 8, 1.19), 0.013, 0.006, 4)
      }
    }
  } else {
    for (let i = -6; i <= 6; i++) {
      const a = i * 0.242,
        tall = i % 2 === 0
      const root = radial(a, 1.14),
        mid = radial(a, 1.38),
        tip = radial(a, tall ? (i ? 2.17 : 2.44) : 1.78)
      plate(m, root, tip, tall ? 0.119 : 0.066, 0xff8a22, edge)
      m.rod(0xffeb96, mid, tip, 0.026, 0.001, 4)
      if (!tall) continue
      m.rod(trim, radial(a, 0.976), mid, 0.03, 0.049, 5)
      for (const sign of [-1, 1]) {
        const horn = radial(a + sign * 0.134, 1.49)
        plate(m, root, horn, 0.052, ink, trim)
        m.rod(edge, mid, horn, 0.018, 0.004, 4)
      }
      m.gem(ink, mid, [0.086, 0.123, 0.076], [0, 0, -a]).gem(
        0xff522d,
        radial(a, 1.38, 0.069),
        [0.057, 0.105, 0.051],
        [0, 0, -a]
      )
    }
  }
  return m
}

export function satellite(s: Finish) {
  const { glow, gem, trim, edge, depth } = s
  const m = new Model().gem(trim, [0, 0, 0], [0.115, 0.181, 0.086]).gem(gem, [0, 0.013, 0], [0.093, 0.137, 0.093])
  if (depth >= 1.5) m.torus(glow, [0, 0, 0], 0.165, 0.015, [0, 0, 0], 8)
  if (depth >= 3) {
    for (const k of [-1, 1]) {
      plate(m, [k * 0.072, 0, 0], [k * 0.134, 0.245, 0], 0.037, trim, edge)
      m.gem(edge, [k * 0.148, -0.087, 0], [0.024, 0.063, 0.027])
    }
  }
  m.gem(glow, [0, 0.012, 0], [0.054, 0.085, 0.104])
  return m
}
