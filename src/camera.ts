import { clamp, reduced, turn } from './common'

type Mode = 'wide' | 'follow' | 'portrait'
type Situation = {
  actor: number
  aspect: number
  combat: boolean
  guided: boolean
  hunting?: boolean
  seat: number
  flying: boolean
}

export function viewAxes(yaw: number, right: number, back: number) {
  const s = Math.sin(yaw),
    c = Math.cos(yaw)
  return { x: right * c + back * s, z: back * c - right * s }
}

// A compass bearing stays valid even for a target behind the camera.
export function bearing(yaw: number, x: number, z: number) {
  const v = viewAxes(-yaw, x, z)
  return Math.atan2(v.z, v.x)
}

interface Point3 {
  x: number
  y: number
  z: number
}
export interface Obstacle {
  x: number
  z: number
  width: number
  depth: number
  top: number
}

// Intersect the finite camera-to-subject segment with the footprint, then
// check the height over that interval. Half extents include roof overhangs.
export function blocksView(hero: Point3, eye: Point3, obstacle: Obstacle) {
  const vx = eye.x - hero.x,
    vz = eye.z - hero.z
  const sx = hero.x - obstacle.x,
    sz = hero.z - obstacle.z
  const w = obstacle.width + 0.54,
    d = obstacle.depth + 0.54
  let start = Math.min(0.42, 0.54 / Math.max(0.01, Math.hypot(vx, vz))),
    end = 1
  if (Math.abs(vx) < 1e-6) {
    if (Math.abs(sx) > w) return false
  } else {
    const a = (-w - sx) / vx,
      b = (w - sx) / vx
    start = Math.max(start, Math.min(a, b))
    end = Math.min(end, Math.max(a, b))
  }
  if (Math.abs(vz) < 1e-6) {
    if (Math.abs(sz) > d) return false
  } else {
    const a = (-d - sz) / vz,
      b = (d - sz) / vz
    start = Math.max(start, Math.min(a, b))
    end = Math.min(end, Math.max(a, b))
  }
  if (start > end) return false
  const head = hero.y + 1.04
  return head + (eye.y - head) * (eye.y > head ? start : end) < obstacle.top + 0.28
}

const tracking = () => ({ yaw: 0, pitch: 0.194, distance: 5.79 })
const fullDistance = 6.02,
  farDistance = 8.2
const portrait = (actor: number) => ({ yaw: actor, pitch: 0.012, distance: 1.582 })

export class CameraRig {
  private follow = tracking()
  private close?: ReturnType<typeof portrait>
  private manual = 0
  private danger = 0
  private seat = 0
  private lift = 0
  private far = false

  get mode(): Mode {
    return this.close ? 'portrait' : this.far ? 'wide' : 'follow'
  }
  get yaw() {
    return this.close?.yaw ?? (this.far ? 0 : this.follow.yaw)
  }
  get settings() {
    return this.close ?? this.follow
  }
  toggle() {
    this.restore()
    this.far = !this.far
  }
  reset() {
    this.restore()
    this.follow = tracking()
    this.manual = this.danger = this.seat = this.lift = 0
  }
  inspect(actor: number) {
    this.close = portrait(actor)
  }
  fullBody() {
    if (!this.close) return
    this.close.pitch = 0.061
    this.close.distance = fullDistance
  }
  restore() {
    this.close = undefined
  }
  orbit(dx: number, dy: number) {
    if (this.mode === 'wide') return
    const look = this.settings
    look.yaw = turn(0, look.yaw - dx)
    look.pitch = clamp(look.pitch + dy, this.close ? -0.23 : -0.098, this.close ? 0.48 : 0.87)
    this.manual = 4
  }
  dolly(delta: number) {
    if (this.mode === 'wide') return
    const look = this.settings
    look.distance = clamp(look.distance * Math.exp(delta), this.close ? 1.19 : 2.85, this.close ? farDistance : 12.4)
  }
  tick(dt: number, state: Situation) {
    const { actor, aspect, combat, guided, seat, flying, hunting = false } = state
    if (combat || guided || hunting) this.restore()
    this.manual = Math.max(0, this.manual - dt)
    const ease = (rate: number) => (reduced ? 1 : 1 - Math.exp(-rate * dt))
    // Hold the battle framing between groups instead of pumping the zoom on every kill.
    const battle = combat || hunting
    this.danger += (Number(battle) - this.danger) * ease(battle ? 6.2 : 2.1)
    this.seat += (seat - this.seat) * ease(8)
    this.lift += (Number(flying) - this.lift) * ease(5)
    const look = this.settings
    if (!this.close && !this.manual && guided && !reduced) {
      const delta = turn(look.yaw, actor + Math.PI)
      const rate = hunting ? 0.81 : combat ? 1.1 : 2.1
      look.yaw = turn(0, look.yaw + clamp(delta * ease(rate), -dt * rate, dt * rate))
    }
    const narrow = clamp(1 - aspect, 0, 0.64)
    if (this.close) {
      const whole = clamp((look.distance - 1.66) / (fullDistance - 1.66))
      const scale = 1 + 0.19 * narrow
      // Preserve the head-to-boot preset. Only a further zoom-out on tall
      // screens widens the lens to include a held sword at any rotation.
      const extra = clamp((look.distance - fullDistance) / (farDistance - fullDistance))
      const wideFov = (360 / Math.PI) * Math.atan(2.25 / (farDistance * scale * aspect))
      return {
        ...look,
        distance: look.distance * scale + whole * seat * 2.23,
        height: 2.044 - whole * 1.029 + seat * (1 - 0.5 * whole),
        fov: 23 + whole * 8 + clamp(wideFov - 31, 0, 45) * extra,
        shoulder: 0,
      }
    }
    const fight = this.danger
    const mount = clamp(this.seat * 1.64)
    const room = Math.max(look.distance + 2.72 * mount + this.lift * 1.84, fight * 10.88)
    const distance = Math.min(17, room * (1 + narrow * (0.35 + 0.21 * fight)))
    const chest = clamp((5.34 - look.distance) / 2.44)
    return {
      yaw: this.yaw,
      pitch: look.pitch + Math.max(0, 0.538 - look.pitch) * fight + this.lift * 0.133,
      height: 1.093 + chest * 0.414 + this.seat * 0.91 + fight * 0.08,
      fov: 38 + fight * 6 + mount * 3.5,
      shoulder: (0.44 + chest * 0.14) * clamp((aspect - 0.45) * 1.2) * (1 - fight * 0.92) * (1 - mount * 0.75),
      distance,
    }
  }
}
