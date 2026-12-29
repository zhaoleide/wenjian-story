import * as T from 'three'
import { TAU, clamp, reduced, type Pos } from './common'
import type { PlayerModel } from './hero'
import type { V } from './geometry'
import type { Finish } from './regalia'
import { Brush, mix, polar, vec } from './paint'

// This pass uses actual world space. Terrain is only sampled by the floor seal.
// The weapon, clasp and feathers follow their animated joints even on sloping ground.
const point = new T.Vector3()
const at = (m: T.Object3D, x = 0, y = 0, z = 0): V => point.set(x, y, z).applyMatrix4(m.matrixWorld).toArray()
type Sample = { time: number; tip: V; hilt: V; wings: V[]; center: V }
export class RelicLight {
  private f: Brush
  private last: (Finish | null)[] = []
  private path: Sample[] = []
  private pose = -1
  private flash = -1
  constructor(scene: T.Scene) {
    this.f = new Brush(scene, true, 15000, 10)
  }
  reset() {
    this.path = []
    this.last = []
    this.flash = -1
    this.f.draw()
  }
  private sparkle(p: V, r: number, c: number, o: number) {
    const [x, y, z] = p,
      f = this.f
    f.glow(p, r * 2, c, o * 0.87)
    f.glow(p, r * 0.6, 0xfff7d0, o)
    f.line([x - r, y, z], p, 0, c, 0, o, r * 0.16)
    f.line([x + r, y, z], p, 0, c, 0, o, r * 0.16)
    f.line([x, y - r, z + r], p, 0, c, 0, o, r * 0.13)
    f.line([x, y + r, z - r], p, 0, c, 0, o, r * 0.13)
  }
  private sword(s: Finish, a: V, b: V, t: number, action: boolean) {
    const f = this.f,
      pulse = 0.9 + 0.1 * Math.sin(t * 4)
    const o = (0.129 + 0.907 * s.shine) * pulse,
      d = s.depth
    f.glow(a, 0.24 + 0.052 * d, s.glow, o * 0.89)
    const u = (t * 0.74) % 1
    for (let j = 0; j <= 8; j++) {
      const k = j / 8
      const p = mix(a, b, k)
      f.glow(p, 0.159 + 0.045 * d, s.glow, o * (0.34 + 0.17 * Math.sin(k * Math.PI)))
    }
    if (s.quality === 4 || s.plus >= 5) {
      const number = 1 + (s.quality === 4 ? 1 : 0) + (s.plus >= 10 ? 1 : 0)
      for (let k = 0; k < number; k++) {
        const v = (t * 1.118 + k / number) % 1
        const p = mix(a, b, v)
        p[1] += 0.082 + 0.044 * Math.sin(v * TAU)
        f.glow(p, 0.146 + 0.019 * d, s.quality === 4 ? 0xffbe47 : s.gem, o * 0.94)
      }
    }
    if (d > 1) {
      f.ray(a, b, 0.022 + 0.005 * d, s.edge, 0.43 * o, 0.85 * o)
      this.sparkle(mix(a, b, u), 0.132 + 0.015 * d, s.edge, o * Math.sin(u * Math.PI))
    }
    if (d >= 3) {
      for (const sign of [-1, 1]) {
        const edge = (q: number): V => {
          const v = q * 7 - t * 4,
            z = (0.114 + 0.013 * d) * Math.sin(Math.PI * q) * sign
          const [x, y, h] = mix(a, b, q)
          return [x + Math.cos(v) * z, y + Math.sin(v) * z, h + Math.sin(v * 0.8) * z]
        }
        let prev = a
        for (let j = 1; j <= 15; j++) {
          const p = edge(j / 15)
          f.line(prev, p, 0.024, s.gem, (j / 15) * o)
          prev = p
        }
      }
      this.sparkle(b, 0.104 + 0.016 * d, s.edge, o)
    }
    if(s.seal===2){
      const head=(t*.68)%1, power=s.plus>=5?2:1
      for(let side=0;side<power;side++){
        const path=(v:number):V=>{
          const [x,y,z]=mix(a,b,v)
          const th=v*9-t*6+side*Math.PI, radius=(.17+.15*Math.sin(v*Math.PI))*(s.plus===10?1.19:1)
          return [x+Math.cos(th)*radius,y+Math.sin(th)*radius,z+.09*Math.cos(th)]
        }
        for(let i=0;i<22;i++){
          const q=i/22, p=path(q)
          f.ray(p,path(q+1/22),.046,side ? 0xb76cff:0x72feff,.74*o)
        }
        if(s.plus===10){
          for(let i=0;i<16;i++){
            const q=head-.023*i
            if(q<0)break
            const pt=path(q),w=(1-i/17)*.16
            f.glow(pt,w*3,0x799aff,.63)
            f.ray(pt,path(q+.031),w,0x76eeff,.94)
            if(i===0)for(const sign of [-1,1]){
              f.line(pt,[pt[0]+sign*.12,pt[1]+.18,pt[2]-.12],.05,0xffd867,1,.31,.004)
              this.sparkle([pt[0]+sign*.053,pt[1],pt[2]],.06,0xcfffff,.92)
            }
          }
        }
      }
    }
    if (s.set === 4 && (d >= 1.4 || s.quality >= 2)) {
      let v = a
      for (let i = 1; i <= 14; i++) {
        const w = mix(a, b, i / 14),
          q = Math.sin(i * 2.37 + t * 14) * (0.067 + s.depth * 0.008) * Math.sin((i * Math.PI) / 14)
        w[0] += q
        w[1] -= q
        w[2] += q * 0.69
        f.ray(v, w, 0.033 + 0.003 * d, s.gem, o * 0.94)
        v = w
      }
    }
    for (let i = 1; i < this.path.length; i++) {
      const v = this.path[i - 1],
        p = this.path[i],
        fade = clamp(1 - (t - p.time) / 0.24)
      const amount = fade ** 1.72 * o * (action ? 0.74 : 0.32)
      f.quad(v.tip, p.tip, mix(p.hilt, p.tip, 0.37), mix(v.hilt, v.tip, 0.37), s.glow, amount, amount, 0, 0)
      f.ray(v.tip, p.tip, 0.055 + (0.042 * d) / 6, s.edge, amount)
    }
  }
  private seal(f: Brush, s: Finish, center: Pos, t: number, combat: boolean, h: number) {
    const d = s.depth,
      c = s.glow
    const r = 0.87 + 0.112 * d
    const spin = t * 0.344
    const before = f.opacity
    f.opacity *= (combat ? 0.53 : 0.88) * (0.84 + 0.16 * Math.cos(t * 2.1)) * (0.261 + 0.79 * s.shine)
    f.glow(vec(center, h), r * 1.31, c, 0.62, true)
    f.band(center, r, 0.057, c, 0.78, 0, TAU, h, 0.18, 72)
    f.band(center, r * 0.9, 0.019, s.edge, 0.84, 0, TAU, h)
    const count = d >= 6 ? 12 : d >= 3 ? 8 : 4
    for (let i = 0; i < count; i++) {
      const a = spin + (TAU * i) / count
      const pt = (angle: number, rad: number) => polar(center, angle, rad * r, h + 0.024)
      const tip = pt(a, 1.12),
        mid = pt(a, 0.91)
      for (const sign of [-1, 1]) {
        const p = pt(a + sign * 0.081, 0.937)
        f.tri(tip, mid, p, i % 2 ? c : s.edge, 0.84, 0.39, 0.77)
        if (d >= 1.44) {
          const inner = pt(a + sign * 0.17, 0.695)
          f.line(mid, inner, 0.026, c, 0.87)
          f.line(inner, pt(a, 0.34), 0.022, s.edge, 0.54, 0.16)
        }
      }
      if (d >= 2.7) {
        const u = (0.36 * TAU) / count
        f.band(center, r * 1.032, 0.034, s.edge, 0.7, a + u * 0.33, u * 2.1, h, 0.7, 10)
        f.glow(tip, 0.266, s.glow, 0.89, true)
        const v = -spin + (TAU * i) / count
        for (let k = 0; k < 3; k++) {
          const rad = 0.59 + 0.047 * k
          f.line(pt(v - 0.116, rad), pt(v + ((i + k) % 2) * 0.12, rad), 0.021, s.edge, 0.74)
        }
      }
      if (d >= 5) {
        const q = (t * 0.654 + i * 0.382) % 1
        const p = polar(center, a, r * (1 + 0.07 * Math.sin(q * TAU)), h + q * 0.35 + 0.031)
        f.glow(p, 0.119, s.edge, 0.88 * Math.sin(q * Math.PI))
        f.band(center, r * 1.109, 0.016, c, 0.64, a + 0.036, TAU / count - 0.072, h, 0.56, 10)
      }
    }
    f.opacity = before
  }

  private halo(h: PlayerModel, s: Finish, t: number) {
    const f = this.f
    const r = 0.42 + 0.054 * s.depth,
      height = 0.751
    const crest = h.relics.crest
    if (crest?.visible) {
      const count = s.tier === 9 ? 7 : s.tier === 8 ? 8 : 4
      for (let k = 0; k < count; k++) {
        const a = s.tier === 9 ? (k - 3) * 0.484 : s.tier === 8 ? (k * TAU) / 8 : 1.02 + k * 0.39
        const radius = r * (s.tier === 9 ? (k === 3 ? 2.44 : 2.17) : s.tier === 8 ? 1.96 : 1.31)
        const v = at(crest, radius * Math.sin(a), radius * Math.cos(a), 0)
        this.sparkle(v, 0.138 + 0.044 * Math.sin(t * 4.1 + k), s.edge, 0.83)
      }
    }
    const orb = (k: number, q = 1) => at(h.body, Math.sin(k) * r * q, height + Math.cos(k) * r * q, -0.576)
    for (let i = 0; i < 60; i++) {
      const a = (i * TAU) / 60 - t * 0.21,
        b = a + TAU / 60
      f.line(orb(a), orb(b), 0.024, s.glow, 0.71)
      if (i % 5 !== 4) f.line(orb(a, 1.09), orb(b, 1.09), 0.012, s.edge, 0.78)
      if (i % 2 === 0) f.line(orb(a, 1.09), orb(a, i % 10 === 0 ? 1.253 : 1.151), 0.024, s.edge, 0.76, 0.15)
      if (s.tier === 6 && i % 3 === 0) {
        const r = i % 6 === 0 ? 1.46 : 1.27
        f.tri(orb(a - 0.072, 1.13), orb(a + 0.072, 1.13), orb(a, r), s.edge, 0.04, 0.04, 0.84)
        f.line(orb(a, 1.111), orb(a, r + 0.031), 0.019, s.glow, 0.26, 0.85)
      }
      if (i % 10 === 0) this.sparkle(orb(a, 1.181), 0.081, s.edge, 0.89)
    }
  }
  draw(h: PlayerModel, ground: Brush, t: number, moving: boolean, action: boolean, combat: boolean, quiet = false) {
    const relics = h.relics,
      { styles, wings, moons } = relics,
      f = this.f
    const riding = h.seated.visible,
      air = relics.skySword.visible
    const [sword, robe, ring, jewel] = styles
    if (reduced) t = 0
    const changed = styles.some((s, i) => this.last[i] !== s)
    const pose = riding ? 2 : air ? 1 : h.hand.visible ? 0 : 3
    if (changed || this.pose !== pose) {
      if (changed && this.last.length && !reduced && !quiet) this.flash = t
      this.last = styles.slice()
      this.path.length = 0
      this.pose = pose
    }
    if (!styles.some(Boolean) || h.root.rotation.x > 1) {
      this.path.length = 0
      f.draw()
      return
    }
    h.root.updateMatrixWorld(true)
    const origin = h.root.position
    const center = at(h.root, 0, h.height, 0)
    const blade = riding ? relics.sheathed : air ? relics.skySword : h.sword
    const tip = at(blade, 0, 2),
      hilt = at(blade, 0, 0.094)
    f.opacity = (quiet ? 0.69 : combat ? 0.71 : 1) * (riding ? 0.61 : 1)
    const ends = wings.map(w => at(w.mesh, ...w.tips[0]))
    const old = this.path[0]
    if (
      old &&
      (Math.hypot(old.center[0] - center[0], old.center[1] - center[1], old.center[2] - center[2]) > 3 ||
        t < old.time ||
        t - old.time > 0.242)
    )
      this.path.length = 0
    if (!reduced && (!this.path.length || t - old.time > 1 / 128)) {
      this.path.unshift({ time: t, tip, hilt, wings: ends, center })
      while (this.path.length > 18 || (this.path.length > 0 && t - this.path[this.path.length - 1].time > 0.268))
        this.path.pop()
    }
    if (sword && pose !== 3) this.sword(sword, hilt, tip, t, action)
    const flash = t - this.flash
    if (this.flash >= 0 && flash < 0.96 && !quiet) {
      const tone = (robe ?? sword ?? ring ?? jewel)!.edge
      const alpha = (1 - flash / 0.96) ** 2
      f.glow(center, 2.22, tone, 0.51 * alpha)
      for (let i = 0; i < 24; i++) {
        const a = i * 2.4 + flash * 2.1,
          r = 0.56 + 1.88 * (1 - alpha)
        const v = polar(origin, a, r, center[1] - 0.72 + flash * (0.8 + (1.73 * (i % 7)) / 6))
        this.sparkle(v, 0.071 + 0.12 * alpha, tone, alpha)
      }
    }
    if (robe) {
      const d = robe.depth,
        pulse = robe.shine * (0.844 + 0.144 * Math.sin(t * 3.07)) * (riding ? 0.61 : 1)
      const crown = at(h.body, 0, 1.23 + 0.027 * d, 0.087)
      f.glow(crown, 0.254 + 0.047 * d, robe.glow, pulse * 0.57)
      if (d > 2) this.sparkle(crown, 0.073 + 0.011 * d, robe.edge, pulse)
      for (const sign of [-1, 1]) {
        const p = at(h.body, sign * 0.39, 0.601, -0.031)
        f.glow(p, 0.26 + 0.052 * d, robe.glow, pulse * 0.56)
        if (d > 1) f.glow(at(h.arms[sign === 1 ? 1 : 0], 0, -0.61), 0.319, robe.glow, 0.5 * pulse)
      }
      if (!riding && d >= 5.25 && !quiet) this.halo(h, robe, t)
      for (const [id, wing] of wings.entries()) {
        const base = at(wing.mesh, 0, 0, 0)
        const n = wing.tips.length
        const q = (t * 0.57) % 1
        for (let j = 0; j < n; j++) {
          const end = at(wing.mesh, ...wing.tips[j])
          const color = j % 3 === 1 ? robe.gem : robe.glow
          f.glow(end, 0.178 + 0.037 * d, color, pulse * (n > 8 ? 0.51 : 0.69))
          const v = (q + 0.101 * j) % 1
          const drop = Math.sin(v * Math.PI)
          const p = mix(base, end, v)
          p[1] -= 0.18 * drop
          f.glow(p, 0.203 + 0.038 * d, color, pulse * drop * (n > 8 ? 0.43 : 0.68))
          if (j % 2 === 0) this.sparkle(p, 0.111, robe.edge, pulse * drop)
          if (j === 0 || j === n - 1) {
            this.sparkle(end, 0.091 + 0.013 * d, robe.edge, pulse)
            f.ray(mix(base, end, 0.75), end, 0.035, robe.edge, 0.04, 0.71 * pulse)
          }
          if (!riding && (j === 0 || j === n - 1) && robe.tier >= 7) {
            let a = end
            for (let k = 1; k <= 20; k++) {
              const u = k / 20,
                sign = wing.sign
              const b: V = [
                end[0] + sign * (0.42 * Math.sin(u * Math.PI) + 0.17 * Math.sin(t * 3 + 6 * u) * u),
                end[1] - (0.58 + (0.46 * robe.tier) / 9) * u,
                end[2] - 0.71 * u - 0.19 * Math.sin(u * 6 + t * 3) * u,
              ]
              f.ray(a, b, 0.05 * (1 - u), j ? robe.edge : robe.glow, 0.77 * (1 - u))
              if (k % 5 === 0) f.glow(b, 0.129, robe.glow, 1 - u)
              a = b
            }
          }
          if (robe.set === 4 && d >= 3 && j === 0 && !reduced) {
            const power = Math.sin(2.74 * t + 0.43 * id)
            if (power > 0) {
              let last = base
              for (let k = 1; k <= 16; k++) {
                const next = mix(base, end, k / 16)
                const v = Math.sin(k * 2.45 + t * 19.12) * Math.sin((k * Math.PI) / 16)
                next[1] += 0.198 * v - 0.154
                next[2] -= v * 0.128
                f.ray(last, next, 0.044, 0x6bbaff, power * pulse * 0.87)
                last = next
              }
            }
          }
          if (d >= 3.8 && !reduced) {
            const seed = (j * 0.719 + 0.45 * t) % 1
            const a: V = [end[0] + wing.sign * seed * 0.23, end[1] + seed * 0.76, end[2] + 0.21 * seed]
            f.glow(a, 0.119, color, Math.sin(seed * Math.PI) * pulse)
          }
        }
        if (!riding && (moving || action))
          for (let i = 1; i < this.path.length; i++) {
            const p = this.path[i],
              last = this.path[i - 1],
              fade = clamp(1 - (t - p.time) / 0.257)
            f.ray(last.wings[id], p.wings[id], 0.078 * fade, robe.glow, 0.57 * fade, 0.43 * fade)
            f.quad(
              last.wings[id],
              p.wings[id],
              mix(p.wings[id], p.center, 0.19),
              mix(last.wings[id], last.center, 0.19),
              robe.glow,
              0.29 * fade,
              0.24 * fade,
              0,
              0
            )
          }
      }
    }
    if (ring) {
      const palm = at(h.arms[1], 0, -0.776, 0.107)
      const core = 0.83 * ring.shine
      f.glow(palm, 0.36 + ring.depth * 0.053, ring.glow, core)
      this.sparkle(palm, 0.151, ring.edge, core)
      for (const [i, moon] of moons.entries()) {
        const m = at(moon)
        f.glow(m, 0.395 + ring.depth * 0.035, ring.glow, core)
        this.sparkle(m, 0.154, ring.edge, 0.86)
        if (ring.depth < 0.9) continue
        const a = Math.atan2(moon.position.x, moon.position.z / 0.79)
        const r = Math.hypot(moon.position.x, moon.position.z / 0.79)
        let last = m
        for (let k = 1; k <= 14; k++) {
          const v = k / 14,
            angle = a - v * (0.474 + 0.126 * ring.depth)
          const p = at(
            h.root,
            Math.sin(angle) * r,
            moon.position.y + (0.38 * Math.sin(angle * 2 + 0.43) - 0.38 * Math.sin(a * 2 + 0.43)),
            Math.cos(angle) * r * 0.79
          )
          f.ray(last, p, 0.063 * (1 - v), i % 2 ? ring.gem : ring.glow, (1 - v) * core)
          last = p
        }
      }
    }
    if (jewel) {
      const p = at(h.waist ?? h.body, 0, 0.13, 0.259)
      f.glow(p, 0.32 + 0.064 * jewel.depth, jewel.glow, jewel.shine * 0.695)
      this.sparkle(p, 0.171, jewel.edge, jewel.shine)
      if (!riding) this.seal(air ? f : ground, jewel, origin, t, combat || quiet, air ? origin.y + 0.084 : 0.081)
      const n = 5 + Math.ceil(jewel.depth * 2.8)
      if (!reduced)
        for (let i = 0; i < n; i++) {
          const a = i * 2.4 + t * 0.621
          const u = (t * 0.578 + 0.691 * i) % 1
          const v = polar(
            origin,
            a,
            (riding ? 0.78 : 1.02) + 0.118 * jewel.depth * Math.sin(i * 1.42),
            center[1] - (riding ? 0.39 : 0.92) + u * (1.2 + jewel.depth * 0.19)
          )
          const b: V = [v[0], v[1] - 0.158, v[2]]
          const alpha = Math.sin(u * Math.PI) * jewel.shine
          f.glow(v, 0.123, jewel.glow, alpha * 0.91)
          f.line(v, b, 0.042, jewel.edge, alpha, 0, 0)
        }
    }
    f.draw()
  }
}
