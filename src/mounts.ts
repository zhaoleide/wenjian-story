import { dist, fmt } from './common'
import type { Enemy, Game } from './sim'

// The level already belongs to this save slot. Never keep a second list of unlocked beasts.
export const mounts = [
  {
    kind: 'horse',
    name: '踏焰赤骓',
    level: 1,
    run: 15,
    fly: 23,
    tint: 0xff6b32,
    light: 0xffc062,
    gift: '燎原',
    effect: '普攻伤害提高 25%',
    verse: '蹄声过处，残火燎原。',
  },
  {
    kind: 'deer',
    name: '瑶光灵鹿',
    level: 1,
    run: 10,
    fly: 26,
    tint: 0x35ebae,
    light: 0xbfffae,
    gift: '长生',
    effect: '受到的伤害降低 18%',
    verse: '衔一枝春色，踏月而来。',
  },
  {
    kind: 'tiger',
    name: '霆纹白虎',
    level: 3,
    run: 13,
    fly: 25,
    tint: 0x488cff,
    light: 0x93f8ff,
    gift: '惊雷',
    effect: '雷法伤害提高 18%',
    verse: '山林忽静，一啸惊雷。',
  },
  {
    kind: 'bird',
    name: '流云青鸾',
    level: 5,
    run: 11,
    fly: 36,
    tint: 0x10cde5,
    light: 0xe7ff8c,
    gift: '御风',
    effect: '踏云步冷却缩短 40%',
    verse: '振翅九万里，回首已千山。',
  },
  {
    kind: 'dragon',
    name: '紫霄雷龙',
    level: 8,
    run: 14,
    fly: 31,
    tint: 0x994fff,
    light: 0xf0b4ff,
    gift: '龙霆',
    effect: '雷法命中后，追击目标 4 丈内的敌人，每 5 秒一次',
    verse: '将九霄雷霆，藏于一鳞。',
  },
] as const
export type Mount = (typeof mounts)[number]
export type Pact = { id: number; riding: boolean }
export function validPact(pact: Pact, level: number) {
  return (
    !!pact &&
    Object.keys(pact).length === 2 &&
    typeof pact.riding === 'boolean' &&
    Number.isInteger(pact.id) &&
    !!mounts[pact.id] &&
    level >= mounts[pact.id].level
  )
}
export const tint = (n: number) => '#' + n.toString(16).padStart(6, '0')

export class Stable {
  nextBolt = 0
  constructor(private g: Game) {}
  get active(): Mount | undefined {
    const pact = this.g.save.mount
    return pact && mounts[pact.id]
  }
  get available() {
    return mounts.filter(m => m.level <= this.g.save.level)
  }
  get canChange() {
    const { wild, player } = this.g
    return wild.canRide && player.attack <= 0 && player.casting <= 0
  }
  get riding() {
    // Keep the pact during encounters. Returning to open ground restores the rider.
    return !!this.g.save.mount?.riding && this.canChange
  }
  get speed() {
    const m = this.riding ? this.active : undefined
    if (this.g.wild.flying) return (this.g.voyage.airborne&&this.g.inCombat?9.6:(m?.fly ?? 21))*this.g.voyage.windFactor
    return this.g.player.slow > 0 ? 3.5 : (m?.run ?? 6.33)
  }
  select(id: number | null, riding = true) {
    const g = this.g
    if (!this.canChange) {
      g.notice('战斗、护送或出招结束后可换乘')
      return false
    }
    if (id !== null && !validPact({ id, riding }, g.save.level)) return false
    const old = this.active
    if (id === null) {
      if (!old) return false
      delete g.save.mount
    } else {
      if (g.save.mount?.id === id && g.save.mount.riding === riding) return false
      g.save.mount = { id, riding }
    }
    const m = this.active
    g.dirty = true
    if (m && riding) {
      const p = g.player
      // Face out from the gate for a standing summon, without redirecting travel or flight.
      if (!p.move && !g.wild.flying && g.wild.shelter && !g.journey.guiding && Math.cos(p.a) < -0.92) p.a = 1.084
      g.notice(m.name + ' · ' + m.gift + '　' + m.effect, 'toast', tint(m.light))
      g.notice('ride-' + m.kind, 'sound')
    } else {
      g.fx('pulse', g.player, (m ?? old)!.tint, 1.62)
      g.notice(m ? '已下骑 · ' + m.gift + '仍生效' : old!.name + ' · 已休息')
      g.notice('dash', 'sound')
    }
    return true
  }
  toggle() {
    const pact = this.g.save.mount
    return this.select(pact?.id ?? 0, !pact?.riding)
  }
  next() {
    return this.select(((this.g.save.mount?.id ?? -1) + 1) % this.available.length)
  }
  // Secondary strikes neither trigger more bolts nor start fights with passing patrols.
  dragonBolt(hit: Enemy, art: number) {
    const g = this.g,
      m = this.active
    if (m?.kind !== 'dragon' || g.time < this.nextBolt || g.cleared >= 0) return
    this.nextBolt = g.time + 5
    g.fx('bolt', hit, m.tint, 1.72, { art: 2, mount: m })
    g.fx('burst', hit, m.tint, 4)
    g.notice('discharge', 'sound')
    g.notice('龙霆 · 追雷', 'pickup', '#e8c8ff')
    for (const enemy of g.mobs) {
      if (enemy.hp <= 0 || (enemy.wild && enemy.wild.state !== 'chase') || dist(hit, enemy) > 4) continue
      g.hurt(enemy, 2.4, m.light, 1.4, hit, { art, echo: true, weight: 1 })
    }
  }
  state() {
    const m = this.active
    return {
      id: this.g.save.mount?.id ?? null,
      name: m?.name,
      gift: m?.gift,
      unlocked: this.available.map(t => t.name),
      riding: this.riding,
      autoRide: !!this.g.save.mount?.riding,
      speed: this.speed,
      canChange: this.canChange,
      boltCooldown: m?.kind === 'dragon' ? fmt(Math.max(0, this.nextBolt - this.g.time)) : undefined,
    }
  }
}
