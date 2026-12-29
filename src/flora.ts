import * as T from 'three'
import { Model, type V } from './geometry'
import { rnd, reduced, TAU, type Pos } from './common'
import { biome, cell, cellSize, edge, hash, landHeight, lands, origins, radius, river } from './land'
import { lane, woodland } from './range'
import type { Relief } from './terrain'

// Reuse meshes as the player crosses the continent. One material per shape, with
// per-instance tint, leaves and a clear line of sight through the foreground.
type Frame = { center: T.Vector2; view: T.Vector3; clock: number }
function wind(material: T.MeshLambertMaterial, frame: Frame, sway = 0) {
  material.onBeforeCompile = shader => {
    shader.uniforms.eye = { value: frame.center }
    shader.uniforms.sight = { value: frame.view }
    shader.uniforms.breeze = {
      get value() {
        return frame.clock
      },
    }
    shader.vertexShader =
      'uniform vec2 eye; uniform vec3 sight; uniform float breeze; varying float curtain;\n' +
      shader.vertexShader.replace(
        '#include <begin_vertex>',
        `#include <begin_vertex>
      vec2 offset=instanceMatrix[3].xz-eye;
      if(sight.z>0.) {
        float depth = dot(offset,sight.xy);
        float side = abs(dot(offset,vec2(sight.y,-sight.x)));
        curtain = smoothstep(.75,2.8,side) + smoothstep(sight.z,sight.z+2.8,depth) + 1.-smoothstep(-1.,0.,depth);
      } else {
        curtain=smoothstep(.55,2.85,abs(offset.x))+smoothstep(3.5,8.0,offset.y)+1.-smoothstep(-1.,0.,offset.y);
      }
      transformed.x+=sin(breeze*1.65+instanceMatrix[3].x+position.z*.76)*${sway.toFixed(3)}*position.y;
      `
      )
    shader.fragmentShader =
      'varying float curtain;\n' +
      shader.fragmentShader.replace(
        '#include <alphatest_fragment>',
        `
      #include <alphatest_fragment>
      if (curtain < .99 && fract(gl_FragCoord.x*.754877+gl_FragCoord.y*.56984)>curtain*.82+.16) discard;
      `
      )
    if (material.map)
      shader.fragmentShader = shader.fragmentShader.replace(
        '#include <map_fragment>',
        `
      vec4 sprig=texture2D(map,vMapUv);
      float intensity=dot(sprig.rgb,vec3(.95,.31,.07));
      diffuseColor.rgb *= .17+intensity*1.48;
      diffuseColor.a *= sprig.a;
    `
      )
  }
  material.customProgramCacheKey = () => String(sway) + String(!!material.map)
  return material
}

function crown(seed: number) {
  const trunk = new Model(),
    r = rnd(seed),
    bark = 0x543332
  trunk.path(
    bark,
    [
      [0, -0.25, 0],
      [0.14, 1, 0],
      [-0.12, 2.2, 0],
      [0.14, 3.6, 0],
    ],
    [0.28, 0.225, 0.14, 0.046],
    7
  )
  for (let k = 0; k < 5; k++) {
    const a = (TAU * k) / 5
    trunk.rod(bark, [0, 0.32, 0], [0.81 * Math.cos(a), -0.064, 0.79 * Math.sin(a)], 0.182, 0.013, 5)
  }
  const points: number[] = [],
    uv: number[] = [],
    colors: number[] = [],
    indices: number[] = []
  const q = new T.Quaternion(),
    v = new T.Vector3(),
    euler = new T.Euler()
  for (let i = 0; i < 10; i++) {
    const a = i * 2.38,
      d = (1.6 - 0.123 * i) * (0.67 + r() * 0.52)
    const center: V = [d * Math.sin(a), 2.12 + i * 0.195 + r() * 0.3, d * Math.cos(a)]
    trunk.path(
      bark,
      [[0.01, 1.21 + 0.13 * i, 0], [center[0] * 0.78, center[1] - 0.46, center[2] * 0.73], center],
      [0.094, 0.044, 0.012],
      5
    )
    for (let j = 0; j < 7; j++) {
      const t = j * 0.898 + r() * 0.3,
        h = r() * 0.72 - 0.39,
        size = 0.83 + r() * 0.85
      const off = points.length / 3
      const brightness = 0.55 + i * 0.053 + h * 0.42
      q.setFromEuler(euler.set(-1.21 + (r() - 0.5) * 1.96, (r() - 0.5) * 1.1, t, 'YXZ'))
      for (const [x, y] of [
        [0, 0],
        [0, 1],
        [1, 1],
        [1, 0],
      ]) {
        v.set(x - 0.5, y - 0.5, 0)
          .multiplyScalar(size)
          .applyQuaternion(q)
        points.push(center[0] + v.x + 0.56 * Math.cos(t), center[1] + v.y + h, center[2] + v.z + 0.56 * Math.sin(t))
        uv.push(x, y)
        colors.push(brightness, brightness, brightness)
      }
      indices.push(off, off + 2, off + 1, off, off + 3, off + 2)
    }
  }
  const geo = new T.BufferGeometry()
  geo.setIndex(indices)
  geo.setAttribute('position', new T.Float32BufferAttribute(points, 3))
  geo.setAttribute('uv', new T.Float32BufferAttribute(uv, 2))
  geo.setAttribute('color', new T.Float32BufferAttribute(colors, 3))
  geo.computeVertexNormals()
  return { trunk: trunk.geometry(), leaves: geo }
}

function bamboo() {
  const m = new Model(),
    r = rnd(39)
  for (let j = 0; j < 6; j++) {
    const x = r() - 0.5,
      z = r() - 0.5,
      h = 2.9 + r() * 2.8,
      f = (r() - 0.5) * 1.38
    m.rod(0x449442, [x, -0.15, z], [x + f, h, z], 0.074, 0.041, 5)
    for (let k = 2; k < 9; k++) {
      const a = x + (f * k) / 9,
        b = (h * k) / 9
      m.rod(0x9dba60, [a, b, z], [a, b + 0.035, z], 0.073, 0.074, 5)
      if (k > 4)
        for (let n = 0; n < 10; n++) {
          const s = n * 2.4
          m.tri(
            n % 2 ? 0x8cae43 : 0x45864e,
            [a, b, z],
            [a + 0.11, b + 0.17, z + 0.02],
            [a + Math.cos(s), b + 0.51 - r() * 0.92, z + Math.sin(s) * 0.83]
          )
        }
    }
  }
  return m.geometry()
}

function pine(){
  const m=new Model()
  m.rod(0x614549,[0,-.1,0],[0,4.86,0],.23,.06)
  for(let i=0;i<5;i++){
    const y=1+i*.75,r=1.64-i*.23
    m.rod(0x224857,[0,y,0],[0,y+1.83,0],r,.043,8)
    m.rod(i%2?0xb6e9ff:0xedffff,[0,y+.23,0],[0,y+1.97,0],r*.92,.001,8)
  }
  return m.geometry()
}
function monument(){
  const m=new Model()
  m.rock(0x514768,[0,0,0],[1.21,.84,.97])
  m.gem(0x8aeaff,[.14,1.87,0],[.34,2.37,.156],[0,0,-.23])
  m.rod(0xffce75,[-.63,3.72,0],[1.74,3.14,0],.097)
  m.rod(0x2d2445,[.55,3.43,0],[.9,4.79,0],.128)
  for(let i=0;i<4;i++){
    const x=.58+.093*i,y=3.5+.37*i
    m.gem(0xe7b451,[x,y,0],[.18,.15,.17])
  }
  return m.geometry()
}
function ash(){
  const m=new Model()
  m.path(0x312835,[[0,-.05,0],[.14,1.36,0],[-.22,2.72,.1],[.24,4,.09]],[.28,.19,.127,.036])
  for(let i=0;i<5;i++){
    const x=Math.cos(i*2.4),z=Math.sin(i*2.4),y=1+i*.47
    m.path(0x342837,[[-.1,y,0],[x,y+.47,z],[1.43*x,y+1.45,1.43*z]],[.14,.081,.008])
    m.rod(0x453245,[x,y+.47,z],[1.94*x,y+.85,1.92*z],.062,0)
  }
  return m.geometry()
}
function basalt(mineral = false) {
  const m = new Model(),
    r = rnd(131)
  for (let k = 0; k < 6; k++) {
    const a = (TAU * k) / 6,
      s = k ? 0.48 + r() * 0.51 : 1,
      x = Math.sin(a) * k * 0.136,
      z = Math.cos(a) * k * 0.123
    if (mineral)
      m.gem(
        k ? 0xa5bbe2 : 0xffffff,
        [x, 0.18, z],
        [s * 0.42, s * (1.3 + r() * 0.87), s * 0.38],
        [z * 0.74, a, -x * 0.83]
      )
    else
      m.rock(
        k % 2 ? 0xb7bab9 : 0xe7eeed,
        [x, 0.12, z],
        [s * 0.79, (0.4 + r() * 0.64) * s, 0.83 * s],
        [0.1, a, 0.12],
        0
      )
  }
  return m.geometry()
}
function grass(bloom = false) {
  const m = new Model(),
    r = rnd(773)
  for (let k = 0; k < 14; k++) {
    const x = r() * 1.65 - 0.825,
      z = r() * 1.24 - 0.62,
      a = k * 2.4,
      h = 0.12 + r() * 0.37
    const tip: V = [x + Math.cos(a) * 0.21, h, z + Math.sin(a) * 0.19]
    m.tri(k % 2 ? 0x9aa98a : 0xeef6da, [x, -0.055, z], [x + 0.046 + r() * 0.06, 0, z + 0.03], tip)
    if (bloom && k % 3 === 1) m.gem(0xffffff, tip, [0.085, 0.058, 0.084])
  }
  return m.geometry()
}

const stone = [0x717980, 0x587375, 0xaccbe7, 0x553c42, 0x465676, 0xb38f89, 0x60547f, 0xcaab81, 0x45568d]
const greens = [0x95b14b, 0x78b85d, 0xc6e5fc, 0xd77b3c, 0x55c4bc, 0x9cb84a, 0x9e8afa, 0xe4c575, 0x659ad0]
const petals = [0xffb748, 0xffda82, 0xe3f9ff, 0xff7138, 0x61edff, 0xffb6d9, 0xe581ff, 0xffdc74, 0xb2dbff]

class Grove {
  mesh: T.InstancedMesh<T.BufferGeometry, T.MeshLambertMaterial>
  private axis = new T.Object3D()
  private tone = new T.Color()
  constructor(group: T.Group, g: T.BufferGeometry, mat: T.MeshLambertMaterial, limit = 240, shadow = true) {
    const m = (this.mesh = new T.InstancedMesh(g, mat, limit))
    m.castShadow = shadow
    m.receiveShadow = true
    m.frustumCulled = false
    m.count = 0
    m.instanceMatrix.setUsage(T.DynamicDrawUsage)
    group.add(m)
  }
  add(x: number, y: number, z: number, size: number, rot: number, hue = 0xffffff, brightness = 1) {
    const m = this.mesh
    if (m.count >= m.instanceMatrix.count) return
    const node = this.axis
    node.position.set(x, y, z)
    node.rotation.y = rot
    node.scale.setScalar(size)
    node.updateMatrix()
    m.setMatrixAt(m.count, node.matrix)
    m.setColorAt(m.count++, this.tone.setHex(hue).multiplyScalar(brightness))
  }
}
type CoverDetail = Pos & { zone: number; size: number; rot: number; h: number; flower: boolean }
function clusters(i: number, j: number) {
  const x0 = i * cellSize,
    z0 = j * cellSize
  const cover: CoverDetail[] = []
  const random = rnd(Math.floor(hash(i, j, 137) * 2 ** 32))
  for (let k = 0; k < 136; k++) {
    const x = x0 + random() * cellSize,
      z = z0 + random() * cellSize
    if (radius(x, z) > edge - 1 || river(x, z) < 1.65 || lane(x, z) < 1.75) continue
    const p = biome(x, z)
    const v = 0.26 * Math.cos(0.35 * x - 0.16 * z) + 0.24 * Math.cos(0.64 * z + 0.32 * x)
    if (v < -0.17) continue
    const size = 0.65 + v + random() * 0.69
    cover.push({ x, z, size, rot: random() * TAU, zone: p, h: landHeight(x, z), flower: random() < 0.19 })
  }
  return cover
}

export class Flora {
  root = new T.Group()
  frame: Frame = { center: new T.Vector2(), view: new T.Vector3(), clock: 0 }
  trees: Grove[]
  grasses = new Map<number, CoverDetail[]>()
  last: Pos = { x: Infinity, z: Infinity }
  constructor(
    private floor: Relief,
    private id: number,
    leaf: T.Texture
  ) {
    const { trunk, leaves } = crown(84)
    const grow = (geo: T.BufferGeometry, sway = 0, count = 240, shadow = true, map: T.Texture | null = null) => {
      const mat = new T.MeshLambertMaterial({ side: T.DoubleSide, vertexColors: true, map, alphaTest: map ? 0.4 : 0 })
      return new Grove(this.root, geo, wind(mat, this.frame, sway), count, shadow)
    }
    this.trees = [
      grow(trunk),
      grow(leaves, 0.011, 240, true, leaf),
      grow(bamboo(), 0.015),
      grow(basalt()),
      grow(basalt(true)),
      grow(grass(), 0.21, 1320, false),
      grow(grass(true), 0.185, 650, false),
      grow(pine(),.015),grow(monument()),grow(ash()),
    ]
  }
  update(pos: Pos, t: number, camera?: Pos) {
    const x = camera ? camera.x - pos.x : 0,
      z = camera ? camera.z - pos.z : 0
    const range = Math.hypot(x, z)
    this.frame.view.set(x / (range || 1), z / (range || 1), range)
    const o = origins[this.id],
      set = this.trees
    this.frame.center.set(pos.x, pos.z)
    this.frame.clock = reduced ? 0 : t
    if ((pos.x - this.last.x) ** 2 + (pos.z - this.last.z) ** 2 < 3.8) return
    this.last = { x: pos.x, z: pos.z }
    const px = o.x + pos.x,
      pz = o.z + pos.z
    for (const item of set) item.mesh.count = 0
    const current = new Set<number>()
    for (let a = cell(px - 44); a <= cell(px + 44); a++)
      for (let b = cell(pz - 44); b <= cell(pz + 44); b++) {
        for (const tree of woodland(a, b)) {
          const d2 = (tree.x - px) ** 2 + (tree.z - pz) ** 2
          if (d2 > 44 * 44) continue
          const x = tree.x - o.x,
            z = tree.z - o.z,
            y = this.floor.height(x, z) - 0.08,
            i = biome(tree.x, tree.z),
            s = tree.size * (1 - smoothEdge(34, 44, d2)),
            r = tree.rot
          const type = tree.type
          if (type === 'grove' && i === 1) set[2].add(x, y, z, s, r)
          else if (type==='grove'&&i===2)set[7].add(x,y,z,s,r)
          else if (type==='grove'&&i===6&&r<4.6)set[8].add(x,y,z,s,r)
          else if (type==='grove'&&((i===3&&r>=2.6)||(i===8&&r<=3.84)||(i===4&&r<2.97)))set[9].add(x,y,z,s,r)
          else if (type === 'obelisk' || (i === 3 && type === 'grove' && r < 2.6)) {
            set[4].add(x, y, z, s * 1.39, r, lands[i].air)
            set[3].add(x, y, z, s * 0.94, r, stone[i])
          } else if (type === 'grove' && !(i === 3 && r < 4.5)) {
            set[0].add(x, y, z, s, r)
            set[1].add(x, y, z, s, r, lands[i].leaf, 0.66 + r * 0.114)
          } else set[3].add(x, y, z, s, r, stone[i], 0.77 + r * 0.064)
        }
        if (Math.abs(a * cellSize + 12 - px) > 41 || Math.abs(b * cellSize + 12 - pz) > 41) continue
        const key = (a + 64) * 128 + b
        current.add(key)
        if (!this.grasses.has(key)) this.grasses.set(key, clusters(a, b))
        for (const q of this.grasses.get(key)!) {
          const d2 = (q.x - px) ** 2 + (q.z - pz) ** 2
          if (d2 > 29 ** 2) continue
          const size = q.size * (1 - smoothEdge(21, 29, d2))
          const m = q.flower ? 6 : 5
          set[m].add(q.x - o.x, q.h - 0.024, q.z - o.z, size, q.rot, (q.flower ? petals : greens)[q.zone])
        }
      }
    for (const k of this.grasses.keys()) if (!current.has(k)) this.grasses.delete(k)
    for (const item of set) {
      const m = item.mesh
      m.visible = m.count > 0
      m.instanceMatrix.needsUpdate = true
      if (m.instanceColor) m.instanceColor.needsUpdate = true
    }
  }
}
const smoothEdge = (from: number, to: number, d2: number) => Math.max(0, (d2 - from * from) / (to * to - from * from))
