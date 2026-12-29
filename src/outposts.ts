import * as T from 'three'
import { TAU, clamp, dist, type Pos } from './common'
import { Model, lit, unlit, gold, dark, type V } from './geometry'
import { fromGlobal, lands, places, structures, type Place } from './land'
import { landmark } from './landmarks'
import { home } from './settlement'
import { blocksView, type Obstacle } from './camera'
import type { Relief } from './terrain'

const wood = 0x683e2e
function tent(m: Model, b: Model) {
  const c = [0xaa492d, 0x83251c]
  for (let i = 0; i < 10; i++) {
    const a = (i * TAU) / 10
    const p = (a: number, y: number, r: number): V => [r * Math.sin(a), y, r * Math.cos(a)]
    const next = ((i + 1) * TAU) / 10
    m.rod(wood, p(a, -0.19, 1.59), p(a + Math.PI, 3.31, 0.335), 0.076, 0.048)
    m.tri(c[i % 2], p(a + Math.PI, 2.64, 0.034), p(a, 1.6, 1.86), p(next, 1.6, 1.86))
    m.rod(gold, p(a, 1.6, 1.86), p(next, 1.6, 1.86), 0.051)
    if (i === 0 || i === 9) continue
    const u = p(a, 1.58, 1.53),
      v = p(next, 1.58, 1.53),
      a0 = p(a, -0.13, 1.61),
      b0 = p(next, -0.13, 1.61)
    m.tri(0x613735, u, v, a0).tri(0x733b2b, v, a0, b0)
  }
  b.gem(0xff6a1b, [0, 0.46, 0], [0.54, 0.59, 0.54])
}
function fire(m: Model, b: Model) {
  m.rod(dark, [0, -0.22, 0], [0, 0.46, 0], 1.21, 0.84, 9).rod(gold, [0, 0.45, 0], [0, 0.5, 0], 0.91, 0.92, 9)
  for (let i = 0; i < 11; i++) {
    const a = i * 2.4
    m.rod(wood, [0, 0.64, 0], [Math.cos(a) * 1.31, 1, Math.sin(a) * 1.31], 0.17, 0.12)
    b.gem(
      i % 3 ? 0xfd601b : 0xffdf82,
      [Math.sin(a) * 0.48, 1, Math.cos(a) * 0.48],
      [0.231, 1.17 + 0.37 * Math.sin(a), 0.24],
      [0.21 * Math.sin(a), 0, 0.25]
    )
  }
}
function coffer(m: Model, b: Model) {
  m.box(0x972f1c, [0, 0.38, 0], [1.39, 0.73, 0.87])
  m.box(dark, [0, 0.76, 0], [1.37, 0.18, 0.88])
  for (const x of [-0.59, 0, 0.59]) m.box(gold, [x, 0.43, 0], [0.114, 0.88, 0.94])
  for (const y of [0.13, 0.69]) m.box(gold, [0, y, 0], [1.44, 0.082, 0.91])
  b.gem(0xfff5a1, [0, 0.58, 0.5], [0.13, 0.21, 0.09])
}
function build(s: Place, origin: number, floor: Relief) {
  const root = new T.Group()
  const obstacles: { mesh: T.Mesh; box: Obstacle }[] = []
  for (const marker of structures[s.id]) {
    const { form } = marker,
      p = fromGlobal(origin, marker),
      h = floor.height(p.x, p.z)
    const m = new Model(),
      b = new Model(),
      hue = lands[s.zone].air
    if (form === 'camp') tent(m, b)
    else if (form === 'brazier') fire(m, b)
    else if (form === 'house') home(m, b, 0, 0, false, 7)
    else
      landmark(
        m,
        b,
        { kind: form === 'stone' ? 'waystone' : form === 'idol' ? 'relic' : form, x: 0, z: 0, r: marker.r },
        s.zone,
        hue
      )
    m.rod(0x4e4c57, [0, -0.93, 0], [0, 0.034, 0], marker.r * 1.2, marker.r, 8)
    for (const [data, mat] of [
      [m, lit],
      [b, unlit],
    ] as const) {
      if (!data.indices.length) continue
      const body = data.mesh(root, mat.clone())
      body.material.transparent = true
      body.position.set(p.x, h, p.z)
      const radius = form === 'house' ? 3.09 : form === 'camp' ? 1.92 : marker.r + 0.44
      obstacles.push({
        mesh: body,
        box: {
          x: p.x,
          z: p.z,
          width: radius,
          depth: form === 'house' ? 2.56 : radius,
          top: h + (form === 'house' ? 5.2 : 3.6),
        },
      })
    }
  }
  const chest = new T.Group()
  if (s.kind === 'cache') {
    const m = new Model(),
      b = new Model(),
      p = fromGlobal(origin, s)
    coffer(m, b)
    m.mesh(chest)
    b.mesh(chest, unlit)
    chest.position.set(p.x, floor.height(p.x, p.z), p.z)
    root.add(chest)
  }
  return { root, chest, obstacles }
}

export class Outposts {
  active = new Map<number, ReturnType<typeof build>>()
  constructor(
    private root: T.Group,
    private id: number,
    private floor: Relief
  ) {}
  update(at: Pos, claimed: number[]) {
    for (const s of places) {
      const d = dist(at, s)
      if (s.kind === 'town' && s.zone !== 8) continue
      let prop = this.active.get(s.id)
      if (d > 52 && prop) {
        prop.root.removeFromParent()
        prop.root.traverse(mesh => {
          if (mesh instanceof T.Mesh) {
            mesh.geometry.dispose()
            if (mesh.material !== lit && mesh.material !== unlit) mesh.material.dispose()
          }
        })
        this.active.delete(s.id)
      }
      if (d > 46) continue
      if (!prop) {
        prop = build(s, this.id, this.floor)
        this.root.add(prop.root)
        this.active.set(s.id, prop)
      }
      prop.chest.visible = !claimed[s.id]
    }
  }

  fade(player: T.Vector3, eye?: T.Vector3) {
    for (const prop of this.active.values()) {
      for (const { mesh: node, box } of prop.obstacles) {
        const material = node.material as T.Material
        const x = Math.abs(node.position.x - player.x),
          z = node.position.z - player.z
        const blocking = z > -0.22 && z < 5.3 && x < 2
        const alpha = clamp(Math.max(x - 1, Math.abs(z - 2.4) - 1.6), 0.16, 1)
        material.opacity = eye ? (blocksView(player, eye, box) ? 0 : 1) : blocking ? alpha : 1
        material.depthWrite = material.opacity > 0.79
      }
    }
  }
}
