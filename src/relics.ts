import * as T from 'three'
import type { PlayerModel } from './hero'
import { TAU, reduced, clamp } from './common'
import { blade, lit, unlit, type V } from './geometry'
import { designKey, finish, type Finish, type Ornament } from './regalia'
import { crest, cuff, forge, mantle, pleats, plumage, satellite, talisman } from './relicModels'

type Wing = { mesh: T.Mesh; tips: V[]; sign: number }
export class Relics {
  private keys = [-1, -1, -1, -1]
  private parts: T.Mesh[][] = [[], [], [], []]
  styles: (Finish | null)[] = [null, null, null, null]
  wings: Wing[] = []
  crest: T.Mesh | null = null
  moons: T.Mesh[] = []
  sheathed: T.Mesh
  skySword: T.Mesh
  constructor(private hero: PlayerModel) {
    for (let i = 0; i < 3; i++) {
      const floating = blade(0x36dfe9).mesh(hero.root, unlit)
      floating.scale.setScalar(i === 1 ? 0.5 : 0.405)
      floating.visible = false
      hero.halo.push(floating)
    }
    this.sheathed = new T.Mesh(hero.sword.geometry, unlit)
    this.sheathed.position.set(-0.401, 0.042, -0.476)
    this.sheathed.rotation.set(-0.27, 0.097, -0.863)
    this.sheathed.scale.setScalar(0.798)
    this.sheathed.visible = false
    hero.body.add(this.sheathed)
    this.skySword = new T.Mesh(hero.sword.geometry, unlit)
    this.skySword.rotation.x = Math.PI / 2
    this.skySword.position.set(0, -0.045, -1.11)
    this.skySword.scale.set(2.5, 1.73, 1.25)
    this.skySword.visible = false
    hero.root.add(this.skySword)
  }
  wear(items: (Ornament | null)[]) {
    const h = this.hero
    for (let i = 0; i < 4; i++) {
      const item = items[i]
      const key = designKey(item)
      if (key === this.keys[i]) continue
      this.keys[i] = key
      const parts = this.parts[i]
      for (const part of parts) {
        part.removeFromParent()
        part.geometry.dispose()
      }
      parts.length = 0
      const s = (this.styles[i] = item ? finish(item) : null)
      if (i === 0) {
        h.sword.geometry.dispose()
        h.sword.geometry = this.sheathed.geometry = this.skySword.geometry = (s ? forge(s) : blade()).geometry()
        this.skySword.scale.x = s ? 2.11 : 2.5
      } else if (i === 1) {
        this.wings = []
        this.crest = null
        h.dye(s)
        if (!s) continue
        // Skinned robes have their own embroidered mantle and weighted panels.
        if (h.skirt) parts.push(mantle(s).mesh(h.body), pleats(s).mesh(h.skirt))
        if (s.tier >= 7) {
          this.crest = crest(s).mesh(h.body, unlit, '天象', [0, 0.751, -0.59])
          parts.push(this.crest)
        }
        if (s.depth >= 1.1)
          for (const sign of [-1, 1]) {
            const { m, tips } = plumage(s, sign)
            const mesh = m.mesh(h.body, unlit, '翎羽', [sign * 0.178, 0.409, -0.226])
            this.wings.push({ mesh, tips, sign })
            parts.push(mesh)
          }
      } else if (i === 2) {
        this.moons = []
        if (!s) continue
        parts.push(cuff(s).mesh(h.arms[1], lit))
        const count = Math.min(5, 1 + Math.floor(s.depth / 1.74))
        const model = satellite(s)
        for (let k = 0; k < count; k++) {
          const mesh = model.mesh(h.root, unlit, '戒灵')
          parts.push(mesh)
          this.moons.push(mesh)
        }
      } else if (s) parts.push(talisman(s).mesh(h.waist ?? h.body, lit))
    }
  }
  orbitSwords(t: number, run: number, cast: number) {
    if (reduced) t = 0
    const { halo } = this.hero
    for (let i = 0; i < halo.length; i++) {
      const a = (i - 1) * 0.71 + 0.09 * Math.sin(t * 1.2)
      halo[i].position.set(
        Math.sin(a) * 1.29,
        1.55 + 0.12 * Math.sin(t * 3 + i * 2) + 0.19 * cast,
        -Math.cos(a) * 0.94
      )
      halo[i].rotation.set(-0.45 - run * 0.55, 0, -a * 0.94)
    }
  }
  pose(t: number, moving: boolean, riding: boolean, air: boolean, attack: number) {
    const [sword, robe, ring] = this.styles
    this.sheathed.visible = riding && !!sword
    if (reduced) t = 0
    for (const { mesh, sign } of this.wings) {
      const lift = air ? 0.17 : moving ? 0.099 : 0.048
      const wave = lift * Math.sin(t * (moving ? 5.4 : 2.57))
      const turn = attack * 0.17
      const size = (riding ? 0.59 : 1) * (1 + attack * 0.067)
      mesh.scale.set(size, size, size)
      mesh.rotation.set(
        0.087 + wave,
        sign * ((moving ? 0.39 : 0.028) + wave * 0.6 + turn),
        sign * (wave + turn - (riding ? 0.151 : 0))
      )
    }
    if (this.crest) {
      this.crest.visible = !riding && (this.hero.hand.visible || air)
      this.crest.rotation.z = robe?.tier === 8 ? t * 0.21 : Math.sin(t * 1.35) * 0.049
      this.crest.scale.setScalar(1 + 0.016 * Math.sin(t * 3.03) + 0.065 * attack)
    }
    if (!ring) return
    const count = this.moons.length
    const radius = (1.02 + ring.depth * 0.083 + (robe?.depth ?? 0) * 0.03) * (riding ? 0.82 : 1)
    for (let i = 0; i < count; i++) {
      const mesh = this.moons[i],
        angle = t * (0.76 + 0.034 * ring.depth) + (i * TAU) / count + 0.84
      const y = this.hero.height + 0.33 + Math.sin(angle * 2 + 0.43) * 0.38 + (riding ? 0.2 : 0)
      mesh.position.set(Math.sin(angle) * radius, y, Math.cos(angle) * radius * 0.79)
      mesh.rotation.set(0.187, angle + t * 0.89, 0.207 * Math.cos(angle))
      mesh.scale.setScalar((0.611 + clamp(ring.depth / 7) * 0.46) * (riding ? 0.81 : 1))
    }
  }
}
