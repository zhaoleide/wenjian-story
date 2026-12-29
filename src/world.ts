import * as T from 'three'
import { clamp, TAU, rnd, reduced, type Pos } from './common'
import { Model, blade, lit, unlit, gold, type V } from './geometry'
import { regions } from './data'
import { roads, type Site } from './route'
import { home, lantern, span } from './settlement'
import court from '../assets/court.webp'
import maple from '../assets/maple.webp'
import ground from '../assets/lands.webp'
import pavements from '../assets/pavements.webp'
import { blocksView, type Obstacle } from './camera'
import { Outposts } from './outposts'
import { Flora } from './flora'
import { Relief, waterFS, waterVS } from './terrain'
import { origins, lands, globalPoint, biome, district, smooth, villages } from './land'
import { landmark } from './landmarks'

const tiles: T.Texture[] = []
export let courtMap: T.Texture
let branchMap: T.Texture, pavingMap: T.Texture
export async function loadFloors(renderer?: T.WebGLRenderer) {
  const loader = new T.TextureLoader()
  const [tex, atlas, leaves, paving] = await Promise.all([
    loader.loadAsync(court),
    loader.loadAsync(ground),
    loader.loadAsync(maple),
    loader.loadAsync(pavements),
  ])
  pavingMap = paving
  pavingMap.colorSpace = T.SRGBColorSpace
  pavingMap.anisotropy = 6
  branchMap = leaves
  branchMap.colorSpace = T.SRGBColorSpace
  branchMap.anisotropy = 2
  tex.colorSpace = T.SRGBColorSpace
  tex.anisotropy = 8
  courtMap = tex
  // First sight of an outpost should not stall flight while a 1254px atlas uploads.
  for (const map of [pavingMap, courtMap, branchMap]) renderer?.initTexture(map)
  for (let i = 0; i < 4; i++) {
    const c = document.createElement('canvas'),
      w = Math.floor(atlas.image.width / 2)
    c.width = c.height = w - 6
    c.getContext('2d')!.drawImage(atlas.image, (i % 2) * w + 3, (i >> 1) * w + 3, w - 6, w - 6, 0, 0, w - 6, w - 6)
    const t = new T.CanvasTexture(c)
    t.colorSpace = T.SRGBColorSpace
    t.wrapS = t.wrapT = T.MirroredRepeatWrapping
    t.anisotropy = 8
    tiles.push(t)
  }
  atlas.dispose()
}
export function extent(m: Pick<Site, 'rx' | 'rz' | 'power'>, a: number) {
  const p = m.power
  return Math.pow(Math.abs(Math.sin(a) / m.rx) ** p + Math.abs(Math.cos(a) / m.rz) ** p, -1 / p)
}
const ink = 0x1c3141,
  rock = 0x546170,
  wood = 0x83271b
const seasons = [0xe73912, 0x36a85e, 0xa8d6ef, 0xcd471d, 0x599a91, 0xfba2ba, 0xb96dd6, 0xe9b74c]
export function pagoda(m: Model, x: number, y: number, z: number, w: number, h: number, n: number, color = ink) {
  // Tiered eaves with concave roof ridges, raised corners and brass finials.
  const e = (s: number, side: number, a: number, level: number): V => [
    x + Math.sin(a) * s + Math.cos(a) * side,
    y + level,
    z + Math.cos(a) * s - Math.sin(a) * side,
  ]
  for (let i = 0; i < 4; i++) {
    const a = (i * TAU) / 4
    for (let j = 0; j < 14; j++) {
      const dx = j / 7 - 1,
        next = dx + 1 / 7
      const point = (d: number, v: number) =>
        e(w * (0.22 + v * 0.78), w * d * (0.22 + v * 0.78), a, h * (1 - v) ** 2 + 0.26 * v * h * Math.abs(d) ** 3)
      for (let r = 0; r < 4; r++) {
        const p = point(dx, r / 4),
          q = point(next, r / 4),
          b = point(dx, (r + 1) / 4),
          k = point(next, (r + 1) / 4)
        m.tri(color, p, q, b)
        m.tri(color, b, q, k)
        m.rod(j === 0 ? gold : 0x436074, p, b, 0.013 * w, 0.014 * w, 4)
      }
      m.rod(gold, point(dx, 1), point(next, 1), w * 0.022, w * 0.022, 5)
    }
    const v = e(w, w, a, h * 0.26)
    m.rod(gold, v, [v[0], v[1] + w * 0.17, v[2]], w * 0.043, 0)
  }
  m.box(ink, [x, y + h, z], [0.47 * w, 0.08 * w, 0.47 * w]).rod(
    gold,
    [x, y + h, z],
    [x, y + h + 0.42 * w, z],
    0.09 * w,
    0
  )
  if (n > 0) {
    m.box(wood, [x, y + h + 0.21 * w, z], [0.78 * w, 0.43 * w, 0.78 * w])
    pagoda(m, x, y + h + 0.42 * w, z, w * 0.78, h * 0.84, n - 1)
  }
}
export function gate(m: Model, b: Model, z: number, tint: number) {
  for (const s of [-1, 1]) {
    const x = 2.04 * s
    m.box(rock, [x, 0.21, z], [0.94, 0.42, 1.03]).box(ink, [x, 0.52, z], [0.76, 0.2, 0.85])
    m.rod(wood, [x, 0.62, z], [x, 3.62, z], 0.223, 0.191, 10)
    for (const y of [0.73, 1, 2.87, 3.52]) m.rod(gold, [x, y, z], [x, y + 0.095, z], 0.244, 0.244, 10)
    m.rod(wood, [x, 2.71, z], [3.06 * s, 3.45, z], 0.104)
    lamp(m, b, x + 1.22 * s, 2.27, z, tint, 0.93, true)
  }
  m.box(wood, [0, 3.52, z], [7.36, 0.36, 0.52]).box(gold, [0, 3.3, z], [7.4, 0.061, 0.54])
  m.box(wood, [0, 2.94, z], [5.76, 0.2, 0.28]).box(ink, [0, 3.23, z + 0.31], [1.79, 0.81, 0.12])
  for (let i = -1; i <= 1; i++) m.gem(gold, [i * 0.49, 3.24, z + 0.39], [0.147, 0.235, 0.064])
  for (let k = -1; k <= 1; k++) {
    const w = k === 0 ? 1.95 : 1.14,
      x = k * 2.88
    m.box(wood, [x, 3.79, z], [w * 1.64, 0.45, 1.4])
    pagoda(m, x, 3.9 + (k === 0 ? 0.4 : 0), z, w, 1.02, 0)
  }
}
function lamp(m: Model, b: Model, x: number, y: number, z: number, glow: number, s = 1, hang = false) {
  if (!hang) {
    m.box(ink, [x, y + 0.115 * s, z], [0.76 * s, 0.23 * s, 0.76 * s])
      .box(rock, [x, y + 0.31 * s, z], [0.59 * s, 0.16 * s, 0.59 * s])
      .rod(ink, [x, y + 0.36 * s, z], [x, y + 1.29 * s, z], 0.254 * s, 0.17 * s, 5)
      .box(rock, [x, y + 1.25 * s, z], [0.76 * s, 0.13 * s, 0.76 * s])
    y += 1.61 * s
    for (const d of [-1, 1])
      for (const e of [-1, 1])
        m.rod(
          ink,
          [x + d * 0.23 * s, y - 0.3 * s, z + e * 0.23 * s],
          [x + d * 0.23 * s, y + 0.3 * s, z + e * 0.23 * s],
          0.044 * s
        )
    m.box(ink, [x, y + 0.31 * s, z], [0.86 * s, 0.09 * s, 0.86 * s])
    m.rod(rock, [x, y + 0.34 * s, z], [x, y + 0.61 * s, z], 0.6 * s, 0.16 * s, 4).gem(
      gold,
      [x, y + 0.7 * s, z],
      [0.12 * s, 0.24 * s, 0.12 * s]
    )
    b.box(glow, [x, y, z], [0.44 * s, 0.55 * s, 0.44 * s])
  } else {
    m.rod(gold, [x, y, z], [x, y + 1.32, z], 0.017)
    m.rod(wood, [x, y - 0.74 * s, z], [x, y - 0.31 * s, z], 0.08 * s, 0.055 * s)
    b.oval(0xfa3812, [x, y, z], [0.284 * s, 0.37 * s, 0.282 * s])
    b.rod(0xffbc42, [x, y - 0.071 * s, z], [x, y + 0.042 * s, z], 0.288 * s)
    for (const d of [-1, 1]) m.rod(gold, [x, y + d * 0.34 * s, z], [x, y + d * 0.39 * s, z], 0.17 * s)
  }
}
function tree(m: Model, x: number, z: number, s: number, base: number, random: () => number, low = false) {
  const bark = 0x4b2d2d,
    skew = (random() - 0.5) * 1.2
  m.path(
    bark,
    [
      [x, -0.12, z],
      [x + skew, 0.95 * s, z],
      [x - 0.12, s * 1.96, z + 0.1],
      [x + skew, 2.86 * s, z],
    ],
    [0.4 * s, 0.28 * s, 0.21 * s, 0.105 * s]
  )
  for (let i = 0; i < 6; i++) {
    const a = (i * TAU) / 6
    m.rod(bark, [x, 0.28, z], [x + s * Math.sin(a), 0.008, z + s * Math.cos(a)], 0.18 * s, 0.018 * s, 5)
  }
  const tint = new T.Color(base)
  const sprays = low ? 6 : 9
  const material = new T.MeshLambertMaterial({ side: T.DoubleSide, map: branchMap, alphaTest: 0.39 })
  if (base !== seasons[0]) {
    material.onBeforeCompile = shader => {
      shader.fragmentShader = shader.fragmentShader.replace(
        '#include <map_fragment>',
        `#include <map_fragment>
        float gray=diffuseColor.r*.86+diffuseColor.g*.3;
        diffuseColor.rgb=vec3(${tint.r.toFixed(5)},${tint.g.toFixed(5)},${tint.b.toFixed(5)})*(.4+1.4*gray)+.14*gray;
      `
      )
    }
    material.customProgramCacheKey = () => String(base)
  }
  const sprig = new T.InstancedMesh(new T.PlaneGeometry(1, 1), material, (low ? 7 : 11) * sprays)
  const node = new T.Object3D(),
    tone = new T.Color()
  sprig.castShadow = true
  sprig.receiveShadow = true
  for (let j = 0; j < (low ? 7 : 11); j++) {
    const a = j * 2.4,
      d = (1.06 + random() * 0.65) * (1 - 0.053 * j) * s
    const X = x + skew * 0.6 + d * Math.sin(a),
      Z = z + d * Math.cos(a),
      y = (2.03 + j * 0.132 + random() * 0.44) * s
    const joint: V = [x + 0.59 * (X - x), y - 0.63 * s, z + 0.58 * (Z - z)]
    m.path(bark, [[x + 0.2 * skew, (1.11 + j * 0.099) * s, z], joint, [X, y, Z]], [0.131 * s, 0.074 * s, 0.02 * s], 5)
    const r = s * (0.75 + random() * 0.5)
    for (let k = 0; k < sprays; k++) {
      const b = (TAU * k) / sprays + random() * 0.23,
        rad = r * (0.22 + random() * 0.31)
      const yk = random() * 0.62 - 0.27
      node.position.set(X + Math.sin(b) * rad, y + yk * r, Z + Math.cos(b) * rad)
      node.scale.setScalar(r * (0.91 + random() * 0.54))
      node.rotation.set(-1.33 + (random() - 0.5) * 1.5, random() - 0.5, -b, 'YXZ')
      node.updateMatrix()
      sprig.setMatrixAt(j * sprays + k, node.matrix)
      sprig.setColorAt(j * sprays + k, tone.setScalar(0.57 + yk * 0.73 + random() * 0.59))
    }
  }
  return sprig
}
function reeds(m: Model, x: number, z: number, s: number, seed: () => number) {
  for (let i = 0; i < 9; i++) {
    const X = x + (seed() - 0.5) * 1.1,
      Z = z + (seed() - 0.5) * 1.1,
      h = s * (2 + seed() * 2.3),
      dx = (seed() - 0.5) * 1.63
    m.rod(0x2e6036, [X, 0, Z], [X + dx, h, Z], 0.08, 0.041, 5)
    for (let j = 1; j < 8; j++) {
      const a = X + (dx * j) / 8,
        b = (h * j) / 8
      m.rod(0x819841, [a, b, Z], [a, b + 0.031, Z], 0.082)
      if (j < 4) continue
      for (let k = 0; k < 7; k++) {
        const d = seed() * TAU
        m.tri(
          seed() > 0.5 ? 0x558c48 : 0x82a630,
          [a, b, Z],
          [a + 0.11, b + 0.11, Z + 0.08],
          [a + 0.76 * Math.cos(d), b + 0.48 - seed() * 0.74, Z + 0.59 * Math.sin(d)]
        )
      }
    }
  }
}

type Blocker = {
  mesh: T.Mesh
  x: number
  z: number
  r: number
  roof?: Omit<Obstacle, 'x' | 'z'>
  closeOnly?: boolean
}

function clean(group: T.Group) {
  group.removeFromParent()
  group.traverse(m => {
    if (m instanceof T.Mesh) {
      m.geometry.dispose()
      if (m.material !== lit && m.material !== unlit) m.material.dispose()
      if (m instanceof T.InstancedMesh) m.dispose()
    }
  })
}

// A chapter's streets, NPC sets and shrines remain in their original local coordinates.
class Settlement {
  root = new T.Group()
  occluders: Blocker[] = []
  private stages = this.build()
  ready = false
  constructor(public id: number) {}
  advance(immediate: boolean) {
    // The loading strip is wider than the camera. Amortize architecture over
    // several frames in flight. Fast travel and saves can arrive inside the strip.
    const start = performance.now()
    do {
      if (this.stages.next().done) {
        this.ready = true
        break
      }
    } while (immediate || performance.now() - start < 2)
  }
  private *build() {
    const id = this.id
    const m = regions[id],
      root = this.root,
      seed = rnd(197689 + id)
    const route = roads[id]
    for (const s of route.sites) {
      if (s.id >= 5 || s.id === 4) {
        const variant = [0, 0, 0, 0, 0, 2, 3, 0, 3, 1][s.id]
        const radius = [0, 0, 0, 0, 4.44, 6.8, 8.03, 8.18, 6.63, 10.23][s.id]
        const geo = new T.CircleGeometry(radius, 108).rotateX(-Math.PI / 2)
        const uv = geo.getAttribute('uv')
        const [cx, cy] = [
          [313, 292],
          [942, 292],
          [313, 919],
          [941, 919],
        ][variant]
        for (let j = 0; j < uv.count; j++) {
          uv.setXY(j, cx / 1254 + (uv.getX(j) - 0.5) * 0.462, 1 - cy / 1254 + (uv.getY(j) - 0.5) * 0.455)
        }
        const relief = new T.Mesh(
          geo,
          new T.MeshStandardMaterial({
            map: pavingMap,
            color: [0xe5dcc6, 0xcaddbc, 0xeaf4ff, 0xe09b83, 0x93c9ce, 0xf7dbde, 0xbeb5ee, 0xffefc5][id],
            roughness: 0.7,
          })
        )
        relief.position.set(s.x, -0.003, s.z)
        relief.receiveShadow = true
        root.add(relief)
      }
    }
    if (id === 0 || id === 5 || id === 7) {
      const w = id === 0 ? 21 : 14.6
      const disk = new T.Mesh(
        new T.CircleGeometry(w / 2, 120).rotateX(-Math.PI / 2),
        new T.MeshStandardMaterial({
          map: courtMap,
          color: [0xd4eeee, 0xffefe1, 0xffead5][id === 0 ? 0 : id === 5 ? 1 : 2],
          roughness: 0.83,
        })
      )
      disk.receiveShadow = true
      root.add(disk)
    }
    const scenery = new Model(),
      glow = new Model(),
      leaves = new Model()
    const streetLight = (x: number, z: number, size: number) => {
      const stone = new Model(),
        light = new Model()
      lamp(stone, light, x, 0, z, m.glow, size)
      for (const mesh of [stone.mesh(root, lit.clone()), light.mesh(root, unlit.clone())]) {
        mesh.material.transparent = true
        this.occluders.push({ mesh, x, z, r: 0.48, roof: { width: 0.56, depth: 0.56, top: 2.6 }, closeOnly: true })
      }
    }
    const makeTree = (x: number, z: number, s: number, far = false) => {
      const branch = new Model()
      const crown = tree(branch, x, z, s, seasons[id], seed, far)
      root.add(crown)
      if (!far) {
        const material = lit.clone()
        material.transparent = true
        crown.material.transparent = true
        crown.material.alphaTest = 0.05
        this.occluders.push({ mesh: crown, x, z, r: 2.4 * s })
        const mesh = branch.mesh(root, material)
        this.occluders.push({ mesh, x, z, r: 2.13 * s })
      } else branch.mesh(root, lit)
    }
    const base = m.base === 1 ? 0xafd4e7 : id === 3 ? 0x533842 : id === 7 ? 0xb7ab90 : 0x455860
    for (const road of [route.bridges[0]]) {
      const deck = new Model(),
        fire = new Model()
      span(deck, fire, { ...road, start: road.start - 4.36, end: road.end + 4.36 }, id)
      deck.mesh(root)
      fire.mesh(root, unlit)
    }

    for (const s of route.sites) {
      yield
      if (s.id === 3) continue
      const quay = new Model(),
        shine = new Model()
      const town = s.id === 0
      if (town) {
        for (const d of [-1, 1]) {
          makeTree(s.x + 13 * d, s.z - 8, 1.3)
          streetLight(s.x + 4.2 * d, s.z - 12.7, 0.91)
        }
      }
      if (town) {
        // Each slab samples a different patch of the flagstone atlas. Keep its bevel and weathering aligned with the lane.
        const slabs = new Model()
        for (let j = -11; j <= 11; j++) {
          const x = s.x + 0.44 * Math.sin(j * 0.22)
          for (let k = -2; k <= 2; k++) {
            slabs.box(
              [0xd5c5b5, 0xe0d2b9, 0xc7beae, 0xcac2b4][Math.floor(seed() * 4)],
              [x + k * 1.4, -0.025, s.z + j],
              [1.378, 0.056, 0.974]
            )
          }
          for (const d of [-1, 1]) quay.box(0x686259, [x + d * 3.69, -0.024, s.z + j], [0.32, 0.064, 0.97])
        }
        const flagstone = lit.clone()
        flagstone.map = tiles[3]
        flagstone.color.setHex([0xffefdd, 0xf1fff6, 0xddeeff, 0xe0a894, 0xb0cddd, 0xffebe8, 0xddd7ed, 0xfff1d6][id])
        flagstone.onBeforeCompile = shader => {
          shader.fragmentShader = shader.fragmentShader.replace(
            '#include <map_fragment>',
            `
          vec3 tile=texture2D(map,vMapUv).rgb;
          float mineral=dot(tile,vec3(.22,.68,.1));
          diffuseColor.rgb *= clamp(.24 + mineral*2.2, .2, .91);
          `
          )
        }
        const street = slabs.mesh(root, flagstone)
        const verts = street.geometry.attributes.position,
          uv: number[] = []
        // Do not sample masonry joints inside an individual tile.
        for (let v = 0; v < verts.count; v++) {
          const dx = verts.getX(v) - s.x,
            dz = verts.getZ(v) - s.z,
            row = Math.round(dz)
          const offset = dx - 0.44 * Math.sin(row * 0.22),
            col = Math.round(offset / 1.4)
          const patch = Math.abs(col + row * 2) % 3
          const cx = [0.834, 0.514, 0.182][patch]
          uv.push(
            cx + (row % 2 ? 0.187 : -0.18) * (offset - col * 1.4),
            0.484 + (col % 2 ? 0.123 : -0.114) * (dz - row)
          )
        }
        street.geometry.setAttribute('uv', new T.Float32BufferAttribute(uv, 2))
        for (const h of [-6.75, 7.8]) {
          for (const d of [-1, 1]) {
            const x = s.x + d * 5.1,
              z = s.z + h
            quay.rod(wood, [x, 0.03, z], [x, 4, z], 0.1, 0.078).gem(gold, [x, 4.16, z], [0.139, 0.24, 0.139])
          }
          for (let k = -5; k <= 5; k++) {
            const p = (u: number): V => [s.x + u, 3.47 + 0.02 * u * u, s.z + h]
            if (k < 5) quay.rod(0x63211c, p(k), p(k + 1), 0.022)
            if (k % 2 === 0 && k !== 0)
              lantern(
                quay,
                shine,
                s.x + k,
                p(k)[1] - 0.46,
                s.z + h,
                0.77,
                [0xff491d, 0xfaaa42, 0x77dcff, 0xff7b19, 0x8dfbe9, 0xff89ae, 0xb7a7ff, 0xffde84][id]
              )
          }
        }
      }
      if (id !== 3 && id !== 2)
        for (let j = 0; j < 510; j++) {
          const u = seed() * TAU,
            r = extent(s, u) * Math.pow(seed(), 0.36)
          const x = s.x + r * Math.sin(u),
            z = s.z + r * Math.cos(u)
          quay.tri(
            j % 3 ? seasons[id] : 0xf9bc5d,
            [x, 0.02, z],
            [x + 0.117, 0.022, z + 0.08],
            [x - 0.041, 0.023, z + 0.147]
          )
        }
      if (quay.indices.length) quay.mesh(root)
      if (shine.indices.length) shine.mesh(root, unlit)
    }
    for (const o of route.solids) {
      yield
      const { x, z, kind } = o
      if (['chime', 'flag', 'totem', 'shrine', 'waystone', 'relic'].includes(kind)) {
        const body = new Model(),
          lanterns = new Model()
        landmark(body, lanterns, o, id, m.glow)
        if (kind === 'chime') pagoda(body, x, 3.86, z, 2.05, 1.07, 0)
        for (const [geometry, mat] of [
          [body, lit],
          [lanterns, unlit],
        ] as const) {
          if (!geometry.indices.length) continue
          const mesh = geometry.mesh(root, mat.clone())
          mesh.material.transparent = true
          this.occluders.push({ mesh, x, z, r: o.r + 0.45 })
        }
      }
      if (kind === 'house' || kind === 'booth') {
        const building = new Model(),
          windows = new Model()
        if (id === 6 || id === 7) {
          if (kind === 'house') {
            pagoda(building, x, 0, z, 2.3, 1.16, id === 6 ? 2 : 3, id === 7 ? 0x263f63 : 0x302044)
            for (const d of [-1, 1]) lantern(building, windows, x + 1.39 * d, 1.76, z + 1.88, 0.97, m.glow)
          } else {
            building.rod(base, [x, 0, z], [x, 0.42, z], 1.67, 1.49, 10)
            building.rod(gold, [x, 0.43, z], [x, 0.54, z], 1.48, 1.42, 10)
            for (let n = 0; n < 6; n++) {
              const xx = x + Math.sin((n * TAU) / 6) * 1.14,
                zz = z + Math.cos((n * TAU) / 6) * 1.14
              building.gem(id === 6 ? 0x683578 : 0x7787a1, [xx, 0.97, zz], [0.39, 0.86, 0.38])
              windows.gem(m.glow, [xx, 1.93, zz], [0.07, 0.135, 0.07])
            }
            windows.torus(m.glow, [x, 2.22, z], 1.21, 0.042).gem(m.glow, [x, 2.22, z], [0.49, 1.29, 0.47])
          }
        } else home(building, windows, x, z, kind === 'booth', id)
        for (const obj of [building.mesh(root, lit.clone()), windows.mesh(root, unlit.clone())]) {
          obj.material.transparent = true
          const roof =
            kind === 'house' ? { width: 3.09, depth: 2.56, top: 6.9 } : { width: 2.14, depth: 1.76, top: 3.61 }
          this.occluders.push({ mesh: obj, x, z, r: o.r + 0.59, roof })
        }
      }
      if (kind === 'tree') makeTree(x, z, 1.11 + seed() * 0.34)
      if (kind === 'bamboo') reeds(scenery, x, z, 0.96, seed)
      if (kind === 'rock' || kind === 'crystal' || kind === 'sword') {
        const size = o.r
        scenery
          .rock(base, [x, 0.19, z], [size * 0.85, 0.83 * size, size * 0.89], [0.18, 0.73, -0.34])
          .rock(
            rock,
            [x - 0.55 * size, 0.11, z + 0.39 * size],
            [size * 0.57, 0.53 * size, size * 0.55],
            [0.13, 0.99, 0.49]
          )
          .rock(
            base,
            [x + 0.64 * size, 0.086, z + 0.36 * size],
            [size * 0.36, 0.41 * size, size * 0.43],
            [0.68, 0.56, 0.75]
          )
        if (kind === 'crystal') {
          for (let i = 0; i < 7; i++)
            scenery.gem(
              i % 2 ? m.glow : base,
              [x + seed() - 0.5, 0.66, z + seed() - 0.5],
              [0.26, 1.01 + seed(), 0.26],
              [seed() - 0.5, seed() * 6, seed() - 0.5]
            )
        } else if (kind === 'sword') {
          const v = blade(m.glow).mesh(root, lit, '', [x, 3.32, z])
          v.scale.setScalar(1.63)
          v.rotation.set(Math.PI, 0.72, 0.156)
        }
      } else if (kind === 'lamp') streetLight(x, z, 1.08)
      else if (kind === 'column') {
        const column = new Model(),
          gem = new Model()
        column
          .box(rock, [x, 0.18, z], [1.61, 0.36, 1.61])
          .rod(id === 7 ? wood : base, [x, 0.21, z], [x, 3.81, z], 0.52, 0.44, 10)
          .box(ink, [x, 3.81, z], [1.2, 0.33, 1.2])
        for (const y of [0.5, 1, 3.5]) column.rod(gold, [x, y, z], [x, y + 0.11, z], 0.56)
        gem.gem(m.glow, [x, 4.22, z], [0.29, 0.55, 0.29])
        for (const mesh of [column.mesh(root, lit.clone()), gem.mesh(root, unlit.clone())]) {
          mesh.material.transparent = true
          this.occluders.push({ mesh, x, z, r: 0.88 })
        }
      }
    }
    if (id === 0 || id === 4 || id === 5 || id === 7) {
      const posts = new Model(),
        lanterns = new Model()
      const z = -m.rz - 0.08
      gate(posts, lanterns, z, m.glow)
      for (const mesh of [posts.mesh(root, lit.clone()), lanterns.mesh(root, unlit.clone())]) {
        mesh.material.transparent = true
        this.occluders.push({ mesh, x: 0, z, r: 1.2, roof: { width: 4.35, depth: 1.35, top: 6.6 }, closeOnly: true })
      }
    }
    if (id === 0 || id === 5 || id === 1) {
      // Clumps of scattering leaves around the trees break up the ground texture.
      for (let i = 0; i < 1800; i++) {
        const a = seed() * TAU,
          r = extent(m, a) * Math.pow(seed(), 0.26),
          x = r * Math.sin(a),
          z = r * Math.cos(a)
        const c = [seasons[id], seasons[id], id === 5 ? 0xffc9cd : 0xffad33][i % 3]
        leaves.tri(c, [x, 0.015, z], [x + seed() * 0.145, 0.022, z + seed() * 0.12], [x + 0.02, 0.025, z + 0.129])
      }
    }
    scenery.mesh(root)
    glow.mesh(root, unlit)

    if (leaves.indices.length) leaves.mesh(root).castShadow = false
  }
}
export class World {
  root = new T.Group()
  sun = new T.DirectionalLight()
  fog: T.Fog
  water: T.ShaderMaterial
  motes: T.InstancedMesh
  clock = 0
  occluders: Blocker[] = []
  village?: Settlement
  ground: Relief
  flora: Flora
  posts: Outposts
  surface: T.Mesh
  zone = 0
  prop = new T.Object3D()
  twilight?: (p: Pos, t: number, festival:boolean) => void
  constructor(public id: number) {
    const m = regions[id],
      root = this.root
    this.fog = new T.Fog(m.fog, 23, 49)
    const sun = this.sun
    sun.color.setHex(m.sun)
    sun.intensity = id === 4 || id === 6 ? 1.82 : 2.62
    sun.position.set(-12, 19, -7)
    sun.castShadow = true
    sun.shadow.mapSize.set(2048, 2048)
    Object.assign(sun.shadow.camera, { left: -23, right: 23, top: 23, bottom: -23, near: 0.1, far: 69 })
    sun.shadow.bias = -0.00038
    sun.shadow.normalBias = 0.021
    sun.shadow.camera.updateProjectionMatrix()
    const hemi = new T.HemisphereLight(m.sky, m.ground, 1.64)
    const fill = new T.DirectionalLight(0xffedde, 0.57)
    fill.position.set(2, 4, 7)
    root.add(sun, sun.target, hemi, fill)
    this.water = new T.ShaderMaterial({
      uniforms: {
        t: { value: 0 },
        origin: { value: new T.Vector2(origins[id].x, origins[id].z) },
        c: { value: new T.Color(m.pool) },
      },
      vertexShader: waterVS,
      fragmentShader: waterFS,
    })

    this.ground = new Relief(id, tiles)
    this.posts = new Outposts(root, id, this.ground)
    this.flora = new Flora(this.ground, id, branchMap)
    root.add(this.flora.root)
    this.surface = new T.Mesh(new T.PlaneGeometry(240, 240).rotateX(-Math.PI / 2), this.water)
    root.add(this.ground.root, this.surface)
    const lane = { x: villages[0].x - origins[id].x, z: villages[0].z - origins[id].z }
    const goldLights = [
      [-4.23, -1.36],
      [4.3, -1.3],
      [-2.4, -6.24],
      [0.1, 6.92],
    ].map(([u, v]) => {
      const flame = new T.PointLight(0xff9654, 28, 10, 1.85)
      flame.position.set(lane.x + u, 2.88, lane.z + v)
      root.add(flame)
      return flame
    })
    const nightSky = new T.Color(0x8393f2),
      sunset = new T.Color(0xb6dcff),
      river = new T.Color(0x124463)

    const blue = new T.Color(),
      air = new T.Color(),
      ambient = new T.Color(),
      pool = new T.Color(),
      sky = new T.Color()
    this.twilight = (p, t,festival) => {
      const area = regions[this.zone] ?? regions[6]
      const weather=festival?1:.5-.5*Math.cos(t*.061+this.zone*2.14)
      const dusk = Math.max(1 - smooth(13, 35, Math.hypot(p.x - lane.x, p.z - lane.z)),this.zone===0||this.zone===4?weather*.93:weather*.33)
      const lightning=this.zone===8?Math.max(0,Math.cos(t*1.91))**64:0
      const marsh = this.zone === 4 || this.zone === 6 || this.zone === 8
      ambient.setHex(this.zone === 8 ? 0x8ebefa : area.sky).lerp(nightSky, dusk)
      hemi.color.lerp(ambient,festival?.28:.08)
      hemi.groundColor.lerp(blue.setHex(area.ground), 0.08)
      hemi.intensity = 1.64 - dusk * 0.41+lightning*.73
      sun.color.lerp(air.setHex(area.sun).lerp(sunset, dusk), 0.08)
      sun.intensity += ((marsh ? 1.93 : 2.62) - dusk * 1.52 + lightning*1.33 - sun.intensity) * (festival?.29:.1)
      fill.intensity = 0.57 - dusk * 0.23
      this.water.uniforms.c.value.lerp(pool.setHex(this.zone === 8 ? 0x197ec2 : area.pool).lerp(river, dusk), 0.08)
      this.fog.color.lerp(sky.setHex(this.zone === 8 ? 0x394582 : area.fog).lerp(river, dusk), 0.08)
      goldLights.forEach((light, n) => (light.intensity = (28 + 2.1 * Math.sin(t * 3 + n)) * dusk))
    }
    const flake = new Model()
    if (id === 0 || id === 1 || id === 5) {
      flake
        .tri(0xffffff, [0, 0, -0.091], [-0.061, 0.035, 0.012], [0.062, 0, 0.004])
        .tri(0xffffff, [0.002, 0, 0.103], [-0.062, 0.034, -0.024], [0.079, -0.005, -0.056])
    } else flake.gem(0xffffff, [0, 0, 0], [0.033, 0.056, 0.035])
    this.motes = new T.InstancedMesh(flake.geometry(), unlit.clone(), reduced ? 45 : 310)
    this.motes.frustumCulled = false
    root.add(this.motes)
  }

  prepare(p: Pos, visits: number[]) {
    const v = globalPoint(this.id, p)
    this.ground.update(v)
    this.posts.update(v, visits)
    this.surface.position.set(p.x, -0.126, p.z)
    this.zone = biome(v.x, v.z)
    const area = district(v.x, v.z)
    const a = origins[area],
      dx = v.x - a.x,
      dz = v.z - a.z
    if (area < 8 && area !== this.village?.id && Math.abs(dx) < 192 && Math.abs(dz - 54) < 181) {
      if (this.village) clean(this.village.root)
      const town = (this.village = new Settlement(area))
      const x = a.x - origins[this.id].x,
        z = a.z - origins[this.id].z
      town.root.position.set(x, 0, z)
      this.root.add(town.root)
      this.occluders = []
    }
    const town = this.village
    if (town && !town.ready) {
      const { x, z } = town.root.position
      town.advance(Math.abs(p.x - x) < 157 && Math.abs(p.z - z - 54) < 137)
      if (town.ready) this.occluders = town.occluders.map(o => ({ ...o, x: o.x + x, z: o.z + z }))
    }
  }
  update(dt: number, p: Pos, camera: T.Vector3, focus: T.Vector3, dialogue: number, festival = false, close = false) {
    this.clock += dt
    const t = reduced ? 0 : this.clock
    this.flora.update(p, t, close ? camera : undefined)
    this.posts.fade(focus, close ? camera : undefined)
    this.water.uniforms.t.value = t
    this.twilight?.(p, t,festival)
    const dummy = this.prop
    const y0 = this.ground.height(p.x, p.z)
    ;(this.motes.material as T.MeshBasicMaterial).color.setHex(lands[this.zone].air)
    const sx = Math.round(p.x * 2) / 2,
      sz = Math.round(p.z * 2) / 2
    this.sun.position.set(sx - 12, 23, sz - 7)
    this.sun.target.position.set(sx, 0, sz)
    for (let i = 0; i < this.motes.count; i++) {
      const k = 0.48 + (i % 7) * 0.17,
        u = t * k,
        fire = this.zone === 3 || this.zone === 6 || this.zone === 8
      const x = ((i * 73.75 + u * 0.77) % 32) - 16,
        z = ((i * 23.176) % 30) - 15 + 0.57 * Math.cos(i + u)
      const y = (i * 7.7 + u * (fire ? 0.72 : 0.61)) % 7
      dummy.position.set(
        x + Math.round((p.x - x) / 32) * 32 + 0.48 * Math.sin(u + i),
        y0 + (fire ? y : 7 - y),
        z + Math.round((p.z - z) / 30) * 30
      )
      dummy.scale.setScalar((0.51 + k * 0.31) * clamp((7 - y) * 0.4, 0.25, 1))
      dummy.rotation.set(u + i, u * 2, i + u * 0.43)
      dummy.updateMatrix()
      this.motes.setMatrixAt(i, dummy.matrix)
    }
    this.motes.instanceMatrix.needsUpdate = true
    const vx = camera.x - focus.x,
      vz = camera.z - focus.z
    const distance = Math.hypot(vx, vz) || 1
    for (const o of this.occluders) {
      const u = o.x - focus.x,
        v = o.z - focus.z
      const depth = (u * vx + v * vz) / distance,
        side = Math.abs(u * vz - v * vx) / distance
      const block =
        close && o.roof
          ? blocksView(focus, camera, { x: o.x, z: o.z, ...o.roof })
          : !o.closeOnly &&
            depth >= -0.28 &&
            depth < distance + o.r &&
            side < o.r + 0.71 + dialogue * 0.65 &&
            ((depth - o.r) * camera.y) / distance < 5.65
      const mat = o.mesh.material as T.Material
      if (o.mesh instanceof T.InstancedMesh) mat.alphaTest = block ? 0.02 : Math.min(0.37, mat.opacity * 0.75)
      if (close) mat.opacity = block ? 0 : 1
      else mat.opacity += ((block ? 0.13 - dialogue * 0.109 : 1) - mat.opacity) * clamp(dt * 11)
      mat.depthWrite = mat.opacity > 0.75
    }
  }

  dispose() {
    this.ground.dispose()
    clean(this.root)
    this.sun.shadow.dispose()
  }
}
