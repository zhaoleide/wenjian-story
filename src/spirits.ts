import * as T from 'three'
import { ThunderSpirits } from './thunderSpirits'
import { Model, gold, unlit, silk, dark, type V } from './geometry'
import { clamp, TAU, type Pos } from './common'
import type { Game, Zone, Shot } from './sim'

const sides = [-1, 1]
const teal = 0x10bdac,
  light = 0x8affed,
  coral = 0xff5313,
  vermilion = 0xc31f12

// One head design shared by the travelling spirit and the celestial guardian.
// Local forward is +Z. The guardian's neck and legs are animated separately.
export function dragonHead(c: number, iris: number) {
  const m = new Model(),
    eyes = new Model()
  m.oval(c, [0, 0.025, -0.054], [0.418, 0.336, 0.465])
    .oval(0xffd899, [0, -0.154, 0.324], [0.269, 0.134, 0.438], [-0.11, 0, 0])
    .oval(0x6f1312, [0, -0.075, 0.442], [0.243, 0.111, 0.342])
    .oval(c, [0, 0.061, 0.35], [0.266, 0.154, 0.451])
    .oval(0x064148, [0, 0.099, 0.733], [0.237, 0.123, 0.115])
    .gem(gold, [0, 0.335, 0.084], [0.101, 0.081, 0.195])
  for (const s of sides) {
    m.oval(dark, [s * 0.111, 0.171, 0.777], [0.04, 0.04, 0.056])
      .oval(0x0c242d, [s * 0.265, 0.124, 0.284], [0.134, 0.126, 0.139])
      .rod(silk, [s * 0.189, -0.005, 0.672], [s * 0.179, -0.225, 0.631], 0.048, 0)
      .rod(gold, [s * 0.107, 0.236, 0.468], [s * 0.53, 0.38, 0.092], 0.071, 0.006)
      .path(
        gold,
        [
          [s * 0.219, 0.21, -0.084],
          [s * 0.427, 0.51, -0.305],
          [s * 0.479, 0.629, -0.617],
          [s * 0.619, 0.762, -0.893],
        ],
        [0.091, 0.072, 0.055, 0]
      )
      .rod(gold, [s * 0.421, 0.508, -0.296], [s * 0.669, 0.698, -0.327], 0.052, 0)
      .rod(silk, [s * 0.478, 0.628, -0.583], [s * 0.473, 0.886, -0.6], 0.047, 0)
      .path(
        silk,
        [
          [s * 0.164, 0.071, 0.771],
          [s * 0.508, 0.054, 0.933],
          [s * 0.832, 0.341, 0.82],
          [s * 0.913, 0.289, 0.404],
          [s * 1.044, 0.125, 0.27],
        ],
        [0.031, 0.026, 0.018, 0.013, 0]
      )
      .path(
        gold,
        [
          [s * 0.103, -0.207, 0.572],
          [s * 0.166, -0.459, 0.349],
          [s * 0.21, -0.612, 0.104],
        ],
        [0.055, 0.032, 0]
      )
    eyes
      .oval(iris, [s * 0.275, 0.146, 0.318], [0.117, 0.069, 0.119], [0, 0, s * 0.33])
      .gem(0xfff9d8, [s * 0.272, 0.17, 0.42], [0.036, 0.061, 0.026])
    for (let j = 0; j < 6; j++) {
      const v = 0.82 - j * 0.381,
        x = Math.cos(v),
        y = Math.sin(v)
      m.rod(
        j % 2 === 0 ? c : gold,
        [s * x * 0.21, y * 0.29, 0.091],
        [s * x * (0.62 + 0.13 * Math.sin(j)), y * 0.647, -0.566 + 0.049 * j],
        0.157,
        0,
        5
      ).rod(
        j % 2 === 0 ? 0x08a092 : silk,
        [s * x * 0.242, y * 0.272, -0.176],
        [s * x * 0.527, y * 0.57, -0.875],
        0.139,
        0,
        5
      )
    }
  }
  return { m, eyes }
}
export function scaledLink(c: number, fin: number, claws = false) {
  const m = new Model()
    .oval(c, [0, 0, 0], [0.36, 0.355, 0.409], [0, 0, 0], 9)
    .oval(0xffe0a4, [0, -0.153, 0.016], [0.298, 0.247, 0.326], [0, 0, 0], 8)
    .rod(fin, [0, 0.264, 0.13], [0, 0.597, -0.256], 0.126, 0, 5)
    .rod(silk, [0, 0.359, 0.132], [0, 0.597, -0.256], 0.034, 0, 4)
  for (const s of sides) {
    m.rod(fin, [0.08 * s, 0.31, 0.115], [s * 0.433, 0.133, -0.261], 0.04, 0.012).rod(
      c,
      [s * 0.232, 0.153, 0.12],
      [s * 0.534, 0.272, -0.414],
      0.098,
      0
    )
    if (claws) {
      m.path(
        c,
        [
          [s * 0.133, 0, 0],
          [s * 0.529, -0.26, -0.147],
          [s * 0.68, -0.498, 0.154],
        ],
        [0.143, 0.109, 0.069]
      ).oval(fin, [s * 0.68, -0.498, 0.154], [0.138, 0.081, 0.134])
      for (let j = -1; j <= 1; j++)
        m.rod(
          silk,
          [s * 0.681 + j * 0.056, -0.494, 0.166],
          [s * 0.761 + j * 0.123, -0.628, 0.381 - 0.047 * Math.abs(j)],
          0.047,
          0
        )
    }
  }
  return m
}

// The phoenix uses folded, two-tone vanes instead of a camera-facing sprite.
export function feather(m: Model, base: V, tip: V, w: number, outer: number, inner: number) {
  const [x, y, z] = base,
    dx = tip[0] - x,
    dz = tip[2] - z,
    inv = w / (Math.hypot(dx, dz) || 1)
  const mid: V = [x + 0.52 * dx, y + (tip[1] - y) * 0.52 + 0.045, z + 0.52 * dz]
  const a: V = [mid[0] + dz * inv, mid[1] - 0.039, mid[2] - dx * inv]
  const b: V = [mid[0] - dz * inv, mid[1] - 0.039, mid[2] + dx * inv]
  m.tri(outer, base, a, mid)
    .tri(outer, a, tip, mid)
    .tri(inner, mid, b, base)
    .tri(inner, mid, tip, b)
    .rod(0xffeb86, base, mid, 0.023, 0.017, 4)
    .rod(0xffcd36, mid, tip, 0.018, 0, 4)
}
function phoenix() {
  const root = new T.Group()
  const m = new Model()
    .oval(vermilion, [0, 0, 0], [0.24, 0.217, 0.611])
    .path(
      coral,
      [
        [0, 0, 0.12],
        [0, 0.206, 0.48],
        [0, 0.328, 0.684],
      ],
      [0.196, 0.127, 0.119]
    )
    .oval(0xffab31, [0, 0.356, 0.731], [0.177, 0.15, 0.244])
    .rod(gold, [0, 0.366, 0.903], [0, 0.286, 1.185], 0.099, 0)
  const wings: T.Mesh[] = [],
    tails: T.Mesh[] = []
  for (const d of sides) {
    m.oval(dark, [d * 0.112, 0.395, 0.848], [0.045, 0.038, 0.052]).rod(
      0xff4812,
      [d * 0.057, 0.431, 0.687],
      [d * 0.201, 0.721, 0.293],
      0.076,
      0
    )
    const wing = new Model()
    for (let j = 0; j < 12; j++) {
      const q = j / 11,
        angle = 0.38 + q * 1.14
      const end: V = [d * (2.13 - 1.51 * q ** 1.51), 0.27 + 0.1 * Math.sin(angle * 3), 0.53 - q * 1.95]
      feather(
        wing,
        [d * (0.2 + 0.59 * (1 - q)), 0.016, 0.213 - q * 0.578],
        end,
        0.167,
        vermilion,
        j % 2 ? 0xff7831 : 0xff4910
      )
      feather(
        wing,
        [0, 0.066, 0.186 - 0.396 * q],
        [end[0] * 0.71, end[1] + 0.081, end[2] * 0.64],
        0.147,
        coral,
        j % 2 ? 0xffdd45 : 0xff9c11
      )
    }
    wing.path(
      0xffd043,
      [
        [0, 0.067, 0.242],
        [d * 0.826, 0.28, 0.51],
        [d * 1.394, 0.381, 0.475],
      ],
      [0.139, 0.092, 0.012]
    )
    wings.push(wing.mesh(root, unlit, 'wing'))
  }
  for (let k = -2; k <= 2; k++) {
    const tail = new Model(),
      c = k % 2 ? coral : 0xff8f0c
    const tip: V = [0.21 * k, -0.193, -2.76 + 0.452 * Math.abs(k)]
    feather(tail, [0, 0, 0], tip, 0.113, c, k % 2 ? vermilion : 0xffce43)
    tail.gem(0xfff282, [tip[0] * 0.81, -0.12, tip[2] * 0.81], [0.052, 0.06, 0.151], [0, -k * 0.139, 0])
    tails.push(tail.mesh(root, unlit, 'tail', [0, 0, -0.286]))
  }
  m.mesh(root, unlit)
  return { root, wings, tails }
}

function flyingDragon() {
  const root = new T.Group()
  const { m, eyes } = dragonHead(teal, 0xffaa28)
  const scales = new T.MeshStandardMaterial({
    vertexColors: true,
    roughness: 0.42,
    metalness: 0.34,
    emissive: 0x063c37,
    side: T.DoubleSide,
  })
  const head = m.mesh(root, scales)
  eyes.mesh(head, unlit)
  const link = (claws: boolean) => {
    const body = scaledLink(teal, claws ? gold : light, claws)
    for (const s of sides) {
      body.gem(0x057880, [0.22 * s, 0.225, 0.047], [0.091, 0.134, 0.25], [0.07, 0.2 * s, -0.73 * s])
      body.rod(gold, [s * 0.078, 0.336, 0.08], [s * 0.293, 0.23, -0.12], 0.021, 0.011, 5)
      body.rod(0x9affe5, [s * 0.31, 0.118, 0.098], [s * 0.31, 0.27, -0.26], 0.04, 0.008, 5)
    }
    return body.mesh(root, scales)
  }
  const trunk = link(false),
    legs = link(true)
  const body = [head]
  for (let j = 1; j <= 25; j++) {
    const part = j === 4 ? legs : j === 12 ? legs.clone() : j === 1 ? trunk : trunk.clone()
    root.add(part)
    body.push(part)
  }
  for (const part of body) part.receiveShadow = part.castShadow = false
  return { root, body }
}

export function phoenixPose(shot: Shot) {
  const age = 1.31 - shot.ttl
  const phase = age * 12.73
  const scale = clamp(shot.ttl * 5) * (0.79 + 0.46 * clamp(age * 7.6))
  return { age, scale, wing: 0.13 + 0.65 * Math.sin(phase + 0.44), y: 1.37 + 0.29 * Math.cos(phase) + 0.49 * age }
}

// Body, whiskers, wake and the attack centre follow the same two revolutions.
export function dragonPath(p: Pos, z: Zone, j: number) {
  const t = z.duration - z.life,
    off = j * 0.127,
    a = (t * TAU) / 2 - off
  const rise = clamp((t - j * 0.022) * 5.7),
    dive = clamp((z.life - j * 0.009) * 4.36)
  const scale = rise * dive
  const y = 1.47 + 0.56 * Math.sin(3 * a) + 0.29 * Math.sin(t * 5 - j * 0.16)
  const r = z.r + 0.13 * Math.sin(off * 2) * Math.min(1, j / 5)
  const pos: V = [p.x + Math.sin(a) * r, 0.15 + (y - 0.15) * scale, p.z + Math.cos(a) * r]
  return { a, r, pos, scale }
}
export class Summons {
  thunder: ThunderSpirits
  bird = phoenix()
  dragon = flyingDragon()
  sky = flyingDragon()
  constructor(scene: T.Scene) {
    this.thunder = new ThunderSpirits(scene)
    scene.add(this.bird.root, this.dragon.root, this.sky.root)
    const m=this.sky.body[0].material as T.MeshStandardMaterial
    m.emissive.setHex(0x294cde)
  }
  pose(g: Game, floor: (x: number, z: number) => number) {
    this.thunder.pose(g, floor)
    const { bird, dragon } = this
    const shot = g.shots.find(q => !q.hostile && q.kind === 3)
    bird.root.visible = !!shot
    if (shot) {
      const { age, scale, wing, y } = phoenixPose(shot)
      bird.root.position.set(shot.x, y + floor(shot.x, shot.z), shot.z)
      bird.root.rotation.set(-0.13 * Math.sin(age * 12.73), shot.a, 0.073 * Math.sin(age * 8), 'YXZ')
      bird.root.scale.setScalar(scale)
      bird.wings.forEach((w, i) => {
        w.rotation.z = (2 * i - 1) * wing
      })
      bird.tails.forEach((s, i) =>
        s.rotation.set(0.21 * Math.sin(age * 18 + i * 1.15), 0.29 * (i - 2) + 0.14 * Math.cos(age * 9), 0)
      )
    }
    const wave=g.zones.find(v=>v.kind==='drake')
    this.sky.root.visible=!!wave
    if(wave){
      const a=wave.heading!,start=wave.from!
      this.sky.body.forEach((part,i)=>{
        const u=1-wave.life/wave.duration-i*.024,
          bend=1.7*Math.sin(TAU*u),x=start.x+15*Math.sin(a)*u+Math.cos(a)*bend,z=start.z+15*Math.cos(a)*u-Math.sin(a)*bend
        part.position.set(x,1.42+Math.sin(u*TAU*2)*.55+floor(x,z),z)
        part.rotation.set(-.22*Math.cos(u*TAU*2),a+.64*Math.cos(u*TAU),.18*Math.sin(u*TAU),'YXZ')
        part.scale.setScalar(clamp(u*10)*clamp(wave.life*5)*(i===0?1.52:1.25-i*.041))
      })
    }
    const z = g.zones.find(v => v.kind === 'dragon')
    dragon.root.visible = !!z
    if (z) {
      dragon.body.forEach((segment, j) => {
        const { a, pos, scale } = dragonPath(g.player, z, j)
        segment.position.set(...pos)
        segment.position.y += floor(pos[0], pos[2])
        segment.rotation.set(-0.42 * Math.cos(3 * a), a + Math.PI / 2, 0.22 * Math.sin(a * 2), 'YXZ')
        const width = j === 0 ? 1.35 : 1.08 - 0.91 * (j / 25) ** 1.78
        segment.visible = scale > 0.01
        segment.scale.set(scale * width, scale * width, scale * (j === 0 ? 1.22 : 1.04))
      })
    }
  }
}
