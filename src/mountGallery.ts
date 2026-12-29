import * as T from 'three'
import { $, clamp, reduced, rnd, TAU } from './common'
import { Brush, polar, vec } from './paint'
import { orbit } from './fxShape'
import type { PlayerModel } from './hero'
import { RelicLight } from './relicLight'
import { courtMap } from './world'
import { mounts } from './mounts'
import { MountTrail, spiritFire } from './mountFx'
import type { StableUI } from './stableUI'
import type { MirrorUI } from './mirrorUI'
import type { Stage } from './scene'
import type { Game } from './sim'

// An ink-wash horizon beyond the terrace. Generated once and cropped to the view.
function horizon() {
  const canvas = document.createElement('canvas')
  const w = (canvas.width = 1920),
    h = (canvas.height = 960)
  const ctx = canvas.getContext('2d')!,
    random = rnd(1737)
  const sky = ctx.createLinearGradient(0, 0, 0, h)
  for (const [at, c] of [
    [0, '#071327'],
    [0.3, '#285468'],
    [0.52, '#b2bfab'],
    [0.61, '#557871'],
    [0.89, '#0c1a23'],
  ] as const)
    sky.addColorStop(at, c)
  ctx.fillStyle = sky
  ctx.fillRect(0, 0, w, h)
  for (let i = 0; i < 390; i++) {
    ctx.fillStyle = random() > 0.3 ? '#cdeaff80' : '#fff0b7ca'
    const r = random() * 3
    ctx.fillRect(random() * w, random() * h * 0.465, r, r)
  }
  const moon = ctx.createRadialGradient(1400, 244, 63, 1400, 244, 267)
  moon.addColorStop(0, '#ffefbd75')
  moon.addColorStop(1, '#f5dfa700')
  ctx.fillStyle = moon
  ctx.fillRect(1110, 0, 590, 570)
  ctx.fillStyle = '#fff3c9'
  ctx.beginPath()
  ctx.arc(1400, 244, 84, 0, TAU)
  ctx.fill()
  for (let k = 0; k < 5; k++) {
    const offset = random() * 4
    let detail = 0
    const paint = ctx.createLinearGradient(0, 235 + 83 * k, 0, 555 + 79 * k)
    paint.addColorStop(0, ['#446b7b', '#375967', '#234453', '#163440', '#0b2028'][k])
    paint.addColorStop(1, k === 4 ? '#071923' : '#789796')
    ctx.fillStyle = paint
    ctx.beginPath()
    ctx.moveTo(0, h)
    for (let x = 0; x <= w; x += 2) {
      detail = detail * 0.967 + (random() - 0.5) * 11
      const u = x / w
      const slope =
        93 * Math.cos(13 * u + offset) + 56 * Math.sin(31 * u + offset) + 32 * Math.cos(52 * u + offset * 2)
      const peak = 288 + 97 * k + Math.sin(Math.PI * u) * 113 + slope + detail
      ctx.lineTo(x, peak)
    }
    ctx.lineTo(w, h)
    ctx.fill()
    for (let i = 0; i < 38; i++) {
      const x = random() * w,
        y = random() * 183 + 318 + k * 78
      ctx.fillStyle = k < 4 ? '#deeed912' : '#0c25301a'
      ctx.beginPath()
      ctx.ellipse(x, y, 19 + random() * 334, 2 + random() * 23, random() * 0.083 - 0.042, 0, TAU)
      ctx.fill()
    }
  }
  const texture = new T.CanvasTexture(canvas)
  texture.colorSpace = T.SRGBColorSpace
  return texture
}

const origin = { x: 0, z: 0 }
// XZ diameter, projected high and low points and saddle offset over a full turn.
// Using the entire animation envelope keeps the camera steady during a wing beat.
const framing = {
  horse: [5.56, 3.73, -0.55, 0.32],
  deer: [5.31, 4.18, -0.46, 0],
  tiger: [5.97, 3.4, -0.58, 0.55],
  bird: [8.32, 4.83, -1.55, 0.16],
  dragon: [9.81, 4.26, -0.92, 0.84],
}
export class MountGallery {
  private scene = new T.Scene()
  private regalia = new RelicLight(this.scene)
  private camera = new T.OrthographicCamera(-4, 4, 3, -3, 0.1, 48)
  private backdrop = horizon()
  private rim = new T.DirectionalLight(0xaaf6ff, 3)
  private mist = new Brush(this.scene, true, 18000)
  private shade = new Brush(this.scene, false, 128)
  private trail = new MountTrail()
  private time = 0
  private dressing = false
  private height = 0
  constructor(private rider: PlayerModel) {
    const sun = new T.DirectionalLight(0xffedd8, 2.17)
    sun.position.set(4, 7, 4)
    sun.castShadow = true
    sun.shadow.normalBias = 0.018
    sun.shadow.mapSize.set(1024, 1024)
    this.rim.position.set(-2, 3, -4)
    const base = new T.Mesh(
      new T.CircleGeometry(3.92, 128).rotateX(-Math.PI / 2),
      new T.MeshStandardMaterial({ color: 0x99acae, map: courtMap, roughness: 0.91 })
    )
    base.receiveShadow = true
    const edge = new T.Mesh(
      new T.CylinderGeometry(3.91, 3.66, 0.41, 128),
      new T.MeshStandardMaterial({ color: 0x32444b })
    )
    edge.position.y = -0.213
    this.scene.add(this.rider.root, base, edge, new T.HemisphereLight(0xf3faff, 0xb9ddeb, 1.76), sun, this.rim)
    this.scene.background = this.backdrop
  }
  useHero(rider: PlayerModel) {
    if (rider === this.rider) return
    this.rider.root.removeFromParent()
    this.rider = rider
    this.scene.add(rider.root)
    this.regalia.reset()
  }
  draw(stage: Stage, g: Game, ui: StableUI, dt: number) {
    const rect = $('paddock').getBoundingClientRect()
    if (!rect.width || !rect.height) return
    const { steeds } = stage
    const m = mounts[ui.id],
      moving = ui.pose !== 0,
      flying = ui.pose === 2
    if (this.dressing) {
      this.height = 0
      this.regalia.reset()
      this.dressing = false
    }
    const rig = steeds.show(this.scene, m)
    this.time += dt
    const t = this.time,
      a = ui.angle
    const dy = flying ? 0.72 : 0
    this.height += (dy - this.height) * (reduced ? 1 : clamp(dt * 6.3))
    rig.root.position.set(0, this.height, 0)
    rig.root.rotation.y = a
    rig.pose(t, dt, moving, flying)
    const hero = this.rider
    hero.root.visible = ui.rider
    if (ui.rider) {
      hero.relics.wear(g.save.items)
      hero.root.position.copy(rig.root.position)
      hero.root.rotation.y = a
      hero.sit(t, rig.seat, moving, flying)
      this.regalia.draw(hero, this.mist, t, moving, false, false, true)
    } else this.regalia.reset()
    this.rim.color.setHex(m.light)
    const f = this.mist
    f.band(origin, 3.89, 0.029, 0xe6b15f, 0.86, 0, TAU, 0.019, 0.83, 128)
    f.band(origin, 3.79, 0.013, m.light, 0.77, 0, TAU, 0.021, 0.55, 128)
    f.band(origin, 3.74, 0.43, m.tint, 0.26, 0, TAU, 0.023, 0.01, 128)
    for (let i = 0; i < 48; i++) {
      const theta = (i * TAU) / 48
      f.line(polar(origin, theta, 3.6), polar(origin, theta, 3.69 + (i % 2) * 0.081), 0.023, m.light, 0.91)
      if (reduced) continue
      const s = (i * 0.389 + t * 0.211) % 1
      const v = polar(origin, theta + t * 0.061, 3.45 - 0.18 * Math.sin(i), 0.07 + s * 3.56)
      const alpha = Math.sin(Math.PI * s)
      f.glow(v, 0.148, m.light, alpha * 0.83)
      f.glow(v, 0.033, 0xfffbcd, alpha)
    }
    if (moving && !reduced)
      for (let i = 0; i < 27; i++) {
        const q = (t * 1.26 + i * 0.473) % 1,
          d = (i % 2 ? -1 : 1) * (0.54 + (i % 11) * 0.193)
        const start = 2.65 - 5.4 * q,
          height = this.height + 0.064 + (i % 3) * 0.081
        f.line(
          orbit(origin, a, d, start, height),
          orbit(origin, a, d, start - 0.82, height),
          0.022,
          m.light,
          0.45 * Math.sin(q * Math.PI),
          0.01
        )
      }
    this.shade.glow(vec(origin, 0.038), 1.83, 0x061117, 0.87 - this.height * 0.47, true)
    this.trail.draw(f, m, origin, a, this.height, t, moving, true)
    const title = g.voyage.honor
    if (title) spiritFire(f, origin, a, this.height, t, moving, title.hue)
    this.shade.draw()
    f.draw()
    const [w, top, low, offset] = framing[m.kind]
    const ornament = ui.rider ? (hero.relics.styles[1]?.depth ?? 0) : 0
    const room = ornament > 0 ? Math.max(0, ornament - 2) * 0.127 + 0.105 : 0
    this.render(stage, rect, [w, top + room, low, offset], m.kind === 'bird' ? 5 : 3.3, a)
  }
  dress(stage: Stage, ui: MirrorUI, dt: number) {
    const rect = $('paddock').getBoundingClientRect()
    if (!rect.width || !rect.height) return
    stage.steeds.hide()
    if (!this.dressing) {
      this.regalia.reset()
      this.trail.clear()
      this.dressing = true
    }
    const h = this.rider
    this.time += dt
    const t = this.time,
      moving = ui.pose === 1,
      striking = ui.pose === 2
    const beat = t % 2.54,
      combo = Math.floor(beat / 0.56)
    const attack = striking && combo < 3 ? Math.max(0, 0.32 - (beat % 0.56)) : 0
    this.height = 0
    h.root.visible = true
    h.root.position.set(0, 0, 0)
    h.root.rotation.set(0, ui.angle, 0)
    h.hand.visible = true
    h.halo.forEach(m => (m.visible = false))
    h.relics.wear(ui.items)
    h.pose(t, moving, attack, combo, false, 0, 0, false)
    if (ui.pose === 0) h.presentBlade?.(t)
    const f = this.mist,
      robe = h.relics.styles[1]
    const accent = robe ?? h.relics.styles.find(Boolean),
      c = accent?.glow ?? 0x47e7d6
    this.rim.color.setHex(accent?.edge ?? 0x9cecfc)
    f.band(origin, 3.894, 0.022, 0xffd187, 0.84, 0, TAU, 0.014, 0.84, 128)
    f.band(origin, 3.756, 0.065, c, 0.61, 0, TAU, 0.016, 0.02, 128)
    for (let k = 0; k < (ui.closeUp ? 12 : 46); k++) {
      const a = k * 2.3999
      const v = (k * 0.688 + (reduced ? 0 : t * 0.119)) % 1
      const pt = polar(origin, a, 2.3 + (k % 4) * 0.45, 0.13 + v * 3.369)
      f.glow(pt, 0.104, c, 0.66 * Math.sin(v * Math.PI))
      f.glow(pt, 0.034, 0xffebbb, 0.74 * Math.sin(v * Math.PI))
    }
    this.shade.glow(vec(origin, 0.039), 1.28, 0x071621, 0.89, true)
    this.regalia.draw(h, f, t, moving, !!attack, false, ui.closeUp)
    this.shade.draw()
    f.draw()
    if (h.wardrobeFrame) {
      const { width, top, low, rise } = h.wardrobeFrame(moving, striking, ui.closeUp)
      this.render(stage, rect, [width, top, low, 0], rise, ui.angle)
      return
    }
    if (ui.closeUp) {
      this.render(stage, rect, [1.45, 2.52, 1.31, 0], 1.06, ui.angle)
      return
    }
    const span = robe ? robe.depth : 0
    const top =
      Math.max(3.01, 2.21 + 0.298 * Math.min(5, span) + 0.162 * Math.max(0, span - 5) + (span >= 5 ? 0.298 : 0)) +
      (striking ? 0.64 : moving ? 0.46 : 0)
    const width = Math.max(striking ? 7.36 : 6.25, 4.76 + 0.247 * span)
    this.render(stage, rect, [width, top, striking ? -0.865 : -0.732, 0], 3.46, ui.angle)
  }
  private render(stage: Stage, rect: DOMRect, bounds: readonly number[], rise: number, a: number) {
    const { renderer } = stage
    const ratio = rect.width / rect.height
    const [width, top, low, offset] = bounds
    const controls = $('paddock').querySelector('.motions')!.getBoundingClientRect()
    const bottom = clamp((rect.bottom - controls.top) / rect.height, 0.085, 0.32) + 0.021
    const size = Math.max(width / ratio, (top - low) / (1 - bottom - 0.048))
    const focus = this.height + ((top + low - size * (bottom - 0.048)) * 0.5 * Math.hypot(11, rise)) / 11
    const center = -offset * Math.sin(a),
      lens = this.camera
    lens.left = -(lens.right = size * ratio * 0.5)
    lens.bottom = -(lens.top = size * 0.5)
    lens.position.set(center, focus + rise, 11)
    lens.lookAt(center, focus, 0)
    lens.updateProjectionMatrix()
    this.backdrop.repeat.set(Math.min(1, ratio / 2), Math.min(1, 2 / ratio))
    const rx = this.backdrop.repeat.x
    // Leave a dark patch of sky behind the tips of the spread wings.
    const offsetX = this.dressing ? clamp(1400 / 1920 - 0.895 * rx, 0, 1 - rx) : (1 - rx) * 0.5
    this.backdrop.offset.set(offsetX, (1 - this.backdrop.repeat.y) * 0.73)
    // The panel is transparent above this rectangle. No second WebGL context or copied model.
    renderer.setViewport(rect.left, innerHeight - rect.bottom, rect.width, rect.height)
    try {
      renderer.render(this.scene, lens)
    } finally {
      renderer.setViewport(0, 0, innerWidth, innerHeight)
    }
  }
}
