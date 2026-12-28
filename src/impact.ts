import * as T from 'three'
import { clamp, dist, reduced, type Pos } from './common'
import type { Visual } from './sim'

interface Recoil {
  age: number
  force: number
  angle: number
  hold: number
  fallen?: Pos
  echo?: boolean
}

// This clock only drives the render pose, light and lens. The aim camera, AI,
// fixed-step simulation, held keys and cooldown clock continue through a hit.
export class Impact {
  targets = new Map<number, Recoil>()
  lamp = new T.PointLight(0xffffff, 0, 7, 1.74)
  private punch = 0
  private direction = 0
  private elapsed = 0
  private next = 0
  private keyLight = 0
  constructor(scene: T.Scene) {
    scene.add(this.lamp)
  }
  clear() {
    this.targets.clear()
    this.punch = this.next = this.keyLight = this.lamp.intensity = 0
  }
  step(dt: number) {
    this.elapsed += dt
    this.next -= dt
    this.keyLight *= Math.exp(-dt * 11)
    this.lamp.intensity = this.keyLight
    for (const [id, r] of this.targets) {
      r.age += dt
      if (r.age > r.hold + (r.echo ? 0.44 : 0.31)) this.targets.delete(id)
    }
  }
  add(v: Visual, p: Pos, age: number) {
    if (v.kind === 'death' && v.uid !== undefined) {
      const r = this.targets.get(v.uid)
      if (r) {
        r.fallen = v
        r.age = age
      }
      return
    }
    const hit = v.kind === 'hit' && v.uid !== undefined
    const slam = (v.kind === 'spark' && v.weight !== undefined) || v.kind === 'burst' || (v.kind === 'bolt' && !v.to)
    const power = hit ? (v.weight ?? 0.3) : slam ? (v.weight ?? 0.65) : v.kind === 'cast' ? 0.43 : 0
    if (age > 0.16 || power < 0.2 || dist(p, v) > 15) return
    if (hit) {
      const old = this.targets.get(v.uid!)
      if (v.echo || !old || old.age > old.hold || old.force < power) {
        this.targets.set(v.uid!, {
          age,
          angle: v.angle ?? 0,
          force: power,
          echo: v.echo,
          hold: clamp(0.018 + power * 0.053, 0.025, 0.094),
        })
      }
    }
    const intensity = (reduced ? 3.5 : 12) * power * power * Math.exp(-age * 11)
    if (intensity > this.keyLight) {
      this.lamp.color.setHex(v.hue)
      this.lamp.position.set(v.x, 1.77, v.z + 0.32)
      this.lamp.intensity = this.keyLight = intensity
    }
    if (reduced || !hit || power < 0.45) return
    // A pack struck simultaneously gives one impulse, not one per enemy.
    if (this.next > 0 && power <= this.punch + 0.04) return
    this.punch = Math.min(power, 1.44)
    this.elapsed = age
    this.direction = v.angle ?? 0
    this.next = power < 0.6 ? 0.245 : 0.151
  }
  // A slain creature loses its collider and awards loot immediately. The old
  // model stays only for the short follow-through, and never survives a reset.
  fall(id: number, root: T.Group, size: number, boss: boolean) {
    const hit = this.targets.get(id)
    if (!hit?.fallen || reduced) return false
    const u = clamp((hit.age - 0.029) / (hit.echo ? 0.425 : 0.281))
    if (u >= 1) return false
    const a = hit.angle,
      d = (1 - (1 - u) ** 3) * (0.37 + 0.51 * hit.force) * (boss ? 0.41 : hit.echo ? 2.36 : 1)
    const shrink = 1 - T.MathUtils.smoothstep(u, 0.28, 1)
    root.position.set(
      hit.fallen.x + d * Math.sin(a),
      (hit.echo ? 1.13 : 0.48) * Math.sin(u * Math.PI),
      hit.fallen.z + d * Math.cos(a)
    )
    root.rotation.x = 1.26 * Math.cos(a) * u
    root.rotation.z = -1.26 * Math.sin(a) * u
    root.scale.setScalar(size * shrink)
    return true
  }
  recoil(id: number, boss: boolean, root: T.Group) {
    const r = this.targets.get(id)
    if (!r || reduced) {
      root.rotation.x = root.rotation.z = 0
      return false
    }
    // Stop on contact, then displace along the actual blow and settle at the feet.
    const u = clamp((r.age - r.hold) / 0.24)
    const k = r.force * (boss ? 0.31 : 1) * (0.7 + Math.sin(u * 5.7) * 1.03) * (1 - u) ** 2
    const dx = Math.sin(r.angle) * k,
      dz = Math.cos(r.angle) * k
    root.position.x += dx * 0.105
    root.position.z += dz * 0.105
    root.position.y += 0.12 * Math.sin(Math.PI * u) * k
    root.rotation.set(dz * 0.28, root.rotation.y, -dx * 0.28, 'ZXY')
    return r.age < r.hold
  }
  frame(cam: T.PerspectiveCamera) {
    const t = this.elapsed
    if (t > 0.32 || this.punch <= 0 || reduced) return
    const weight = this.punch ** 2
    const kick = Math.exp(-t * 17) * weight
    const jolt = kick * Math.cos(t * 59)
    cam.position.x += Math.sin(this.direction) * jolt * 0.098
    cam.position.z += Math.cos(this.direction) * jolt * 0.055
    cam.position.y -= jolt * 0.073
    cam.zoom += weight * 0.017 * (1 - Math.exp(-t * 80)) * Math.exp(-t * 12)
    cam.updateProjectionMatrix()
    cam.updateMatrixWorld()
  }
}
