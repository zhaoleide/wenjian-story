import * as T from 'three'
import type { GLTF } from 'three/examples/jsm/loaders/GLTFLoader.js'
import { clone } from 'three/examples/jsm/utils/SkeletonUtils.js'
import { clamp, reduced } from './common'
import { blade, unlit } from './geometry'
import type { PlayerModel } from './hero'
import type { Finish } from './regalia'
import { Relics } from './relics'
import { swingAt } from './swing'

const skills = (id: number) => {
  if ([2, 5, 11, 15, 17, 22].includes(id)) return 'Raise'
  if ([8, 12, 13, 16, 19].includes(id)) return 'Sweep'
  if ([4, 9, 20].includes(id)) return 'Ward'
  return 'Thrust'
}

const strikes = ['Cut', 'Return', 'Cleave']

/** Clones share static geometry and images, but never a pose, dye, or a replaceable weapon. */
export class SwordImmortal implements PlayerModel {
  readonly root = new T.Group()
  readonly body: T.Group
  readonly waist: T.Group
  readonly arms: T.Group[]
  readonly hand: T.Group
  readonly sword: T.Mesh
  readonly halo: T.Mesh[] = []
  readonly seated = { visible: false }
  readonly relics: Relics
  private readonly rig: T.Object3D
  private readonly hips: T.Object3D
  private readonly face: T.SkinnedMesh
  private readonly blink: number
  private readonly jian: T.Object3D
  private readonly mixer: T.AnimationMixer
  private readonly clips = new Map<string, T.AnimationAction>()
  private readonly cloth = new Map<string, T.MeshStandardMaterial>()
  private readonly grip: T.Object3D
  private readonly authored = new T.Quaternion()
  private readonly adjust = new T.Quaternion()
  private readonly frame = new T.Matrix4()
  private readonly wrist = new T.Vector3()
  private readonly direction = new T.Vector3()
  private readonly target = new T.Vector3()
  private last?: number
  private gait = 0
  private ridePhase = 0
  private locomotion = 0
  private flight = 0
  private dashStart?: number

  constructor(source: Pick<GLTF, 'scene' | 'animations'>) {
    this.rig = clone(source.scene)
    this.root.add(this.rig)
    this.rig.traverse(node => {
      if (!(node instanceof T.SkinnedMesh)) return
      node.frustumCulled = false
      node.castShadow = true
      node.receiveShadow = true
      if (['JadeSilk', 'Porcelain', 'Crane', 'Ornaments'].includes(node.name)) {
        node.material = node.material.clone()
        this.cloth.set(node.name, node.material)
      }
    })
    this.rig.updateMatrixWorld(true)
    const bone = (key: string) => {
      const node = this.rig.getObjectByName(key)
      if (!node) throw Error('女剑仙模型缺少 ' + key)
      return node
    }
    // Equipment was authored in Y-up model space. Undo each joint's bind
    // matrix once, then let the actual skeletal hierarchy carry the sockets.
    const socket = (key: string, x: number, y: number, z: number, scale = 1) => {
      const joint = bone(key),
        mount = new T.Group()
      mount.position.set(x, y, z)
      mount.scale.setScalar(scale)
      mount.applyMatrix4(joint.matrixWorld.clone().invert())
      joint.add(mount)
      return mount
    }
    this.hips = bone('Hips')
    this.face = bone('Face') as T.SkinnedMesh
    this.blink = this.face.morphTargetDictionary!.Blink
    this.body = socket('Chest', 0, 1.176, -0.035)
    this.waist = socket('Hips', 0, 1.324, 0.054, 0.66)
    this.arms = [socket('ForearmR', -0.375, 1.521, -0.009, 0.55), socket('ForearmL', 0.375, 1.521, -0.009, 0.55)]
    const grip = (this.grip = bone('Blade'))
    this.authored.copy(grip.quaternion)
    const position = new T.Vector3().setFromMatrixPosition(grip.matrixWorld)
    this.hand = socket('Blade', position.x, position.y, position.z)
    this.hand.rotateX(Math.PI / 2)
    this.hand.scale.set(0.65, 0.813, 0.65)
    this.sword = blade().mesh(this.hand, unlit)
    this.sword.position.y = 0.27
    this.jian = bone('Jian')
    this.relics = new Relics(this)
    this.mixer = new T.AnimationMixer(this.rig)
    for (const clip of source.animations) {
      const action = this.mixer.clipAction(clip)
      action.paused = true
      action.enabled = false
      action.play()
      this.clips.set(clip.name, action)
    }
  }
  get height() {
    return this.hips.position.y + this.rig.position.y
  }
  dye(s: Finish | null) {
    for (const [name, mat] of this.cloth) {
      mat.color.set(0xffffff)
      mat.emissive.set(0)
      if (!s) continue
      if (name === 'Ornaments') mat.color.lerp(new T.Color(s.trim), 0.39)
      else if (name === 'Porcelain') mat.color.lerp(new T.Color(s.silk), 0.45)
      else {
        mat.color.lerp(new T.Color(s.edge), 0.47)
        mat.emissive.set(s.ink).multiplyScalar(0.32)
      }
    }
  }
  private begin(t: number) {
    const phase = reduced ? 0 : t % 8.68
    const eyelid = phase < 4 ? phase - 2.46 : phase - 6.98
    this.face.morphTargetInfluences![this.blink] =
      1 - T.MathUtils.smoothstep(Math.abs(eyelid), 0.014, eyelid < 0 ? 0.083 : 0.122)
    // The mixer can skip unchanged tracks on pause or during hit-stop.
    this.grip.quaternion.copy(this.authored)
    for (const clip of this.clips.values()) clip.enabled = false
    this.sword.visible = !!this.relics.styles[0]
    this.jian.visible = this.hand.visible && !this.sword.visible
  }
  private sample(clip: string, phase: number, weight = 1) {
    if (weight < 0.0001) return
    const action = this.clips.get(clip)!
    action.enabled = true
    action.time = clamp(phase) * action.getClip().duration
    action.setEffectiveWeight(weight)
  }
  private alignBlade(age: number, strength: number, swing?: ReturnType<typeof swingAt>) {
    // Resolve the final direction in actor space, after all action weights
    // are applied. The same pivot carries the original and equipped swords.
    this.grip.updateWorldMatrix(true, false)
    const frame = this.frame.copy(this.root.matrixWorld).invert().multiply(this.grip.matrixWorld)
    const hand = this.wrist.setFromMatrixPosition(frame)
    const dir = this.direction.set(0, 1, 0).applyQuaternion(this.hand.quaternion).transformDirection(frame)
    const aim = this.target
    if (swing) {
      const theta = swing.theta(swing.crest)
      const reach = strength * (1 - T.MathUtils.smoothstep(age, 0.165, 0.32))
      aim
        .set(Math.sin(theta) * 2.87, swing.height, Math.cos(theta) * 2.87)
        .sub(hand)
        .normalize()
        .lerp(dir, 1 - reach)
        .normalize()
    } else aim.copy(dir)
    const floor = (0.112 - hand.y) / ((2 + this.sword.position.y) * this.hand.scale.y)
    if (aim.y < floor) {
      aim.setY(0)
      if (aim.lengthSq() < 1e-6) aim.set(-1, 0, 0)
      aim.setLength(Math.sqrt(1 - floor * floor)).setY(floor)
    } else if (!swing) return
    frame.invert()
    this.grip.quaternion.multiply(
      this.adjust.setFromUnitVectors(dir.transformDirection(frame), aim.transformDirection(frame))
    )
  }
  pose(
    t: number,
    walking: boolean,
    attack: number,
    combo: number,
    dashing: boolean,
    casting: number,
    art: number,
    contact: boolean,
    flying = false,
    distance?: number
  ) {
    const delta = this.last === undefined || this.seated.visible ? 1 : t - this.last
    this.seated.visible = false
    this.rig.position.y = 0
    this.begin(t)
    this.last = t
    // The run's stance travels 0.72 units in a quarter cycle. In the
    // stationary fitting room keep the action's own 32-frame tempo.
    if (distance === undefined) this.gait = ((t * 60) / 32) % 1
    else if (walking && !dashing && distance < 3) this.gait = (this.gait + distance / 2.88) % 1
    const fade = delta < 0 || delta > 0.25 ? 1 : 1 - Math.exp(-delta * 19)
    this.locomotion += (Number(walking) - this.locomotion) * fade
    this.flight += (Number(flying) - this.flight) * fade
    if (dashing) this.dashStart ??= t
    else this.dashStart = undefined
    // Use the simulation's own attack clock, including hit-stop. A slower
    // device may skip frames without moving the blade away from its trail.
    // The simulation allows held attacks while casting. Lay each action
    // over the remaining weight, so the lower layers return continuously.
    let weight = 0,
      strike = 0,
      cast = 0
    const age = 0.32 - attack
    let swing: ReturnType<typeof swingAt> | undefined
    if (this.dashStart !== undefined) {
      const phase = (t - this.dashStart) / 0.165
      weight = T.MathUtils.smoothstep(phase, 0, 0.22) * (1 - T.MathUtils.smoothstep(phase, 0.61, 1))
      this.sample('Dodge', phase, weight)
    }
    if (attack > 0) {
      swing = swingAt(combo, age, contact)
      const stroke = combo === 2 ? 0.194 : 0.153
      // Keep the motion continuous as the contact hold releases.
      const sampled = (1 - Math.cbrt(1 - swing.sweep)) * stroke
      const time = T.MathUtils.lerp(sampled, age, T.MathUtils.smoothstep(age, stroke, 0.32))
      strike = (1 - weight) * T.MathUtils.smoothstep(attack, 0, 0.116) * T.MathUtils.smoothstep(age, 0, 0.062)
      this.sample(strikes[combo % 3], time / 0.32, strike)
      weight += strike
    }
    if (casting > 0) {
      cast =
        (1 - weight) * T.MathUtils.smoothstep(casting, 0, 0.104) * T.MathUtils.smoothstep(0.45 - casting, 0, 0.082)
      this.sample(skills(art), 1 - casting / 0.45, cast)
      weight += cast
    }
    const rest = (1 - weight) * (1 - this.flight)
    this.sample('Fly', (t / 2.3) % 1, (1 - weight) * this.flight)
    this.sample('Run', this.gait, rest * this.locomotion)
    this.sample('Idle', reduced ? 0 : (t / 3.6) % 1, rest * (1 - this.locomotion))
    this.mixer.update(0)
    this.authored.copy(this.grip.quaternion)
    if (this.hand.visible) this.alignBlade(age, strike, swing)
    this.relics.pose(t, walking, false, flying, weight)
    this.relics.orbitSwords(t, this.locomotion, cast)
  }
  sit(t: number, seat: number, moving: boolean, air: boolean) {
    const delta = this.seated.visible && this.last !== undefined ? Math.max(0, t - this.last) : 0
    this.ridePhase = this.seated.visible ? (this.ridePhase + delta / (moving ? 1.1 : 3.3)) % 1 : 0
    this.seated.visible = true
    this.hand.visible = false
    this.last = t
    this.dashStart = undefined
    this.locomotion = this.flight = 0
    this.begin(t)
    this.sample('Ride', this.ridePhase)
    this.mixer.update(0)
    this.authored.copy(this.grip.quaternion)
    this.rig.position.y = seat - 1.138
    this.relics.pose(t, moving, true, air, 0)
    for (const floating of this.halo) floating.visible = false
  }
}
