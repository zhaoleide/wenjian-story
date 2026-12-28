import * as T from 'three'
import { Model, dark, gold, silk, lit, unlit, type V } from './geometry'
import { clamp, TAU } from './common'
import { feather, dragonHead, scaledLink } from './spirits'
import type { Mount } from './mounts'

const sides = [-1, 1]
const bronze = 0xb57937
const ink = 0x1a1d32
const pearl = 0xffefc6
type Motion = (time: number, phase: number, run: number, flight: number) => void

function saddle(back: T.Group, h: number, m: Mount) {
  const base = new Model()
  const pad = m.kind === 'horse' ? 0x921b16 : m.kind === 'dragon' ? 0x391a67 : 0x124764
  base
    .oval(bronze, [0, h - 0.105, 0], [0.56, 0.125, 0.54])
    .oval(pad, [0, h - 0.085, 0], [0.539, 0.129, 0.522])
    .oval(ink, [0, h, 0], [0.393, 0.089, 0.37])
  for (const d of sides) {
    base
      .rod(gold, [-0.32, h + 0.03, d * 0.34], [0.32, h + 0.03, d * 0.34], 0.048)
      .oval(gold, [d * 0.459, h - 0.18, 0], [0.082, 0.29, 0.37])
      .oval(pad, [d * 0.476, h - 0.17, 0], [0.078, 0.266, 0.346])
      .gem(gold, [d * 0.558, h - 0.24, -0.045], [0.036, 0.151, 0.119])
      .gem(m.tint, [d * 0.59, h - 0.24, -0.045], [0.03, 0.088, 0.06])
    for (let k = 0; k < 3; k++) {
      const z = -0.21 + k * 0.18
      base
        .rod(gold, [d * 0.5, h - 0.35, z], [d * 0.525, h - 0.47, z], 0.014, 0.01)
        .rod(m.tint, [d * 0.525, h - 0.45, z], [d * 0.54, h - 0.61 + Math.abs(k - 1) * 0.066, z], 0.021, 0.044)
    }
  }
  base.mesh(back)
}

// Analytic two-link legs. During the stance the foot travels backwards at the
// speed of the ground, then folds up under the chest for its return stroke.
function leg(root: T.Group, m: Mount, side: number, end: number, y: number) {
  const tiger = m.kind === 'tiger',
    deer = m.kind === 'deer'
  const coat = tiger ? 0xeaf6ff : deer ? 0xf4edd4 : 0x8b2018
  const back = end === -1
  const legWidth = tiger ? 0.215 : deer ? 0.12 : 0.169
  const length = y * 0.55
  const upper = new Model()
    .oval(
      coat,
      [0, -0.083, 0],
      [legWidth * 1.16, length * 0.58, legWidth * (back ? 1.53 : 1.28)],
      [back ? -0.18 : 0.08, 0, 0],
      13
    )
    .rod(coat, [0, -0.09, 0], [0, -length, 0], legWidth, legWidth * 0.57, 10)
    .oval(coat, [0, -length, 0], [legWidth * 0.65, legWidth * 0.75, legWidth * 0.67])
  if (tiger)
    for (let k = 0; k < 3; k++) {
      const v = -0.07 - 0.118 * k
      upper.rod(ink, [side * 0.23, v, -0.07], [side * 0.192, v - 0.115, 0.18], 0.05, 0.004, 5)
    }
  const thigh = upper.mesh(root)
  const ankle = new Model()
    .rod(coat, [0, 0, 0], [0, -length * 0.64, 0], legWidth * 0.57, legWidth * 0.37, 10)
    .rod(
      tiger ? silk : deer ? 0x199b85 : dark,
      [0, -length * 0.38, 0],
      [0, -length, 0],
      legWidth * 0.495,
      legWidth * 0.46,
      9
    )
    .rod(bronze, [0, -length * 0.56, 0], [0, -length * 0.87, 0], legWidth * 0.62, legWidth * 0.52, 9)
    .rod(gold, [0, -length * 0.52, 0], [0, -length * 0.65, 0], legWidth * 0.69, legWidth * 0.63, 9)
    .gem(m.tint, [side * legWidth * 0.57, -length * 0.71, 0], [0.033, 0.122, 0.056])
    .oval(
      tiger ? 0xe0f7ff : deer ? 0x43d3ad : 0xfb612b,
      [0, -length * 0.97, 0],
      [legWidth * 0.62, 0.103, legWidth * 0.68]
    )
    .mesh(thigh, lit, '', [0, -length, 0])
  const sole = new Model()
  if (tiger) {
    sole.oval(silk, [0, 0, 0.04], [0.155, 0.127, 0.162])
    for (let i = -1; i <= 1; i++)
      sole
        .oval(0xdbe6fb, [i * 0.089, -0.034, 0.15], [0.067, 0.081, 0.117])
        .rod(bronze, [i * 0.089, -0.043, 0.226], [i * 0.089, -0.087, 0.304], 0.04, 0.002)
  } else
    sole
      .rod(ink, [0, 0.026, 0], [0, -0.083, 0.046], 0.079, 0.12, 9)
      .rod(m.light, [0, -0.071, 0.043], [0, -0.091, 0.047], 0.12, 0.12, 9)
  const hoof = sole.mesh(ankle, lit, '', [0, -length, 0])
  const x = side * (tiger ? 0.371 : deer ? 0.254 : 0.308),
    z = end * (tiger ? 0.79 : 0.706)
  return (phase: number, run: number, flight: number, bob: number, pitch: number) => {
    const offset = deer ? (back ? 0.5 : 0) + (side === 1 ? 0.5 : 0) : (back ? 0.47 : 0) + (side === 1 ? 0.136 : 0)
    const u = (phase + offset) % 1
    const contact = deer ? 0.37 : 0.295
    const swing = clamp((u - contact) / (1 - contact))
    const reach =
      (tiger ? 0.786 : deer ? 0.516 : 0.714) * (u < contact ? 1 - (2 * u) / contact : -Math.cos(Math.PI * swing))
    const lift = Math.sin(Math.PI * swing) * (tiger ? 0.42 : 0.485)
    const hip = y + bob - z * pitch - 0.034
    thigh.position.set(x, hip, z)
    const dz = (back ? -0.055 : 0.048) + reach * run * (1 - flight * 0.84) + flight * (back ? -0.82 : 0.47)
    const drop = hip - (tiger ? 0.109 : 0.09) - run * lift * (1 - flight) - flight * (back ? 0.74 : 0.58)
    // A straighter front pastern at rest. Keep the soles at the IK target through takeoff.
    const span = Math.hypot(dz, drop) / (2 * length)
    const scale = Math.max(span, 1 - (tiger ? 0.028 : back ? 0.116 : 0.162) * (1 - run) * (1 - flight))
    thigh.scale.setScalar(scale)
    const bend = (back ? -1 : 1) * (tiger ? -1 : 1) * Math.acos(clamp(span / scale, 0.01, 1))
    const angle = -Math.atan2(dz, drop)
    thigh.rotation.x = angle - bend
    ankle.rotation.x = 2 * bend
    hoof.rotation.x = -(angle + bend) + flight * 0.51 + Math.sin(TAU * swing) * 0.43 * run
  }
}

function antlers(m: Model, shine: Model) {
  for (const d of sides) {
    const branch: V[] = [
      [d * 0.121, 0.12, -0.025],
      [d * 0.318, 0.42, -0.226],
      [d * 0.616, 0.58, -0.356],
      [d * 0.863, 0.872, -0.439],
      [d * 1.03, 1.096, -0.62],
    ]
    m.path(0xdf9c40, branch, [0.074, 0.078, 0.062, 0.043, 0], 9)
    m.path(gold, [branch[1], [d * 0.25, 0.78, -0.12], [d * 0.306, 1.12, -0.16]], [0.065, 0.039, 0])
      .path(gold, [branch[2], [d * 0.564, 0.919, -0.26], [d * 0.716, 1.25, -0.318]], [0.067, 0.049, 0])
      .path(gold, [branch[2], [d * 0.896, 0.595, -0.181], [d * 1.093, 0.805, -0.256]], [0.055, 0.035, 0])
      .path(gold, [branch[1], [d * 0.477, 0.561, 0.112], [d * 0.535, 0.78, 0.283]], [0.042, 0.032, 0])
    for (const [x, y, z] of [
      [0.322, 0.82, -0.14],
      [0.596, 1.035, -0.24],
      [0.889, 0.665, -0.208],
      [0.9, 0.96, -0.6],
      [0.49, 0.71, 0.2],
    ]) {
      shine.gem(0x62fdd6, [x * d, y, z], [0.068, 0.143, 0.044], [0, 0, d * 0.63])
      shine.gem(0xdffbaf, [(x + 0.084) * d, y + 0.044, z], [0.05, 0.128, 0.04], [0, 0, -d * 0.93])
    }
    m.rod(bronze, branch[2], [0.616 * d, 0.23, -0.356], 0.013)
    shine.gem(0x76ffce, [0.616 * d, 0.18, -0.356], [0.054, 0.128, 0.052])
  }
}

// The horse has a heavy chest, a long convex muzzle and a layered flame mane.
// The doe carries a lighter coat, swept ears, split tail and branching antlers.
function courser(back: T.Group, m: Mount): Motion {
  const deer = m.kind === 'deer'
  const coat = deer ? 0xfff4de : 0xa02719,
    mid = deer ? 0x70dabc : 0xd5421d,
    foot = deer ? 0x166854 : 0x5c1814
  const body = new Model()
    .oval(coat, [0, 0, 0], [deer ? 0.402 : 0.485, deer ? 0.384 : 0.487, 1.055], [0, 0, 0], 19)
    .oval(coat, [0, 0.02, -0.682], [deer ? 0.397 : 0.48, 0.454, 0.538], [0.16, 0, 0], 14)
    .oval(coat, [0, 0.004, 0.658], [deer ? 0.394 : 0.472, 0.477, 0.497], [0.13, 0, 0], 15)
    .oval(mid, [0, -0.003, 0.956], [0.302, 0.342, 0.19])
    .gem(bronze, [0, -0.042, 1.14], [0.173, 0.222, 0.047])
    .gem(m.light, [0, -0.03, 1.177], [0.107, 0.145, 0.032])
  for (const d of sides) {
    body.path(
      gold,
      [
        [0, -0.175, 1.126],
        [0.301 * d, -0.075, 1],
        [0.415 * d, 0.13, 0.86],
        [0.36 * d, 0.389, 0.62],
      ],
      [0.038, 0.039, 0.036, 0.03]
    )
    body.path(
      foot,
      [
        [0, 0.206, -1.162],
        [0.349 * d, 0.277, -0.888],
        [0.466 * d, 0.184, -0.681],
        [0.467 * d, 0.096, -0.29],
      ],
      [0.056, 0.058, 0.051, 0.052]
    )
    if (deer) {
      for (let k = 0; k < 5; k++) {
        const a = k * 0.573
        body.oval(
          0x1da38b,
          [d * (0.333 + 0.063 * Math.sin(a)), 0.094 + 0.117 * Math.cos(a), -0.867 + 0.092 * k],
          [0.028, 0.042, 0.051]
        )
      }
    } else {
      body
        .oval(0x511416, [d * 0.432, 0.138, 0.653], [0.102, 0.31, 0.311], [0.241, 0, 0])
        .torus(gold, [d * 0.524, 0.156, 0.654], 0.179, 0.019, [0, Math.PI / 2, 0])
        .gem(gold, [d * 0.533, 0.151, 0.657], [0.026, 0.165, 0.104])
        .gem(0xf85416, [d * 0.557, 0.151, 0.66], [0.023, 0.099, 0.061])
    }
  }
  body.mesh(back)
  const neck = new T.Group()
  neck.position.set(0, 0.126, 0.681)
  back.add(neck)
  const height = deer ? 1.13 : 1.04
  const n = new Model()
    .loft(
      coat,
      [
        [-0.15, 0.388, 0.44, 0],
        [0.231, 0.319, 0.393, 0.072],
        [0.601, 0.242, 0.314, 0.221],
        [height - 0.212, 0.195, 0.257, 0.311],
        [height + 0.032, 0.126, 0.156, 0.438],
      ],
      18
    )
    .loft(
      foot,
      [
        [0.319, 0.327, 0.394, 0.097],
        [0.465, 0.31, 0.354, 0.157],
      ],
      16
    )
    .loft(
      gold,
      [
        [0.443, 0.317, 0.36, 0.15],
        [0.477, 0.312, 0.365, 0.158],
      ],
      16
    )
  for (const d of sides) {
    n.gem(gold, [d * 0.312, 0.386, 0.154], [0.033, 0.102, 0.087]).gem(
      m.tint,
      [d * 0.343, 0.386, 0.154],
      [0.032, 0.068, 0.057]
    )
    if (deer)
      n.path(
        silk,
        [
          [d * 0.225, 0.702, 0.23],
          [d * 0.345, 0.39, -0.093],
          [d * 0.404, 0.227, -0.285],
        ],
        [0.082, 0.088, 0]
      )
  }
  n.mesh(neck)
  const head = new T.Group()
  neck.add(head)
  head.position.set(0, height, 0.457)
  const h = new Model(),
    shine = new Model(),
    nose = deer ? 0.452 : 0.571
  h.oval(coat, [0, -0.03, 0.035], [0.239, 0.283, 0.306], [0, 0, 0], 15)
    .oval(coat, [0, -0.14, 0.265], [0.191, 0.206, nose * 0.64], [0.47, 0, 0], 15)
    .oval(deer ? 0x337865 : 0x3c2733, [0, -0.285, nose], [0.16, 0.145, 0.158], [0.37, 0, 0], 12)
    .oval(deer ? 0xfffdf3 : 0x7b2718, [0, -0.333, nose - 0.112], [0.147, 0.078, 0.21], [0.234, 0, 0])
    .oval(silk, [0, 0.012, 0.275], [deer ? 0.099 : 0.068, 0.047, 0.274], [0.65, 0, 0])
    .gem(gold, [0, 0.169, 0.207], [0.104, 0.131, 0.064], [0.47, 0, 0])
  shine.gem(m.light, [0, 0.178, 0.242], [0.066, 0.094, 0.047], [0.47, 0, 0])
  for (const d of sides) {
    const ear = [-0.4, 0.06, -d * (deer ? 0.98 : 0.37)] as V
    h.oval(coat, [d * (deer ? 0.276 : 0.194), deer ? 0.179 : 0.256, -0.138], [0.083, 0.208, 0.099], ear)
      .oval(
        deer ? 0xe79c80 : ink,
        [d * (deer ? 0.274 : 0.196), deer ? 0.193 : 0.275, -0.076],
        [0.052, 0.135, 0.058],
        ear
      )
      .oval(ink, [d * 0.198, 0.028, 0.179], [0.055, 0.071, 0.089], [0, 0.318 * d, 0.25 * d])
      .oval(ink, [d * 0.095, -0.256, nose + 0.107], [0.046, 0.032, 0.027])
      .path(
        gold,
        [
          [d * 0.178, 0.19, 0.074],
          [d * 0.218, 0.132, -0.064],
          [d * 0.203, -0.129, 0.102],
          [d * 0.15, -0.187, nose - 0.05],
          [0, -0.132, nose - 0.05],
        ],
        [0.023, 0.024, 0.025, 0.022, 0.022]
      )
      .torus(gold, [d * 0.186, -0.253, nose - 0.084], 0.073, 0.018, [0, Math.PI / 2, 0])
    shine
      .oval(m.light, [d * 0.241, 0.028, 0.199], [0.024, 0.046, 0.036])
      .oval(0xffffff, [d * 0.249, 0.053, 0.215], [0.018, 0.017, 0.021])
  }
  if (deer) antlers(h, shine)
  else {
    h.rod(bronze, [0, 0.151, 0.097], [0, 0.388, 0.182], 0.091, 0.028, 9)
    shine.rod(0xffe288, [0, 0.338, 0.163], [0, 0.59, 0.275], 0.047, 0)
  }
  h.mesh(head)
  shine.mesh(head, unlit)
  const mane = new Model()
  for (let j = 0; j < 10; j++) {
    const v = j / 9,
      z = 0.431 - 0.764 * v,
      y = height + 0.112 - v * 0.854
    mane
      .path(
        j % 2 ? mid : m.tint,
        [
          [0, y - 0.09, z],
          [0, y + 0.041, z - 0.19],
          [0.041 * Math.sin(j), y + 0.183 - v * 0.36, z - 0.524],
        ],
        [0.118, 0.141, 0],
        6
      )
      .rod(j % 2 ? m.light : pearl, [0.012, y + 0.101, z - 0.153], [0, y + 0.237 - v * 0.36, z - 0.455], 0.06, 0)
  }
  const crest = mane.mesh(neck, unlit)
  const plume = new Model()
  for (let j = -3; j <= 3; j++) {
    const a = j / 3,
      k = Math.abs(a),
      size = deer ? 0.49 : 1
    const tip: V = [a * 0.34, deer ? 0.347 : 0.24 + 0.297 * Math.sin(j * 4), -(1.765 - 0.561 * k) * size]
    plume.path(
      j % 2 ? mid : m.tint,
      [[0, 0, 0], [a * 0.135, 0.092, -0.3], [a * 0.246, -0.18, -0.86 * size], [a * 0.28, -0.081, -1.23 * size], tip],
      [0.102, 0.14, 0.142, 0.09, 0]
    )
    plume.path(
      j % 2 ? silk : m.light,
      [[a * 0.151, 0.173, -0.296], [a * 0.234, -0.069, -0.85 * size], [a * 0.278, 0.003, -1.225 * size], tip],
      [0.044, 0.053, 0.042, 0]
    )
  }
  const tail = plume.mesh(back, unlit, '', [0, 0.188, -1.029])
  return (t, phase, run, air) => {
    neck.rotation.x = 0.027 * Math.sin(2.4 * t) + run * (0.17 + 0.084 * Math.sin(phase)) + 0.075 * air
    head.rotation.x = 0.08 + 0.058 * Math.sin(1.76 * t) + 0.062 * run * Math.cos(phase)
    head.rotation.y = 0.106 * Math.sin(1.93 * t) * (1 - run)
    crest.rotation.z = 0.069 * Math.sin(8 * t)
    tail.rotation.y = 0.182 * Math.sin(t * 3.6) + 0.126 * Math.sin(t * 7)
    tail.rotation.x = (deer ? -0.42 : -0.89) + run * 0.52 + air * 0.328 + 0.083 * Math.sin(6 * t)
  }
}

export class MountModel {
  root = new T.Group()
  back = new T.Group()
  readonly h: number
  readonly top: number
  private motion: Motion
  private legs: ReturnType<typeof leg>[] = []
  private gait = 0
  private run = 0
  private air = 0
  constructor(readonly m: Mount) {
    this.root.add(this.back)
    this.h = m.kind === 'tiger' ? 1.06 : m.kind === 'deer' ? 1.26 : 1.324
    this.top = m.kind === 'deer' ? 0.43 : 0.507
    saddle(this.back, this.top, m)
    const make = { horse: courser, deer: courser, tiger: snowTiger, bird: luan, dragon: longDragon }
    this.motion = make[m.kind](this.back, m)
    if (m.kind === 'bird' || m.kind === 'dragon') return
    for (const d of sides) for (const end of sides) this.legs.push(leg(this.root, m, d, end, this.h))
  }
  pose(t: number, dt: number, moving: boolean, flying: boolean) {
    const k = this.m.kind
    const approach = clamp(dt * 10)
    this.run += (Number(moving) - this.run) * approach
    this.air += (Number(flying) - this.air) * approach
    const run = this.run,
      air = this.air
    const frequency = k === 'deer' ? 3.24 : k === 'tiger' ? 2.46 : 3.09
    this.gait = (this.gait + dt * frequency * (1 - air * 0.52)) % 1
    const phase = this.gait * TAU,
      beat = k === 'deer' ? phase * 2 : phase
    const pitch = 0.074 * Math.cos(beat) * run * (1 - air) + air * 0.105
    const bob = this.legs.length
      ? 0.021 * Math.sin(t * 2.6) + 0.102 * Math.sin(beat) * run * (1 - air) + 0.093 * air * Math.sin(t * 3.43)
      : 0.136 * Math.sin(t * 3.7 - 1.2)
    this.back.position.y = this.h + bob
    this.back.rotation.x = pitch
    for (const cycle of this.legs) cycle(this.gait, run, air, bob, pitch)
    this.motion(t, phase, run, air)
  }
  get seat() {
    return this.back.position.y + this.top + 0.067
  }
}

// The stable and the overworld take turns drawing the very same rig.
export class MountRack {
  private models = new Map<Mount, MountModel>()
  current?: MountModel
  show(parent: T.Scene, m: Mount) {
    if (this.current?.m !== m) {
      this.hide()
      let model = this.models.get(m)
      if (!model) {
        model = new MountModel(m)
        this.models.set(m, model)
      }
      this.current = model
    }
    if (this.current.root.parent !== parent) parent.add(this.current.root)
    return this.current
  }
  hide() {
    this.current?.root.removeFromParent()
    this.current = undefined
  }
}

function snowTiger(back: T.Group, m: Mount): Motion {
  const fur = 0xe1f2ff,
    stripe = 0x162851,
    sky = 0x306cd1
  const body = new Model()
    .oval(fur, [0, 0, 0], [0.526, 0.49, 1.239], [0, 0, 0], 22)
    .oval(fur, [0, 0.022, 0.754], [0.56, 0.512, 0.624], [0, 0, 0], 18)
    .oval(fur, [0, -0.032, -0.761], [0.52, 0.477, 0.582], [0, 0, 0], 16)
  const head = new T.Group()
  back.add(head)
  head.position.set(0, 0.329, 1.223)
  const face = new Model(),
    shine = new Model()
  face
    .oval(fur, [0, 0, 0], [0.493, 0.43, 0.487], [0, 0, 0], 20)
    .oval(0x421933, [0, -0.224, 0.303], [0.26, 0.121, 0.198])
    .oval(silk, [0, -0.306, 0.349], [0.242, 0.095, 0.175])
    .oval(fur, [0, 0.015, 0.382], [0.146, 0.212, 0.128])
    .gem(0x212142, [0, -0.047, 0.569], [0.119, 0.066, 0.074])
  for (const d of sides) {
    // Stripes wrap over the shoulder and taper into the flank.
    for (const z of [-1.08, -0.827, -0.599, 0.532, 0.766, 1.019]) {
      const y = z > 0 ? 0.025 : -0.035
      const width = z > 0 ? 0.561 : 0.52
      const path: V[] = []
      for (let j = 0; j < 6; j++) {
        const a = j * 0.404
        const u = z + (j === 4 ? 0.063 : j === 2 ? -0.049 : 0)
        const w = Math.sqrt(1 - Math.pow((u - (z > 0 ? 0.754 : -0.761)) / (z > 0 ? 0.624 : 0.582), 2)) + 0.015
        path.push([d * w * width * Math.sin(a), y + w * (z > 0 ? 0.516 : 0.482) * Math.cos(a), u])
      }
      body.path(stripe, path, [0.064, 0.078, 0.074, 0.056, 0.032, 0.002])
    }
    body
      .oval(sky, [d * 0.498, 0.211, 0.74], [0.126, 0.271, 0.427], [0.125, 0, 0.08 * d])
      .path(
        gold,
        [
          [d * 0.6, 0.33, 0.507],
          [d * 0.63, 0.148, 0.83],
          [d * 0.56, 0.095, 1.07],
        ],
        [0.026, 0.041, 0.021]
      )
      .gem(m.light, [d * 0.608, 0.244, 0.8], [0.081, 0.122, 0.222], [0.11, 0.14, 0])
    face
      .oval(stripe, [d * 0.336, 0.312, -0.074], [0.154, 0.185, 0.094], [0.19, 0, -d * 0.51])
      .oval(0xc698b4, [d * 0.336, 0.323, -0.011], [0.101, 0.123, 0.061], [0.19, 0, -d * 0.51])
      .oval(stripe, [d * 0.228, 0.084, 0.39], [0.157, 0.079, 0.068], [-0.12, d * 0.45, 0.326 * d])
      .oval(silk, [d * 0.134, -0.121, 0.429], [0.164, 0.121, 0.139])
      .rod(pearl, [d * 0.182, -0.152, 0.481], [d * 0.167, -0.447, 0.532], 0.067, 0.011, 10)
      .path(
        stripe,
        [
          [d * 0.073, 0.183, 0.381],
          [d * 0.246, 0.178, 0.338],
          [d * 0.401, 0.24, 0.092],
        ],
        [0.006, 0.048, 0.004]
      )
      .path(
        stripe,
        [
          [d * 0.37, 0.109, 0.34],
          [d * 0.492, 0.04, 0.115],
          [d * 0.48, -0.036, -0.161],
        ],
        [0.017, 0.057, 0]
      )
    shine
      .oval(0x79ebff, [d * 0.225, 0.08, 0.441], [0.088, 0.048, 0.037], [0, d * 0.442, 0.326 * d])
      .gem(0x082a4b, [d * 0.224, 0.084, 0.477], [0.017, 0.048, 0.011])
    for (let k = 0; k < 4; k++) {
      const a = k * 0.444
      face.rod(
        k === 2 ? sky : fur,
        [d * 0.336, 0.11 - 0.36 * Math.sin(a), 0.048],
        [d * (0.722 - 0.19 * Math.sin(a)), 0.229 - 0.684 * Math.sin(a), -0.29],
        0.143,
        0,
        5
      )
      face.rod(
        k % 2 ? stripe : sky,
        [d * 0.322, 0.16 - 0.312 * Math.sin(a), 0.218],
        [d * 0.601, 0.212 - 0.533 * Math.sin(a), -0.132],
        0.066,
        0,
        5
      )
    }
    for (let i = 0; i < 3; i++)
      face.rod(
        silk,
        [d * 0.146, -0.101 - i * 0.04, 0.52],
        [d * (0.62 - 0.033 * i), -0.056 - i * 0.094, 0.551 - i * 0.042],
        0.012,
        0,
        4
      )
  }
  for (const y of [0.214, 0.29, 0.363]) {
    const z = Math.sqrt(1 - (y / 0.438) ** 2) * 0.485
    face.path(
      stripe,
      [
        [-0.169, y, z - 0.061],
        [0, y, z],
        [0.169, y, z - 0.061],
      ],
      [0.011, 0.038, 0.011]
    )
  }
  face.rod(stripe, [0, 0.154, 0.445], [0, 0.445, 0.038], 0.037, 0.035)
  shine.gem(m.light, [0, 0.302, 0.379], [0.052, 0.095, 0.065], [0.6, 0, 0])
  body.mesh(back)
  face.mesh(head)
  shine.mesh(head, unlit)
  const tail: T.Mesh[] = []
  let next: T.Object3D = back
  for (let i = 0; i < 7; i++) {
    const segment = new Model()
      .rod(fur, [0, 0, 0.024], [0, 0, -0.286], 0.084, 0.076)
      .rod(stripe, [0, 0, -0.149], [0, 0, -0.229], 0.086, 0.082)
    if (i === 6) segment.gem(m.light, [0, 0, -0.33], [0.106, 0.115, 0.291])
    const part = segment.mesh(next, lit, '', [0, i ? 0 : 0.12, i ? -0.25 : -1.169])
    tail.push(part)
    next = part
  }
  return (t, phase, run, air) => {
    head.rotation.x = 0.023 * Math.sin(t * 3) + 0.12 * run * Math.cos(phase)
    head.rotation.y = 0.167 * Math.sin(1.73 * t) * (1 - run)
    tail.forEach((link, i) => {
      link.rotation.y = 0.184 * Math.sin(t * 4.72 - i * 0.63)
      link.rotation.x = (i === 0 ? -0.622 : 0.229) * (1 - 0.8 * run) + 0.11 * Math.cos(t * 3 - i * 0.521) + 0.03 * air
    })
  }
}

function luan(back: T.Group, m: Mount): Motion {
  const cyan = 0x18c8cb,
    azure = 0x116eb7,
    jade = 0x055162
  const body = new Model()
    .oval(cyan, [0, 0, 0], [0.536, 0.505, 1.192], [0.142, 0, 0], 21)
    .oval(silk, [0, -0.098, 0.241], [0.506, 0.465, 0.774], [0.06, 0, 0], 16)
    .oval(jade, [0, 0.084, 0.636], [0.451, 0.43, 0.581], [0.26, 0, 0], 17)
  const neck = new T.Group()
  neck.position.set(0, 0.053, 0.713)
  back.add(neck)
  const n = new Model()
    .loft(
      cyan,
      [
        [-0.19, 0.395, 0.342],
        [0.162, 0.339, 0.357, 0.144],
        [0.54, 0.221, 0.234, 0.351],
        [0.774, 0.192, 0.228, 0.35],
        [1, 0.177, 0.186, 0.501],
      ],
      18
    )
    .oval(0x74fdeb, [0, 1.022, 0.607], [0.253, 0.251, 0.396], [0.1, 0, 0], 15)
    .rod(gold, [0, 0.979, 0.805], [0, 0.889, 1.273], 0.151, 0.037, 10)
    .rod(0xffda91, [0, 0.89, 1.235], [0, 0.816, 1.266], 0.047, 0)
    .gem(gold, [0, 0.415, 0.744], [0.181, 0.231, 0.088], [0.35, 0, 0])
    .gem(m.light, [0, 0.433, 0.796], [0.127, 0.157, 0.061], [0.35, 0, 0])
    .gem(gold, [0, 1.286, 0.513], [0.083, 0.316, 0.12], [-0.65, 0, 0])
  const wings: T.Mesh[] = [],
    tips: T.Mesh[] = [],
    tails: T.Mesh[] = []
  for (const d of sides) {
    n.oval(jade, [d * 0.217, 1.047, 0.716], [0.065, 0.093, 0.174], [0.28, 0.147 * d, 0])
      .oval(gold, [d * 0.254, 1.069, 0.773], [0.049, 0.054, 0.064])
      .oval(ink, [d * 0.29, 1.07, 0.781], [0.025, 0.045, 0.047])
      .path(
        gold,
        [
          [d * 0.013, 0.368, 0.779],
          [d * 0.264, 0.396, 0.483],
          [d * 0.308, 0.412, 0.192],
        ],
        [0.038, 0.039, 0.022]
      )
    for (let i = 0; i < 4; i++)
      n.path(
        i === 2 ? gold : i ? azure : cyan,
        [
          [d * 0.148, 1.163, 0.581],
          [d * (0.209 + 0.04 * i), 1.384 - 0.071 * i, 0.375],
          [d * (0.444 + 0.047 * i), 1.696 - i * 0.123, -0.023 - i * 0.107],
        ],
        [0.086, 0.071, 0]
      )
    body.path(
      bronze,
      [
        [d * 0.165, -0.325, 0.019],
        [d * 0.245, -0.6, -0.252],
        [d * 0.197, -0.695, -0.75],
      ],
      [0.083, 0.06, 0.052]
    )
    for (let j = -1; j <= 1; j++)
      body.rod(gold, [d * 0.196, -0.689, -0.717], [d * 0.201 + 0.075 * j, -0.744, -0.997], 0.045, 0)
    const wing = new Model(),
      tip = new Model()
    // Primary and secondary remiges open at different rates on the upstroke.
    wing.path(
      gold,
      [
        [0, 0, 0.168],
        [d * 0.52, 0.137, 0.356],
        [d * 1.142, 0.237, 0.483],
      ],
      [0.155, 0.128, 0.04]
    )
    for (let i = 0; i < 10; i++) {
      const u = i / 9
      feather(
        wing,
        [d * (0.07 + u * 0.86), 0.032 + 0.2 * u, 0.17 + 0.24 * u],
        [d * (0.389 + u * 1.874), -0.14 + 0.26 * u, -1.547 + 0.472 * u],
        0.224,
        azure,
        i % 2 ? jade : 0x1e9bbe
      )
      feather(
        wing,
        [d * 0.237 * u, 0.16, 0.071],
        [d * (0.54 + u * 1.117), 0.146 + 0.223 * u, -1.002 + 0.977 * u],
        0.19,
        cyan,
        i % 2 ? 0x9bffe5 : 0x37daca
      )
      const x = 1.96 - 0.67 * u,
        z = 0.521 - 2.252 * u
      feather(
        tip,
        [d * 0.107, 0.052, 0.012 - 0.54 * u],
        [x * d, 0.37 - 0.374 * u, z],
        0.245,
        i % 2 ? azure : jade,
        cyan
      )
      feather(
        tip,
        [0, 0.105, -0.269 * u],
        [x * d * 0.761, 0.429 - 0.353 * u, z * 0.712],
        0.213,
        0x73f9df,
        i % 2 ? pearl : 0x92edfc
      )
      feather(tip, [0, 0.152, 0], [x * d * 0.529, 0.369 - 0.223 * u, z * 0.426], 0.157, jade, 0x18bcaf)
    }
    const inner = wing.mesh(back, lit, '', [d * 0.38, 0.123, 0.28])
    wings.push(inner)
    tips.push(tip.mesh(inner, lit, '', [d * 1.058, 0.212, 0.29]))
  }
  body.mesh(back)
  n.mesh(neck)
  for (let i = -3; i <= 3; i++) {
    const u = i / 3,
      l = 2.79 - 0.94 * Math.abs(u),
      plume = new Model()
    const end: V = [u * 1.25, 0, -l]
    feather(plume, [0, 0, 0], end, 0.243, i % 2 ? jade : azure, cyan)
    plume
      .oval(gold, [end[0] * 0.79, 0.046, -l * 0.79], [0.143, 0.026, 0.298], [0, -0.424 * u, 0])
      .oval(0x0058ad, [end[0] * 0.79, 0.069, -l * 0.79], [0.113, 0.018, 0.242], [0, -0.424 * u, 0])
      .gem(m.light, [end[0] * 0.79, 0.091, -l * 0.79], [0.071, 0.034, 0.15], [0, -0.424 * u, 0])
    tails.push(plume.mesh(back, lit, '', [u * 0.298, -0.076, -0.827]))
  }
  return (t, phase, run, air) => {
    const spread = 0.56 * run + 0.44 * air
    const flap = t * 3.7 + Math.sin(phase) * 0.123 * run
    wings.forEach((l, i) => {
      const d = sides[i]
      l.rotation.y = d * (0.88 * (1 - spread) + 0.076 * Math.sin(flap))
      l.rotation.z = d * (0.37 + (0.164 + 0.427 * spread) * Math.sin(flap))
      tips[i].rotation.z = d * (-0.063 + Math.sin(flap - 1.14) * (0.23 + 0.386 * spread))
    })
    tails.forEach((l, i) => {
      l.rotation.x = -0.303 + 0.325 * spread + 0.13 * Math.sin(t * 3.5 + 0.63 * i)
      l.rotation.y = 0.126 * Math.cos(t * 3.14 + i * 0.32)
    })
    neck.rotation.x = 0.23 * spread + 0.058 * Math.cos(t * 3.7)
    neck.rotation.y = 0.159 * Math.sin(2 * t) * (1 - run)
  }
}

function longDragon(back: T.Group, m: Mount): Motion {
  const violet = 0x6735ad,
    scales = 0x423087
  const { m: mask, eyes } = dragonHead(scales, m.light)
  const head = new T.Group()
  back.add(head)
  for (const d of sides) {
    // Extra swept horns and a double mane frame the rider from above.
    mask
      .path(
        gold,
        [
          [d * 0.184, 0.16, 0],
          [d * 0.57, 0.47, -0.255],
          [d * 0.97, 0.596, -0.377],
          [d * 1.093, 0.885, -0.711],
        ],
        [0.097, 0.092, 0.053, 0]
      )
      .rod(gold, [d * 0.816, 0.55, -0.315], [d * 1.092, 0.98, -0.354], 0.055, 0)
    for (let i = 0; i < 5; i++) {
      const y = 0.382 - i * 0.158,
        x = 0.352 + 0.116 * Math.sin(i * 0.793)
      mask.rod(
        i % 2 ? 0xd0a7ff : violet,
        [d * 0.319, y * 0.63, 0.017],
        [d * (x + 0.56), y * 1.45, -0.691],
        0.177,
        0,
        6
      )
      eyes.rod(i % 2 ? 0xfaabff : m.tint, [d * x, y, 0], [d * (x + 0.599), y * 1.411, -0.63], 0.071, 0, 5)
    }
    eyes.path(
      m.light,
      [
        [d * 0.16, 0.102, 0.732],
        [d * 0.437, 0.377, 1.04],
        [d * 0.924, 0.451, 0.972],
        [d * 1.246, 0.657, 0.086],
      ],
      [0.03, 0.024, 0.016, 0]
    )
  }
  mask.mesh(head)
  eyes.mesh(head, unlit)
  head.scale.setScalar(1.133)
  new Model()
    .oval(scales, [0, -0.013, 0], [0.479, 0.459, 0.836], [0, 0, 0], 16)
    .torus(gold, [0, 0, 0.362], 0.436, 0.047)
    .torus(gold, [0, 0, -0.362], 0.436, 0.047)
    .mesh(back)
  const spine: T.Mesh[] = []
  for (let i = -10; i <= 4; i++) {
    if (!i) continue
    const size = 1.192 * Math.min(1, 1.235 + i * 0.099)
    const link = scaledLink(i % 2 ? scales : violet, gold, i === 2 || i === -3)
    if (i === -10) {
      for (let d = -2; d <= 2; d++)
        link.path(
          d % 2 ? m.tint : pearl,
          [
            [0, 0, 0],
            [d * 0.57, 0.348, -0.829],
            [d * 0.885, 1.048, -2.751 + Math.abs(d) * 0.689],
          ],
          [0.532, 0.464, 0]
        )
    }
    const bone = link.mesh(back)
    bone.scale.set(size, size, size)
    spine.push(bone)
  }
  return (t, _, run, air) => {
    const wave = t * 3.27
    for (let i = 1; i <= 4; i++) {
      const bone = spine[9 + i]
      bone.position.set(
        i * 0.043 * Math.sin(wave - 0.32 * i),
        i * (0.147 + 0.078 * Math.sin(wave - 0.323 * i)),
        i * 0.431
      )
      bone.rotation.x = -0.342 + 0.113 * Math.sin(wave - 0.323 * i)
    }
    // Integrate the tangent starting at the saddle, keeping every tapered link connected.
    let x = 0,
      y = 0,
      z = -0.068
    for (let i = 1; i <= 10; i++) {
      const bone = spine[10 - i],
        a = wave - i * 0.637
      const yaw = (0.237 + i * 0.075) * Math.sin(a),
        pitch = -0.086 + 0.339 * Math.cos(a)
      const step = bone.scale.z * (0.49 + 0.044 * air)
      x -= Math.sin(yaw) * Math.cos(pitch) * step
      y += Math.sin(pitch) * step
      z -= Math.cos(yaw) * Math.cos(pitch) * step
      bone.position.set(x, y, z)
      bone.rotation.set(pitch, yaw, 0.147 * Math.sin(a), 'YXZ')
    }
    head.position.copy(spine[13].position)
    head.position.z += 0.453
    head.position.y += 0.137 - run * 0.19
    head.rotation.set(0.119 + 0.112 * Math.cos(wave - 0.56), 0.194 * Math.sin(wave - 0.97), -0.102 * Math.sin(wave))
  }
}
