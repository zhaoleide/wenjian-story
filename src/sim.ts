import { TAU, angle, along, clamp, dist, fmt, rnd, turn, type Pos } from './common'
import {
  bosses,
  heralds,
  mobs,
  regions,
  skills,
  spellIds,
  threshold,
  rarity,
  rarityColor,
  rank,
  weaponHue,
  eraLevels,
  nextArt,
  learned,
  type Species,
  type Tactic,
} from './data'
import { Voyage } from './voyage'
import { AutoHunt } from './autoHunt'
import type { Foe } from './foe'
import { DivineArts } from './divineArts'
import { Gearbox, gearName, points, newSave, type Gear, type HeroSave } from './gear'
import { wall, separate, fieldLimit } from './bounds'
import { Journey, chapterXp } from './journey'
import { linked } from './raids'
import { isThunder } from './data'
import { charge, drumAttack, followBolt, invokeThunder, pulseThunder, pursuit } from './thunder'
import { at } from './route'
import { Wild, type Roamer } from './wild'
import { displayGear } from './regalia'
import { Stable, mounts, tint, type Mount } from './mounts'
import { borrowedPower } from './surge'
import { confineToLand } from './range'

type Mode = 'ready' | 'fight' | 'fallen' | 'clear'
type Pattern = Tactic | 'barrage' | 'deluge'
export type Tell = { pattern: Pattern; from: Pos; to: Pos; r: number; t: number; dur: number }
export interface Enemy extends Pos {
  uid: number
  wild?: Roamer
  away?: Foe
  species: Species
  boss: boolean
  guardian: boolean
  pillar?: boolean
  twin?: boolean
  elite: boolean
  hp: number
  max: number
  r: number
  a: number
  cd: number
  attack: number
  moving: boolean
  hit: number
  chill: number
  stun: number
  frozen: number
  burn: number
  dot: number
  cast: Tell | null
  seq: number
  pushX: number
  pushZ: number
  dash: number
  struck: boolean
  phase: boolean
  charges: number
  chargedUntil: number
  born: number
}
export interface Shot extends Pos {
  id: number
  kind: number
  a: number
  r: number
  spd: number
  ttl: number
  power: number
  hue: number
  hostile: boolean
  pierce: boolean
  chaseOnly?: boolean
  victims: number[]
  path: number
}
type ElementalHazard = 'frost' | 'lava' | 'tide' | 'bloom' | 'sword' | 'thunder'
export interface Zone extends Pos {
  id: number
  kind:
    | 'wind'
    | 'fire'
    | 'void'
    | 'dragon'
    | 'toxin'
    | 'meteor'
    | 'rain'
    | 'great'
    | 'blade'
    | 'hazard'
    | 'shield'
    | 'storm'
    | 'pursuit'
    | 'echo'
    | 'drake'
  art?: number
  tracking?: boolean
  struck?: Set<number>
  returned?: Set<number>
  r: number
  life: number
  duration: number
  power: number
  tick: number
  hue: number
  target?: Enemy
  from?: Pos
  altar?: Pos
  delay: number
  wait?: number
  heading?: number
  beat?: number
  fading?: boolean
  element?: ElementalHazard
  wild?: boolean
}
export interface Drop extends Pos {
  item: Gear
  age: number
}
export interface Action {
  dx: number
  dz: number
  attack: boolean
  aim: Pos | null
}
export const idle = (): Action => ({ dx: 0, dz: 0, attack: false, aim: null })
export const loc = (p: Pos) => ({ x: p.x, z: p.z })
// These cues describe a resolved hit. They never participate in the damage calculation.
export interface Strike {
  art?: number
  weight?: number
  echo?: boolean
  beat?: number
}
export interface Visual extends Pos, Strike {
  at: number
  kind:
    | 'hit'
    | 'bolt'
    | 'slash'
    | 'burst'
    | 'cloud'
    | 'ice'
    | 'death'
    | 'puff'
    | 'spawn'
    | 'level'
    | 'heal'
    | 'cast'
    | 'loot'
    | 'streak'
    | 'flare'
    | 'drain'
    | 'nova'
    | 'cleave'
    | 'pulse'
    | 'spark'
    | 'surge'
  mount?: Mount
  height?: number
  hue: number
  size: number
  to?: Pos
  angle?: number
  val?: string
  critical?: boolean
  uid?: number
  contact?: boolean
}
export type Alert = { type: 'toast' | 'banner' | 'pickup' | 'sound'; text: string; color?: string }
export const free = () => ({
  x: 0,
  z: 0,
  a: 0.43,
  life: 0,
  mp: 0,
  shield: 0,
  invul: 0,
  dash: 0,
  dashA: 0,
  chain: 0,
  combo: 0,
  contact: false,
  attack: 0,
  casting: 0,
  move: false,
  hit: 0,
  bottles: 3,
  hurt: 0,
  slow: 0,
})
const patterns: Pattern[][] = [
  ['pounce', 'nova', 'cleave', 'barrage'],
  ['toxin', 'summon', 'pounce', 'toxin'],
  ['slam', 'barrage', 'beam', 'pounce'],
  ['beam', 'toxin', 'nova', 'deluge'],
  ['summon', 'barrage', 'nova', 'beam'],
  ['swoop', 'deluge', 'pounce', 'nova'],
  ['cleave', 'beam', 'barrage', 'pounce', 'slam'],
  ['nova', 'deluge', 'beam', 'summon', 'pounce', 'barrage'],
]
export type Appearance = 'jianxian' | 'swordsman'
export class Game {
  // Presentation preference, deliberately separate from the three story saves.
  appearance: Appearance = 'jianxian'
  box: Gearbox
  random: () => number
  mode: Mode = 'ready'
  player = free()
  mobs: Enemy[] = []
  shots: Shot[] = []
  zones: Zone[] = []
  drops: Drop[] = []
  rewards: Gear[] = []
  events: Visual[] = []
  notices: Alert[] = []
  cds: number[] = Array(skills.length).fill(0)
  time = 0
  kills = 0
  boss = false
  cleared = -1
  uid = 1
  stable = new Stable(this)
  readonly autoHunt = new AutoHunt(this)
  divine=new DivineArts(this)
  journey = new Journey(this)
  wild!: Wild
  voyage!: Voyage
  nextHazard = 0
  armourTime = 6
  private releaseAttack = false
  dirty = false
  focus = 0
  chest: { x: number; z: number; open: boolean }
  before = 0
  earnedStones = 0
  constructor(
    public save: HeroSave = newSave(),
    seed = Date.now()
  ) {
    this.box = new Gearbox(save)
    this.random = rnd(seed)
    this.chest = { x: 0, z: 0, open: false }
    this.enter(save.stage, save.cycle, true)
  }
  get stat() {
    return this.box.stats
  }
  get index() {
    return this.save.stage
  }
  get region() {
    return regions[this.index]
  }
  // Scripted fights and drills retain their local set. Walking, roaming combat and
  // their projectiles share the uninterrupted terrain, without a per-room barrier.
  bound(p: Pos, r = 0.45) {
    if(this.voyage?.active)return this.voyage.clamp(p,r)
    if (this.journey.encounter || this.mode === 'fight') wall(p, this.region, r)
    else confineToLand(p, this.index, r, p === this.player && this.wild.flying)
  }
  get inCombat() {
    return this.mode === 'fight' || (this.mode === 'ready' && this.wild.combat)
  }
  get level() {
    if(this.voyage?.active)return this.voyage.level
    const b = this.journey.encounter,
      n = this.region.level + this.save.cycle * eraLevels
    return b?.run?.level ?? (b?.pack ? Math.max(n, this.save.level - 2) : n)
  }
  get goal() {
    return this.journey.encounter?.goal ?? 0
  }
  get bossData() {
    return this.journey.encounter?.run ? { ...heralds[this.index], size: 1.93 } : bosses[this.index]
  }
  unlocked(i: number, cycle: number) {
    return (
      Number.isInteger(i) &&
      i >= 0 &&
      i < 8 &&
      Number.isInteger(cycle) &&
      cycle >= 0 &&
      cycle <= 98 &&
      (i === 0 ? cycle === 0 || this.save.clears[7] >= cycle : this.save.clears[i - 1] > cycle)
    )
  }
  enter(i: number, cycle = 0, resume = false) {
    if (!this.unlocked(i, cycle)) return false
    this.autoHunt.stop(true)
    const retry = this.mode === 'fallen' && !this.journey.encounter && i === this.index && cycle === this.save.cycle
    if (this.wild && !resume) {
      const state = this.wild.snapshot()
      this.save.wild.cooling = state.cooling
      this.save.wild.pos = retry ? state.pos : null
      if (this.save.sky) this.save.sky = this.voyage.snapshot()!
    }
    this.collect()
    this.save.stage = i
    this.save.cycle = cycle
    this.mobs = []
    this.shots = []
    this.zones = []
    this.drops = []
    this.rewards = []
    this.notices = []
    this.events = []
    this.cds.fill(0)
    this.time = 0
    this.stable.nextBolt = 0
    this.divine=new DivineArts(this)
    this.kills = 0
    this.boss = false
    this.cleared = -1
    this.journey = new Journey(this)
    this.wild = new Wild(this)
    this.voyage=new Voyage(this)
    this.nextHazard = 10
    this.armourTime = 6
    this.releaseAttack = false
    this.focus = 0
    this.before = this.save.level
    this.earnedStones = 0
    this.mode = 'ready'
    this.player = { ...free(), life: this.stat.life, mp: this.stat.mp }
    Object.assign(this.player, this.journey.spawn(), { a: Math.PI })
    wall(this.player, this.region)
    this.journey.discover(true)
    if ((resume || retry)&&!this.voyage.active) this.wild.resume()
    this.chest = { ...at(i, 2, i % 2 ? 6.4 : -6.4, 1.8), open: this.save.opened[i] || cycle > 0 }
    wall(this.chest, this.region, 0.85)
    if(this.voyage.external)this.voyage.restore()
    this.dirty = true
    return true
  }
  clearHero(p:Pos) {
    this.mode='ready'
    this.cleared=-1
    this.cds.fill(0)
    this.releaseAttack=false
    this.boss=false
    this.focus=0
    this.events=[]
    this.notices=[]
    this.player={...free(),...loc(p),a:Math.PI,life:this.stat.life,mp:this.stat.mp}
    this.dirty=true
  }
  // Stored progress includes any gear still travelling to the player, once per uid.
  snapshot(): HeroSave {
    const stage = this.mode === 'clear' && this.journey.wasClear && this.index < 7 ? this.index + 1 : this.index
    return {
      ...this.save,
      ...(this.save.sky?{sky:this.voyage.snapshot()}:{}),
      wild: this.wild.snapshot(),
      stage,
      stash: [...this.drops.map(d => d.item), ...this.save.stash],
    }
  }
  get shielded() {
    if(this.voyage.battle)return this.voyage.battle.shield
    return this.boss && this.mobs.some(m => m.guardian && m.hp > 0)
  }
  get bossAlive() {
    return this.mobs.find(e => e.boss && e.hp > 0)
  }
  notice(text: string, type: Alert['type'] = 'toast', color?: string) {
    this.notices.push({ type, text, color })
  }
  fx(kind: Visual['kind'], p: Pos, hue: number, size = 1, other: Partial<Visual> = {}) {
    this.events.push({ kind, at: this.time, ...loc(p), hue, size, ...other })
  }
  refresh() {
    this.box.refresh()
    const s = this.stat,
      p = this.player
    if (this.mode === 'ready' && !this.wild.combat) {
      p.life = s.life
      p.mp = s.mp
    } else {
      p.life = Math.min(s.life, p.life)
      p.mp = Math.min(s.mp, p.mp)
    }
    this.dirty = true
  }
  bind(id: number, slot: number) {
    if (
      !spellIds.includes(id) ||
      skills[id].lv > this.save.level ||
      !Number.isInteger(slot) ||
      slot < 0 ||
      slot >= this.save.spellbook.length
    )
      return false
    const load = this.save.spellbook,
      prev = load.indexOf(id)
    if (prev >= 0) load[prev] = load[slot]
    load[slot] = id
    this.dirty = true
    return true
  }
  equipThunder(preferred: number) {
    const known = learned(this.save.level)
    const list = [16, 17, 19, 21, 22, 18, 20, 2].filter(id => known.includes(id))
    if (!list.length) return false
    if (list.indexOf(preferred) >= 5) list[4] = preferred
    list.slice(0, 5).forEach((id, i) => this.bind(id, i))
    return true
  }
  train(id: number) {
    if (
      !spellIds.includes(id) ||
      skills[id].lv > this.save.level ||
      this.save.talents[id] >= 5 ||
      points(this.save) <= 0
    )
      return false
    this.save.talents[id]++
    this.dirty = true
    return true
  }
  spawn(id: number, at: Pos, boss = false, elite = false, ready = false, variant?: Species, wild?: Roamer) {
    const s = variant ?? (boss ? this.bossData : mobs[id]),
      n = (wild?.level ?? this.level) - 1
    const max = Math.round(
      wild?.lord
        ? 3900 + n * 745 + n * n * 41
        : boss
          ? (1020 + this.index * 650 + Math.min(8, n) * 79) *
            (3.25 + this.index * 0.77) *
            (1 + this.save.cycle * 0.92)
          : s.life * (88 + 38 * n + n * n * 2.55) * (elite ? (wild ? 6.4 : 2.36) : 1) * (wild?.pack.site ? 1.23 : 1)
    )
    const a = angle(at, this.player),
      r = (s.shape === 'golem' ? 0.57 : 0.415) * s.size * (elite ? 1.22 : 1)
    const e: Enemy = {
      uid: this.uid++,
      species: s,
      wild,
      ...loc(at),
      a,
      boss,
      guardian: false,
      elite,
      hp: max,
      max,
      r,
      cd: boss ? 1.2 : 0.7 + this.random() * 1.36,
      attack: 0,
      moving: false,
      hit: 0,
      chill: 0,
      stun: 0,
      frozen: 0,
      burn: 0,
      dot: 0,
      cast: null,
      seq: 0,
      pushX: 0,
      pushZ: 0,
      dash: 0,
      struck: false,
      phase: false,
      charges: 0,
      chargedUntil: 0,
      born: ready ? 0 : 0.55,
    }
    this.bound(e, r)
    this.mobs.push(e)
    if (!ready) this.fx('spawn', e, boss ? 0xff9e4a : s.rune, boss ? 2.4 : 1)
    return e
  }
  spawnItem(at: Pos, floor = 0, preferred?: number, fixedSlot?: number, level = this.level, ceiling = 4) {
    const roll = this.random(),
      s = this.save
    const quality = clamp(roll < 0.032 ? 4 : roll < 0.15 ? 3 : roll < 0.41 ? 2 : roll < 0.81 ? 1 : 0, floor, ceiling)
    const item: Gear = {
      uid: s.next++,
      set: preferred ?? Math.floor(this.random() * 4),
      slot: fixedSlot ?? (s.next === 2 ? 0 : Math.floor(this.random() * 4)),
      quality,
      level: clamp(level + Math.floor(this.random() * (ceiling === 4 ? 3 : 1)), 1, 99),
      plus: 0,
      roll: Math.floor(this.random() * 21),
      affix: Math.floor(this.random() * 5),
      lock: false,
    }
    const d: Drop = { ...along(at, this.random() * TAU, 0.33 + this.random() * 0.62), item, age: 0 }
    this.bound(d, 0.32)
    this.drops.push(d)
    this.fx('loot', d, parseInt(rarityColor[quality].slice(1), 16))
    this.dirty = true
    return item
  }
  collect(dt?: number) {
    const p = this.player
    for (let i = this.drops.length - 1; i >= 0; i--) {
      const d = this.drops[i],
        v = dist(p, d)
      if (dt != null) {
        d.age += dt
        if (d.age < (this.wild.aftermath ? 1.08 : 0.52) || (v > 3.1 && d.age < (this.inCombat ? 2.8 : 1.05))) continue
        if (v > 0.58) {
          const rate = Math.min(1, (dt * 16) / v)
          d.x += (p.x - d.x) * rate
          d.z += (p.z - d.z) * rate
          continue
        }
      }
      this.save.stash.unshift(d.item)
      this.autoHunt.pickedUp(d.item)
      this.rewards.push(d.item)
      this.drops.splice(i, 1)
      const grade = d.item.quality >= 2 ? rarity[d.item.quality] + ' ' : ''
      this.notice('拾得　' + grade + gearName(d.item), 'pickup', rarityColor[d.item.quality])
      this.notice('loot', 'sound')
      this.dirty = true
    }
  }
  gain(exp: number) {
    const s = this.save
    if (s.level === 99) return
    s.exp += exp
    while (s.level < 99 && s.exp >= threshold(s.level)) {
      s.exp -= threshold(s.level)
      s.level++
      const mount = mounts.find(m => m.level === s.level)
      if (mount) this.notice('新坐骑 · ' + mount.name, 'pickup', tint(mount.light))
      this.box.refresh()
      if (s.level >= 99) s.exp = 0
      this.player.life = Math.min(this.stat.life, this.player.life + Math.round(this.stat.life * 0.39))
      this.player.mp = this.stat.mp
      this.fx('level', this.player, 0xffdb7f, 2.6)
      const ids = spellIds.filter(id => skills[id].lv === s.level)
      for (const id of ids) {
        if (s.spellbook.length < 5) s.spellbook.push(id)
        // The level-up banner still announces the art while hunting. A modal
        // discovery card would pause the next fight until the player returned.
        if (!this.autoHunt.active) this.journey.unlocked.push(id)
      }
      this.notice(
        rank(s.level) +
          ' · ' +
          s.level +
          ' 级' +
          (ids.length ? '　领悟「' + ids.map(id => skills[id].name).join('」「') + '」' : '　悟性 +1'),
        'banner'
      )
      this.notice('level', 'sound')
    }
    this.dirty = true
  }
  slay(e: Enemy) {
    this.fx('death', e, e.species.rune, e.r * 2, { uid: e.uid })
    const s = this.save
    this.kills++
    s.kills++
    const stones = Math.round(
      (e.wild?.swarm ? 1 : e.boss || e.wild?.lord ? 72 : e.elite ? 21 : 3 + this.random() * 4) *
        (1 + (e.wild?.level ?? this.level) * 0.077)
    )
    if(!this.voyage.run&&e.away?.slot!==-1){
      s.stones += stones
      this.earnedStones += stones
    }
    const first = s.next === 1
    const run = this.journey.encounter?.run
    if (run?.blessing === 3 && this.kills % 5 === 0) {
      this.player.life = Math.min(this.stat.life, this.player.life + Math.ceil(this.stat.life * 0.16))
      this.fx('heal', this.player, 0x65efd2, 1.3)
    }
    if(e.away)this.voyage.slay(e)
    else if (e.wild) this.wild.slay(e, e.wild, first)
    else if (e.boss) {
      if (run) this.journey.tempest.grant(run)
      else {
        if (this.journey.encounter?.trial === 'boss') this.journey.complete()
        else s.clears[this.index] = Math.max(s.clears[this.index], s.cycle + 1)
        this.spawnItem(e, 4, this.region.relic)
      }
      this.spawnItem(e, 2)
      this.cleared = 1.42
      this.player.invul = 5
      this.shots = []
      this.zones = []
      this.notice('victory', 'sound')
    } else if (first || e.elite || this.random() < 0.169)
      this.spawnItem(e, first || e.elite ? 2 : 0, undefined, undefined, this.level, e.elite ? 3 : 2)
    const rate = run || this.journey.encounter?.pack ? 0.56 : this.journey.encounter?.trial === 'raid' ? 0.22 : 1
    if (!e.wild&&!e.away)
      this.gain(
        Math.max(
          1,
          Math.round((e.boss ? 6 : e.elite ? 1.65 : 1) * chapterXp[this.index] * rate * (1 + s.cycle * 1.95))
        )
      )
    if (s.kills % 9 === 0 && this.player.bottles < 3) this.player.bottles++
    this.player.mp = Math.min(this.stat.mp, this.player.mp + 3)
    if (!e.boss && this.stat.count[3] === 4) {
      this.fx('burst', e, 0xff7325, 2.1)
      this.area(e, 2.1, 0.68, 0xff6424)
    }
    this.dirty = true
  }
  hurt(e: Enemy, power: number, hue: number, force = 0, source: Pos = this.player, strike?: Strike) {
    if (e.hp <= 0 || this.cleared >= 0 || this.mode === 'fallen') return
    if (e.wild) {
      if (this.wild.shelter) return
      this.wild.alert(e.wild)
    }
    const crit = this.random() < this.stat.crit * 0.01
    if (this.journey.encounter?.run?.blessing === 2 && strike?.art === 0) power *= 2
    if (linked(this, e)) power *= 0.44
    if(this.save.sky){
      if(this.divine.has(8)&&this.player.life>this.stat.life*.5)power*=1+.2*this.divine.factor(8)
      if(this.divine.has(23)&&e.hp<e.max*.3)power*=1+.5*this.divine.factor(23)
    }
    const beast = this.stable.active
    if (beast?.kind === 'horse' && strike?.art === 0) power *= 1.25
    if (beast?.kind === 'tiger' && strike?.art && isThunder(strike.art)) power *= 1.18
    if (this.save.oaths[e.wild?.pack.zone ?? this.index] === 1 && strike?.art && isThunder(strike.art)) power *= 1.15
    // Armour is tied to the target. A better sword, ring or refinement offsets it;
    // even a weak attack still connects. Practice dummies have no armour.
    power*=this.voyage.combatBonus
    const level = e.away?.level??e.wild?.level ?? this.level
    const armor =
      e.away|| e.wild || this.journey.encounter ? 3 + (level - 1) * 2.95 + (e.boss || e.wild?.lord ? 14 : e.elite ? 8 : 0) : 0
    const attack = Math.max(this.stat.atk * 0.28, this.stat.atk - armor)
    const damage = Math.max(
      1,
      Math.round(
        power * attack * (0.92 + this.random() * 0.16) * (crit ? (this.stat.count[2] === 4 ? 2.5 : 1.75) : 1)
      )
    )
    // A large volley may trigger the second phase, never erase it without a tell.
    const actual = e.away?Math.min(e.hp,this.voyage.harm(e,damage,strike)):Math.min(
      e.hp - ((e.boss || e.wild?.lord) && !e.phase ? Math.floor(e.max * 0.45) : 0),
      e.boss && this.shielded ? Math.ceil(damage * 0.14) : damage
    )
    if (actual <= 0) return
    const thunder = strike?.art && isThunder(strike.art) ? strike.art : 0
    if ((e.wild||e.away) && thunder && !strike?.echo) this.wild.conduct(e, thunder)
    e.hp = Math.max(0, e.hp - actual)
    e.hit = 0.135
    this.fx('hit', e, hue, e.r, {
      ...strike,
      critical: crit,
      val: String(actual),
      uid: e.uid,
      angle: angle(dist(source, e) < 0.1 ? this.player : source, e),
      weight: (strike?.weight ?? 0.19) * (crit ? 1.19 : 1),
    })
    if (strike?.art === 13) this.fx('drain', e, hue, 1, { art: 13, angle: angle(this.player, e) })
    if (force > 0 && !e.pillar) {
      const a = angle(source, e),
        f = force * (e.boss || e.wild?.lord ? 0.07 : e.elite ? 0.56 : 1)
      e.pushX += Math.sin(a) * f
      e.pushZ += Math.cos(a) * f
    }
    // Resolve a direct kill once. A discharge can also kill a surviving target via area().
    if (e.hp === 0) {
      if ((e.wild||e.away) && thunder) this.wild.surge?.slain(this, e, thunder)
      this.divine.kill(e,!!strike?.echo)
      this.slay(e)
    }
    if (this.cleared < 0 && thunder && !strike?.echo) {
      this.divine.hit(e)
      charge(this, e)
      this.stable.dragonBolt(e, thunder)
    }
  }
  area(p: Pos, r: number, power: number, hue: number, force = 0, extra?: (e: Enemy) => void, strike?: Strike) {
    for (const e of this.mobs)
      if (e.hp > 0 && dist(e, p) <= r + e.r) {
        extra?.(e)
        this.hurt(e, power, hue, force, p, strike)
      }
  }
  hurtPlayer(power: number, slow = false) {
    const p = this.player,
      s = this.stat
    if (p.invul > 0 || p.life <= 0 || this.cleared >= 0 || (this.mode === 'ready' && this.wild.shelter)) return
    const tier = this.journey.encounter?.run?.tier ?? 1
    power *= 1 + Math.max(0, tier - 2) * 0.18
    if (this.stable.active?.kind === 'deer') power *= 0.82
    power*=this.voyage.reduction
    const raw = Math.max(1, Math.round((power * hurtScale(this.level) * 100) / (100 + s.def * 1.66)))
    const absorbed = Math.min(raw, p.shield)
    p.shield -= absorbed
    p.life = Math.max(0, p.life - raw + absorbed)
    p.invul = 0.265
    p.hit = 0.25
    p.hurt = 3.4
    if (slow) p.slow = 1.46
    this.fx('hit', p, 0xff3c1e, 1, {
      mount: this.stable.active,
      val: absorbed === raw ? '抵御' : '−' + (raw - absorbed),
    })
    this.notice(absorbed === raw ? 'block' : 'hurt', 'sound')
    if(p.life===0&&this.divine.saveLife())return
    if(p.life>0)this.divine.defend()
    if (p.life === 0) {
      this.mode = 'fallen'
      this.autoHunt.stop(true)
      this.collect()
      this.dirty = true
    }
  }
  zone(
    kind: Zone['kind'],
    pos: Pos,
    r: number,
    life: number,
    power: number,
    hue: number,
    options: Partial<Zone> = {}
  ) {
    const z: Zone = {
      ...loc(pos),
      id: this.uid++,
      kind,
      r,
      life,
      duration: life,
      power,
      tick: 0,
      hue,
      delay: 0,
      wait: options.delay,
      ...options,
    }
    this.zones.push(z)
    return z
  }
  launch(
    at: Pos,
    a: number,
    kind: number,
    power: number,
    hue: number,
    enemy = false,
    spd = 16,
    r = 0.28,
    ttl = 0.86,
    pierce = false
  ) {
    const shot: Shot = {
      id: this.uid++,
      ...loc(at),
      a,
      kind,
      power,
      hue,
      hostile: enemy,
      spd,
      r,
      ttl,
      pierce,
      victims: [],
      path: 0,
    }
    this.shots.push(shot)
    return shot
  }
  target(aim: Pos | null, range = 12) {
    const p = this.player
    let best: Enemy | undefined,
      score = 1e9
    for (const e of this.mobs) {
      const d = dist(e, p)
      if (e.hp <= 0 || d > range) continue
      const focus = aim ? dist(aim, e) : Infinity
      const v = (focus < 2.6 ? focus - 12 : d) - (e.guardian ? 9 : 0)
      if (v < score) {
        score = v
        best = e
      }
    }
    return best
  }
  cooldown(id: number) {
    const speed = id === 0 || id === 7 ? 1 : this.stat.cd
    const quick = id === 6 && this.stable.active?.kind === 'bird' ? 0.6 : 1
    return skills[id].cd * speed * quick * (isThunder(id)?1-(this.save.sky?.aspects[2]??0)*.035:1) * (this.journey.encounter?.run?.blessing === 1 && isThunder(id) ? 0.7 : 1)
  }
  freeze(enemy: Enemy, duration: number, chill = duration) {
    const chief = enemy.boss || enemy.wild?.lord
    if (chief) duration = Math.min(0.7, duration)
    enemy.stun = Math.max(enemy.stun, duration)
    enemy.frozen = Math.max(enemy.frozen, duration)
    enemy.chill = Math.max(enemy.chill, chill)
    enemy.dash = 0
    if (!chief) enemy.cast = null
  }
  cast(id: number, input: Action, quiet = false) {
    if (!quiet) this.autoHunt.stop()
    const p = this.player,
      sk = skills[id],
      borrowed = id === 2 && this.wild.borrowed
    if (
      this.mode === 'fallen' ||
      this.mode === 'clear' ||
      this.cleared >= 0 ||
      !sk ||
      (!borrowed && sk.lv > this.save.level) ||
      !!this.journey.scene ||
      !!this.journey.newArt ||
      p.dash > 0 ||
      this.cds[id] > 0 ||
      (!borrowed && ![0, 6, 7].includes(id) && !this.save.spellbook.includes(id))
    )
      return false
    // A skill can finish the last pursuer between simulation steps, before settle().
    if (id === 0 && quiet && this.wild.combat && !this.wild.hasPursuers) return false
    if (p.mp < sk.cost) {
      if (!quiet) this.notice('灵力不足，普攻可回灵')
      return false
    }
    if (id === 7) {
      if (p.bottles <= 0) {
        this.notice('丹药用尽，斩妖可补充')
        return false
      }
      if (p.life === this.stat.life && p.mp === this.stat.mp) {
        this.notice('气血与灵力已满')
        return false
      }
    }
    if (this.wild.flying && id !== 7&&!this.voyage.airborne) {
      this.journey.stop()
      this.wild.land()
    }
    if (!this.autoHunt.active && !this.voyage.active&&this.mode === 'ready' && !this.wild.combat && ![6, 7, 9].includes(id)) {
      const patrol = this.journey.roaming.find(m => dist(m, p) <= 10.5)
      if (patrol) this.journey.engage(patrol)
    }
    const hue = id === 0 ? weaponHue(this.save.items[0]?.set) : sk.color,
      mult = (1 + this.save.talents[id] * 0.16) * (borrowed ? borrowedPower : 1)
    this.cds[id] = this.cooldown(id)
    p.mp -= sk.cost
    const e = this.target(input.aim)
    const a = e ? angle(p, e) : input.aim && dist(input.aim, p) > 0.24 ? angle(p, input.aim) : p.a
    const to = e ? loc(e) : input.aim && dist(input.aim, p) < 11 ? loc(input.aim) : along(p, a, 4.2)
    this.bound(to, 0.2)
    if (id !== 6 && id !== 7) p.a = a
    if (e) this.focus = e.uid
    if (id !== 0 && id !== 6 && id !== 7) {
      p.casting = 0.45
      this.fx('cast', p, hue, 1.2, { art: id, angle: a, mount: isThunder(id) ? this.stable.active : undefined })
      this.notice('skill' + id, 'sound')
    }
    switch (id) {
      case 0: {
        p.attack = 0.32
        p.combo = p.chain > 0 ? (p.combo + 1) % 3 : 0
        p.chain = 0.91
        const deep = p.combo === 2
        const close = new Set<number>()
        for (const t of this.mobs) {
          if (t.hp <= 0 || dist(p, t) > 2.35 + t.r || Math.abs(turn(a, angle(p, t))) > 1.64) continue
          this.hurt(t, deep ? 1.76 : 1.21, hue, deep ? 5 : 1.75, p, {
            art: 0,
            beat: p.combo,
            weight: deep ? 1.08 : 0.62,
          })
          close.add(t.uid)
        }
        p.contact = close.size > 0
        this.fx('slash', p, hue, deep ? 3.02 : 2.52, {
          mount: this.stable.active,
          angle: a,
          art: 0,
          beat: p.combo,
          contact: p.contact,
        })
        if (!close.size || deep) {
          const q = this.launch(
            along(p, a, 0.48),
            a,
            0,
            deep ? 1.55 : 0.94,
            hue,
            false,
            20,
            deep ? 0.72 : 0.39,
            0.61,
            deep
          )
          // A finishing sword can outlive combat. Preserve the target group even after level-up.
          q.chaseOnly = e?.wild?.state === 'chase'
          q.victims.push(...close)
        }
        if (e) p.mp = Math.min(this.stat.mp, p.mp + (this.journey.encounter?.run?.blessing === 2 ? 8 : 4))
        drumAttack(this)
        this.notice(deep ? 'heavySlash' : 'slash', 'sound')
        break
      }
      case 1: {
        // Finish the current fight before auto-aiming spare swords at distant patrols.
        // A deliberate shot aimed at a new group still pulls it.
        const engaged = e?.wild?.state === 'chase'
        const pack = this.mobs
          .filter(t => t.hp > 0 && dist(t, p) < 11 && (!engaged || t.wild?.state === 'chase'))
          .sort((u, v) => dist(to, u) - dist(to, v))
          .slice(0, 7)
        for (let i = 0; i < 7; i++) {
          // Keep the current lock when the only target is just outside the spread radius.
          const target = pack.length ? pack[i % pack.length] : e
          // Left/right pairs release inwards. The centre sword hangs back for the final blow.
          this.zone('blade', target || to, 0.8, 0.25, 0.97 * mult, hue, {
            target,
            from: loc(p),
            heading: a,
            beat: i,
            delay: (15 + i * 10 + (i === 6 ? 5 : 0)) / 60,
          })
        }
        break
      }
      case 2: {
        let prev: Pos = to
        const rest = this.mobs.filter(t => t.hp > 0 && dist(t, p) < 13)
        this.fx('bolt', to, hue, 1.35, { art: id })
        for (let k = 0; k < 8; k++) {
          rest.sort((a, b) => dist(a, prev) - dist(b, prev))
          const hit = rest.shift()
          if (!hit || dist(hit, prev) > 6.75) break
          if (k > 0) this.fx('bolt', prev, hue, 0.78, { to: loc(hit), art: id, beat: k })
          const chief = hit.boss || hit.wild?.lord
          hit.stun = Math.max(hit.stun, chief ? 0.24 : 1.13)
          if (!chief) hit.cast = null
          this.hurt(hit, (k === 0 ? 4.32 : 2.08) * mult, hue, 0, prev, { art: id, weight: k === 0 ? 1.16 : 0.55 })
          followBolt(this, hit, mult, k)
          prev = hit
        }
        break
      }
      case 3:
        this.launch(p, a, id, 4.16 * mult, hue, false, 11.3, 1.72, 1.31, true)
        break
      case 4: {
        this.fx('ice', p, hue, 5.22, { art: id })
        this.area(
          p,
          5.22,
          2.9 * mult,
          hue,
          9,
          t => {
            this.freeze(t, t.boss ? 0.76 : 2.96, 4)
          },
          { art: id, weight: 0.89 }
        )
        break
      }
      case 5:
        this.zone('great', to, 4.5, 0.69, 6.9 * mult, hue)
        break
      case 6: {
        p.dashA = input.dx || input.dz ? Math.atan2(input.dx, input.dz) : input.aim ? angle(p, input.aim) : p.a
        p.a = p.dashA
        p.invul = 0.4
        p.dash = 0.165
        this.fx('cloud', p, hue, 1.14, { mount: this.stable.active, angle: p.a })
        this.notice('dash', 'sound')
        break
      }
      case 7: {
        p.bottles--
        p.life = Math.min(this.stat.life, p.life + Math.ceil(this.stat.life * 0.45))
        p.mp = Math.min(this.stat.mp, p.mp + 30)
        this.fx('heal', p, 0x75ffa1, 1.6)
        this.notice('heal', 'sound')
        break
      }
      case 8:
        this.zone('wind', p, 3.38, 4, 0.67 * mult, hue)
        break
      case 9:
        this.zones = this.zones.filter(z => z.kind !== 'shield')
        p.shield = Math.round(this.stat.life * 0.45 * mult)
        this.zone('shield', p, 1.48, 5, 1.45 * mult, hue)
        break
      case 10:
        this.zone('void', to, 4.43, 2.8, 0.47 * mult, hue)
        break
      case 11:
        for (let k = 0; k < 5; k++) {
          const b = k === 0 ? to : along(to, k * 2.41, 1.71)
          this.zone('meteor', b, 2.48, 0.59, 2.36 * mult, hue, { delay: k * 0.36, beat: k })
        }
        break
      case 12:
        this.zone('dragon', p, 3.8, 4, 0.94 * mult, hue)
        break
      case 13: {
        let count = 0
        this.fx('slash', p, hue, 5.07, { angle: a, art: id })
        for (const t of this.mobs)
          if (t.hp > 0 && dist(p, t) < 5.23 && Math.abs(turn(a, angle(p, t))) <= 1.56) {
            count++
            this.hurt(t, 3.27 * mult, hue, 4.72, p, { art: id, weight: 1.16 })
          }
        if (count > 0) {
          p.life = Math.min(this.stat.life, p.life + Math.ceil(Math.min(count, 5) * this.stat.life * 0.05))
          this.fx('heal', p, 0xff5d81, 1.2, { art: id })
        }
        break
      }
      case 14:
        for (let k = -2; k <= 2; k++) this.launch(p, a + k * 0.266, id, 1.77 * mult, hue, false, 17, 0.38, 0.83, true)
        break
      case 15:
        this.zone('rain', to, 6.1, 4, 0.967 * mult, hue, { tick: 0.12, beat: 0 })
        break
      default:
        if (id < 16 || id > 22) return false
        invokeThunder(this, id, to, a, mult)
    }
    this.divine.cast(id,to,a)
    return true
  }
  moveShots(dt: number) {
    const p = this.player
    for (const q of this.shots) {
      const step = q.spd * dt
      q.x += Math.sin(q.a) * step
      q.z += Math.cos(q.a) * step
      q.path += step
      q.ttl -= dt
      if (q.hostile) {
        if (dist(p, q) <= q.r + 0.41) {
          this.hurtPlayer(q.power, q.kind === 32)
          q.ttl = 0
        }
        continue
      }
      if (q.kind === 3 && q.path > 1.51) {
        q.path -= 1.51
        this.zone('fire', q, 1.28, 2.55, 0.28 * q.power, hueFire, { heading: q.a })
      }
      for (const t of this.mobs) {
        if (q.chaseOnly && t.wild?.state !== 'chase') continue
        if (t.hp <= 0 || q.victims.includes(t.uid) || dist(q, t) > t.r + q.r) continue
        if (q.kind === 3) t.burn = 3
        const bonus = q.kind === 14 && t.frozen > 0 ? 2 : 1
        if (q.kind === 14) t.chill = Math.max(t.chill, 2.56)
        this.hurt(t, q.power * bonus, q.hue, q.kind === 0 ? 1.48 : 0, p, {
          art: q.kind,
          weight: q.kind === 0 ? (q.pierce ? 0.77 : 0.44) : q.kind === 3 ? 0.81 : bonus > 1 ? 1.16 : 0.6,
          beat: q.kind === 14 ? bonus : q.pierce ? 2 : 0,
        })
        q.victims.push(t.uid)
        if (!q.pierce) {
          q.ttl = 0
          break
        }
      }
    }
    this.shots = this.shots.filter(q => q.ttl > 0)
  }
  field(dt: number) {
    const p = this.player
    for (const z of this.zones) {
      if (z.delay > 1e-8) {
        z.delay = Math.max(0, z.delay - dt)
        continue
      }
      if (z.life === z.duration) {
        if (z.kind === 'blade') this.notice(z.from ? 'draw' : 'whistle', 'sound')
        if (z.kind === 'meteor') this.notice('fall', 'sound')
      }
      z.life -= dt
      z.tick -= dt
      const type = z.kind,
        h = z.hue
      if(type==='echo'){
        if(z.target&&z.target.hp>0){
          z.x=z.target.x
          z.z=z.target.z
        }else if(z.art===28&&z.tracking){
          z.x=p.x
          z.z=p.z
          z.tracking=p.dash>0
        }
        if(z.life<=0)this.divine.detonate(z)
        continue
      }
      if(type==='drake'){
        this.divine.moveDragon(z)
        continue
      }
      if (type === 'pursuit') {
        pursuit(this,z)
        continue
      }
      if (type === 'storm') {
        if (this.cleared < 0 && !z.fading) pulseThunder(this, z, dt)
        continue
      }
      if (type === 'blade' && z.target && z.target.hp > 0) {
        z.x = z.target.x
        z.z = z.target.z
      }
      if (type === 'wind' || type === 'shield') {
        z.x = p.x
        z.z = p.z
      }
      if (type === 'dragon') {
        const a = (z.duration - z.life) * Math.PI
        z.x = p.x + Math.sin(a) * z.r
        z.z = p.z + Math.cos(a) * z.r
      }
      // Carry fractional frame time into the next pulse. Resetting the timer loses the 24th blade.
      if (z.tick <= 1e-8 && z.life > 1e-8) {
        z.tick += type === 'rain' ? z.duration / 24 : type === 'dragon' ? 0.175 : 0.36
        if (type === 'void' && z.life < 0.74 && z.life > 0.45) this.notice('pull', 'sound')
        if (type === 'dragon' && Math.abs(z.life - 2) < 0.09) this.notice('turn', 'sound')
        if (type === 'wind' || type === 'shield') {
          const turn = Math.round((z.duration - z.life) / 0.36)
          if (type === 'shield' && p.shield > 0 && turn % 3 === 2) this.notice('ward', 'sound')
          if (type === 'wind') {
            if (turn === 4 || turn === 8) this.notice('gust', 'sound')
            this.area(p, z.r, z.power, h, 2.8, undefined, { art: 8, weight: 0.34 })
          }
        }
        if (type === 'fire') this.area(z, z.r, z.power, h, 0, undefined, { art: 3, weight: 0.13 })
        if (type === 'toxin' && dist(z, p) <= z.r) this.hurtPlayer(z.power, true)
        if (type === 'void') {
          this.area(z, z.r, z.power, h, 0, undefined, { art: 10, weight: 0.21 })
          for (const e of this.mobs)
            if (!e.boss && dist(z, e) <= z.r + 1.5) {
              const f = Math.min(1, dist(z, e) * 0.47),
                a = angle(e, z)
              e.pushX = Math.sin(a) * 15 * f
              e.pushZ = Math.cos(a) * 15 * f
            }
        }
        if (type === 'dragon') {
          this.area(z, 2.33, z.power, h, 2.5, undefined, { art: 12, weight: 0.5 })
          this.area(p, 1.56, z.power * 0.41, h, 0, undefined, { art: 12, weight: 0.21 })
        }
        if (type === 'rain') {
          const active = this.mobs.filter(t => t.hp > 0 && dist(t, z) < z.r)
          const t = active[Math.floor(this.random() * active.length)]
          const to = t || along(z, this.random() * TAU, z.r * this.random())
          const beat = z.beat ?? 0
          this.zone('blade', to, 1.25, beat === 23 ? 0.39 : 0.35, z.power, h, { target: t, beat, altar: loc(z) })
          z.beat = beat + 1
        }
      }
      if (type === 'shield' && p.shield <= 0) z.life = 0
      if (z.life > 0) continue
      switch (type) {
        case 'blade': {
          const final = z.beat === (z.from ? 6 : 23)
          const strike = {
            art: z.from ? 1 : 15,
            weight: final ? (z.from ? 1.03 : 1.38) : z.from ? 0.51 : 0.42,
            beat: z.beat,
          }
          this.fx('flare', z, h, final ? (z.from ? 2.05 : 4.26) : 0.83, {
            ...strike,
            angle: z.heading,
            to: z.from ?? z.altar,
          })
          if (z.target && z.target.hp > 0) this.hurt(z.target, z.power, h, 0, z.from ?? p, strike)
          else this.area(z, z.r, z.power, h, 0, undefined, strike)
          break
        }
        case 'void':
        case 'great':
        case 'meteor': {
          const art = type === 'great' ? 5 : type === 'void' ? 10 : 11
          const strike = {
            art,
            beat: z.beat,
            weight: art === 5 ? 1.42 : art === 10 ? 1.17 : z.beat === 4 ? 1.04 : 0.77,
          }
          this.fx('burst', z, h, z.r, strike)
          this.area(z, z.r, type === 'void' ? 5.38 * z.power : z.power, h, type === 'void' ? 8 : 4, undefined, strike)
          if (type === 'great') this.area(z, z.r * 0.43, z.power * 0.55, h, 0, undefined, strike)
          this.notice(type, 'sound')
          break
        }
        case 'shield':
          p.shield = 0
          this.area(z, 3.5, z.power, h, 14, undefined, { art: 9, weight: 0.83 })
          this.fx('burst', z, h, 3.5, { art: 9 })
          this.notice('shatter', 'sound')
          break
        case 'hazard': {
          const k = z.element
          if (k === 'frost') this.fx('ice', z, h, z.r)
          else if (k === 'thunder') this.fx('bolt', z, h, 1.44)
          else this.fx(k === 'tide' || k === 'bloom' ? 'pulse' : 'burst', z, h, z.r)
          if (dist(p, z) <= z.r) this.hurtPlayer(z.power, !k || k === 'frost')
          if (z.wild) this.area(z, z.r, 2.7, 0x954dff, 3, undefined, { weight: 0.79 })
          if (k === 'lava') this.zone('toxin', z, z.r * 0.88, 2.18, 0.72, h)
          if (k === 'tide') {
            const a = angle(z, p)
            for (let j = 0; j < 3; j++) this.launch(z, a + (j - 1) * 0.26, 31, 0.93, h, true, 4.8, 0.213, 2.04)
          }
          this.notice(k === 'thunder' ? 'skill2' : 'boom', 'sound')
          break
        }
      }
    }
    this.zones = this.zones.filter(z => z.life > 0)
  }
  // Freeze each warning in world space so the player can dodge the complete pattern.
  terrainCast() {
    const p = this.player,
      a = this.random() * TAU
    const danger = (element: ElementalHazard, pos: Pos, r: number, delay: number, dmg: number) => {
      this.zone('hazard', pos, r, 1.46 + delay, dmg, this.region.glow, { element })
    }
    switch (this.index) {
      case 2:
        for (let i = -1; i <= 1; i++) danger('frost', along(p, a, 3.44 * i), 1.98, 0.21 * Math.abs(i), 1.18)
        break
      case 3:
        danger('lava', p, 2.17, 0, 1.6)
        for (let i = 0; i < 3; i++) danger('lava', along(p, a + (i * TAU) / 3, 4.1), 1.68, 0.4 + i * 0.18, 1.18)
        break
      case 4:
        for (let i = 0; i < 2; i++) danger('tide', along(p, i * Math.PI + 1.57, 5.8), 1.53, i * 0.47, 1.26)
        break
      case 5:
        danger('bloom', p, 1.84, 0, 1.38)
        for (let i = 0; i < 5; i++) danger('bloom', along(p, a + (i * TAU) / 5, 4.33), 1.63, 0.54 + i * 0.096, 1.31)
        break
      case 6:
        for (let i = -2; i <= 2; i++) danger('sword', along(p, a, i * 2.79), 1.63, (i + 2) * 0.187, 1.61)
        break
      case 7:
        danger('thunder', p, 2.24, 0, 1.63)
        for (let i = 0; i < 4; i++) danger('thunder', along(p, a + (i * Math.PI) / 2, 4.54), 1.95, 0.531, 1.45)
        break
    }
  }
  windup(e: Enemy, pattern: Pattern) {
    const p = this.player,
      b = e.boss || e.wild?.lord
    const a = angle(e, p)
    let to = loc(p),
      r = 1,
      dur = 0.72
    switch (pattern) {
      case 'pounce':
      case 'swoop':
        to = along(e, a, Math.min(b ? 10 : 7, dist(e, p) + 1.57))
        r = b ? 1.14 : 0.68
        dur = b ? 0.95 : 0.74
        break
      case 'beam':
        to = along(e, a, 15)
        r = b ? 1.22 : 0.64
        dur = 1.13
        break
      case 'slam':
        r = b ? 3.55 : 2.44
        dur = 1.12
        to = loc(e)
        break
      case 'cleave':
        r = b ? 3.95 : 2.18
        dur = b ? 0.93 : 0.69
        to = loc(e)
        break
      case 'toxin':
        r = b ? 2.3 : 1.59
        dur = 1.19
        break
      case 'nova':
      case 'barrage':
        to = loc(e)
        r = b ? 1.9 : 1.23
        dur = 0.93
        break
      case 'summon':
        to = loc(e)
        r = 1.43
        dur = 1.31
        break
      case 'deluge':
        r = 2
        dur = 1.26
        break
      case 'shoot':
        r = 0.46
        dur = 0.73
        break
    }
    e.a = a
    e.moving = false
    e.cast = { pattern, from: loc(e), to, r, t: dur, dur }
    e.seq++
    // Lock the entire tell at cast time. Backing out or dashing through the
    // line avoids it. No tracking through an evade, no unavoidable chip damage.
    const captain = e.elite && e.wild?.pack.site?.kind === 'den'
    if (!e.away&&(captain || (b && !this.journey.encounter?.run)) && e.seq % 2 === 1) {
      const reach = b && e.phase ? 2 : 1
      for (let i = -reach; i <= reach; i++) {
        const pt = along(p, a + Math.PI / 2, 3.4 * i)
        this.zone(
          'hazard',
          pt,
          1.73,
          1.24 + Math.abs(i) * 0.13,
          this.multiplier(e) * (b ? 2.14 : 1.46),
          e.species.rune,
          { element: e.wild?.pack.zone === 8 ? 'thunder' : 'sword' }
        )
      }
    }
  }
  // Scale once at emission. A shot keeps its original damage even across a province line.
  multiplier(e: Enemy) {
    if(e.away)return e.away.power*(1+e.away.tier*.28)*(hurtScale(e.away.level)/hurtScale(this.level))
    return e.wild ? (hurtScale(e.wild.level) / hurtScale(this.level)) * (e.wild.pack.site ? 1.26 : 1.1) : 1
  }
  strike(e: Enemy, tell: Tell) {
    const p = this.player,
      b = e.boss || e.wild?.lord,
      dmg = this.multiplier(e) * (b ? 1.83 : e.elite ? 1.42 : 1) * (e.phase ? 1.17 : 1)
    const { pattern, to, r, from } = tell
    const h = e.species.rune
    e.attack = 0.32
    e.cast = null
    e.cd = b ? (e.phase ? 0.62 : 1.04) : 1.47 + this.random() * 0.84
    if (pattern === 'pounce' || pattern === 'swoop') {
      e.dash = dist(from, to) / 13.3
      e.struck = false
      this.fx('streak', e, 0xff5228, 1, { angle: e.a })
    } else if (pattern === 'slam' || pattern === 'cleave' || pattern === 'beam') {
      let hit = false
      if (pattern === 'beam') {
        const dx = p.x - from.x,
          dz = p.z - from.z
        const u = dx * Math.sin(e.a) + dz * Math.cos(e.a)
        hit = u > -0.35 && u < 15.35 && Math.abs(dx * Math.cos(e.a) - dz * Math.sin(e.a)) < r + 0.22
        this.fx('bolt', from, h, 1.6, { to })
      } else if (pattern === 'cleave') {
        hit = dist(from, p) <= r + 0.25 && Math.abs(turn(e.a, angle(from, p))) < 1.34
        this.fx('cleave', from, 0xff603e, r, { angle: e.a })
      } else {
        hit = dist(from, p) <= r + 0.19
        this.fx('burst', from, h, r)
      }
      if (hit) this.hurtPlayer(dmg * 1.64)
    } else if (pattern === 'shoot') {
      const dir = angle(e, to)
      this.launch(e, dir, (e.wild?.pack.zone ?? this.index) === 2 ? 32 : 31, dmg, h, true, 6.9, 0.205, 2.37)
      if (e.elite) for (const k of [-1, 1]) this.launch(e, dir + 0.28 * k, 31, dmg, h, true, 6.4, 0.211, 2.4)
    } else if (pattern === 'summon') {
      for (let i = 0; i < (b ? 4 : 2) && this.mobs.length < 18; i++) {
        const id = this.index * 3 + (this.index === 4 || this.index === 6 ? 0 : this.index === 1 ? 1 : 2)
        const site=along(e,i*1.61+e.a,2.21)
        if(e.away)this.voyage.summon(e,site)
        else this.spawn(id,site)
      }
      e.cd += b ? 0.3 : 4.4
      this.fx('spawn', e, h, 2.54)
    } else if (pattern === 'toxin' || pattern === 'deluge') {
      this.zone('toxin', to, r, b ? 5.26 : 3.88, dmg * 0.85, h)
      if (b)
        for (let i = 0; i < 5; i++) {
          const pos = along(to, (TAU * i) / 5, 4.53)
          this.zone('hazard', pos, 1.79, 0.93 + 0.15 * i, dmg, h)
        }
    } else {
      const count = b ? (pattern === 'barrage' ? 17 : 13) : 8,
        base = e.a + this.time
      for (let k = 0; k < count; k++) {
        const a = (k * TAU) / count + base
        this.launch(e, a, 31, dmg, h, true, pattern === 'barrage' ? 6.2 : 4.6, 0.216, 3.11)
        if (e.phase && k % 2 === 0) this.launch(e, a + 0.141, 31, dmg, h, true, 3.45, 0.2, 3.35)
      }
      this.fx('nova', e, h, 2.5)
    }
  }
  updateEnemy(e: Enemy, dt: number) {
    const p = this.player
    e.born -= dt
    e.cd -= dt
    e.attack -= dt
    e.hit -= dt
    e.stun -= dt
    e.frozen -= dt
    e.chill -= dt
    if (e.chargedUntil <= this.time) e.charges = 0
    e.burn -= dt
    e.dot -= dt
    if (e.burn > 0 && e.dot <= 0) {
      e.dot = 0.62
      this.hurt(e, 0.35, hueFire)
    }
    e.moving = false
    if (e.hp <= 0 || e.born > 0 || this.cleared >= 0) return
    if (e.wild && !this.wild.chase(e, e.wild, dt)) return
    if(e.away&&!this.voyage.move(e,dt))return
    const chief = e.boss || e.wild?.lord
    if (!e.away&&chief && !e.phase && e.hp < e.max * 0.46) {
      e.phase = true
      this.fx('pulse', e, 0xff3535, 4.35)
      this.notice(e.species.name + ' · 狂怒', 'banner')
      this.zone('hazard', p, 2.1, 1.33, 1.87 * this.multiplier(e), e.species.rune)
      if (e.wild) {
        for (let i = 0; i < 5; i++)
          this.zone(
            'hazard',
            along(p, (i * TAU) / 5, 4),
            1.86,
            1.45 + 0.13 * i,
            1.12 * this.multiplier(e),
            e.species.rune,
            { element: e.wild.pack.zone === 8 ? 'thunder' : undefined }
          )
      } else if (this.index >= 1) {
        const n = this.index < 4 ? 2 : this.index < 7 ? 3 : 4
        for (let k = 0; k < n; k++) {
          const minion = this.spawn(
            this.index * 3 + (k % 3),
            along(
              this.journey.encounter?.run ? this.journey.encounter.center : { x: 0, z: 0 },
              (k * TAU) / n + 0.78,
              5
            ),
            false,
            true
          )
          minion.guardian = true
        }
        this.notice('护阵妖兽现身 · 击破后可解除首领减伤')
      }
    }
    if (e.stun > 0) return
    if (e.cast) {
      e.cast.t -= dt
      if (e.cast.t <= 0) this.strike(e, e.cast)
      return
    }
    if (e.dash > 0) {
      e.dash -= dt
      e.x += Math.sin(e.a) * dt * 13.3
      e.z += Math.cos(e.a) * dt * 13.3
      if (!e.struck && dist(e, p) < (chief ? 1.46 : 1.01)) {
        this.hurtPlayer(this.multiplier(e) * (chief ? 2.23 : e.elite ? 1.49 : 1))
        e.struck = true
      }
      return
    }
    const d = dist(p, e),
      a = angle(e, p)
    const list: Pattern[] =
      e.wild?.pack.zone === 8
        ? ['beam', 'barrage', 'swoop', 'deluge', 'nova']
        : patterns[e.wild?.pack.zone ?? this.index]
    const signature = this.journey.encounter?.run && e.seq % 3 === 0
    const skill = e.away&&chief&&this.voyage.battle?this.voyage.battle.pattern(e):chief && !signature ? list[e.seq % list.length] : (e.species.second&&e.seq%2===1?e.species.second:e.species.tactic)
    const action = (e.wild||e.away) && skill === 'summon' ? 'barrage' : skill
    let reach = 8.22
    if (action === 'cleave' || action === 'slam') reach = chief ? 3 : 1.73
    if (action === 'pounce' || action === 'swoop') reach = chief ? 8 : 5.79
    if (action === 'nova') reach = chief ? 8 : 4.8
    if (action === 'summon') reach = 9
    if (chief && e.cd < -0.75 && d >= reach && d < 12) {
      this.windup(e, 'barrage')
      return
    }
    if (e.cd <= 0 && d < reach) {
      this.windup(e, action)
      return
    }
    const kite = !chief && ['shoot', 'toxin', 'beam', 'summon'].includes(action)
    const closeness = kite ? 4.9 : e.r + 0.58
    if (e.attack <= 0.13) {
      const steer = d > closeness ? 1 : kite && d < 3.3 ? -0.57 : 0
      const speed = e.species.speed * (e.chill > 0 ? 0.39 : 1) * (e.phase ? 1.3 : 1) * (e.elite ? 1.16 : 1)
      e.a += turn(e.a, a) * clamp(dt * 10)
      if (steer) {
        const pace = dt * speed * steer,
          cross = e.uid % 2 ? 1 : -1
        const x = e.x,
          z = e.z
        e.x += Math.sin(a) * pace
        e.z += Math.cos(a) * pace
        this.bound(e, e.r)
        if (steer > 0 && Math.hypot(e.x - x, e.z - z) < Math.abs(pace) * 0.48) {
          e.x += Math.cos(a) * pace * cross
          e.z -= Math.sin(a) * pace * cross
        }
        e.moving = true
      }
    }
  }
  step(dt: number, input: Action) {
    const p = this.player
    const j = this.journey
    if (this.autoHunt.active && (!this.autoHunt.available || input.dx || input.dz || input.attack)) this.autoHunt.stop()
    if ((this.mode !== 'fight' && this.mode !== 'ready') || j.scene || j.newArt) return
    if (this.autoHunt.active) input = this.autoHunt.step()
    if (!input.attack || this.wild.combat) this.releaseAttack = false
    if (this.mode === 'ready' && j.guiding) {
      if (input.dx || input.dz || input.attack) j.stop()
      else {
        const dir = j.direction(dt)
        if (dir) input = { ...input, ...dir }
      }
    }
    this.time += dt
    if (this.cleared >= 0) {
      this.cleared = Math.max(0, this.cleared - dt)
      if (this.cleared <= 0) {
        this.collect()
        this.mobs = []
        j.won()
        this.releaseAttack = input.attack
        this.dirty = true
      }
      return
    }
    for (let i = 0; i < this.cds.length; i++) this.cds[i] = Math.max(0, this.cds[i] - dt)
    p.invul -= dt
    p.hit -= dt
    p.chain -= dt
    p.attack -= dt
    p.casting -= dt
    p.slow -= dt
    p.hurt -= dt
    p.mp = Math.min(this.stat.mp, p.mp + dt * this.stat.regen)
    if (p.hurt <= 0) p.life = Math.min(this.stat.life, p.life + dt * this.stat.life * (j.safe ? 0.088 : 0.003))
    const d = Math.hypot(input.dx, input.dz)
    p.move = d > 0.05
    const dashing = p.dash > 0
    if (dashing) {
      const step = 25 * Math.min(p.dash, dt)
      p.dash -= dt
      p.x += Math.sin(p.dashA) * step
      p.z += Math.cos(p.dashA) * step
    } else {
      if (p.move) {
        const a = Math.atan2(input.dx, input.dz),
          v = dt * this.stable.speed * Math.min(1, d)
        p.x += Math.sin(a) * v
        p.z += Math.cos(a) * v
        if (p.attack < 0.07 && p.casting < 0.1) p.a += turn(p.a, a) * clamp(dt * 21)
      }
      if (input.attack && !this.releaseAttack) this.cast(0, input, true)
    }
    this.bound(p)
    if (j.encounter) fieldLimit(p, j.route.sites[j.encounter.site], 0.44)
    if (dashing) this.fx('streak', p, 0x62efeb, 0.59, { art: 6, angle: p.dashA })
    if (!this.voyage.active&&!this.wild.flying && !this.chest.open && dist(p, this.chest) < 1.65) {
      this.chest.open = true
      this.save.opened[this.index] = true
      this.spawnItem(this.chest, 2)
      this.save.stones += 45
      this.earnedStones += 45
      p.bottles = Math.min(3, p.bottles + 1)
      this.notice('寻得秘藏 · 灵石 +45')
      this.fx('level', this.chest, 0xffd970, 1.5)
    }
    if ((this.mode === 'fight' || this.wild.combat) && this.stat.count[1] === 4 && (this.armourTime -= dt) <= 0) {
      this.armourTime = 6
      this.fx('ice', p, 0x56d6ff, 3.7)
      this.area(p, 3.7, 1.37, 0x74efff, 2.66, e => {
        this.freeze(e, e.boss ? 0.41 : 1.7)
      })
    }
    const storm = j.encounter?.run
    if (this.boss && storm) j.tempest.bossPulse(storm)
    if (this.index >= 2 && this.time > this.nextHazard && j.encounter && j.encounter.trial !== 'wish') {
      this.nextHazard = this.time + (this.boss ? 5 : 8) + this.random() * 4
      this.terrainCast()
    }
    if (this.mode === 'ready'&&!this.voyage.active) this.wild.update()
    const before = this.mode
    this.divine.tick()
    this.field(dt)
    if (this.mode !== before || this.cleared >= 0) return
    if (this.mode === 'ready') this.wild.surge?.step(this)
    this.moveShots(dt)
    for (let i = 0; i < this.mobs.length; i++) {
      const e = this.mobs[i]
      if (e.hp <= 0) continue
      if (this.mode !== before || this.cleared >= 0) break
      if (this.mode === 'ready' && !e.wild&&!e.away) continue
      this.updateEnemy(e, dt)
      if (e.pillar) continue
      if (!e.cast) {
        e.x += e.pushX * dt
        e.z += e.pushZ * dt
      }
      e.pushX *= 0.83
      e.pushZ *= 0.83
      if (e.dash <= 0 && e.born <= 0 && (!e.wild || e.wild.state === 'chase')) {
        if (!e.cast && e.stun <= 0) separate(e, p, e.r + 0.42)
        if (!e.cast)
          for (let j = 0; j < i; j++) {
            const other = this.mobs[j]
            if (other.hp > 0) separate(e, other, (e.r + other.r) * 0.91)
          }
      }
      this.bound(e, e.r)
      if (j.encounter) fieldLimit(e, j.route.sites[j.encounter.site], e.r)
    }
    this.mobs = this.mobs.filter(e => e.hp > 0)
    this.collect(dt)
    if (this.mode === 'fight') {
      this.journey.waves(dt)
      // A held basic attack belongs to the encounter just completed. Releasing it
      // starts a new command, avoiding unintended shots at the returning patrols.
      if (!j.encounter && this.mode !== before) this.releaseAttack = input.attack
    }
    if (this.mode === 'ready') {
      const fought = this.wild.combat
      this.voyage.assist()
      if(this.voyage.active){
        this.voyage.step(dt)
        if(fought&&!this.wild.combat)this.releaseAttack=input.attack
        return
      }
      this.wild.settle()
      // Holding J through the final kill shouldn't auto-pull a new pack while looting.
      if (fought && !this.wild.combat) this.releaseAttack = input.attack
      j.update(dt)
    }
  }
  state() {
    const p = this.player,
      s = this.save
    const pos = (e: Pos) => ({ x: fmt(e.x), z: fmt(e.z) })
    return {
      mode: this.mode,
      autoHunt: this.autoHunt.state(),
      story: this.journey.state(),
      world: this.voyage.active?this.voyage.state():this.wild.state(),
      voyage:this.save.sky?{realm:this.voyage.realm,pet:this.voyage.companion,petCast:this.voyage.petCast,wins:s.sky!.wins,tokens:s.sky!.tokens,archive:s.sky!.archive,chapters:s.sky!.chapters,ending:s.sky!.ending,
        title:this.voyage.honor,shards:s.sky!.shards,aspects:s.sky!.aspects}:undefined,
      mount: this.stable.state(),
      sites: this.journey.route.sites,
      coords:
        '世界坐标见 world。角色、敌人、障碍和剧情点相对 world.localOrigin。x 向右、z 向下，朝向弧度从 +z 转向 +x',
      stage: this.index,
      cycle: s.cycle,
      region: this.voyage.active?this.voyage.place:this.region.name,
      bounds: [this.region.rx, this.region.rz, this.region.power],
      solids: this.journey.route.solids.map(e => ({ ...pos(e), r: e.r })),
      chest: this.chest,
      elapsed: fmt(this.time),
      hero: {
        ...pos(p),
        angle: fmt(p.a),
        move: p.move,
        hp: Math.ceil(p.life),
        max: this.stat.life,
        mp: Math.floor(p.mp),
        shield: p.shield,
        level: s.level,
        xp: s.exp,
        need: threshold(s.level),
        points: points(s),
        potions: p.bottles,
        dash: Math.max(0, fmt(p.dash)),
        power: this.stat.power,
        attack: this.stat.atk,
        defense: this.stat.def,
      },
      learned: learned(s.level),
      book: s.spellbook,
      nextSkill: nextArt(s.level) ? skills[nextArt(s.level)!] : null,
      spells: [0, ...s.spellbook, ...(this.wild.borrowed ? [2] : []), 6, 7].map(id => ({
        id,
        name: skills[id].name,
        cd: fmt(this.cds[id]),
        cost: skills[id].cost,
      })),
      kills: this.kills,
      goal: this.goal,
      boss: this.boss,
      clears: s.clears,
      stones: s.stones,
      items: s.items.map(g => (g ? gearName(g) : null)),
      glory: displayGear(s.items),
      bag: s.stash.length,
      enemies: this.mobs
        .filter(e => e.hp > 0)
        .map(e => ({
          id: e.uid,
          name: e.species.name,
          ...pos(e),
          hp: e.hp,
          max: e.max,
          boss: e.boss,
          away:e.away&&{role:e.away.role,level:e.away.level,chasing:e.away.active,devoured:e.away.ate,phase:e.away.phase,air:e.away.air},
          roaming: e.wild
            ? {
                id: e.wild.pack.id,
                state: e.wild.state,
                zone: e.wild.pack.zone,
                level: e.wild.level,
                lord: e.wild.lord,
                swarm: e.wild.swarm,
              }
            : undefined,
          elite: e.elite,
          guardian: e.guardian,
          marks: e.charges,
          casting: e.cast ? { skill: e.cast.pattern, delay: fmt(e.cast.t), ...pos(e.cast.to) } : null,
        })),
      drops: this.drops.map(g => ({ ...pos(g), name: gearName(g.item) })),
      shots: this.shots.map(q => ({ ...pos(q), dir: fmt(q.a), hostile: q.hostile })),
      zones: this.zones.map(z => ({ ...pos(z), kind: z.kind, r: z.r, time: fmt(z.life) })),
    }
  }
}
const hurtScale = (level: number) => 24 + (level - 1) * 6.7
const hueFire = 0xff722d
