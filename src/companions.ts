import * as T from 'three'
import { angle, clamp, dist, turn } from './common'
import { gold, Model, unlit, type V } from './geometry'
import type { Brush } from './paint'
import type { Game } from './sim'

const ivory = 0xfff6d5,
  ink = 0x15233a
const hues = [0x74ffad, 0x78e2ff, 0xe898ff]
type Rig = { group: T.Group; animate: (time: number, pace: number, flying: boolean, cast: number) => void }

// The deer carries a sprig in its mouth. The fox fans its three tails out
// behind its haunches. The head, feet and feathering move independently.
function familiar(fox: boolean): Rig {
  const group = new T.Group(),
    m = new Model(),
    head = new Model(),
    glow = new Model()
  const color = fox ? 0xd9f8ff : 0xd38645,
    tip = fox ? 0x4687f5 : 0x486449,
    light = hues[+fox]
  const hip = fox ? 0.34 : 0.5
  m.oval(color, [0, hip, 0], [0.215, 0.215, 0.42])
    .oval(ivory, [0, hip - 0.049, 0.15], [0.19, 0.2, 0.31])
    .rod(color, [0, hip, 0.2], [0, hip + (fox ? 0.18 : 0.39), 0.39], 0.18, 0.126)
  m.oval(fox ? 0xffffff : 0xffdfad, [0, hip + 0.05, 0.3], [0.222, 0.26, 0.182])
  for (const k of [-1, 1]) {
    if (!fox) {
      for (let i = 0; i < 6; i++)
        m.oval(
          ivory,
          [0.181 * k, hip + 0.102 - 0.04 * (i % 2), 0.06 - i * 0.065],
          [0.026, 0.026, 0.031],
          undefined,
          6
        )
      m.gem(ivory, [0, hip + 0.11, -0.395], [0.1, 0.115, 0.14], [0.66, 0, 0])
    }
    m.gem(tip, [k * 0.154, hip + 0.169, 0.316], [0.06, 0.182, 0.09], [0.23, 0, k * 0.46])
    head
      .gem(color, [k * 0.172, 0.16, 0], [0.115, fox ? 0.219 : 0.148, 0.074], [0, 0, -k * (fox ? 0.31 : 0.81)])
      .gem(
        fox ? 0x9685fd : 0xf5a887,
        [k * 0.177, 0.17, 0.039],
        [0.062, fox ? 0.146 : 0.088, 0.039],
        [0, 0, -k * (fox ? 0.31 : 0.81)]
      )
      .oval(ink, [k * 0.128, 0.016, 0.143], [0.031, 0.044, 0.029])
    glow.gem(0xfaffff, [k * 0.128, 0.029, 0.172], [0.012, 0.015, 0.012])
    if (!fox) {
      head.path(
        gold,
        [
          [0.089 * k, 0.1, 0],
          [0.11 * k, 0.265, -0.06],
          [0.245 * k, 0.4, -0.08],
          [0.265 * k, 0.56, -0.12],
        ],
        [0.037, 0.033, 0.024, 0.004]
      )
      head.rod(gold, [0.157 * k, 0.318, -0.067], [0.117 * k, 0.488, 0.014], 0.025, 0)
      glow.gem(light, [0.265 * k, 0.494, -0.1], [0.048, 0.105, 0.039], [0, 0, -k * 0.37])
    }
  }
  head
    .oval(color, [0, 0, 0], [0.219, 0.185, 0.202])
    .oval(ivory, [0, -0.051, 0.145], [0.139, 0.099, 0.162])
    .oval(ink, [0, -0.023, 0.291], [0.047, 0.032, 0.029])
  glow.gem(light, [0, 0.112, 0.174], [0.045, 0.081, 0.028], [0.49, 0, 0])
  if (!fox) {
    head.path(
      0x5b401e,
      [
        [-0.208, -0.094, 0.265],
        [0.114, -0.07, 0.274],
        [0.42, 0.049, 0.233],
      ],
      [0.011, 0.014, 0.004]
    )
    for (let i = 0; i < 4; i++)
      glow.gem(
        i % 2 ? 0x65e28c : 0xc8ff81,
        [0.18 + i * 0.07, 0.046 * i - 0.023, 0.259],
        [0.042, 0.094, 0.022],
        [0, 0, i % 2 ? -1.74 : -0.4]
      )
  }
  const face = new T.Group()
  group.add(face)
  face.position.set(0, hip + (fox ? 0.22 : 0.46), 0.396)
  head.mesh(face)
  glow.mesh(face, unlit)
  m.mesh(group)
  const legs: T.Mesh[] = [],
    tails: T.Mesh[] = []
  for (const k of [-1, 1])
    for (const side of [-1, 1]) {
      const bend: V = [0, -hip * 0.52, -0.058 * k],
        foot: V = [0, -hip + 0.048, 0]
      const leg = new Model()
        .rod(color, [0, 0, 0], bend, 0.082, 0.049)
        .rod(ivory, bend, foot, 0.05, 0.034)
        .oval(fox ? tip : ink, foot, [0.052, 0.048, 0.069], undefined, 6)
      legs.push(leg.mesh(group, undefined, '', [side * 0.117, hip, k * 0.238]))
    }
  if (fox)
    for (let i = -1; i <= 1; i++) {
      const tail = new Model()
        .path(
          0x89cbff,
          [
            [0, 0, 0],
            [0, 0.078, -0.273],
            [0, 0.26, -0.512],
          ],
          [0.064, 0.13, 0.145]
        )
        .rod(ivory, [0, 0.26, -0.512], [0, 0.44, -0.64], 0.15, 0.088)
        .rod(tip, [0, 0.44, -0.64], [0, 0.604, -0.707], 0.089, 0.002)
      tails.push(tail.mesh(group, undefined, '', [i * 0.078, hip, -0.26]))
    }
  return {
    group,
    animate(t, s, flight, pulse) {
      const walk = Math.sin(t * 13) * s
      face.rotation.x = 0.095 * Math.cos(t * 2.2) + walk * 0.113 - pulse * 0.47
      face.rotation.y = 0.159 * Math.sin(t * 1.73)
      group.position.y = 0.024 * (1 + Math.cos(26 * t)) * s + 0.112 * pulse
      legs.forEach((leg, i) => (leg.rotation.x = (flight ? 0.43 : walk * 0.75) * ([1, 2].includes(i) ? 1 : -1)))
      tails.forEach((tail, i) => {
        tail.rotation.x = 0.24 * Math.sin(t * 3.21 + i) + 0.34 * pulse
        tail.rotation.y = (i - 1) * (0.637 + pulse * 0.19) + 0.117 * Math.sin(t * 4 + i)
      })
    },
  }
}

function butterfly(): Rig {
  const group = new T.Group(),
    wings: T.Mesh[] = []
  const body = new Model()
    .gem(0xffcf7f, [0, 0, 0], [0.072, 0.067, 0.32])
    .oval(0xfffdd9, [0, 0, 0.188], [0.094, 0.068, 0.086])
  for (const k of [-1, 1]) {
    body.rod(ivory, [0, 0, 0.21], [k * 0.121, 0.041, 0.36], 0.013, 0.005)
    body.gem(hues[2], [k * 0.121, 0.041, 0.36], [0.024, 0.025, 0.03])
    const w = new Model()
    const rim: V[] = [
      [0, 0, 0.13],
      [k * 0.345, 0.029, 0.362],
      [k * 0.696, 0.04, 0.424],
      [k * 0.596, 0.03, 0.044],
      [k * 0.322, 0.015, -0.078],
      [k * 0.468, 0.023, -0.214],
      [k * 0.373, 0.028, -0.491],
      [k * 0.164, 0, -0.357],
      [0, 0, -0.128],
    ]
    const center: V = [k * 0.055, 0.082, 0]
    for (let i = 1; i < rim.length; i++) {
      w.tri([0xb86bf1, 0x834eee, 0xe38dff, 0x65c5fb][i % 4], center, rim[i - 1], rim[i])
      w.rod(0xfee8ff, rim[i - 1], rim[i], 0.011).rod(0x633ee0, center, rim[i], 0.008)
    }
    w.gem(0xfff6d8, [k * 0.468, 0.051, 0.175], [0.076, 0.043, 0.118], [0, k * 0.72, 0]).gem(
      0x4beaff,
      [k * 0.286, 0.05, -0.213],
      [0.059, 0.031, 0.067]
    )
    wings.push(w.mesh(group, unlit))
  }
  body.mesh(group, unlit)
  return {
    group,
    animate(t, s, flight, pulse) {
      group.position.y = 1.03 + 0.122 * Math.sin(t * 3.27) + 0.184 * pulse + (flight ? 0.18 : 0)
      group.rotation.x = 0.22 + 0.18 * s
      wings.forEach((w, i) => (w.rotation.z = (i ? 1 : -1) * (0.36 + 0.79 * Math.sin(t * 14.7))))
    },
  }
}

// One lazy rig per contract for the lifetime of the stage, with no scene
// traversal or geometry allocation on a switch, withdrawal or map change.
export class Companions {
  readonly root = new T.Group()
  private rigs: Rig[] = []
  private current = -1
  private owner?: Game
  constructor(scene: T.Scene) {
    scene.add(this.root)
    this.root.visible = false
  }
  pose(g: Game, floor: (x: number, z: number) => number, t: number, dt: number, lift: number, f?: Brush) {
    const pet = g.voyage.companion,
      root = this.root,
      p = g.player
    root.visible = pet >= 0
    if (pet < 0) {
      this.current = -1
      return
    }
    if (!this.rigs[pet]) {
      const rig = pet === 2 ? butterfly() : familiar(pet === 1)
      this.rigs[pet] = rig
      root.add(rig.group)
    }
    const pos = root.position,
      fresh = this.current !== pet || this.owner !== g || dist(pos, p) > 10
    if (fresh) {
      this.rigs.forEach((rig, i) => (rig.group.visible = i === pet))
      this.owner = g
      this.current = pet
    }
    const space = g.stable.riding ? 2.3 : g.save.items[2] ? 2.02 : 1.56
    const x = p.x - space - 0.36 * Math.sin(p.a),
      z = p.z + 0.67 - 0.86 * Math.cos(p.a)
    const follow = fresh ? 1 : 1 - Math.exp(-dt * (lift > 1 ? 11 : 7))
    const speed = clamp(Math.hypot(x - pos.x, z - pos.z) * 0.79)
    pos.x += (x - pos.x) * follow
    pos.z += (z - pos.z) * follow
    const h = lift + (lift > 0.2 ? 0.22 + 0.076 * Math.sin(3 * t) : 0)
    pos.y = floor(pos.x, pos.z) + h
    const cast = g.voyage.petCast
    const age = cast?.pet === pet ? clamp((g.time - cast.at) / 0.7) : 1
    const pulse = Math.sin(Math.PI * age)
    const a = age < 1 && cast ? angle(pos, cast) : p.move ? p.a : 0.54 + 0.12 * Math.sin(t * 1.44)
    root.rotation.y += turn(root.rotation.y, a) * (fresh ? 1 : 1 - Math.exp(-dt * 9))
    const rig = this.rigs[pet]
    rig.animate(t, speed, lift > 0.2, pulse)
    if (!f) return
    const c = hues[pet],
      y = h + rig.group.position.y + [0.99, 0.62, 0.04][pet]
    const start: V = [pos.x, y, pos.z]
    if (pet === 2 || lift > 0.2 || pulse > 0) {
      f.glow(start, 0.71 + pulse * 0.37, c, 0.3 + 0.53 * pulse)
      for (let j = 0; j < 5; j++) {
        const k = t * 2.29 + j * 1.26
        f.glow([pos.x + Math.cos(k) * 0.53, y + 0.27 * Math.sin(k * 2), pos.z + Math.sin(k) * 0.54], 0.071, c, 0.75)
      }
    }
    if (!cast || age >= 1) return
    f.band(pos, 0.6 + 0.49 * age, 0.042, c, 1 - age, t, Math.PI * 2, h + 0.06)
    const to = pet === 0 ? p : cast
    let prev = start
    for (let i = 1; i <= 13; i++) {
      const k = i / 13
      const next: V = [
        pos.x + (to.x - pos.x) * k,
        y * (1 - k) + 0.91 * k + 1.04 * Math.sin(k * Math.PI),
        pos.z + (to.z - pos.z) * k,
      ]
      f.ray(prev, next, 0.084, c, 1 - age)
      if (Math.abs(age - k) < 0.09) f.glow(next, 0.29, c, 0.94)
      prev = next
    }
  }
}
