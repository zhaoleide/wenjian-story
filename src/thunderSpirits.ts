import * as T from 'three'
import { Model, gold, unlit, silk, dark, type V } from './geometry'
import { TAU, clamp, along } from './common'
import { ageOf, drumBeat, track, travel } from './thunder'
import type { Game } from './sim'

function warDrum() {
  const root = new T.Group(),
    body = new T.Group()
  root.add(body)
  const m = new Model(),
    marks = new Model()
  m.rod(0x941712, [0, 0, -0.39], [0, 0, 0.39], 0.75, 0.75, 32)
    .rod(0xde4023, [0, 0, -0.26], [0, 0, 0.26], 0.787, 0.787, 32)
    .rod(0xffd7a1, [0, 0, -0.43], [0, 0, 0.43], 0.691, 0.691, 32)
  for (const s of [-1, 1]) {
    m.torus(0x4e1719, [0, 0, s * 0.38], 0.71, 0.081, [0, 0, 0], 32).torus(
      gold,
      [0, 0, s * 0.307],
      0.765,
      0.027,
      [0, 0, 0],
      32
    )
    for (let j = 0; j < 24; j++) {
      const a = (j * TAU) / 24
      m.oval(gold, [Math.sin(a) * 0.713, Math.cos(a) * 0.713, s * 0.439], [0.041, 0.041, 0.044], [0, 0, 0], 6)
    }
    m.torus(gold, [s * 0.771, -0.08, 0], 0.173, 0.041, [0, Math.PI / 2, 0]).gem(
      gold,
      [s * 0.78, 0.065, 0],
      [0.082, 0.1, 0.146]
    )
    marks.path(
      0xff290f,
      [
        [s * 0.77, -0.23, 0],
        [s * 0.91, -0.47, 0.13],
        [s * 1.04, -0.69, 0.24],
        [s * 1.31, -0.86, 0.16],
      ],
      [0.042, 0.093, 0.088, 0.003]
    )
  }
  m.torus(0x87251c, [0, 0, 0.436], 0.562, 0.021, [0, 0, 0], 32)
  for (let i = 0; i < 6; i++) {
    const a = (TAU * i) / 6
    const p = (theta: number, r: number): V => [Math.cos(theta) * r, Math.sin(theta) * r, 0.442]
    m.tri(0xc52b09, p(a, 0.2), p(a + 0.67, 0.53), p(a + 0.72, 0.33)).tri(
      0xc52b09,
      p(a, 0.2),
      p(a + 1, 0.2),
      p(a + 0.72, 0.33)
    )
  }
  m.rod(0xad1912, [0, 0, 0.43], [0, 0, 0.45], 0.154, 0.154, 20)
  m.mesh(body)
  marks.mesh(body, unlit)
  body.rotation.x = -0.66
  return root
}

// Faceted jade scales, swept antlers, a flame mane and articulated hocks. Local forward is +Z.
function qilin() {
  const root = new T.Group(),
    trunk = new T.Group()
  root.add(trunk)
  const body = new Model(),
    gleam = new Model(),
    neck = new T.Group()
  trunk.add(neck)
  const cobalt = 0x2049b3,
    lapis = 0x22396b,
    ice = 0xcdfbff
  body
    .oval(lapis, [0, 0, 0], [0.404, 0.415, 0.91])
    .oval(cobalt, [0, 0.087, 0.28], [0.472, 0.46, 0.62])
    .oval(0xc7e5ff, [0, -0.19, 0.23], [0.337, 0.259, 0.64])
    .oval(0x3a73db, [0, 0.39, 0.49], [0.371, 0.59, 0.375], [-0.41, 0, 0])
    .oval(0xf4debe, [0, 0.353, 0.68], [0.294, 0.56, 0.24], [0.53, 0, 0])
    .torus(gold, [0, 0.374, 0.536], 0.42, 0.061, [-0.94, 0, 0])
  const face = new Model(),
    eyes = new Model()
  face
    .oval(0x6296ee, [0, 0.099, 0.13], [0.335, 0.331, 0.436])
    .oval(silk, [0, -0.083, 0.408], [0.259, 0.178, 0.337])
    .oval(lapis, [0, -0.018, 0.608], [0.221, 0.113, 0.154])
    .gem(gold, [0, 0.34, 0.331], [0.128, 0.132, 0.16])
  const legs: T.Mesh[] = []
  for (const side of [-1, 1]) {
    const path = (x: number, y: number, z: number): V => [x * side, y, z]
    face
      .rod(cobalt, path(0.211, 0.25, 0), path(0.489, 0.49, -0.24), 0.132, 0)
      .oval(dark, path(0.241, 0.139, 0.366), [0.098, 0.089, 0.166])
      .rod(gold, path(0.143, 0.29, 0.017), path(0.31, 0.749, -0.296), 0.086, 0.061)
      .path(
        gold,
        [path(0.31, 0.749, -0.296), path(0.43, 0.886, -0.499), path(0.36, 1.08, -0.794)],
        [0.065, 0.061, 0.003]
      )
      .rod(gold, path(0.271, 0.672, -0.232), path(0.255, 1.027, -0.198), 0.056, 0.001)
      .rod(gold, path(0.416, 0.847, -0.454), path(0.648, 0.997, -0.537), 0.051, 0.001)
      .rod(gold, path(0.159, -0.014, 0.598), path(0.428, 0.107, 0.368), 0.031, 0.002)
    eyes.oval(ice, path(0.276, 0.164, 0.398), [0.042, 0.046, 0.116], [0, side * -0.3, 0])
    for (let i = 0; i < 4; i++) {
      const p = path(0.225 + i * 0.03, 0.18 - i * 0.094, 0.17)
      eyes.rod(i % 2 ? ice : 0x658fff, p, path(0.402 + i * 0.04, 0.611 - i * 0.146, -0.57 - i * 0.18), 0.14, 0.001)
    }
    for (let i = 0; i < 5; i++) {
      body.gem(i % 2 ? 0x80bfff : 0x425cca, path(0.372, 0.149, 0.422 - i * 0.23), [0.114, 0.223, 0.26], [0.64, 0, 0])
      gleam.rod(
        i % 2 ? 0x64baff : ice,
        path(0.102, 0.42 + i * 0.065, 0.13 + i * 0.078),
        path(0.145, 0.54 + 0.19 * i, -1.32 + i * 0.168),
        0.134,
        0.002
      )
    }
    for (const fore of [1, -1]) {
      const leg = new Model()
      leg
        .oval(cobalt, [0, -0.124, 0], [0.182, 0.34, 0.206])
        .rod(0x6593eb, [0, -0.24, 0], [0, -0.526, -0.097 * fore], 0.142, 0.093)
        .rod(silk, [0, -0.526, -0.097 * fore], [0, -0.93, 0.061], 0.103, 0.068)
        .rod(gold, [0, -0.812, 0.028], [0, -0.869, 0.038], 0.129, 0.126)
        .gem(0xfaba48, [0, -0.926, 0.107], [0.113, 0.137, 0.173])
      legs.push(leg.mesh(trunk, undefined, '', path(0.27, 0, fore * 0.555)))
    }
  }
  const tail = new Model()
  for (let j = 0; j < 6; j++) {
    const a = (TAU * j) / 6,
      x = Math.cos(a) * 0.167
    tail.path(
      j % 2 ? 0x659df9 : ice,
      [
        [0, 0, 0],
        [x, 0.38, -0.56],
        [x * 1.68, 0.59 + Math.sin(a) * 0.21, -1.08],
        [x * 0.5, 0.37, -1.9 - j * 0.064],
      ],
      [0.043, 0.091, 0.114, 0.001]
    )
  }
  const tuft = tail.mesh(trunk, unlit, '', [0, 0.086, -0.699])
  body.mesh(trunk)
  gleam.mesh(trunk, unlit)
  neck.position.set(0, 0.719, 0.715)
  face.mesh(neck)
  eyes.mesh(neck, unlit)
  return { root, trunk, neck, legs, tuft }
}
export class ThunderSpirits {
  drum = warDrum()
  herd = [qilin(), qilin(), qilin()]
  constructor(scene: T.Scene) {
    scene.add(this.drum, ...this.herd.map(e => e.root))
  }
  pose(g: Game, floor: (x: number, z: number) => number) {
    const drum = g.zones.find(v => v.art === 20),
      rush = g.zones.find(v => v.art === 21)
    this.drum.visible = !!drum
    if (drum) {
      const t = ageOf(drum),
        v = along(drum, -2.32, 1.91)
      const u = Math.max(0, t - drumBeat(Math.max(0, drum.beat! - 1)))
      this.drum.position.set(v.x, floor(v.x, v.z) + 1.5 + 0.16 * Math.sin(t * 4.68), v.z)
      this.drum.rotation.z = Math.sin(t * 2) * 0.18
      this.drum.scale.setScalar((0.9 + 0.32 * Math.exp(-11 * u)) * clamp(t * 6) * clamp(drum.life * 2.3))
    }
    this.herd.forEach(({ root, trunk, neck, tuft, legs }, i) => {
      root.visible = !!rush
      if (!rush) return
      const lane = i - 1,
        t = ageOf(rush),
        d = travel(rush, lane),
        v = track(rush, lane, d)
      const a = t * 16.86 + i * 1.57,
        speed = clamp((t - 0.31) * 5),
        lift = Math.sin(a)
      root.position.set(v.x, floor(v.x, v.z), v.z)
      root.rotation.y = rush.heading! + lane * 0.057
      root.scale.setScalar(
        (lane ? 0.91 : 1.13) * clamp((t - 0.05 * Math.abs(lane)) * 3.26) * clamp((12.4 - d) * 0.42)
      )
      trunk.position.y = 1.03 + 0.15 * lift
      trunk.rotation.x = 0.14 * Math.cos(a) - 0.16 * (1 - speed)
      neck.rotation.x = -0.16 * lift
      tuft.rotation.set(0.23 * Math.sin(a + 0.5), 0.27 * Math.cos(a * 0.63), 0)
      legs.forEach((leg, j) => {
        leg.rotation.x = (j % 2 ? -1 : 1) * (0.16 + 0.91 * speed * Math.sin(a + (j < 2 ? 0.56 : -0.56)))
      })
    })
  }
}
