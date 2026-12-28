import * as T from 'three'
import { Brush, vec, mix, polar } from './paint'
import { type V } from './geometry'
import { clamp, dist, angle, TAU, reduced, type Pos } from './common'
import type { Game, Visual, Enemy, Shot, Zone } from './sim'
import { linked } from './raids'
import { MountTrail, mountGift, spiritFire } from './mountFx'
import { Impact } from './impact'
import { places } from './land'
import {weather} from './weather'
import {realmFx,earthlyFx} from './realmFx'
import { rarityColor } from './data'
import type { Flash } from './fxShape'
import { ThunderArts } from './thunderArts'
import { SwordArts } from './swordArts'
import { SpiritArts } from './spiritArts'
import { ElementArts } from './elementArts'
const artwork: Partial<Record<Zone['kind'], number>> = {
  wind: 8,
  fire: 3,
  void: 10,
  dragon: 12,
  shield: 9,
  meteor: 11,
  great: 5,
  rain: 15,
}
const zoneArt = (z: Zone) => z.art ?? (z.kind === 'blade' ? (z.from ? 1 : 15) : artwork[z.kind])
type Spark = { pos: V; v: V; hue: number; life: number; t: number; size: number }
const aqua = 0x1cf9ea,
  cream = 0xffd257,
  scarlet = 0xff381e
const length: Record<Visual['kind'], number> = {
  spark: 0.48,
  surge: 1.16,
  hit: 0.365,
  bolt: 0.44,
  slash: 0.52,
  burst: 0.64,
  cloud: 0.69,
  ice: 1.28,
  death: 0.51,
  puff: 0.32,
  spawn: 0.62,
  level: 1.53,
  heal: 0.86,
  cast: 0.46,
  loot: 0.76,
  streak: 0.291,
  flare: 0.69,
  drain: 1.44,
  nova: 0.43,
  cleave: 0.43,
  pulse: 0.61,
}
export class Effects {
  trail = new MountTrail()
  sparks: Spark[] = []
  flashes: Flash[] = []
  light: Brush
  base: Brush
  danger: Brush
  altitude = 0
  coverage = 1
  impact: Impact
  thunder: ThunderArts
  swords: SwordArts
  elements: ElementArts
  familiars: SpiritArts
  pending: Visual[] = []
  art = -1
  t = 0
  constructor(scene: T.Scene) {
    this.impact = new Impact(scene)
    // Telegraphed damage has a dedicated pass so flames and runes cannot hide its perimeter.
    this.danger = new Brush(scene, false, 24000, 14)
    this.light = new Brush(scene, true, 114000)
    this.base = new Brush(scene, false, 72000)
    this.thunder = new ThunderArts(this.light, this.base)
    this.swords = new SwordArts(this.light, this.base)
    this.elements = new ElementArts(this.light, this.base)
    this.familiars = new SpiritArts(this.light, this.base)
  }
  clear() {
    this.trail.clear()
    this.sparks = []
    this.flashes = []
    this.impact.clear()
    this.coverage = 1
    this.pending = []
    this.art = -1
  }
  spray(v: Visual, n: number, k: number, h = 0.6) {
    for (let i = 0; i < n * (reduced ? 0.28 : 1) && this.sparks.length < 1050; i++) {
      const a = Math.random() * TAU,
        d = Math.random() * k,
        life = 0.23 + Math.random() * 0.48
      this.sparks.push({
        pos: [v.x, h, v.z],
        v: [Math.sin(a) * d, (0.32 + Math.random()) * k, Math.cos(a) * d],
        hue: Math.random() < 0.174 ? 0xfff0bf : v.hue,
        t: life,
        life,
        size: 0.041 + Math.random() * 0.087,
      })
    }
  }
  add(v: Visual) {
    this.pending.push(v)
  }
  advance(g: Game, dt: number) {
    this.impact.step(dt)
    for (const v of this.flashes) v.age += dt
    this.flashes = this.flashes.filter(f => f.age < f.life)
    const contacts = new Set<number>()
    for (const v of this.pending) {
      const age = Math.max(0, g.time - v.at)
      let life = length[v.kind]
      if (v.kind === 'surge' && v.to) life = 0.38
      if (v.kind === 'spark')
        life = v.to ? 0.32 : v.art === 22 ? (v.beat === 8 ? 1.45 : 0.73) : v.art === 20 ? 0.91 : 0.46
      if (v.kind === 'streak' && v.art === 6) {
        // Follow only the distance actually travelled, after wall and arena collision.
        const cloud = this.flashes.find(f => f.kind === 'cloud')
        if (cloud) cloud.to = v
        continue
      }
      if (v.kind === 'heal' && v.art !== 13) life = 1.4
      if (v.kind === 'burst' && v.art === 10) life = 1.44
      if (v.kind === 'burst' && v.art === 11) life = 1.55
      if (v.kind === 'ice' && v.art === 4) life = 2.85
      if (v.kind === 'cast' && v.art === 14) life = 1.88
      if (v.kind === 'cast' && v.art === 3) life = 1.56
      if (v.kind === 'hit' && v.art === 14 && v.beat === 2) life = 0.84
      if (v.kind === 'burst' && v.art === 5) life = 2.16
      if (v.kind === 'burst' && v.art === 9) life = 1.07
      if (v.kind === 'bolt' && v.art === 2) life = v.to ? 1.15 : 1.86
      if (v.kind === 'slash') life = v.art === 13 ? 1.56 : v.beat === 2 ? 0.66 : 0.47
      if (v.kind === 'flare' && (v.weight ?? 0) > 1) life = v.art === 15 ? 1.61 : 1.14
      if (age >= life) continue
      if (v.kind === 'cast') this.art = v.art ?? -1
      this.impact.add(v, g.player, age)
      if (v.kind === 'hit' && v.uid !== undefined) {
        if (contacts.has(v.uid)) continue
        contacts.add(v.uid)
      }
      this.flashes.push({ ...v, age, life, seed: Math.random() * 100 })
      if (age > 0.11) continue
      if (v.kind === 'spark' && v.art === 22) this.spray(v, v.beat === 8 ? 69 : 14, 6.81, 0.28)
      if (v.kind === 'hit') this.spray(v, v.echo ? 5 : (v.weight ?? 0.56) * 12, 2.8 + (v.weight ?? 0.4))
      if (v.kind === 'death') this.spray(v, g.wild.aftermath ? 8 : 29, 4.2)
      if (v.kind === 'burst' || v.kind === 'ice' || v.kind === 'level')
        this.spray(v, v.art === 11 ? 19 : 48, 6.7, 0.34)
      if (v.kind === 'bolt' || v.kind === 'flare' || v.kind === 'loot') this.spray(v, v.to ? 5 : 14, 4.2)
    }
    this.pending.length = 0
  }
  event(v: Flash, p: Pos) {
    const f = this.light,
      h = v.hue,
      r = v.size,
      u = v.age / v.life,
      k = 1 - u,
      t = this.t,
      a = v.angle || 0
    const center = vec(v, 0.84)
    if (v.mount) mountGift(f, v, v.mount)
    if (v.kind === 'surge') return this.thunder.surge(v)
    if (v.kind === 'spark') return this.thunder.flash(v)
    if (v.kind === 'heal' && v.art !== 13) return this.elements.tonic(v, p)
    if (v.kind === 'drain') return this.elements.drain(v, p)
    if (v.kind === 'burst' && v.art === 10) return this.elements.collapse(v)
    if (v.kind === 'burst' && v.art === 11) return this.familiars.crater(v)
    if (v.kind === 'burst' && v.art === 9) return this.elements.shatter(v)
    if (v.kind === 'burst' && v.art === 5) return this.swords.tribunal(v, v.age)
    switch (v.kind) {
      case 'hit':
        if (v.echo) break
        if (v.art === 14 && v.beat === 2) this.elements.chips(v, v.age, 2.13, v.seed, 12, h, 0x175ab4)
        this.swords.hit(v)
        break
      case 'flare':
        this.swords.landed(v)
        break
      case 'slash':
        this.swords.slash(v)
        break
      case 'cleave': {
        const s = v.beat === 1 ? -1 : 1,
          rot = a + (0.35 - k) * 1.34 * s
        f.arc(v, r * (0.79 + u * 0.38), rot, Math.PI * 1.04, h, k * 1.7, 0.56, 1.41, s, r * 0.223)
        f.arc(v, r * (0.67 + u * 0.31), rot - 0.38 * s, 2.72, h, k * 0.87, 0.48, 1.12, s, 0.19)
        f.arc(v, r * (0.91 + u * 0.3), rot + 0.08 * s, 2.05, 0xffffff, k * 0.41, 0.57, 1.26, s, 0.05)
        f.glow(polar(v, rot + s, r * 0.83, 1.17), 1.4, h, k)
        break
      }
      case 'bolt': {
        if (v.art === 2) return this.swords.lightning(v)
        const top: V = v.to ? vec(v.to, 0.89) : [v.x + 1.26, 10, v.z - 1.38]
        const end: V = vec(v, v.to ? 0.95 : 0.12)
        for (let j = 0; j < (v.to ? 2 : 3); j++) {
          let last = top
          for (let i = 1; i <= 13; i++) {
            const node = mix(top, end, i / 13)
            const amp = Math.sin((Math.PI * i) / 13) * r * (j === 0 ? 0.32 : 0.71)
            const seed = v.seed + Math.floor(u * 5) * 31 + i * 9.038 + j * 68.35
            node[0] += Math.sin(seed * 1.75) * amp
            node[1] += Math.cos(seed * 0.64) * amp * 0.6
            node[2] += Math.cos(seed * 2.31) * amp
            f.ray(last, node, (j === 0 ? 0.074 : 0.026) * r, h, k * 1.15)
            f.glow(node, 0.54 * r, h, k * 0.161)
            last = node
          }
        }
        f.glow(center, 1.97 * r, h, k * 0.67)
        f.band(v, (0.14 + u) * 1.6 * r, 0.081, h, k)
        break
      }
      case 'ice': {
        if (v.art === 4) return this.elements.lotus(v)
        const d = r * (1 - Math.pow(k, 6))
        f.seal(v, d, h, Math.min(0.67, k), v.seed + t * 0.37)
        f.band(v, d, d * 0.49, 0x0981ff, k * 0.81, 0, TAU, 0.079, 0)
        for (let j = 0; j < 18; j++) {
          const c = (j * TAU) / 18 + v.seed,
            rad = d * (j % 2 ? 0.52 : 0.74)
          const H = Math.min(1, k * 2.6) * (0.84 + 0.4 * Math.cos(j * 45)) * Math.min(u * 7, 1)
          const tip = polar(v, c, rad + 0.87, H * 1.63)
          const left = polar(v, c - 0.137, rad * 0.78, 0.12),
            right = polar(v, c + 0.137, rad * 0.78, 0.12),
            mid = polar(v, c, rad, 0.08)
          this.base.tri(left, right, tip, 0x216fbd, k * 0.93, k * 0.93, k)
          f.tri(mid, left, tip, 0x46d9ff, 0.16 * k, 0.51 * k, k * 1.24)
          f.tri(mid, right, tip, 0x7dfaff, 0.14 * k, 0.28 * k, k)
          f.ray(left, tip, 0.057, h, k, k * 1.37, 0.031)
          f.ray(mid, tip, 0.074, 0xdbffff, k)
          f.glow(tip, 1.39, h, k * 0.7)
        }
        break
      }
      case 'level':
      case 'heal':
      case 'spawn':
      case 'cast': {
        if (v.art === 14) return this.elements.icePath(v)
        if (v.art === 3) return this.familiars.wings(v)
        const sz = r * (0.64 + 0.36 * (1 - k ** 3))
        f.seal(v, sz, h, k * 0.93, v.seed + t * 0.91, 0.09, v.kind !== 'cast')
        f.glow(vec(v, 0.31), r * 1.71, h, k * 0.72, true)
        for (let j = 0; j < 12; j++) {
          const c = (j * TAU) / 12 + u * 1.15,
            high = v.kind === 'level' ? 6 : 2.34
          const z = polar(v, c, sz * (j % 2 ? 0.75 : 0.96), 0.06)
          f.ray(
            z,
            [z[0], high * (0.63 + 0.31 * Math.sin(j * 0.776)), z[2]],
            j % 2 ? 0.114 : 0.036,
            h,
            0.81 * k,
            0,
            0.03
          )
        }
        break
      }
      case 'cloud':
        return this.elements.step(v)
      case 'streak':
        f.glow(vec(v, 0.52), r * 1.83, h, k * 0.69)
        for (let i = -1; i < 2; i++)
          f.ray(vec(v, 0.75 + i * 0.26), polar(v, a + Math.PI, 0.8 + u * 1.4, 0.82 + i * 0.2), 0.078, h, k * 0.72, 0)
        break
      case 'loot':
      case 'nova':
      case 'pulse':
      case 'death':
      case 'burst': {
        const d = Math.max(0.06, r * (1 - k ** 3)),
          o = v.kind === 'burst' ? 1.18 : 0.75
        f.glow(vec(v, 0.19), d * 1.7, h, k * o, true)
        f.band(v, d, d * 0.47, h, k * 0.77, 0, TAU, 0.06, 0)
        f.band(v, d, 0.08, h, k * o, 0, TAU, 0.062)
        if (v.kind === 'burst') {
          f.seal(v, d * 0.91, h, k * 0.52, -u, 0.083)
          for (let j = 0; j < 21; j++) {
            const angle = v.seed + (TAU * j) / 21,
              H = (0.32 + 0.72 * Math.sin(j * 3.761) ** 2) * r * k
            const b = polar(v, angle, d * 0.74, 0.16),
              top = polar(v, angle, d * 1.07, H)
            f.ray(b, top, 0.236, h, k * 0.81, 0.13 * k, 0.02)
          }
        }
        break
      }
    }
  }
  warn(e: Enemy) {
    const t = e.cast!
    const progress = 1 - t.t / t.dur
    const normal = this.danger,
      f = this.light
    if (['beam', 'swoop', 'pounce', 'shoot'].includes(t.pattern)) {
      const l = dist(t.to, t.from),
        a = angle(t.from, t.to),
        r = t.pattern === 'shoot' ? 0.19 : t.r
      const side = (y: number, x: number): V => [
        t.from.x + Math.sin(a) * y + Math.cos(a) * x,
        0.049,
        t.from.z + Math.cos(a) * y - Math.sin(a) * x,
      ]
      normal.quad(side(0, -r), side(0, r), side(l, r), side(l, -r), 0xed261a, 0.24 + 0.2 * progress)
      for (const d of [-r, r]) {
        normal.line(side(0, d), side(l, d), 0.121, 0x6d0a19, 0.86)
        normal.line(side(0, d), side(l, d), 0.073, 0xff5036, 0.98)
      }
      for (let j = 0; j < l; j += 1.57) {
        const c = j + progress
        f.tri(side(c, -r * 0.72), side(c, r * 0.72), side(c + 0.67, 0), 0xff6841, 0.02, 0.02, 0.69)
      }
    } else {
      const len = t.pattern === 'cleave' ? 2.68 : TAU
      this.warning(t.to, t.r, progress, e.a - len * 0.5, len)
    }
    f.glow(vec(e, 1.16), 0.57 + progress, e.species.rune, progress * 0.65)
  }
  warning(at: Pos, r: number, progress: number, a = 0, len = TAU) {
    this.danger.band(at, r, r, 0xee0011, 0.123 + progress * 0.159, a, len, 0.053)
    this.danger.band(at, r + 0.041, 0.172, 0x70041a, 0.89, a, len, 0.067)
    this.danger.band(at, r, 0.084, 0xff5231, 1, a, len, 0.073)
    for (let j = 0; j < (len === TAU ? 10 : 5); j++) {
      const th = a + (len * (j + 0.5)) / (len === TAU ? 10 : 5)
      this.danger.tri(
        polar(at, th - 0.044, r - 0.036),
        polar(at, th + 0.044, r - 0.036),
        polar(at, th, r - 0.239),
        0xff6741,
        1,
        1,
        0.9
      )
    }
    this.light.band(at, r, 0.053, 0xff4826, 0.89, a, len, 0.066)
    this.light.band(at, r * progress, r * progress, 0xff2318, 0.53, a, len, 0.059, 0)
  }
  projectile(q: Shot) {
    const f = this.light,
      a = q.a + Math.PI
    if (q.hostile) {
      const pt = vec(q, 0.74)
      this.base.glow(vec(q, 0.08), 0.56, 0x330812, 0.94, true)
      this.base.glow(pt, 0.52, 0xff190b, 1.95)
      f.glow(pt, 0.61, 0xff4800, 1.22)
      f.glow(pt, 0.235, 0xffdfb1, 1.94)
      f.ray(pt, polar(q, a, 0.81, 0.74), 0.188, scarlet, 0.84, 0, 0.041)
      return
    }
    if (q.kind === 0) return this.swords.wave(q)
    if (q.kind === 14) return this.elements.spear(q)
    if (q.kind === 3) this.familiars.bird(q)
  }
  zone(z: Zone, g: Game) {
    if (z.kind === 'storm') return this.thunder.zone(z)
    if (z.kind === 'blade') return this.swords.flying(z)
    if (z.delay > 0) return
    const u = 1 - clamp(z.life / z.duration),
      k = 1 - u,
      f = this.light,
      h = z.hue,
      r = z.r,
      t = this.t
    const fade = Math.min(1, k * 6)
    switch (z.kind) {
      case 'pursuit':{
        f.band(z,r*(.35+.65*k),.053,h,.89,t*2.7,TAU*.84,.14)
        f.glow(vec(z,2.11+.41*k),.84,h,.36+u*.56)
        f.ray(vec(z,1.88+.48*k),vec(z,3.12),.081,h,.87,.12)
        return
      }
      case 'echo':{
        f.band(z,r,.045,h,.61,0,TAU*u,.09)
        f.glow(vec(z,.12),r*1.7,h,.19,true)
        if(z.art===2){
          f.seal(z,1.03,h,.89,t*2,.15,false)
          f.sword(vec(z,.07),vec(z,2.81),.34,0x8a62ff,.89)
          f.ray(vec(z,.2),vec(z,4.6),.094,0x54fcff,1,.03)
          for(let k=0;k<7;k++)f.glow(polar(z,k*2.4+t*9,.24,.28+k*.34),.28,0x72ffff,.95)
        }else if(z.art===0&&z.from){
          const path=(v:number):V=>[z.from!.x+(z.x-z.from!.x)*v,.81+Math.sin(v*Math.PI)*1.44,z.from!.z+(z.z-z.from!.z)*v]
          f.glow(path(u),.87,h,1)
          f.ray(path(u),path(Math.max(0,u-.21)),.24,0xffcb70,1,.08)
        }else if(z.art===15){
          const head=vec(z,.61+5.8*k)
          f.glow(head,1.24,h,.88)
          f.ray(head,vec(z,3.46+5.8*k),.33,0xa8eaff,.89,0)
        }else if(z.art===3||z.art===6||z.art===17)f.sword(vec(z,.4+k*2),vec(z,3.7+k*2),.27,h,.92)
        else f.glow(vec(z,1.22+k),.81,h,.92)
        return
      }
      case 'drake':{
        f.glow(vec(z,1.31),3.45,0x5baaff,.81)
        for(const d of [-1,1]) f.ray(vec(z,1.35),polar(z,z.heading!+Math.PI+d*.36,3.7,.59),.13,0x92eeff,.81,0)
        return
      }
      case 'shield':
        return this.elements.guard(z, clamp(g.player.hit * 4))
      case 'wind':
        return this.elements.wind(z)
      case 'great':
        return this.swords.tribunal(z, -z.life)
      case 'meteor':
        return this.familiars.meteor(z)
      case 'rain':
        return this.swords.rain(z)
      case 'dragon':
        return this.familiars.dragon(z, g.player)
      case 'void':
        return this.elements.vortex(z)
      case 'hazard': {
        this.warning(z, r, u)
        if (z.element === 'sword') {
          const y = 0.11 + 3.8 * (1 - u ** 5)
          f.sword(vec(z, y), vec(z, y + 3.24), 0.35, h, 0.81)
          f.glow(vec(z, y), 0.74, h, 0.71)
        } else if (z.element === 'tide') {
          const y = 1.24 + 0.21 * Math.sin(t * 7)
          f.glow(vec(z, y), 1.22, h, 1.33)
          f.seal(z, 0.78, h, 0.68, -t * 2, y, false)
        } else if (z.element === 'bloom') {
          for (let i = 0; i < 5; i++) {
            const a = (i * TAU) / 5 + u
            f.tri(
              vec(z, 0.13),
              polar(z, a - 0.29, r * 0.83, 0.26),
              polar(z, a + 0.29, r * 0.83, 0.26),
              h,
              0.07,
              0.62,
              0.12
            )
          }
        }
        break
      }
      case 'fire':
        return this.familiars.fire(z)
      case 'toxin': {
        this.base.band(z, r, r, 0xcf1517, 0.37 * fade, 0, TAU, 0.048, 0.28 * fade, 26)
        f.band(z, r, 0.044, scarlet, 0.78 * fade, 0, TAU, 0.057, 0.52, 26)
        f.glow(vec(z, 0.073), r * 1.38, scarlet, 0.88 * fade, true)
        for (let j = 0; j < 14; j++) {
          const b = t * 2.1 + j * 253.32,
            z0 = polar(z, j * 2.41, 0.49 * r * (Math.sin(j * 754) + 1), 0.067)
          f.ray(
            z0,
            [z0[0] + 0.11 * Math.cos(b), 0.4 + 0.46 * (1 + Math.sin(b)), z0[2]],
            0.178,
            h,
            fade * 0.81,
            0.02,
            0.014
          )
        }
      }
    }
  }
  frame(g: Game, dt: number, moveTarget: Pos | null, halo = true) {
    const f = this.light,
      p = g.player
    this.t += dt
    const time = this.t
    const shadow = (at: Pos, r: number) => this.base.glow(vec(at, 0.026), r * 1.92, 0x0b0c19, 0.83, true, 0.77)
    const mount = g.stable.riding && g.stable.active
    shadow(p, mount ? 1.18 : 0.71)
    if (mount) {
      this.trail.draw(f, mount, p, p.a, this.altitude, time, p.move)
      const title = g.voyage.honor
      if (title) spiritFire(f, p, p.a, this.altitude, time, p.move, title.hue)
    } else {
      this.trail.clear()
      if (this.altitude > 0.06) {
        const y = this.altitude
        const trail = (u: number, side: number): V => {
          const v = 0.16 * side + Math.sin(time * 6 + u * 4 + side * 2) * 0.12 * u
          const d = -0.42 - u * (p.move ? 5.5 : 2.64)
          return [
            p.x + d * Math.sin(p.a) + v * Math.cos(p.a),
            y - 0.04 + Math.cos(time * 4 + side + u * 7) * 0.15 * u,
            p.z + d * Math.cos(p.a) - v * Math.sin(p.a),
          ]
        }
        f.glow(vec(p, y), 1.1, aqua, 0.75)
        for (const d of [-1, 0, 1])
          for (let i = 0; i < 12; i++) {
            f.ray(
              trail(i / 12, d),
              trail((i + 1) / 12, d),
              d === 0 ? 0.18 : 0.07,
              d === 0 ? aqua : 0xbbeeff,
              0.89 * (1 - i / 12),
              0.89 * (1 - (i + 1) / 12)
            )
          }
      }
      if (!g.save.items[3]) {
        f.seal(p, 1.22, aqua, 0.54 + 0.09 * Math.sin(time * 3), time * 0.41, 0.065, false)
        f.glow(vec(p, 0.057), 1.55, 0x00ffff, 0.38, true)
      }
      const orbit = p.a + Math.PI
      for (let j = -1; j <= 1; j++) {
        if (!halo || g.save.level < [2, 7, 14][j + 1]) continue
        const c = polar(p, orbit + j * 0.74, 1.11, this.altitude + 1.81 + 0.111 * Math.sin(time * 3 + j * 2))
        f.glow(c, 0.802, aqua, 0.41)
        f.glow(c, 0.148, 0xbfffff, 0.71)
      }
    }
    const journey = g.journey
    const ring = journey.encounter
    if (ring?.duration) {
      const within = dist(ring.center, p) <= 4.6
      f.band(ring.center, 4.6, 0.095, cream, 0.92, 0, TAU, 0.083)
      f.band(
        ring.center,
        4.38,
        0.12,
        within ? 0x8effca : cream,
        0.9,
        0,
        TAU * (1 - ring.defend / ring.duration),
        0.091
      )
      f.glow(vec(ring.center, 1.4), 3.55, cream, 0.7)
      f.glow(vec(ring.center, 0.11), 8.8, cream, within ? 0.114 : 0.02, true)
    }
    for (const m of journey.markers()) {
      if (dist(p, m) > 15 || m.priority === 'echo' || m.prop === 'none' || journey.scene) continue
      const h = m.priority === 'wild' ? 0xff7541 : m.priority === 'wish' ? aqua : cream
      const size = m.prop === 'gate' ? 1.52 : m.prop === 'person' ? 0.68 : 0.91
      const offset = g.voyage.markerHeight(m.high)
      f.band(m, size, 0.05, h, 0.77, 0, TAU, offset + 0.06)
      f.band(m, size * 0.85, 0.023, h, 0.85, 0, TAU, offset + 0.06)
      f.glow(vec(m, offset + 0.09), size * 2, h, 0.47, true)
      if (m.prop !== 'person') f.glow(vec(m, offset + 1.36), 2.1, h, 0.52)
      if (!reduced)
        for (let k = 0; k < 7; k++) {
          const u = (k * 0.177 + time * 0.54) % 1
          f.glow(polar(m, k * 2.4 + time, size * 0.85, offset + 0.18 + 1.94 * u), 0.18, h, 1 - u)
        }
    }
    const lead = journey.path[0]
    if (lead && journey.guiding) {
      const a = angle(p, lead),
        d = dist(lead, p)
      for (let k = 0; k < 8; k++) {
        const v = 1.32 + k * 0.82 + ((time * 2.41) % 0.82)
        if (v > d) break
        f.glow(polar(p, a, v, 0.22), 0.35, cream, 1 - k / 12)
        f.glow(polar(p, a, v, 0.09), 0.77, cream, 0.56 - k / 16, true)
      }
    }
    const boss = g.bossAlive
    if (boss && g.shielded) {
      f.band(boss, 1.46, 0.047, 0xff64df, 0.85, 0, TAU, 1.3)
      f.seal(boss, 2.11, 0xe260ff, 0.59, time * 0.68, 0.089, false)
      for (const ward of g.mobs)
        if (ward.guardian && ward.hp > 0) {
          f.ray(vec(ward, 1.3), vec(boss, 1.44), 0.066, 0xdb76ff, 0.6)
          f.band(ward, 0.93, 0.061, 0xffda6d, 0.75)
        }
    }
    if (moveTarget) f.band(moveTarget, 0.35 + 0.11 * Math.sin(time * 7), 0.055, cream, 1)
    weather(g,f,this.base,time)
    if(!g.voyage.external)earthlyFx(g,f,time)
    if(g.voyage.active)realmFx(g,f,this.base,time)
    if (!g.voyage.active&&g.mode === 'ready') {
      const at = g.wild.position
      if (g.wild.pin && dist(g.wild.pin, at) < 28 && !g.wild.combat) {
        const spot = g.wild.local(g.wild.pin)
        f.band(spot, 1.28, 0.066, aqua, 0.86)
        f.band(spot, 1.38 + Math.sin(time * 3) * 0.18, 0.04, aqua, 0.66)
        f.ray(vec(spot, 0.18), vec(spot, 6.48), 0.21, aqua, 0.8, 0, 0.02)
        f.glow(vec(spot, 0.18), 3, aqua, 0.52, true)
      }
      for (const site of places) {
        if (dist(site, at) > 30) continue
        const seen = g.wild.visits[site.id],
          spot = g.wild.local(site)
        if (site.kind === 'town' || (site.kind === 'cache' && seen)) continue
        const beacon = site.kind === 'beacon',
          den = site.kind === 'den',
          lord = site.kind === 'lord'
        const tip = { x: spot.x, z: spot.z - (beacon ? 2.38 : den ? 6.36 : 0) }
        const color = beacon ? (seen ? 0x5cf9e7 : 0x72aaff) : lord ? 0xfc6352 : den ? 0xff7625 : cream
        const height = den ? 1.39 : beacon ? 2.74 : 1.1
        if (lord) {
          if (!g.mobs.some(e => e.wild?.lord && e.wild.pack.site === site)) continue
          f.seal(spot, 8.63, color, 0.27, time * 0.05, 0.04, true)
          f.band(spot, 9.85, 0.045, color, 0.36)
        } else {
          const fume = 0.15 * Math.sin(time * 5)
          f.glow(vec(tip, height), 2.7 + fume, color, 0.7)
          f.glow(vec(tip, 0.08), den ? 4.1 : 2.7, color, 0.41, true)
          if (!den) {
            f.seal(spot, beacon ? 2.2 : 1.19, color, 0.66, -time * 0.34, 0.062, beacon)
            f.ray(
              vec(tip, height),
              vec(tip, height + (beacon ? 7.2 : 3.6)),
              beacon ? 0.28 : 0.18,
              color,
              0.79,
              0,
              0.03
            )
          }
          if (!reduced)
            for (let i = 0; i < 13; i++) {
              const u = (time * (den ? 0.84 : 0.32) + i * 0.27) % 1
              f.glow(
                polar(tip, i * 2.4 + time, 0.36 + 0.38 * Math.sin(i), height * 0.7 + u * 2.44),
                0.16,
                color,
                1 - u
              )
            }
        }
      }
    }
    if (!g.voyage.active&&!g.chest.open && dist(p, g.chest) < 31) {
      shadow(g.chest, 1.1)
      f.glow(vec(g.chest, 0.69), 2.1, cream, 0.54)
      f.seal(g.chest, 0.97, cream, 0.61, 0.38 * time, 0.063, false)
    }
    const town = journey.route.sites[0]
    if (!g.voyage.active&&dist(town, p) < 26) {
      const warm = g.index === 4 || g.index === 6 ? g.region.glow : 0xff923b
      for (const h of [-6.75, 7.8])
        for (const c of [-4, -2, 2, 4]) {
          const x = town.x + c,
            z = town.z + h
          f.glow([x, 3.01 + 0.02 * c * c, z], 2.15, warm, 0.36 + 0.034 * Math.cos(time * 3.17 + c))
          f.glow([x, 0.12, z], 4.1, warm, 0.13, true)
        }
      for (const side of [-1, 1]) {
        for (const ox of [-1.99, 1.99]) {
          const x = town.x + side * 8.5 + ox,
            z = town.z - 1.97
          f.glow([x, 2.79, z], 2.19, warm, 0.6)
          f.glow([x, 1.91, z], 4.5, warm, 0.17)
        }
      }
    }
    if(!g.voyage.active)for (const o of g.journey.route.solids) {
      if (dist(o, p) > 35) continue
      shadow(o, o.r * 1.5)
      if (o.kind === 'lamp') {
        const pos = vec(o, 1.743)
        f.glow(pos, 2.35, g.region.glow, 0.37 + 0.046 * Math.sin(time * 5))
        f.glow(pos, 0.96, cream, 0.75)
        f.glow(vec(o, 0.08), 2, g.region.glow, 0.29, true)
      }
      if (o.kind === 'crystal') f.glow(vec(o, 1.04), 1.65, g.region.glow, 0.32)
    }
    for (const e of g.mobs) {
      if (e.hp <= 0) continue
      shadow(e, e.r * 1.19)
      const h = e.species.rune
      if (e.species.shape === 'wisp' || e.species.shape === 'mage')
        f.glow(vec(e, 1.12 * e.species.size), 0.85, h, 0.49)
      if (e.boss || e.elite) {
        const col = e.boss || e.wild?.lord ? scarlet : 0xf0a72e
        f.seal(e, e.r * 1.72, col, 0.56, -time * 0.72, 0.067, false)
        f.glow(vec(e, 1.07), e.r * 3, h, 0.22)
      }
      if (e.uid === g.focus) f.band(e, e.r * 1.33, 0.045, scarlet, 0.87)
      const twin = linked(g, e)
      if (twin && e.uid < twin.uid) f.ray(vec(e, 1.1), vec(twin, 1.1), 0.16, 0xff77dc, 0.93)
      if (e.pillar) {
        f.seal(e, 1.47, 0x954dff, 0.96, -time, 0.09)
        f.ray(vec(e, 0.3), vec(e, 3.06), 0.14, 0x995bff, 0.86)
      }
      // The ambient clock keeps running during dialogue. Marks expire on the game clock.
      if (e.charges > 0) this.thunder.mark(e, g.time)
      if (e.cast) this.warn(e)
      if (e.burn > 0) f.glow(vec(e, 0.77), 1.66, 0xff4b0a, 0.96)
      if (e.frozen > 0) this.elements.frozen(e, time)
      else if (e.stun > 0) {
        for (let j = 0; j < 3; j++)
          f.glow(polar(e, time * 3.52 + (j * TAU) / 3, 0.43, 1.56 * e.species.size), 0.226, cream, 1.45)
      }
    }
    // Limit additive stacking only for overlapping player techniques, never for enemy tells.
    const active = new Set<number>()
    for (const v of this.flashes) if (v.art && v.age < v.life * 0.83) active.add(v.art)
    for (const z of g.zones) {
      const art = zoneArt(z)
      if (art) active.add(art)
    }
    const target = 1 / (1 + 0.41 * Math.max(0, active.size - 1))
    this.coverage += (target - this.coverage) * clamp(dt * (target < this.coverage ? 31 : 4))
    const opacity = (id?: number) => {
      const scale = id === undefined ? 1 : id === 0 || id === this.art ? Math.sqrt(this.coverage) : this.coverage
      f.opacity = scale
      this.base.opacity = 0.31 + 0.69 * scale
    }
    for (const q of g.shots) {
      opacity(q.hostile ? undefined : q.kind)
      this.projectile(q)
    }
    for (const z of g.zones) {
      opacity(zoneArt(z))
      this.zone(z, g)
    }
    opacity()
    for (const d of g.drops) {
      const h = parseInt(rarityColor[d.item.quality].slice(1), 16),
        y = 0.4 + 0.55 * Math.abs(Math.sin(5 * d.age) * clamp(1 - d.age))
      f.ray(vec(d, 0.07), vec(d, 2.41 + d.item.quality * 0.3), 0.148, h, 1.24, 0, 0.085)
      f.glow(vec(d, y), 1.5, h, 1.34)
      f.glow(vec(d, 0.058), 1.3, h, 0.83, true)
      f.sword(vec(d, y - 0.19), [d.x + 0.39, y + 0.41, d.z], 0.111, h, 1.3)
      f.band(d, 0.51, 0.026, h, 0.84)
    }
    for (const v of this.flashes) {
      opacity(v.art)
      this.event(v, p)
    }
    opacity()
    f.opacity = this.coverage
    for (const p of this.sparks) {
      const fade = clamp(p.t / p.life)
      const [x, y, z] = p.pos,
        [dx, dy, dz] = p.v
      const last: V = [x - dx * 0.041, y - dy * 0.041, z - dz * 0.041]
      f.glow(p.pos, p.size * 3, p.hue, fade * 0.79)
      f.line(p.pos, last, p.size * 0.46, p.hue, fade * 1.34, 0, 0.02)
      p.t -= dt
      p.pos[0] += dx * dt
      p.pos[1] += dy * dt
      p.pos[2] += dz * dt
      p.v[1] -= dt * 12.94
    }
    this.sparks = this.sparks.filter(s => s.t > 0 && s.pos[1] > 0)
    opacity()
    f.draw()
    this.base.draw()
    this.danger.draw()
  }
}
