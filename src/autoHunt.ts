import { dist, type Pos } from './common'
import { isThunder, skills, threshold } from './data'
import type { Gear } from './gear'
import { around, type Habitat } from './habitats'
import { gate, gateName, huntLevel } from './hunt'
import { nearbyNests, type Nest } from './otherworld'
import type { Action, Enemy, Game } from './sim'
import { crowd, crowdSize } from './surge'

type Pack = Habitat | Nest
type Phase = 'search' | 'travel' | 'fight' | 'loot' | 'rest' | 'wait'
type Session = {
  packs: Pack[]
  since: number
  kills: number
  stones: number
  level: number
  exp: number
  next: number
}

// Keep the hunting ground fixed for a session. Following the hero's current
// location would walk them from one province to the next over a long run.
function grounds(g: Game, origin: Pos): Pack[] {
  const v = g.voyage
  // Other realms space their patrols farther apart than the human provinces.
  if (v.realm)
    return nearbyNests(v.realm, origin, 52)
      .filter(n => !n.den && n.zone === v.zone && dist(n, origin) <= 52)
      .sort((a, b) => dist(a, origin) - dist(b, origin))
      .slice(0, 7)
  return around(origin, 36).filter(h => !h.site && h.zone === g.wild.region)
}

function packName(pack: Pack) {
  // An adjacent outpost can join an ordinary patrol's fight.
  if ('core' in pack) return pack.site?.name ?? (gate(pack) ? gateName(pack) : '巡逻妖群')
  return pack.den?.name ?? '巡逻妖群'
}

export class AutoHunt {
  private session?: Session
  private target?: Pack
  private phase: Phase = 'search'
  private wake = 0
  private think = 0
  private nextSkill = 0
  private hiddenRemainder = 0
  private readonly input: Action = { dx: 0, dz: 0, attack: false, aim: null }

  constructor(private g: Game) {}

  get active() {
    return !!this.session
  }
  get available() {
    const { mode, journey: j, voyage: v } = this.g
    return mode === 'ready' && !j.scene && !j.newArt && !j.encounter && !j.escort && !v.battle && !v.run
  }
  start() {
    if (this.active) return true
    const g = this.g,
      s = g.save
    if (!this.available) {
      g.notice('回到野外自由探索时可挂机')
      return false
    }
    const packs = grounds(g, g.wild.position)
    if (!packs.length) {
      g.notice('附近没有巡逻妖群，请靠近野怪后再开启')
      return false
    }
    g.journey.stop()
    this.session = {
      packs,
      since: g.time,
      kills: s.kills,
      stones: g.earnedStones,
      level: s.level,
      exp: s.exp,
      next: s.next,
    }
    this.phase = 'search'
    this.target = undefined
    this.think = this.wake = this.nextSkill = 0
    this.hiddenRemainder = 0
    this.input.dx = this.input.dz = 0
    this.input.aim = null
    g.notice('挂机中 · 移动或出招可停止')
    return true
  }
  stop(silent = false) {
    if (!this.session) return
    const report = this.state()
    this.g.journey.stop()
    this.session = undefined
    this.target = undefined
    this.input.aim = null
    if (!silent && report.active)
      this.g.notice('挂机结束 · ' + report.kills + ' 斩　修为 +' + report.xp + '　装备 ' + report.gear + ' 件')
  }
  pickedUp(item: Gear) {
    // Fill an empty slot only with a drop from this session. Keep the player's
    // chosen loadout, refinements and every other item intact.
    if (!this.session || item.uid < this.session.next || this.g.save.items[item.slot]) return
    this.g.box.equip(item.uid)
  }
  // Browsers may coalesce background timers to one tick per minute. Simulate
  // only this live session, without queuing a minute of stale effects on return.
  advanceHidden(seconds: number) {
    if (!this.active || !Number.isFinite(seconds) || seconds <= 0) return
    const idle: Action = { dx: 0, dz: 0, attack: false, aim: null }
    this.hiddenRemainder += Math.min(seconds, 60) * 60
    while (this.hiddenRemainder >= 1 && this.active) {
      this.g.step(1 / 60, idle)
      this.hiddenRemainder--
      this.g.events.length = this.g.notices.length = 0
    }
  }
  private level(pack: Pack) {
    return 'level' in pack ? pack.level : huntLevel(pack.zone, this.g.save.cycle, pack)
  }
  private select(packs: Pack[]) {
    const g = this.g,
      pos = g.wild.position
    let best: Pack | undefined,
      score = Infinity,
      wait = Infinity
    for (const pack of packs) {
      const left = 'count' in pack ? g.voyage.hunt.refillIn(pack) : g.wild.cleared(pack) ? g.wild.remaining(pack) : 0
      if (left > 0) {
        wait = Math.min(left, wait)
        continue
      }
      const cost = dist(pos, pack) + 80 * Math.max(0, this.level(pack) - g.save.level)
      if (cost < score) {
        best = pack
        score = cost
      }
    }
    this.wake = best ? 0 : g.time + wait
    return best
  }
  private enemy() {
    const g = this.g
    let target: Enemy | undefined,
      distance = Infinity
    for (const e of g.mobs) {
      if (e.hp <= 0) continue
      const engaged = e.wild?.state === 'chase' || e.away?.active
      if (g.wild.combat ? !engaged : (e.wild?.pack ?? e.away?.patrol) !== this.target) continue
      const d = dist(g.player, e)
      if (d < distance) {
        target = e
        distance = d
      }
    }
    return target
  }
  private fight(enemy: Enemy) {
    const g = this.g,
      p = g.player,
      input = this.input
    this.phase = 'fight'
    this.target = enemy.wild?.pack ?? enemy.away?.patrol
    input.aim = enemy
    const distance = dist(p, enemy)
    if (distance > 5) {
      input.dx = enemy.x - p.x
      input.dz = enemy.z - p.z
    }
    if (distance > 11) return
    if (p.bottles && p.life < g.stat.life * 0.55 && g.cast(7, input, true)) return
    if (g.time >= this.nextSkill) {
      const book = g.save.spellbook
      const swarm = crowd(g) >= crowdSize && g.wild.canConduct
      const order = swarm
        ? g.wild.borrowed
          ? [2, ...book]
          : [...book.filter(isThunder), ...book.filter(id => !isThunder(id))]
        : book
      for (const id of order) {
        if (g.cds[id] > 0 || p.mp < skills[id].cost) continue
        if ([4, 8, 12, 13, 16, 19, 20].includes(id) && distance > 4.8) continue
        if (id === 9 && p.shield > 0) continue
        if (g.cast(id, input, true)) {
          this.nextSkill = g.time + 0.48
          return
        }
      }
    }
    if (p.casting < 0.23) g.cast(0, input, true)
  }
  // Issue the same movement, guide and cast commands as a player. Drops,
  // cooldowns, damage, death and respawns all stay on the game's normal clock.
  step() {
    const g = this.g,
      w = g.wild,
      input = this.input
    if (g.time < this.think) return input
    this.think = g.time + 0.1
    input.dx = input.dz = 0
    input.aim = null
    if (g.journey.guiding) return input
    if (w.combat) {
      const enemy = this.enemy()
      if (enemy) this.fight(enemy)
      return input
    }
    if (g.drops.length || w.aftermath) {
      this.phase = 'loot'
      return input
    }
    if (g.player.life < g.stat.life * 0.8) {
      this.phase = 'rest'
      return input
    }
    this.target = this.select(this.session!.packs)
    if (!this.target) {
      this.phase = 'wait'
      return input
    }
    if (dist(w.position, this.target) > 2.2) {
      this.phase = 'travel'
      w.headFor(this.target, '挂机 · ' + this.level(this.target) + ' 级妖群')
      return input
    }
    if (w.flying) w.land()
    this.phase = 'search'
    const enemy = this.enemy()
    if (enemy && !w.shelter) this.fight(enemy)
    return input
  }
  state() {
    const run = this.session
    if (!run) return { active: false } as const
    const g = this.g,
      s = g.save,
      t = this.target
    let xp = s.exp - run.exp
    for (let lv = run.level; lv < s.level; lv++) xp += threshold(lv)
    return {
      active: true as const,
      phase: this.phase,
      remaining: Math.max(0, Math.ceil(this.wake - g.time)),
      target: t && { id: t.id, level: this.level(t), name: packName(t) },
      seconds: Math.floor(g.time - run.since + 1e-6),
      kills: s.kills - run.kills,
      xp,
      levels: s.level - run.level,
      stones: g.earnedStones - run.stones,
      gear: s.next - run.next,
    }
  }
}
