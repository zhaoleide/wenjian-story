import * as T from 'three'
import { Model, blade, dark, gold, jade, lit, red, silk, unlit, type V } from './geometry'
import { swingAt } from './swing'
import { clamp } from './common'
import type { Finish } from './regalia'
import { Relics } from './relics'
const palm = new T.Vector3(0, -0.83, 0.13).normalize(),
  bladeAxis = new T.Vector3(0, 1, 0)
const hair = 0x15162b,
  blue = 0x19527d,
  skin = 0xf6c79a,
  hem = 0xa0dcdf
// Shared sockets used by the world, mount gallery and equipment effects.
// The two characters have independent meshes and very different joint hierarchies.
export interface PlayerModel {
  root: T.Group
  body: T.Group
  arms: T.Object3D[]
  skirt?: T.Mesh
  waist?: T.Group
  seated: { visible: boolean }
  hand: T.Group
  sword: T.Mesh
  halo: T.Mesh[]
  relics: Relics
  readonly height: number
  dye(s: Finish | null): void
  presentBlade?(t: number): void
  wardrobeFrame?(
    moving: boolean,
    striking: boolean,
    close: boolean
  ): { width: number; top: number; low: number; rise: number }
  pose(
    t: number,
    walking: boolean,
    attack: number,
    combo: number,
    dashing: boolean,
    casting: number,
    art: number,
    contact: boolean,
    flying?: boolean,
    distance?: number
  ): void
  sit(t: number, seat: number, moving: boolean, air: boolean): void
}

export class Swordsman implements PlayerModel {
  get height() {
    return this.body.position.y
  }
  root = new T.Group()
  body = new T.Group()
  arms: T.Mesh[] = []
  legs: T.Mesh[] = []
  stream: T.Mesh[] = []
  seated: T.Mesh
  skirt: T.Mesh
  mane: T.Mesh
  hand: T.Group
  sword: T.Mesh
  halo: T.Mesh[] = []
  relics: Relics
  fabric: { attr: T.BufferAttribute; indices: number[][] }[] = []
  constructor() {
    const b = this.body
    this.root.add(b)
    b.position.y = 1.07
    const m = new Model()
    m.loft(
      silk,
      [
        [-0.13, 0.245, 0.16],
        [0.12, 0.189, 0.146],
        [0.39, 0.32, 0.187],
        [0.53, 0.375, 0.174],
        [0.61, 0.094, 0.102],
      ],
      18,
      0.027
    )
      .oval(skin, [0, 0.602, 0], [0.111, 0.14, 0.109])
      .oval(skin, [0, 0.849, 0.021], [0.213, 0.275, 0.22], [0, 0, 0], 16)
      .oval(hair, [0, 0.922, -0.038], [0.241, 0.257, 0.251], [0, 0, 0], 18)
      .oval(hair, [0, 1.17, -0.108], [0.12, 0.165, 0.125])
      .rod(gold, [0, 1.087, -0.07], [0, 1.167, -0.079], 0.131, 0.127)
      .rod(gold, [-0.234, 1.18, -0.04], [0.237, 1.194, -0.11], 0.022, 0.015)
      .gem(gold, [0, 1.133, 0.079], [0.087, 0.165, 0.038])
      .gem(jade, [0, 1.13, 0.112], [0.043, 0.092, 0.02])
      .loft(blue, [
        [0.064, 0.221, 0.172],
        [0.126, 0.203, 0.166],
        [0.219, 0.253, 0.179],
      ])
      .loft(gold, [
        [0.126, 0.216, 0.175],
        [0.147, 0.219, 0.18],
      ])
      .gem(gold, [0, 0.145, 0.194], [0.09, 0.105, 0.046])
      .gem(jade, [0, 0.145, 0.228], [0.054, 0.067, 0.035])
      .torus(gold, [0, 0.36, -0.186], 0.108, 0.015)
      .gem(jade, [0, 0.36, -0.193], [0.05, 0.099, 0.02])
    for (const s of [-1, 1]) {
      m.rod(blue, [s * 0.138, 0.61, 0.068], [-s * 0.097, 0.24, 0.16], 0.045, 0.022)
        .rod(gold, [s * 0.162, 0.61, 0.077], [-s * 0.07, 0.25, 0.183], 0.015, 0.009)
        .oval(blue, [s * 0.302, 0.529, 0], [0.167, 0.107, 0.19], [0, 0, -s * 0.33])
        .gem(gold, [s * 0.33, 0.576, 0.016], [0.16, 0.057, 0.23], [0.18, 0, -s * 0.33])
        .oval(hair, [s * 0.128, 1.013, 0.137], [0.123, 0.082, 0.089], [0, 0, s * 0.58])
        .path(
          hair,
          [
            [s * 0.158, 1.035, 0.129],
            [s * 0.2, 0.824, 0.137],
            [s * 0.216, 0.515, 0.153],
          ],
          [0.071, 0.044, 0]
        )
        .rod(hair, [s * 0.046, 0.846, 0.228], [s * 0.132, 0.877, 0.196], 0.011, 0.012)
        .oval(hair, [s * 0.089, 0.814, 0.222], [0.034, 0.018, 0.014])
        .gem(gold, [s * 0.216, 0.732, 0.049], [0.022, 0.089, 0.029])
      const leg = new Model()
        .rod(blue, [0, 0.042, 0], [0, -0.64, 0], 0.134, 0.094)
        .rod(dark, [0, -0.58, 0], [0, -0.98, 0], 0.118, 0.081)
        .rod(gold, [0, -0.63, 0], [0, -0.66, 0], 0.119)
        .oval(dark, [0, -0.956, 0.064], [0.103, 0.081, 0.19])
        .gem(gold, [0, -0.949, 0.143], [0.092, 0.042, 0.148])
      this.legs.push(leg.mesh(b, lit, '', [s * 0.146, 0, s * 0.062]))
      const arm = new Model()
        .loft(
          silk,
          [
            [-0.61, 0.163, 0.219, -0.027],
            [-0.32, 0.114, 0.146],
            [0.005, 0.154, 0.14],
            [0.062, 0.071, 0.059],
          ],
          14,
          0.042
        )
        .loft(blue, [
          [-0.64, 0.17, 0.222, -0.027],
          [-0.561, 0.166, 0.21, -0.027],
        ])
        .loft(gold, [
          [-0.582, 0.17, 0.223, -0.027],
          [-0.56, 0.169, 0.22, -0.027],
        ])
        .rod(dark, [0, -0.49, 0], [0, -0.77, 0.111], 0.089, 0.075)
        .rod(gold, [0, -0.717, 0.09], [0, -0.75, 0.104], 0.082)
        .oval(skin, [0, -0.823, 0.128], [0.083, 0.109, 0.08])
      this.arms.push(arm.mesh(b, lit, '', [s * 0.316, 0.466, 0]))
      const ribbon = new Model().loft(
        s === 1 ? red : 0xe04628,
        [
          [-0.685, 0.0001, 0.003, -0.88, s * 0.37],
          [-0.467, 0.051, 0.014, -0.79, s * 0.234],
          [-0.26, 0.046, 0.01, -0.54, s * 0.228],
          [0, 0.038, 0.012, 0, 0],
        ],
        6
      )
      this.stream.push(ribbon.mesh(b, lit, '', [0, 1.113, -0.18]))
    }
    m.mesh(b)
    const lower = new Model()
      .loft(
        blue,
        [
          [-0.827, 0.45, 0.475, -0.19],
          [-0.6, 0.386, 0.373, -0.129],
          [0.13, 0.223, 0.163],
        ],
        20,
        0.06
      )
      .loft(
        gold,
        [
          [-0.826, 0.46, 0.48, -0.19],
          [-0.789, 0.457, 0.48, -0.19],
        ],
        20,
        0.058
      )
      .loft(
        hem,
        [
          [-0.742, 0.51, 0.56, -0.211],
          [-0.67, 0.471, 0.511, -0.17],
        ],
        24,
        0.06
      )
      .loft(
        silk,
        [
          [-0.68, 0.488, 0.54, -0.19],
          [-0.22, 0.37, 0.32, -0.14],
          [0.095, 0.235, 0.177],
        ],
        24,
        0.06
      )
    for (const s of [-1, 1]) {
      lower.tri(blue, [0, 0.104, 0.184], [s * 0.091, -0.776, 0.35], [s * 0.19, -0.66, 0.335])
      lower.tri(gold, [0, 0.104, 0.185], [s * 0.183, -0.68, 0.357], [s * 0.23, -0.678, 0.346])
      lower.tri(blue, [0, 0.08, -0.194], [s * 0.11, -0.94, -0.93], [s * 0.32, -0.67, -0.751])
      lower.tri(gold, [0, 0.093, -0.2], [s * 0.294, -0.71, -0.79], [s * 0.328, -0.68, -0.77])
    }
    this.skirt = lower.mesh(b)
    const riding = new Model()
    for (const d of [-1, 1]) {
      const hip: V = [d * 0.137, 0.012, 0],
        knee: V = [d * 0.487, -0.224, 0.324],
        boot: V = [d * 0.58, -0.714, 0.116]
      riding
        .rod(blue, hip, knee, 0.17, 0.132)
        .oval(blue, knee, [0.131, 0.133, 0.137])
        .rod(dark, knee, boot, 0.123, 0.087)
        .rod(gold, [d * 0.51, -0.319, 0.284], [d * 0.52, -0.358, 0.269], 0.129, 0.128)
        .oval(dark, [d * 0.58, -0.715, 0.186], [0.111, 0.106, 0.186])
        .gem(gold, [d * 0.584, -0.68, 0.293], [0.104, 0.064, 0.128])
      for (let j = 0; j < 3; j++) {
        const x = d * (0.502 + j * 0.016),
          z = 0.162 - j * 0.136
        riding
          .tri(silk, hip, [x, -0.362, z], [d * 0.526, -0.39, -0.681])
          .tri(silk, hip, [d * 0.526, -0.39, -0.681], [d * 0.192, -0.064, -0.599])
          .rod(j === 0 ? gold : blue, [x, -0.362, z], [d * 0.526, -0.39, -0.681], 0.024, 0.013)
      }
    }
    this.seated = riding.mesh(b)
    this.seated.visible = false
    this.mane = new Model()
      .loft(
        hair,
        [
          [-1.16, 0.008, 0.004, -0.594, 0.114],
          [-0.923, 0.127, 0.058, -0.538, 0.05],
          [-0.68, 0.127, 0.099, -0.39, -0.055],
          [-0.38, 0.166, 0.082, -0.285],
          [0, 0.123, 0.088, 0],
        ],
        13,
        0.095
      )
      .loft(
        0x302c45,
        [
          [-0.934, 0.005, 0.01, -0.479, -0.13],
          [-0.666, 0.056, 0.058, -0.354, -0.129],
          [-0.36, 0.072, 0.069, -0.237, -0.086],
          [0, 0.058, 0.066],
        ],
        9
      )
      .mesh(b, lit, '', [0, 1.071, -0.19])
    // Remember fabric and trim vertices. Skin and hair keep their original colours.
    const dye = [blue, silk, hem, red, 0xe04628, gold]
    b.traverse(node => {
      if (!(node instanceof T.Mesh)) return
      const attr = node.geometry.getAttribute('color') as T.BufferAttribute
      const col = new T.Color(),
        indices: number[][] = dye.map(() => [])
      for (let i = 0; i < attr.count; i++) {
        const k = dye.indexOf(col.fromBufferAttribute(attr, i).getHex())
        if (k >= 0) indices[k].push(i)
      }
      if (indices.some(a => a.length)) this.fabric.push({ attr, indices })
    })
    this.hand = new T.Group()
    this.arms[0].add(this.hand)
    this.hand.position.set(0, -0.83, 0.13)
    this.sword = blade().mesh(this.hand, unlit)
    this.sword.position.set(0, 0.27, 0)
    this.relics = new Relics(this)
  }
  dye(s: Finish | null) {
    const shades = (s ? [s.ink, s.silk, s.glow, s.gem, s.glow, s.trim] : [blue, silk, hem, red, 0xe04628, gold]).map(
      v => new T.Color(v)
    )
    for (const { attr, indices } of this.fabric) {
      indices.forEach((list, k) => {
        const { r, g, b } = shades[k]
        for (const i of list) attr.setXYZ(i, r, g, b)
      })
      attr.needsUpdate = true
    }
  }
  presentBlade(t: number) {
    // Rest the sword below the spread of the wings when inspecting an outfit.
    const arm = this.arms[0]
    const dir = new T.Vector3(-1, 0.043 * Math.sin(t * 2.8) - 0.09, 0.185).normalize()
    dir.applyQuaternion(this.body.quaternion.clone().multiply(arm.quaternion).invert())
    this.hand.quaternion.setFromUnitVectors(bladeAxis, dir)
    this.hand.rotateY(0.27)
  }
  followBlade(age: number, combo: number, contact: boolean) {
    const move = swingAt(combo, age, contact)
    const theta = move.theta(move.crest)
    const fade = 1 - T.MathUtils.smoothstep(age, 0.165, 0.32)
    const grip = contact ? fade : fade * T.MathUtils.smoothstep(age, 0, 0.037)
    const arm = this.arms[0]
    // Aim from the actual shoulder and wrist in the actor's local coordinates.
    const desired = new T.Vector3(Math.sin(theta) * 2.87, move.height - this.body.position.y, Math.cos(theta) * 2.87)
    const shoulder = arm.position.clone().applyQuaternion(this.body.quaternion)
    const reach = desired.clone().sub(shoulder).normalize()
    const bodySpace = this.body.quaternion.clone().invert()
    const q = new T.Quaternion().setFromUnitVectors(palm, reach.clone().applyQuaternion(bodySpace))
    arm.quaternion.slerp(q, grip)
    const wrist = arm.position.clone().add(this.hand.position.clone().applyQuaternion(arm.quaternion))
    const tip = desired
      .applyQuaternion(bodySpace)
      .sub(wrist)
      .normalize()
      .applyQuaternion(arm.quaternion.clone().invert())
    this.hand.quaternion.slerp(q.setFromUnitVectors(bladeAxis, tip), grip)
    // During recovery the relaxed arm can sweep the glowing point below the floor.
    // Correct wrist pitch only, preserving both the hand position and the strike trajectory.
    const joint = this.body.quaternion.clone().multiply(arm.quaternion)
    const dir = bladeAxis.clone().applyQuaternion(this.hand.quaternion).applyQuaternion(joint)
    const y = wrist.applyQuaternion(this.body.quaternion).y + this.body.position.y
    const floor = (0.125 - y) / 2.27
    if (dir.y < floor) {
      const next = dir
        .clone()
        .setY(0)
        .normalize()
        .multiplyScalar(Math.sqrt(Math.max(0, 1 - floor * floor)))
        .setY(floor)
      joint.invert()
      this.hand.quaternion.premultiply(q.setFromUnitVectors(dir.applyQuaternion(joint), next.applyQuaternion(joint)))
    }
  }
  sit(t: number, seat: number, moving: boolean, air: boolean) {
    this.skirt.visible = false
    this.seated.visible = true
    this.hand.visible = false
    this.body.position.y = seat
    const lean = (moving ? 0.195 : 0.032) + (air ? 0.095 : 0)
    this.body.rotation.set(lean + 0.021 * Math.sin(3 * t), 0, 0)
    this.mane.rotation.x = 0.19 + lean * 1.5 + Math.sin(t * 4) * 0.078
    this.relics.pose(t, moving, true, air, 0)
    for (const halo of this.halo) halo.visible = false
    for (let i = 0; i < 2; i++) {
      this.legs[i].visible = false
      this.arms[i].rotation.set(-0.91 - lean, 0.032, (i ? 1 : -1) * 0.05)
      this.stream[i].rotation.set(
        0.357 + lean * 0.517 + Math.sin(t * 8 + i) * 0.096,
        0.17 * Math.sin(4 * t + i),
        (i ? 1 : -1) * 0.23
      )
    }
  }
  pose(
    t: number,
    walking: boolean,
    attack: number,
    combo: number,
    dashing: boolean,
    casting: number,
    art: number,
    contact: boolean,
    flying = false
  ) {
    this.skirt.visible = true
    this.seated.visible = false
    for (const leg of this.legs) leg.visible = true
    const run = walking ? 1 : 0,
      w = t * 13,
      step = Math.sin(w) * run,
      breath = Math.sin(t * 2.8)
    const phase = 1 - clamp(attack / 0.32)
    const heavy = combo === 2
    // Fast stroke and a longer recovery. Each follow-through starts from the other shoulder.
    const swing = Math.sin(Math.PI * phase ** (heavy ? 0.65 : 0.58)) * (heavy ? 1.21 : 1)
    const sweep = combo % 2 === 1 ? 1 : -1
    const cast = Math.sin(Math.PI * (1 - clamp(casting / 0.45)) ** 0.68) * (dashing ? 0 : 1)
    const high = art === 5 || art === 15 || art === 2 || art === 11 || art === 17 || art === 22 ? cast : 0
    const sweepCast = art === 13 || art === 8 || art === 12 || art === 16 || art === 19 ? cast : 0
    const thrust = art === 1 || art === 14 || art === 3 || art === 10 || art === 18 || art === 21 ? cast : 0
    const brace = art === 9 || art === 4 || art === 20 ? cast : 0
    this.body.position.y =
      1.079 +
      Math.sin(w * 2) * 0.047 * run +
      breath * 0.016 -
      0.124 * swing -
      0.23 * brace -
      0.12 * thrust +
      0.12 * high
    this.body.rotation.set(
      0.17 * run + 0.38 * Number(dashing) + 0.12 * swing + 0.27 * thrust - 0.25 * high + 0.16 * brace,
      -0.13 + 0.112 * step + sweep * swing * 1.12 + 1.13 * sweepCast - 0.37 * thrust,
      -step * 0.049 + 0.14 * high + 0.15 * sweepCast
    )
    this.skirt.rotation.x = 0.08 + 0.38 * run + 0.073 * Math.sin(t * 4) + 0.14 * swing
    this.mane.rotation.x = 0.07 + run * 0.38 + 0.097 * Math.sin(t * 3.3) + 0.23 * swing
    this.mane.rotation.z = Math.sin(t * 3.05) * 0.123 + 0.27 * swing
    this.arms[0].rotation.set(
      -0.31 + 0.23 * step - 1.3 * swing - 1.65 * high - 1.35 * thrust - 1.3 * sweepCast - 0.74 * brace,
      1.19 * swing * sweep + 0.9 * sweepCast - 0.54 * brace,
      -0.47 - 0.19 * run - 0.7 * swing - 0.64 * high - 0.25 * thrust - 0.81 * brace
    )
    this.arms[1].rotation.set(-0.25 - 0.31 * step - 1.63 * cast, 0, 0.31 + 0.088 * breath + 0.9 * cast + swing * 0.71)
    this.hand.rotation.set(
      1.45 + 0.36 * run - 0.62 * high + 0.32 * thrust,
      0,
      1.14 + 0.15 * breath - 0.6 * swing - 0.87 * high - 0.84 * thrust
    )
    if (attack > 0 && !dashing) this.followBlade(0.32 - attack, combo, contact)
    for (let i = 0; i < 2; i++) {
      const sign = i === 0 ? -1 : 1
      this.legs[i].rotation.set(
        step * 0.67 * sign - 0.12 * sign - 0.14 * run,
        0,
        sign * (0.093 + swing * 0.17 + 0.25 * brace + 0.17 * thrust)
      )
      this.stream[i].rotation.set(
        0.22 + run * 0.42 + cast * 0.71 + swing * 0.34 + Math.sin(t * 6 + i) * 0.113,
        0.31 * Math.sin(t * 3 + i),
        sign * 0.22
      )
    }
    if (flying) {
      this.body.rotation.set(0.27, -0.14, 0)
      this.skirt.rotation.x = 0.53
      this.mane.rotation.x = 0.62
      for (let i = 0; i < 2; i++) {
        const d = i ? 1 : -1
        this.arms[i].rotation.set(0.37, 0, d * 0.93)
        this.legs[i].rotation.set(0.15 * d, 0, d * 0.083)
        this.stream[i].rotation.x = 1.12 + Math.sin(t * 9 + i) * 0.13
      }
    }
    this.relics.pose(t, walking, false, flying, Math.max(cast, swing))
    this.relics.orbitSwords(t, run, cast)
  }
}
