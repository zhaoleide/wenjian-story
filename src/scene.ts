import * as T from 'three'
import { Beast } from './beasts'
import { CameraRig, viewAxes } from './camera'
import { mountains, PortraitFocus } from './atmosphere'
import { BeastBatch } from './beastBatch'
import { Summons } from './spirits'
import { Companions } from './companions'
import { Effects } from './effects'
import { Model, gold } from './geometry'
import type { Game } from './sim'
import type { PlayerModel } from './hero'
import { RelicLight } from './relicLight'
import { MountRack } from './mountModels'
import { Players } from './players'
import { World } from './world'
import { RealmScene } from './realmScene'
import { EarthScene } from './earthScene'
import { clamp, type Pos } from './common'
export class Stage {
  scene = new T.Scene()
  effects = new Effects(this.scene)
  spirits = new Summons(this.scene)
  companions = new Companions(this.scene)
  actors = new Map<number, Beast>()
  private crowd = new BeastBatch(this.scene)
  chest = new T.Group()
  clock = 0
  readonly view = new CameraRig()
  private dome = mountains()
  private focus?: PortraitFocus
  private close = false
  private lookAt = new T.Vector3()
  private sight = new T.Vector3()
  camera = new T.PerspectiveCamera(38, 1, 0.1, 110)
  lens = new T.PerspectiveCamera()
  world: World
  above=new RealmScene()
  landmarks=new EarthScene(this.scene)
  private subject?: Pos
  private localFlight=0
  private floor=(x:number,z:number)=>this.above.root.visible?this.above.floor(x,z):this.world.ground.height(x,z)+this.localFlight
  switchTo(g:Game){
    if(this.subject===g.player)return false
    const change=!!this.subject
    this.subject=g.player
    if(change)this.reset(g.index)
    this.pan.set(g.player.x,0,g.player.z)
    return change
  }
  people = new Players(this.scene)
  talking = 0
  profile = 0
  conversation?: Pos
  regalia = new RelicLight(this.scene)
  zoom = 1.56
  altitude = 0
  steeds = new MountRack()
  get skySword() {
    return this.hero.relics.skySword
  }
  bossZoom = 1
  pan = new T.Vector3()
  cursor = new T.Vector2()
  ray = new T.Raycaster()
  plane = new T.Plane(new T.Vector3(0, 1, 0), 0)
  constructor(
    public renderer: T.WebGLRenderer,
    id: number,
    public hero: PlayerModel
  ) {
    renderer.shadowMap.enabled = true
    renderer.shadowMap.type = T.PCFSoftShadowMap
    this.world = new World(id)
    this.scene.add(this.world.root, this.hero.root, this.above.root, this.dome)
    this.scene.background = this.world.fog.color
    this.scene.fog = this.world.fog
    this.resize()
    const m = new Model()
      .box(0x992c1e, [0, 0.37, 0], [1.21, 0.62, 0.77])
      .box(0x741a15, [0, 0.711, 0], [1.21, 0.19, 0.74])
      .box(gold, [0, 0.55, 0], [1.253, 0.054, 0.81])
      .box(gold, [0, 0.36, 0], [0.19, 0.77, 0.832])
      .gem(0x69ffde, [0, 0.52, 0.434], [0.139, 0.173, 0.083])
    for (const x of [-0.493, 0.493]) m.box(gold, [x, 0.426, 0], [0.093, 0.799, 0.815])
    m.mesh(this.chest)
    this.scene.add(this.chest)
  }
  resize() {
    this.camera.aspect = innerWidth / innerHeight
    this.camera.updateProjectionMatrix()
  }
  private face(p: Pos, dt: number, instant: boolean, g: Game, trial: boolean) {
    const hero = g.player
    const view = this.view.tick(dt, {
      actor: hero.a,
      aspect: this.camera.aspect,
      combat: g.inCombat,
      hunting: g.autoHunt.active,
      guided: g.journey.guiding || g.autoHunt.active,
      seat: this.steeds.current ? Math.max(0.34, this.steeds.current.seat - 1.204) : 0,
      flying: g.wild.flying,
    })
    this.close = this.view.mode !== 'wide' && !trial && !this.conversation
    this.dome.visible = this.close && !this.above.root.visible
    const fov = this.close ? view.fov : 38
    if (this.camera.fov !== fov) {
      this.camera.fov = fov
      this.camera.updateProjectionMatrix()
    }
    if (this.close) {
      const { x, z } = hero
      const { pitch, yaw, distance, height, shoulder } = view
      const at = viewAxes(yaw, shoulder, 0)
      const eye = viewAxes(yaw, shoulder, Math.cos(pitch) * distance)
      const y = this.floor(x, z) + this.altitude
      this.pan.set(x, y, z)
      this.lookAt.set(x + at.x, y + height, z + at.z)
      const camera = this.camera
      camera.position.set(x + eye.x, this.lookAt.y + Math.sin(pitch) * distance, z + eye.z)
      // Lift above a hillside before it can cover the player.
      for (let i = 1; i <= 6; i++) {
        const t = i / 6
        const ground = this.floor(x + eye.x * t, z + eye.z * t)
        camera.position.y = Math.max(camera.position.y, this.lookAt.y + (ground + 0.34 - this.lookAt.y) / t)
      }
      camera.lookAt(this.lookAt)
      camera.updateMatrixWorld()
      const fog = this.scene.fog as T.Fog
      fog.near = Math.max(8.2, distance + 2.8)
      fog.far = 42 + distance * 0.5
      this.dome.material.uniforms.mist.value.copy(fog.color)
      this.dome.position.copy(camera.position)
      return
    }
    this.pan.lerp(
      new T.Vector3(p.x, this.floor(p.x,p.z) + this.altitude * 0.57, p.z),
      instant ? 1 : 1 - Math.exp(-dt * 9)
    )
    const zm =
      ((this.zoom + this.altitude * 0.096) * (1 - this.talking) + this.talking) *
      this.bossZoom *
      clamp(1.45 / this.camera.aspect, 1, 1.26)
    const extra = Math.max(0, zm - 1) * 18
    const fog=this.scene.fog as T.Fog
    fog.near = 23 + extra
    fog.far = 49 + extra * 1.43
    const yaw = this.profile * this.talking
    const radius = (11.9 - this.talking * 4.4) * zm
    this.camera.position
      .set(Math.sin(yaw) * radius, (13.3 - this.talking * 8.1) * zm, Math.cos(yaw) * radius)
      .add(this.pan)
    this.camera.lookAt(this.pan.x, this.pan.y + 0.42 - this.talking * 0.47, this.pan.z - 0.61 + this.talking * 1.11)
    this.camera.updateMatrixWorld()
  }
  aim(x: number, y: number, steerFrom?: Pos) {
    this.cursor.set((x / innerWidth) * 2 - 1, 1 - (y / innerHeight) * 2)
    if (steerFrom && this.close) {
      // Steer from the character's position on screen. Near the horizon a
      // ground ray would overshoot, even when clicking just beside the hero.
      const lens = this.camera
      const halfHeight = lens.position.distanceTo(this.lookAt) * Math.tan((lens.fov * Math.PI) / 360)
      const goal = viewAxes(
        this.view.yaw,
        this.cursor.x * halfHeight * lens.aspect,
        -this.cursor.y * halfHeight * 1.6
      )
      // Simulation ticks can outnumber renders. Carry the shoulder offset
      // forward from the last camera update instead of anchoring to that frame.
      const tx = steerFrom.x + (this.lookAt.x - this.pan.x) + goal.x
      const tz = steerFrom.z + (this.lookAt.z - this.pan.z) + goal.z
      return new T.Vector3(tx, this.floor(tx, tz), tz)
    }
    this.ray.setFromCamera(this.cursor, this.camera)
    const spot = new T.Vector3()
    this.plane.constant = -this.pan.y
    for (let i = 0; i < 4; i++) {
      if (!this.ray.ray.intersectPlane(this.plane, spot)) return null
      this.plane.constant = -this.floor(spot.x,spot.z)
    }
    if (this.close && spot.distanceTo(this.pan) > 60) return null
    return spot
  }
  project(p: Pos, h: number) {
    const v = this.sight.set(p.x, h + this.floor(p.x, p.z), p.z).project(this.lens)
    if (v.z > 1 || v.z < -1 || !Number.isFinite(v.x + v.y)) return { x: -10000, y: -10000 }
    return { x: ((v.x + 1) * innerWidth) / 2, y: ((1 - v.y) * innerHeight) / 2 }
  }
  useHero(hero: PlayerModel) {
    if (this.hero === hero) return
    this.hero.root.removeFromParent()
    this.hero = hero
    this.scene.add(hero.root)
    this.regalia.reset()
  }
  reset(id: number) {
    if (id !== this.world.id) {
      this.world.dispose()
      this.world = new World(id)
      this.scene.fog = this.world.fog
      this.scene.background = this.world.fog.color
      this.scene.add(this.world.root)
    }
    this.effects.clear()
    this.crowd.clear()
    this.regalia.reset()
    this.people.clear()
    this.talking = 0
    for (const actor of this.actors.values()) actor.dispose()
    this.actors.clear()
    this.pan.set(0, 0, 0)
    this.bossZoom = 1
    this.altitude = 0
  }
  // Pick the nearest clear profile for a conversation, even if a house lies on one side.
  viewpoint(p: Pos, s: Pos) {
    const dx = s.x - p.x,
      dz = s.z - p.z,
      x = (s.x + p.x) / 2,
      z = (s.z + p.z) / 2
    const preferred = clamp(Math.atan2(-dz * (dx >= 0 ? 1 : -1), Math.abs(dx)), -1.2, 1.2)
    const loss = (yaw: number) => {
      const vx = Math.sin(yaw),
        vz = Math.cos(yaw)
      const sideways = Math.abs(dx * vz - dz * vx) / Math.max(0.01, Math.hypot(dx, dz))
      let score = Math.abs(yaw - preferred) * 0.45 + Math.abs(yaw) * 0.04 + Math.max(0, 0.72 - sideways) * 20
      if(!this.above.root.visible)for (const o of this.world.occluders) {
        const u = o.x - x,
          v = o.z - z,
          a = vx * u + vz * v
        if (a < 0 || a > 10) continue
        score += Math.max(0, o.r + 1.94 - Math.abs(u * vz - v * vx))
      }
      return score
    }
    const candidates = [preferred, -preferred, preferred + 0.39, preferred - 0.39, 0, -0.82, 0.82, 1.27, -1.27]
    return candidates.reduce((a, b) => (loss(a) <= loss(b) ? a : b))
  }
  draw(g: Game, dt: number, destination: Pos | null, framing?: Pos & { minAspect: number }) {
    this.clock += dt
    const p = g.player,
      fx = this.effects
    const v=g.voyage
    this.world.root.visible=!v.external
    if(!v.external)this.world.prepare(p,g.wild.visits)
    if(v.external||this.above.root.visible)this.above.update(g,this.clock,dt)
    this.scene.fog=v.external?this.above.fog:this.world.fog
    this.scene.background=this.scene.fog.color
    this.localFlight=v.external?0:v.lift
    const floor = v.external?this.above.floor:this.localFlight?this.floor:this.world.ground.height
    fx.base.floor = fx.light.floor = fx.danger.floor = floor
    const inAir = g.wild.flying
    const flyingY = inAir ? (v.airborne?.45:4.38) + Math.sin(this.clock * 3.18) * 0.085 : 0
    this.altitude += (flyingY - this.altitude) * clamp(dt * (inAir ? 5.4 : 12.8))
    if (!inAir && this.altitude < 0.035) this.altitude = 0
    fx.altitude = this.altitude
    fx.advance(g, dt)
    const light = fx.impact.lamp.position
    light.y = 1.77 + floor(light.x, light.z)
    const wide =
      g.boss ||
      g.wild.lord ||
      g.wild.aftermath ||
      (g.wild.combat && g.mobs.some(e => e.wild?.swarm && e.wild.state === 'chase'))
    this.bossZoom += ((wide ? 1.124 : 1) - this.bossZoom) * clamp(dt * 3)
    const speaker = g.journey.scene?.marker
    if (speaker) {
      if (this.conversation !== speaker) this.profile = this.viewpoint(p, speaker)
    }
    this.conversation = speaker
    this.talking += ((speaker ? 1 : 0) - this.talking) * clamp(dt * 5.9)
    const m = speaker ? { x: p.x + (speaker.x - p.x) * 0.5, z: p.z + (speaker.z - p.z) * 0.5 } : p
    this.landmarks.update(g, this.world.ground.height, this.clock)
    this.chest.visible = v.active ? v.finished : !g.chest.open
    if (v.finished) this.chest.position.set(0, 0, -2.7)
    else this.chest.position.set(g.chest.x, 0, g.chest.z)
    this.hero.relics.wear(g.save.items)
    const halo = !this.hero.relics.wings.length && !g.save.items[2]
    this.hero.halo.forEach((blade, k) => (blade.visible = halo && g.save.level >= [2, 7, 14][k]))
    this.hero.hand.visible = !speaker && (!inAir||v.airborne)
    this.skySword.visible = this.altitude > 0.06
    const lastPosition = this.hero.root.position
    const distance = Math.hypot(p.x - lastPosition.x, p.z - lastPosition.z)
    this.hero.root.position.set(p.x, floor(p.x, p.z) + this.altitude, p.z)
    this.hero.root.rotation.y = p.a
    this.hero.root.rotation.x = p.life <= 0 ? 1.45 : 0
    const steed = g.stable.riding && g.stable.active
    if (steed) {
      const rig = this.steeds.show(this.scene, steed)
      rig.root.position.copy(this.hero.root.position)
      rig.root.rotation.y = p.a
      rig.pose(this.clock, dt, p.move, inAir)
      this.skySword.visible = false
      this.hero.sit(this.clock, rig.seat, p.move, inAir)
    } else {
      this.steeds.hide()
      this.hero.pose(
        this.clock, p.move && !inAir, p.attack, p.combo, p.dash > 0, p.casting, fx.art, p.contact, inAir, distance
      )
    }
    this.face(
      framing ?? m,
      dt,
      (dt === 0 && this.clock === 0) || Math.hypot(p.x - this.pan.x, p.z - this.pan.z) > 20,
      g,
      !!framing
    )
    if (!v.external)
      this.world.update(dt, p, this.camera.position, this.pan, this.talking, !!v.battle?.home, this.close)
    this.people.draw(g, this.clock, dt, floor, this.close && this.view.mode === 'portrait')
    const alive = new Set<number>()
    for (const e of g.mobs) if (e.hp > 0) alive.add(e.uid)
    for (const [id, model] of this.actors) {
      if (!alive.has(id)) {
        if (!speaker && fx.impact.fall(id, model.root, model.size, model.boss)) {
          model.root.position.y += floor(model.root.position.x, model.root.position.z)
          continue
        }
        model.dispose()
        this.actors.delete(id)
      }
    }
    for (const e of g.mobs) {
      if (e.hp <= 0) continue
      let model = this.actors.get(e.uid)
      if (!model) {
        model = new Beast(e.species, e.boss || !!e.wild?.lord, e.elite)
        this.actors.set(e.uid, model)
        this.scene.add(model.root)
      }
      model.root.position.set(e.x, floor(e.x, e.z) - Math.max(0, e.born - 0.24) * 1.7, e.z)
      model.root.rotation.y = e.a
      const stopped = fx.impact.recoil(e.uid, e.boss, model.root)
      if (!stopped || !model.stopped)
        model.pose(
          e.stun > 0 ? 0 : this.clock + e.uid * 0.721,
          e.moving,
          e.cast ? 1 - e.cast.t / e.cast.dur : 0,
          stopped ? 1 : clamp(e.hit / 0.135),
          clamp(e.attack / 0.32),
          e.chill > 0,
          e.away?.ate,
          e.away?.phase
        )
      model.stopped = stopped
    }
    this.lens.copy(this.camera)
    // Fit the widest part of a trial in portrait without moving the camera into the fog.
    if (framing && this.lens.aspect < framing.minAspect) {
      this.lens.zoom = Math.max(0.42, this.lens.aspect / framing.minAspect)
      this.lens.updateProjectionMatrix()
    }
    if (!speaker) fx.impact.frame(this.lens)
    this.spirits.pose(g, floor)
    this.companions.pose(g, floor, this.clock, dt, this.altitude, fx.light)
    this.regalia.draw(
      this.hero,
      fx.light,
      this.clock,
      p.move,
      p.attack > 0 || p.casting > 0 || p.dash > 0,
      g.inCombat,
      !!speaker
    )
    fx.frame(g, dt, destination, halo)
    this.crowd.draw(this.actors.values(), this.clock, v.run ? -1 - v.run.id : v.realm, this.lens)
    if (this.close && this.view.mode === 'portrait') {
      this.focus ??= new PortraitFocus()
      this.focus.draw(this.renderer, this.scene, this.lens, this.hero.root, this.view.settings.distance)
    } else this.renderer.render(this.scene, this.lens)
  }
}
