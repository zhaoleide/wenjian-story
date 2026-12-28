import * as T from 'three'
import { type Pos, TAU, rnd } from './common'
import type { V } from './geometry'
const rgb = new Map<number, [number, number, number]>()
export const vec = (p: Pos, h = 0): V => [p.x, h, p.z]
export const polar = (p: Pos, a: number, r: number, y = 0.063): V => [p.x + Math.sin(a) * r, y, p.z + Math.cos(a) * r]
export const mix = (a: V, b: V, t: number): V => [
  a[0] + (b[0] - a[0]) * t,
  a[1] + (b[1] - a[1]) * t,
  a[2] + (b[2] - a[2]) * t,
]
const vertexShader = `
 attribute vec4 shade; varying vec4 tint; varying vec2 tex;
 void main(){tint=shade;tex=uv;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.0);}
`
// One small, seamless grain field for breaking up the edges of moving brush strokes.
const grain = (() => {
  const random = rnd(4731),
    bytes = new Uint8Array(128 * 128)
  for (let i = 0; i < bytes.length; i++) bytes[i] = Math.floor(random() * 256)
  const tex = new T.DataTexture(bytes, 128, 128, T.RedFormat)
  tex.wrapS = tex.wrapT = T.RepeatWrapping
  tex.magFilter = T.LinearFilter
  tex.minFilter = T.LinearMipMapLinearFilter
  tex.generateMipmaps = true
  tex.needsUpdate = true
  return tex
})()
const fragmentShader = `
 varying vec4 tint; varying vec2 tex;
 uniform sampler2D grain;
 void main(){
   float a=tint.a;
   if(tex.x>1.5){
     // Stretched fractal noise along a ribbon, with a hot edge and torn interior.
     vec2 p=vec2(tex.x*.126,tex.y*.079);
     float n=texture2D(grain,p).r;
     n=.52*n+.30*texture2D(grain,p*2.63+n*.009).r+.18*texture2D(grain,p*vec2(4.3,8.1)).r;
     float edge=tex.y + (n-.5)*tex.y*.84;
     a*= (1.-smoothstep(.0,.96,edge))*(.34+smoothstep(.22,.81,n)*1.27);
   } else if(tex.x>-1.5){float v=max(0.,1.-length(tex));a*=v*v*(0.6+0.4*v*v);}
   gl_FragColor=vec4(tint.rgb,a);
 }
`
// All additive ribbons, embers and spell geometry share a dynamic vertex stream.
export class Brush {
  g = new T.BufferGeometry()
  position: T.BufferAttribute
  hue: T.BufferAttribute
  uv: T.BufferAttribute
  n = 0
  opacity = 1
  floor?: (x: number, z: number) => number
  constructor(
    parent: T.Scene,
    blend: boolean,
    public max = 90000,
    order = blend ? 11 : 8
  ) {
    this.position = new T.BufferAttribute(new Float32Array(max * 3), 3).setUsage(T.DynamicDrawUsage)
    this.hue = new T.BufferAttribute(new Float32Array(max * 4), 4).setUsage(T.DynamicDrawUsage)
    this.uv = new T.BufferAttribute(new Float32Array(max * 2), 2).setUsage(T.DynamicDrawUsage)
    this.g.setAttribute('position', this.position)
    this.g.setAttribute('shade', this.hue)
    this.g.setAttribute('uv', this.uv)
    const mesh = new T.Mesh(
      this.g,
      new T.ShaderMaterial({
        vertexShader,
        fragmentShader,
        uniforms: { grain: { value: grain } },
        transparent: true,
        side: T.DoubleSide,
        depthWrite: false,
        blending: blend ? T.AdditiveBlending : T.NormalBlending,
      })
    )
    mesh.material.forceSinglePass = true
    mesh.renderOrder = order
    mesh.frustumCulled = false
    parent.add(mesh)
  }
  push(p: V, color: number, alpha: number, u = -2, v = -2) {
    if (this.n >= this.max) return
    let tone = rgb.get(color)
    if (!tone) {
      tone = [((color >> 16) & 255) / 255, ((color >> 8) & 255) / 255, (color & 255) / 255]
      rgb.set(color, tone)
    }
    this.position.setXYZ(this.n, p[0], p[1] + (this.floor?.(p[0], p[2]) ?? 0), p[2])
    this.hue.setXYZW(this.n, tone[0], tone[1], tone[2], alpha * this.opacity)
    this.uv.setXY(this.n++, u, v)
  }
  draw() {
    this.g.setDrawRange(0, this.n)
    for (const attr of [this.position, this.hue, this.uv]) {
      attr.clearUpdateRanges()
      if (this.n > 0) {
        attr.addUpdateRange(0, this.n * attr.itemSize)
        attr.needsUpdate = true
      }
    }
    this.n = 0
  }
  tri(a: V, b: V, d: V, c: number, o: number, ob = o, od = o) {
    this.push(a, c, o)
    this.push(b, c, ob)
    this.push(d, c, od)
  }
  quad(a: V, b: V, d: V, e: V, c: number, o: number, ob = o, od = o, oe = o) {
    this.tri(a, b, d, c, o, ob, od)
    this.tri(a, d, e, c, o, od, oe)
  }
  stroke(a: V, b: V, c: V, d: V, hue: number, opacity: number, alpha: number, from: number, to: number) {
    const u = 128 + from,
      v = 128 + to
    this.push(a, hue, opacity, u, 0)
    this.push(b, hue, alpha, v, 0)
    this.push(c, hue, alpha, v, 1)
    this.push(a, hue, opacity, u, 0)
    this.push(c, hue, alpha, v, 1)
    this.push(d, hue, opacity, u, 1)
  }
  glow(p: V, r: number, c: number, opacity: number, ground = false, s = 1) {
    const [x, y, z] = p,
      h = r * s * (ground ? 0 : 0.695),
      d = r * s * (ground ? 1 : -0.722)
    const a: V = [x - r, y - h, z - d],
      b: V = [x + r, y - h, z - d],
      k: V = [x + r, y + h, z + d],
      l: V = [x - r, y + h, z + d]
    this.push(a, c, opacity, -1, -1)
    this.push(b, c, opacity, 1, -1)
    this.push(k, c, opacity, 1, 1)
    this.push(k, c, opacity, 1, 1)
    this.push(l, c, opacity, -1, 1)
    this.push(a, c, opacity, -1, -1)
  }
  line(a: V, b: V, w: number, c: number, o: number, ob = o, w2 = w) {
    const dx = b[0] - a[0],
      dy = b[1] - a[1] - (b[2] - a[2]) * 1.06
    const inv = 0.5 / Math.max(0.00001, Math.hypot(dx * 0.96, dy * 0.71))
    const vy = dx * inv * 0.7,
      vx = -dy * inv * 0.7
    const p = (at: V, k: number): V => [at[0] + vx * k, at[1] + vy * k, at[2] - vy * k]
    this.quad(p(a, -w), p(a, w), p(b, w2), p(b, -w2), c, o, o, ob, ob)
  }
  ray(a: V, b: V, w: number, c: number, o: number, ob = o, w2 = w) {
    this.line(a, b, w * 3.4, c, o * 0.125, ob * 0.125, w2 * 3.4)
    this.line(a, b, w * 1.4, c, o * 0.63, ob * 0.63, w2 * 1.4)
    this.line(a, b, w * 0.42, 0xffffff, o, ob, w2 * 0.42)
  }
  band(
    p: Pos,
    r: number,
    w: number,
    c: number,
    o: number,
    start = 0,
    sweep = TAU,
    h = 0.06,
    innerOpacity = o,
    samples = 56
  ) {
    const k = Math.max(0.001, r - w)
    let a = polar(p, start, r, h),
      b = polar(p, start, k, h)
    for (let i = 1; i <= samples; i++) {
      const angle = start + (sweep * i) / samples,
        d = polar(p, angle, r, h),
        e = polar(p, angle, k, h)
      this.quad(a, b, e, d, c, o, innerOpacity, innerOpacity, o)
      a = d
      b = e
    }
  }
  arc(p: Pos, r: number, a: number, len: number, c: number, o: number, y0 = 0.64, y1 = 1.31, flip = 1, width = 0.38) {
    const N = 34
    for (let i = 0; i < N; i++) {
      const segment = (k: number, offset = 0): V => {
        const u = k / N
        return polar(
          p,
          a + (u - 0.5) * len * flip,
          r * (0.87 + 0.13 * Math.sin(u * Math.PI)) - offset * Math.sin(Math.PI * u),
          y0 + (y1 - y0) * u
        )
      }
      const light = o * Math.pow(Math.sin(((i + 0.5) * Math.PI) / N), 0.55)
      const A = segment(i),
        B = segment(i + 1)
      this.quad(A, B, segment(i + 1, width * 2.37), segment(i, width * 2.37), c, light * 0.75, light * 0.77, 0, 0)
      this.quad(A, B, segment(i + 1, width * 0.57), segment(i, width * 0.57), c, light, light, 0.1, 0.1)
      this.quad(A, B, segment(i + 1, 0.068), segment(i, 0.068), 0xfffee8, light, light, light * 0.67, light * 0.67)
    }
  }
  seal(p: Pos, r: number, c: number, o: number, spin: number, h = 0.07, elaborate = true) {
    this.band(p, r, 0.023 * r, c, o, 0, TAU, h)
    this.band(p, r * 0.943, 0.006 * r, c, o, 0, TAU, h)
    this.band(p, r * 0.774, 0.009 * r, c, o, 0, TAU, h)
    for (let i = 0; i < 8; i++) {
      const a = spin + (TAU * i) / 8,
        dx = 0.09
      const pt = (d: number, v: number) => polar(p, d, v * r, h)
      this.tri(pt(a - dx, 0.946), pt(a, 1.082), pt(a, 0.801), c, o * 0.18, o, o * 0.82)
      this.tri(pt(a + dx, 0.946), pt(a, 1.082), pt(a, 0.801), c, o * 0.18, o, o * 0.82)
      if (!elaborate) continue
      for (let j = 1; j <= 3; j++) {
        const d = a + TAU / 16
        const r0 = 0.773 + j * 0.039
        if ((i >> (j - 1)) & 1) {
          this.line(pt(d - 0.171, r0), pt(d - 0.026, r0), r * 0.015, c, o)
          this.line(pt(d + 0.026, r0), pt(d + 0.171, r0), r * 0.015, c, o)
        } else this.line(pt(d - 0.171, r0), pt(d + 0.171, r0), r * 0.015, c, o)
      }
      this.line(pt(a, 0.737), pt(a + (TAU * 3) / 8, 0.737), 0.014 * r, c, o * 0.55)
      this.line(pt(a, 0.737), pt(a + TAU / 4, 0.737), 0.01 * r, c, o * 0.52)
    }
    if (elaborate) this.band(p, r * 0.32, 0.018 * r, c, o * 0.6, 0, TAU, h)
  }
  sword(head: V, tail: V, w: number, c: number, o: number) {
    const a = mix(head, tail, 0.754),
      b = mix(head, tail, 0.927),
      tip = mix(head, tail, 0.24)
    const s: V = [-(tail[1] - head[1]) + (tail[2] - head[2]), (tail[0] - head[0]) * 0.7, (head[0] - tail[0]) * 0.7]
    const length = Math.hypot(...s) || 1
    const edge = (pt: V, k: number): V => [
      pt[0] + (s[0] * k) / length,
      pt[1] + (s[1] * k) / length,
      pt[2] + (s[2] * k) / length,
    ]
    this.line(head, a, 0, c, 0.25 * o, 0.364 * o, w * 3.6)
    this.line(tip, a, w * 2, c, 0.29 * o, 0.148 * o, w * 4)
    for (const d of [-1, 1]) {
      this.tri(head, edge(tip, w * 0.47 * d), tip, c, o)
      this.quad(tip, edge(tip, w * 0.47 * d), edge(a, w * 0.58 * d), a, c, o)
      this.tri(a, edge(mix(head, tail, 0.701), d * w * 1.49), b, 0xffdf91, 0.86 * o, o, 0.67 * o)
    }
    this.line(head, a, 0.006, 0xffffff, o, o, w * 0.36)
    this.ray(a, tail, w * 0.27, c, o * 0.77)
    this.glow(a, w * 2.6, c, o * 0.81)
  }
}
