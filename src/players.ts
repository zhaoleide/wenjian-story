import * as T from 'three'
import portraits from '../assets/faces.webp'
import { Beast } from './beasts'
import { scout, type Pack } from './bounty'
import { mobs } from './data'
import { type Marker } from './journey'
import { TAU, type Pos, angle, dist, turn, clamp } from './common'
import { Model, gold, silk, dark, unlit, red, jade, blade, type V } from './geometry'
import { kite, swing, herbBasket, desk } from './heirlooms'
import { lantern } from './settlement'
import { type Game } from './sim'

const amber = 0xffc55f,
  cream = 0xfff2bc
// At shoulder height the nearby people are often as tall on screen as the
// player. Wrap their existing dialogue art around a shaped forehead, nose,
// cheeks and jaw, leaving the back of the head to the separate hair mesh.
const likeness = [
  // Eye line origin, half-width, brow-to-chin scale, roll, horizontal bias.
  [278, 202, 74, 110, -0.027, 0],
  [785, 193, 69, 112, 0.124, 0],
  [1310, 194, 69, 113, -0.022, 0],
  [313, 709, 66, 114, -0.194, -0.085],
  [789, 668, 74, 119, -0.115, -0.062],
  [1299, 645, 70, 112, 0.003, 0],
]
const outline = [
  // Eye-relative height, width, centre and edge depth.
  [-1, 0.038, 0.151, 0.123],
  [-0.927, 0.111, 0.177, 0.081],
  [-0.765, 0.162, 0.187, 0.047],
  [-0.625, 0.188, 0.194, 0.029],
  [-0.503, 0.204, 0.188, 0.011],
  [-0.438, 0.21, 0.219, 0.005],
  [-0.365, 0.215, 0.221, 0.001],
  [-0.258, 0.219, 0.203, 0],
  [-0.113, 0.222, 0.201, 0],
  [0, 0.223, 0.196, 0],
  [0.107, 0.223, 0.202, 0],
  [0.243, 0.224, 0.21, 0],
  [0.442, 0.222, 0.21, 0],
  [0.643, 0.212, 0.192, 0],
  [0.814, 0.192, 0.151, 0],
  [1.07, 0.062, 0.033, 0],
]
let pigment: T.MeshBasicMaterial | undefined
function features(parent: T.Group, n: number) {
  if (!pigment) {
    const map = new T.TextureLoader().load(portraits)
    map.colorSpace = T.SRGBColorSpace
    map.anisotropy = 4
    pigment = new T.MeshBasicMaterial({ map, side: T.DoubleSide })
  }
  const [x, y, w, h, roll, shift] = likeness[n] || likeness[[0, 2, 1, 4, 0, 1][n - 6] ?? 0]
  const pos: number[] = [],
    uv: number[] = [],
    index: number[] = []
  const columns = 24
  for (const [row, [v, rx, front, edge]] of outline.entries()) {
    for (let k = 0; k <= columns; k++) {
      const t = (k * 2) / columns - 1
      const arch = Math.sqrt(1 - t * t)
      const lift = 0.033 * Math.exp(-((t / 0.167) ** 2) - ((v + 0.32) / 0.293) ** 2)
      pos.push(rx * t, 0.026 + v * 0.287, edge + (front - edge) * arch + lift)
      const dx = w * ((t * rx) / 0.223 + shift * (1 - arch)),
        dy = -h * v
      uv.push((x + dx - roll * dy) / 1536, 1 - (y + dy + roll * dx) / 1024)
      if (k && row) {
        const p = row * (columns + 1) + k,
          q = p - columns - 1
        index.push(q - 1, q, p, p, p - 1, q - 1)
      }
    }
  }
  const geo = new T.BufferGeometry()
  geo.setAttribute('position', new T.Float32BufferAttribute(pos, 3))
  geo.setAttribute('uv', new T.Float32BufferAttribute(uv, 2))
  geo.setIndex(index)
  parent.add(new T.Mesh(geo, pigment))
}

function actor(face: number, body: T.Group, head: T.Group, tails: T.Group, guest: number) {
  const m = new Model(),
    h = new Model(),
    bright = new Model()
  const coat = [
    0x1a5b63, 0xf09429, 0xa72024, 0xfffaf1, 0x6f472d, 0x234865, 0x458e71, 0xa14653, 0x697ea4, 0xd6a850, 0x1c334a,
    0x253c82,
  ][face]
  const lining = [
    0xd9ece7, 0x146974, 0xffdebd, 0x961b1d, 0x17252b, 0xe3ca86, 0x1b4a59, 0x672035, 0xebdec2, 0x682011, 0xc1abab,
    0xf3b043,
  ][face]
  const hair = face === 5 || face === 3 ? 0xf1eddf : face === 4 ? 0x56534f : 0x1b1420
  const skin = face === 4 ? 0xba805d : 0xffd4b3
  const woman = [1, 2, 7, 8, 11].includes(face)
  body.scale.set(woman ? 0.699 : 0.804, woman ? 1.12 : 1.15, 0.745)
  head.scale.set(woman ? 0.686 : 0.622, 0.515, 0.716)
  features(head, face)
  m.loft(
    coat,
    [
      [0.09, 0.48, 0.415, -0.02],
      [0.44, 0.428, 0.346],
      [0.877, 0.286, 0.22],
      [1.086, 0.199, 0.164],
      [1.159, 0.201, 0.166],
      [1.327, 0.274, 0.199],
      [1.437, 0.301, 0.174],
      [1.494, 0.26, 0.144],
      [1.54, 0.085, 0.108],
    ],
    22,
    0.061
  )
    .loft(
      lining,
      [
        [0.091, 0.491, 0.436, -0.02],
        [0.179, 0.483, 0.428, -0.013],
      ],
      22,
      0.061
    )
    .loft(
      lining,
      [
        [1.018, 0.248, 0.206],
        [1.092, 0.217, 0.189],
        [1.153, 0.219, 0.19],
      ],
      22
    )
    .rod(skin, [0, 1.4, 0], [0, 1.655, 0], 0.089)
  for (const d of [-1, 1]) {
    m.oval(dark, [d * 0.145, 0.068, 0.07], [0.111, 0.069, 0.185])
      .rod(cream, [d * 0.177, 1.528, 0.12], [-d * 0.095, 1.233, 0.19], 0.042, 0.057)
      .tri(lining, [0, 1.036, 0.221], [d * 0.236, 0.13, 0.369], [d * 0.032, 0.205, 0.426])
      .rod(gold, [0.02 * d, 1.031, 0.222], [0.224 * d, 0.17, 0.399], 0.012, 0.023)
      .oval(coat, [d * 0.317, 1.303, 0.037], [0.133, 0.205, 0.157], [0.14, 0, d * 0.391])
    const wrist: V = face === 1 && d === -1 ? [d * 0.54, 1.25, 0.36] : [d * 0.125, 1.01, 0.33]
    m.rod(coat, [d * 0.373, 1.16, 0.044], wrist, 0.138, 0.158, 12)
      .oval(lining, [wrist[0], wrist[1] - 0.092, wrist[2]], [0.159, 0.244, 0.139])
      .oval(skin, [wrist[0], wrist[1] + 0.023, wrist[2] + 0.12], [0.064, 0.043, 0.078])
    if (face !== 4) {
      const size = face === 5 || face === 2 ? 0.117 : 0.054
      const xx = 0.34 * d
      m.gem(gold, [xx, 1.412, 0.103], [size, 0.081, 0.102], [0.06, 0.12, -d * 0.6])
    }
    for (let j = 0; j < 4; j++) {
      const z = 0.034 + j * 0.031
      h.path(
        hair,
        [
          [d * (0.116 + j * 0.008), 0.313, 0.036],
          [d * (0.214 - j * 0.018), 0.21, z + 0.064],
          [d * (0.231 - 0.006 * j), 0.086, z * 0.84],
          [d * 0.222, -0.044, z * 0.62],
          [d * (0.159 + j * 0.015), -0.135 - j * 0.054, -0.058 + j * 0.016],
        ],
        [0.051, 0.04, 0.027, 0.016, 0.002],
        6
      )
    }
    h.oval(skin, [d * 0.216, -0.043, 0.005], [0.04, 0.08, 0.037])
    if (woman) h.gem(gold, [d * 0.223, -0.12, 0.053], [0.026, 0.087, 0.031])
    if (face === 3) {
      h.rod(hair, [d * 0.135, 0.194, 0], [d * 0.26, 0.55, -0.044], 0.151, 0.003, 5).tri(
        0xea896c,
        [d * 0.069, 0.242, 0.105],
        [d * 0.212, 0.212, 0.12],
        [d * 0.24, 0.485, 0.016]
      )
    }
    if (woman || face === 3) {
      const ribbon = new Model().loft(
        face === 2 ? 0xff4833 : lining,
        [
          [-0.86, 0.028, 0.008, -0.35, d * 0.37],
          [-0.49, 0.046, 0.011, -0.33, d * 0.255],
          [0.13, 0.037, 0.014, -0.19, d * 0.118],
        ],
        6
      )
      ribbon.mesh(tails)
    }
  }
  h.oval(skin, [0, -0.029, -0.051], [0.217, 0.233, 0.174], [0, 0, 0], 18)
    .oval(hair, [0, 0.088, -0.111], [0.25, 0.299, 0.213], [0, 0, 0], 18)
    .oval(hair, [0, 0.253, 0.002], [0.232, 0.157, 0.194], [0, 0, 0], 18)
  if (face !== 4) {
    h.oval(hair, [0, 0.351, -0.093], [0.151, 0.153, 0.16]).rod(gold, [0, 0.313, -0.088], [0, 0.34, -0.088], 0.153)
    if (woman || face === 3 || face === 5)
      new Model()
        .loft(
          hair,
          [
            [-0.877, 0.116, 0.051, -0.406],
            [-0.52, 0.218, 0.095, -0.341],
            [-0.207, 0.224, 0.146, -0.254],
            [0.15, 0.218, 0.156, -0.148],
          ],
          14,
          0.08
        )
        .mesh(tails)
    if (woman) {
      h.rod(gold, [-0.3, 0.333, -0.126], [0.318, 0.36, -0.126], 0.023)
      for (let j = 0; j < 5; j++)
        h.oval(
          face === 1 ? 0xffe5a0 : 0xe5fdff,
          [0.17 + Math.cos(j * 1.257) * 0.085, 0.32 + Math.sin(j * 1.257) * 0.085, 0.092],
          [0.056, 0.054, 0.034]
        )
      h.gem(jade, [0.17, 0.32, 0.116], [0.061, 0.063, 0.057])
    }
  }
  if (face === 4 || face === 5) {
    h.rod(hair, [0, -0.154, 0.118], [0, face === 5 ? -0.625 : -0.368, 0.294], 0.146, 0.014)
    for (const d of [-1, 1]) h.rod(hair, [0, -0.078, 0.19], [d * 0.157, -0.199, 0.153], 0.041, 0.027)
    if (face === 4) {
      h.rod(0xaa7242, [0, 0.134, 0], [0, 0.52, 0], 0.567, 0.036, 18)
      h.torus(amber, [0, 0.14, 0], 0.556, 0.031, [Math.PI * 0.5, 0, 0], 19)
      m.rod(0x613011, [0.44, 0.023, 0.18], [0.29, 2.44, 0.21], 0.039).gem(
        gold,
        [0.29, 2.42, 0.21],
        [0.08, 0.11, 0.08]
      )
    }
  }
  if (face === 1) {
    lantern(m, bright, -0.55, 0.85, 0.537, 0.69)
    m.torus(gold, [-0.55, 1.14, 0.52], 0.15, 0.018)
    m.gem(jade, [0, 1.094, 0.226], [0.062, 0.102, 0.049])
  }
  if (face === 11) {
    m.box(0x603d2a, [0.24, 0.91, -0.352], [0.51, 0.74, 0.33])
      .rod(0x97613d, [-0.304, 1.55, 0.19], [0.327, 0.82, 0.31], 0.052)
      .torus(0xf9ab23, [0, 1.57, 0], 0.243, 0.08, [1.57, 0, 0])
      .gem(gold, [0.27, 1.04, 0.29], [0.086, 0.104, 0.048])
    for (let j = 0; j < 3; j++) {
      const x = 0.103 + j * 0.143
      m.rod(0xcd8c45, [x, 1.16, -0.375], [x + 0.17, 1.83 - 0.13 * j, -0.375], 0.062)
    }
    h.rod(gold, [-0.24, 0.31, 0.02], [0.39, 0.46, -0.07], 0.021).gem(
      0xfeba34,
      [0.238, 0.431, -0.041],
      [0.09, 0.082, 0.08]
    )
    for (const d of [-1, 1]) h.oval(gold, [d * 0.212, -0.043, 0.03], [0.046, 0.064, 0.046])
  }
  if (face === 2 || face === 5)
    m.rod(dark, [-0.46, 0.4, -0.24], [0.38, 2.22, -0.24], 0.068).rod(
      gold,
      [0.164, 1.85, -0.29],
      [0.323, 1.75, -0.21],
      0.054
    )
  if (guest === 1 || guest === 3) {
    m.rod(0x793218, [0, 0.9, 0.47], [0.31, 2.52, 0.24], 0.021)
    for (let j = 0; j < 16; j++) {
      const edge = (n: number): V => [
        0.31 + Math.sin((n * TAU) / 16) * 0.89,
        2.11,
        0.24 + Math.cos((n * TAU) / 16) * 0.89,
      ]
      m.tri(j % 2 ? 0xb12c28 : 0xd44929, edge(j), edge(j + 1), [0.31, 2.52, 0.24]).rod(
        amber,
        [0.31, 2.52, 0.24],
        edge(j),
        0.011,
        0.015,
        4
      )
    }
  }
  m.mesh(body)
  h.mesh(head)
  if (bright.indices.length) bright.mesh(body, unlit)
}
function object(m: Marker, group: T.Group, bright: T.Group) {
  const metal = new Model(),
    light = new Model(),
    color = m.priority === 'wish' ? 0x44fff2 : amber
  switch (m.prop) {
    case 'kite':
      kite(metal, light)
      break
    case 'swing':
      swing(metal, light)
      break
    case 'herbs':
      herbBasket(metal, light)
      break
    case 'tea':
    case 'letter':
    case 'noodles':
      desk(metal, light, m.prop)
      break
    case 'lamp':
    case 'fire':
      metal
        .box(dark, [0, 0.17, 0], [1.04, 0.32, 0.93])
        .rod(0x824631, [0, 0.32, 0], [0, 1.05, 0], 0.21, 0.14)
        .box(gold, [0, 0.94, 0], [0.92, 0.125, 0.81])
      if (m.prop === 'lamp') lantern(metal, light, 0, 1.49, 0, 1.27)
      else {
        metal.rod(dark, [0, 0.98, 0], [0, 1.28, 0], 0.29, 0.63, 9)
        for (let j = 0; j < 11; j++)
          light.gem(
            j % 2 ? amber : 0xff4816,
            [0.275 * Math.sin(j * 2.4), 1.44, 0.26 * Math.cos(j * 2.4)],
            [0.146, 0.29 + j * 0.041, 0.155],
            [0.2, j, 0.3]
          )
      }
      break
    case 'blade':
      blade(0xff6536).mesh(group, unlit, '', [0, 1.79, 0]).rotation.set(Math.PI, 0, 0.25)
      metal.rock(0x584451, [0, 0.14, 0], [0.77, 0.39, 0.49])
      break
    case 'tablet':
      metal.box(0x334757, [0, 0.68, 0], [0.93, 1.36, 0.52]).box(gold, [0, 1.32, 0], [1.04, 0.081, 0.62])
      for (let j = 0; j < 3; j++) light.gem(color, [0, 0.42 + j * 0.31, 0.28], [0.11, 0.14, 0.037])
      break
    case 'gate':
    case 'bell':
      metal.rod(dark, [0, 0, 0], [0, 0.25, 0], 0.83, 0.67).rod(gold, [0, 0.26, 0], [0, 0.36, 0], 0.63, 0.61)
      if (m.prop === 'gate') {
        metal.torus(gold, [0, 1.57, 0], 1.12, 0.069)
        light.torus(0xff8350, [0, 1.57, 0], 0.95, 0.04).gem(color, [0, 1.57, 0], [0.34, 0.74, 0.36])
        for (let k = 0; k < 8; k++)
          light.gem(color, [1.13 * Math.sin(k * 0.785), 1.57 + 1.13 * Math.cos(k * 0.785), 0], [0.137, 0.157, 0.123])
      } else {
        metal
          .rod(0x9e6c31, [0, 0.66, 0], [0, 1.65, 0], 0.5, 0.25, 12)
          .torus(gold, [0, 1.71, 0], 0.16, 0.044)
          .gem(gold, [0, 0.59, 0], [0.093, 0.26, 0.077])
        light.rod(color, [0, 0.7, 0], [0, 0.8, 0], 0.534, 0.488)
      }
      break
    case 'bloom':
      for (let j = 0; j < 9; j++)
        metal.gem(
          j % 2 ? 0xff7485 : 0xffd5da,
          [0.36 * Math.sin(j * 0.698), 0.52, 0.36 * Math.cos(j * 0.698)],
          [0.19, 0.63, 0.213],
          [0.89, j * 0.698, 0]
        )
      light.gem(color, [0, 0.86, 0], [0.158, 0.4, 0.15])
      break
    case 'crane':
      light
        .gem(cream, [0, 1.4, 0], [0.21, 0.211, 0.483])
        .rod(silk, [0, 1.36, 0.18], [0, 1.81, 0.48], 0.102, 0.07, 4)
        .gem(red, [0, 1.82, 0.49], [0.12, 0.09, 0.103])
      metal.rod(gold, [0, 1.82, 0.51], [0, 1.69, 0.81], 0.056, 0.008, 4)
      for (const d of [-1, 1]) light.tri(silk, [0, 1.52, 0.19], [0.764 * d, 1.82, -0.475], [0, 1.336, -0.29])
      break
  }
  if (metal.indices.length) metal.mesh(group)
  if (light.indices.length) light.mesh(bright, unlit)
}
class Landmark {
  root = new T.Group()
  body = new T.Group()
  head = new T.Group()
  tails = new T.Group()
  shine = new T.Group()
  patrol: Beast[] = []
  constructor(
    public point: Marker,
    guest = -1
  ) {
    this.root.add(this.body, this.shine)
    this.head.position.y = 1.74
    this.body.add(this.head)
    this.head.add(this.tails)
    if (point.prop === 'person') actor(point.face!, this.body, this.head, this.tails, guest)
    else if (point.prop === 'beast') {
      for (let k = 0; k < 3; k++) {
        const spec = mobs[scout(point as Pack, k, 0).id]
        const b = new Beast(spec, false, !k)
        this.patrol.push(b)
        this.body.add(b.root)
      }
    } else object(point, this.body, this.shine)
    this.root.position.set(point.x, 0, point.z)
  }
  pose(t: number, p: Pos, dt: number) {
    if (this.patrol.length) {
      const pack = this.point as Pack
      this.root.rotation.y = 0
      this.patrol.forEach((b, k) => {
        const spot = scout(pack, k, t)
        b.root.position.set(spot.p.x - pack.x, 0, spot.p.z - pack.z)
        b.root.rotation.y = k ? spot.a : angle(pack, p)
        b.pose(t + k, !!k, 0, 0, 0, false)
      })
    } else if (this.point.prop === 'person') {
      const a = angle(this.root.position, p)
      this.root.rotation.y += turn(this.root.rotation.y, a) * clamp(dt * 4.4)
      this.body.position.y = 0.018 * Math.sin(t * 2.2)
      this.head.rotation.z = Math.sin(t * 1.68) * 0.034
      this.head.rotation.x = Math.sin(t * 1.106) * 0.062
      this.tails.rotation.x = Math.sin(t * 3.15) * 0.081
    } else {
      this.shine.position.y = (this.point.prop === 'crane' ? 0.134 : 0.017) * Math.sin(t * 3.7)
      if (this.point.prop === 'kite') {
        const wind = Math.sin(t * 1.74) * 0.135
        this.body.rotation.z = this.shine.rotation.z = wind
      }
      if (this.point.prop === 'gate') this.shine.rotation.y = Math.cos(t * 1.21) * 0.384
    }
  }
  dispose() {
    this.root.removeFromParent()
    for (const b of this.patrol) b.dispose()
    this.root.traverse(n => {
      if (n instanceof T.Mesh) n.geometry.dispose()
    })
  }
}
export class Players {
  cast = new Map<string, Landmark>()
  crowd: Landmark[] = []
  clear() {
    for (const a of [...this.cast.values(), ...this.crowd]) a.dispose()
    this.cast.clear()
    this.crowd = []
  }
  constructor(public stage: T.Scene) {}
  draw(g: Game, t: number, dt: number, floor: (x: number, z: number) => number, portrait = false) {
    // Keep nearby bystanders out of the entire portrait orbit. They still
    // animate in place and reappear as soon as the player leaves the camera.
    const inFrame = (v: Pos) => !portrait || dist(g.player, v) > 10
    const j = g.journey,
      town = j.route.sites[0]
    if (!g.voyage.external && !this.crowd.length && g.index !== 7) {
      for (const [k, [x, z]] of [
        [-4.82, -1.88],
        [-6.37, 4.3],
        [4.61, 4.3],
        [5.63, -1.97],
        [-1.6, -8.1],
        [1.75, -8.01],
      ].entries()) {
        if (k >= [6, 4, 3, 5, 2, 6, 2, 0][g.index]) continue
        const prop = new Landmark(
          {
            id: 'guest' + k,
            x: x + town.x,
            z: z + town.z,
            label: '',
            priority: 'echo',
            action: '',
            face: 6 + (k % 4),
            prop: 'person',
          },
          k
        )
        prop.root.scale.setScalar(0.85 + (k % 3) * 0.045)
        prop.root.rotation.y = x < 0 ? 1.7 : -1.7
        this.stage.add(prop.root)
        this.crowd.push(prop)
      }
    }
    this.crowd.forEach((actor, k) => {
      const v = actor.root.position
      actor.root.visible = !g.voyage.external && dist(g.player, v) < 24
      if (!actor.root.visible) return
      if (k === 1 || k === 2) {
        v.z = actor.point.z + Math.sin(t * 0.49 + k * 2.6) * 2.29
        actor.pose(t + k, { x: v.x, z: v.z + Math.cos(t * 0.49 + k * 2.6) }, dt)
        actor.body.position.y += Math.abs(Math.cos(t * 5.2)) * 0.044
      } else actor.pose(t + k, dist(v, g.player) < 3 ? g.player : { x: town.x, z: v.z + 0.36 }, dt)
      actor.root.visible = inFrame(v)
    })
    const markers = j.markers()
    const next = j.path[0]
    if (j.guiding && next && !j.escort) {
      const a = angle(g.player, next),
        lead = Math.min(dist(next, g.player), 2.4)
      markers.push({
        x: g.player.x + lead * Math.sin(a),
        z: g.player.z + lead * Math.cos(a),
        id: 'guide',
        prop: 'crane',
        label: '',
        priority: 'main',
        action: '',
      })
    }
    if (j.encounter?.duration)
      markers.push({ ...j.encounter.center, id: 'flame', prop: 'lamp', label: '', priority: 'main', action: '' })
    const visible = new Set<string>()
    for (const pt of markers) {
      if (dist(pt, g.player) > 29 || pt.prop === 'none' || pt.treasure) continue
      const id = pt.id + '-' + pt.face + '-' + pt.prop
      visible.add(id)
      let a = this.cast.get(id)
      if (!a) {
        a = new Landmark(pt)
        this.cast.set(id, a)
        this.stage.add(a.root)
        a.root.rotation.y = ['swing', 'tea', 'letter', 'noodles', 'herbs', 'kite'].includes(pt.prop)
          ? 0
          : angle(pt, g.player)
      }
      a.root.position.set(pt.x, floor(pt.x, pt.z) + g.voyage.markerHeight(pt.high), pt.z)
      a.root.visible = pt.prop !== 'person' || inFrame(pt)
      a.pose(pt.prop === 'beast' ? g.time : t, g.player, dt)
      if (pt.id === 'guide' || pt.id === 'escort') {
        a.root.rotation.y = pt.id === 'guide' ? angle(g.player, next) : angle(pt, j.target)
        a.root.scale.setScalar(pt.id === 'guide' ? 0.69 : 1)
        a.root.position.y += pt.id === 'guide' ? (g.wild.flying ? 4.75 : 0.37) : 0.02
        a.root.rotation.x = Math.sin(t * 6.5) * 0.08
        a.shine.scale.y = 1 + Math.sin(t * 7) * 0.024
      }
    }
    for (const [id, a] of this.cast)
      if (!visible.has(id)) {
        a.dispose()
        this.cast.delete(id)
      }
  }
}
