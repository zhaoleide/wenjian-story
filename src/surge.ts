import { dist, type Pos } from './common'
import { skills } from './data'
import type { Enemy, Game } from './sim'

export const crowdSize = 8
export const borrowedPower = 0.46
export function inReach(e: Enemy, p: Pos) {
  return e.hp>0 && ((e.wild?.state==='chase'&&e.wild.pack.site?.kind!=='lord')||(e.away?.active&&!e.boss&&!e.pillar)) && dist(e,p)<=13
}
export function crowd(g: Game) {
  if (!g.wild.combat || g.mode !== 'ready' || g.wild.shelter) return 0
  let n = 0
  for (const e of g.mobs) if (inReach(e, g.player)) n++
  return n
}

// One live lightning hit lights the entire nearby hunting party. Capture real
// targets once, so a roaming pack cannot be hit before joining the battle.
export class Surge {
  kills = 0
  private pending: { e: Enemy; at: number }[] = []
  private targets = new Set<number>()
  readonly origin: Pos
  readonly hue: number
  readonly power: number
  readonly started: number
  constructor(
    g: Game,
    readonly art: number,
    list: Enemy[]
  ) {
    this.origin = { x: g.player.x, z: g.player.z }
    this.started = g.time
    this.hue = skills[art].color
    // Snapshot the multiplier, so a level-up mid-wave cannot turn a borrowed
    // spell into a fully trained one.
    this.power = 2.62 * (1 + g.save.talents[art] * 0.16) * (g.save.level < skills[art].lv ? borrowedPower : 1)
    for (const e of list) {
      this.targets.add(e.uid)
      if (e.elite) continue
      const r = dist(e, this.origin)
      const at = g.time + 0.115 + 0.32 * Math.min(1, r / 8) + (e.uid % 5) * 0.014
      this.pending.push({ e, at })
    }
    g.fx('surge', this.origin, this.hue, 7, { art, weight: 1.12 })
    g.notice('surge', 'sound')
  }
  static start(g: Game, art: number, hit: Enemy) {
    if (!inReach(hit, g.player)) return
    const list = g.mobs.filter(e => inReach(e, g.player))
    if (list.length >= crowdSize) return new Surge(g, art, list)
  }
  slain(g: Game, e: Enemy, art: number) {
    // Only the initiating skill and its echoes contribute to the displayed count.
    if (art !== this.art || !this.targets.delete(e.uid)) return
    this.kills++
    g.fx('surge', this.origin, this.hue, 1, {
      art,
      to: { x: e.x, z: e.z },
      beat: this.kills,
    })
  }
  step(g: Game) {
    if (!this.pending.length) return
    if (!g.wild.combat || g.wild.shelter) {
      this.pending.length = 0
      return
    }
    this.pending = this.pending.filter(({ e, at }) => {
      if (e.hp <= 0 || (!e.away?.active&&e.wild?.state !== 'chase')) return false
      if (g.time < at) return true
      if (!inReach(e, g.player) || dist(e, this.origin) > 14) return false
      g.hurt(e, this.power, this.hue, 4.2, this.origin, { art: this.art, echo: true, weight: 1.01 })
      if (e.hp > 0) g.fx('surge', this.origin, this.hue, 1, { art: this.art, to: { x: e.x, z: e.z } })
      return false
    })
  }
}
