import * as T from 'three'
import { TAU } from './common'
export type V = [number, number, number]
export type Row = [number, number, number, number?, number?] // height, width radius, depth radius, z and x centers
const origin: V = [0, 0, 0]
const baseGeos = new Map<string, T.BufferGeometry>()
function unit(key: string, builder: () => T.BufferGeometry) {
  let g = baseGeos.get(key)
  if (!g) {
    g = builder()
    baseGeos.set(key, g)
  }
  return g
}
const color = new T.Color(),
  v = new T.Vector3(),
  mat = new T.Matrix4(),
  q = new T.Quaternion(),
  normal = new T.Matrix3()
const ea = new T.Euler(),
  start = new T.Vector3(),
  end = new T.Vector3(),
  sc = new T.Vector3(),
  up = new T.Vector3(0, 1, 0)
export const lit = new T.MeshStandardMaterial({
  vertexColors: true,
  roughness: 0.77,
  metalness: 0.08,
  side: T.DoubleSide,
})
export const unlit = new T.MeshBasicMaterial({ vertexColors: true, side: T.DoubleSide })
export class Model {
  p: number[] = []
  n: number[] = []
  c: number[] = []
  indices: number[] = []
  private add(g: T.BufferGeometry, col: number, pos: V, scale: V, rot: V | T.Quaternion) {
    if (rot instanceof T.Quaternion) q.copy(rot)
    else q.setFromEuler(ea.set(...rot))
    mat.compose(start.set(...pos), q, sc.set(...scale))
    normal.getNormalMatrix(mat)
    color.setHex(col)
    const verts = g.getAttribute('position'),
      norms = g.getAttribute('normal'),
      base = this.p.length / 3
    for (let i = 0; i < verts.count; i++) {
      v.fromBufferAttribute(verts, i).applyMatrix4(mat)
      this.p.push(v.x, v.y, v.z)
      v.fromBufferAttribute(norms, i).applyNormalMatrix(normal)
      this.n.push(v.x, v.y, v.z)
      this.c.push(color.r, color.g, color.b)
      if (!g.index) this.indices.push(base + i)
    }
    if (g.index) for (let i = 0; i < g.index.count; i++) this.indices.push(base + g.index.getX(i))
    return this
  }
  box(c: number, p: V, s: V, r: V = origin) {
    return this.add(
      unit('box', () => new T.BoxGeometry()),
      c,
      p,
      s,
      r
    )
  }
  oval(c: number, p: V, s: V, r: V = origin, n = 10) {
    return this.add(
      unit('o' + n, () => new T.SphereGeometry(1, n, Math.max(5, (n * 0.64) | 0))),
      c,
      p,
      s,
      r
    )
  }
  rock(c: number, p: V, s: V, r: V = origin, n = 0) {
    return this.add(
      unit('r' + n, () => new T.DodecahedronGeometry(1, n)),
      c,
      p,
      s,
      r
    )
  }
  gem(c: number, p: V, s: V, r: V = origin) {
    return this.add(
      unit('gem', () => new T.OctahedronGeometry()),
      c,
      p,
      s,
      r
    )
  }
  rod(c: number, a: V, b: V, r1: number, r2 = r1, sides = 7) {
    start.set(...a)
    end.set(...b)
    const d = start.distanceTo(end)
    if (d < 0.00001) return this
    const ratio = Math.round((r2 / r1) * 100) / 100
    q.setFromUnitVectors(up, end.sub(start).normalize())
    return this.add(
      unit('c' + ratio + '_' + sides, () => new T.CylinderGeometry(ratio, 1, 1, sides)),
      c,
      [(a[0] + b[0]) / 2, (a[1] + b[1]) / 2, (a[2] + b[2]) / 2],
      [r1, d, r1],
      q
    )
  }
  path(c: number, pts: V[], r: number[], sides = 6) {
    for (let i = 1; i < pts.length; i++) this.rod(c, pts[i - 1], pts[i], r[i - 1], r[i] ?? r[i - 1], sides)
    return this
  }
  torus(c: number, p: V, r: number, tube: number, rot: V = origin, n = 20) {
    const k = Math.round((tube / r) * 1000) / 1000
    return this.add(
      unit('t' + k + '_' + n, () => new T.TorusGeometry(1, k, 5, n)),
      c,
      p,
      [r, r, r],
      rot
    )
  }
  tri(c: number, a: V, b: V, d: V) {
    const off = this.p.length / 3
    v.set(...b)
      .sub(start.set(...a))
      .cross(end.set(...d).sub(start))
      .normalize()
    color.setHex(c)
    this.p.push(...a, ...b, ...d)
    for (let i = 0; i < 3; i++) {
      this.c.push(color.r, color.g, color.b)
      this.n.push(v.x, v.y, v.z)
      this.indices.push(off + i)
    }
    return this
  }
  // Tailored surfaces with variable radii and offsets, used for folded silk, tails and hair.
  loft(c: number, rows: Row[], sides = 14, fold = 0) {
    const p = (row: Row, i: number): V => {
      const a = (TAU * i) / sides,
        f = 1 + Math.cos(a * 6) * fold
      return [(row[4] || 0) + row[1] * Math.sin(a) * f, row[0], (row[3] || 0) + row[2] * Math.cos(a) * f]
    }
    for (let j = 1; j < rows.length; j++)
      for (let i = 0; i < sides; i++) {
        const a = p(rows[j - 1], i),
          b = p(rows[j - 1], i + 1),
          d = p(rows[j], i + 1),
          e = p(rows[j], i)
        this.tri(c, a, b, d)
        this.tri(c, a, d, e)
      }
    return this
  }
  geometry() {
    const g = new T.BufferGeometry()
    g.setAttribute('position', new T.Float32BufferAttribute(this.p, 3))
    g.setAttribute('normal', new T.Float32BufferAttribute(this.n, 3))
    g.setAttribute('color', new T.Float32BufferAttribute(this.c, 3))
    g.setIndex(this.indices)
    return g
  }
  mesh(parent: T.Object3D, material: T.Material = lit, name = '', pos: V = origin) {
    const m = new T.Mesh(this.geometry(), material)
    m.position.set(...pos)
    m.name = name
    m.castShadow = material !== unlit
    m.receiveShadow = material !== unlit
    parent.add(m)
    return m
  }
}
export const gold = 0xf6be63,
  dark = 0x172036,
  silk = 0xfff8de,
  jade = 0x22c6c4,
  red = 0xcb291d
export function blade(color = 0x83eeff, trim = gold) {
  const m = new Model()
  m.rod(dark, [0, -0.57, 0], [0, 0.08, 0], 0.047, 0.05, 8).gem(trim, [0, -0.58, 0], [0.077, 0.111, 0.077])
  for (let i = 0; i < 5; i++) m.rod(trim, [0, -0.08 - i * 0.091, 0], [0, -0.1 - i * 0.091, 0], 0.053)
  m.gem(trim, [0, 0, 0], [0.31, 0.08, 0.085]).gem(trim, [0, 0.085, 0], [0.114, 0.187, 0.067])
  for (const d of [-1, 1]) {
    m.rod(trim, [0.16 * d, 0, 0], [0.32 * d, 0.14, 0], 0.057, 0)
    m.tri(color, [0, 0.08, 0.048 * d], [-0.087, 0.06, 0], [0, 1.82, 0.023 * d])
    m.tri(0xe7ffff, [0.087, 0.06, 0], [0, 0.08, 0.048 * d], [0, 1.82, 0.023 * d])
    m.tri(0xffffff, [0.085 * d, 0.06, 0], [0.067 * d, 1.62, 0], [0, 1.82, 0.02])
    m.tri(0xe7ffff, [0.065 * d, 1.62, 0], [0, 2, 0], [0, 1.8, -0.025])
  }
  m.rod(0xeeffff, [0, 0.2, 0], [0, 2, 0], 0.026, 0.005)
  m.gem(jade, [0, 0.04, 0], [0.061, 0.089, 0.11])
  return m
}
