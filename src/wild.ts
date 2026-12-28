import { earthly } from './bestiary'
import { along, angle, clamp, dist, fmt, turn, TAU, type Pos } from './common'
import {
  globalPoint,
  biome,
  hash,
  lands,
  fromGlobal,
  edge,
  places,
  placeGroup,
  waystone,
  district,
  villages,
  sanctuary,
  gatherings,
  type Place,
} from './land'
import { around, habitats, firstDeepPack, respawnTime, type Habitat, type Expedition } from './habitats'
import { confineToLand, trackOffset, nearbySolids } from './range'
import { mobs, bosses, sets, skills, rarity, slotNames, type Species } from './data'
import type { Game, Enemy } from './sim'
import type { Marker } from './journey'
import { runeShield } from './raids'
import { crowd, crowdSize, Surge } from './surge'
import { gate, huntLevel, suggested } from './hunt'

export type Roamer = {
  pack: Habitat
  slot: number
  level: number
  lord: boolean
  swarm: boolean
  origin: Pos
  state: 'patrol' | 'chase' | 'return'
  phase: number
}
const thunder=earthly[8]
// Each province has its own fast, lightly armoured vanguard. Keep shared models and
// the full-size casters / bruisers behind it so silhouettes read in a crowd.
const hunters = [mobs[0], mobs[3], mobs[6], mobs[9], mobs[12], mobs[15], mobs[19], mobs[22], thunder[0]]
const wings = [mobs[1], mobs[4], mobs[7], mobs[11], mobs[14], mobs[16], mobs[18], mobs[21], thunder[2]]
const outriders = hunters.map((s, i) =>
  [s, wings[i]].map(
    (m): Species => ({
      ...m,
      name: m.name + ' · 群妖',
      size: m.size * 0.82,
      life: 0.6,
      speed: 3.6,
      tactic: 'cleave',
    })
  )
)
const chiefs = lands.map(
  (l, i): Species => ({
    ...bosses[Math.min(i, 7)],
    name: l.lord,
    rune: l.air,
    ...(i === 8 ? { color: 0x6746de, rune: 0x6cdeff } : {}),
  })
)
export function fieldLevel(g: Game, i: number) {
  return huntLevel(i, g.save.cycle)
}
export class Wild {
  // Temporary wayfinding is separate from auto-travel and does not suppress aggro.
  pin?: Pos & { label: string }
  flying = false
  travel = false
  combat = false
  surge?: Surge
  get borrowed() {
    return this.g.save.level < skills[2].lv && crowd(this.g) >= crowdSize
  }
  get canConduct() {
    return !this.surge || this.g.time - this.surge.started > 1.75
  }
  get aftermath() {
    return !!this.surge && this.g.time - this.surge.started < 1.3
  }
  private last = 0
  private loaded = new Set<number>()
  private expanded = new Set<number>()
  private nextLunge = new Map<number, number>()
  private timer = new Map<number, { mask: number; until: number }>()
  private nextCheck = 0
  private patrolSafe = true
  private lastSave = 0
  private grace = 0
  constructor(public g: Game) {
    this.last = g.index
    for (const [id, mask, seconds] of g.save.wild.cooling) this.timer.set(id, { mask, until: g.time + seconds })
  }
  get save() {
    return this.g.save.wild
  }
  get visits() {
    return this.save.visits
  }
  get position() {
    return this.g.voyage?.external?this.g.player:globalPoint(this.g.index, this.g.player)
  }
  get region() {
    const p = this.position
    return biome(p.x, p.z)
  }
  get home() {
    return !this.g.voyage?.active&&trackOffset(this.g.player, this.g.index) < 12
  }
  get regionName() {
    return this.g.voyage?.active?this.g.voyage.place:lands[this.region].name
  }
  get nearestTown() {
    return villages[this.region]
  }
  get canRide() {
    if(this.g.voyage?.active)return this.g.voyage.canRide
    const j = this.g.journey
    return j.ready && !this.combat && !j.escort && !j.newArt && this.g.player.dash <= 0
  }
  get lord() {
    return this.g.mobs.find(e => e.wild?.lord && e.wild.state === 'chase' && e.hp > 0)
  }
  threat() {
    if (!this.combat) return
    let level = 0,
      rating = 0,
      count = 0
    const packs = new Set<number>()
    for (const e of this.g.mobs) {
      const w = e.wild
      if (!w || w.state !== 'chase' || e.hp <= 0) continue
      count++
      if (packs.has(w.pack.id)) continue
      packs.add(w.pack.id)
      level = Math.max(level, w.level)
      rating = Math.max(rating, suggested(w.level, w.pack.site))
    }
    if (count) return { count, level, packs: packs.size, rating: rating + 100 * (packs.size - 1) }
  }
  get shelter() {
    if(this.g.voyage?.active)return this.g.voyage.shelter
    return this.flying || !!this.g.journey.escort || sanctuary(this.position) || (this.g.save.level>=3&&dist(this.position,gatherings[this.region])<3)
  }
  local(p: Pos) {
    return this.g.voyage?.external?{x:p.x,z:p.z}:fromGlobal(this.g.index, p)
  }
  cleared(h: Habitat) {
    const mask = this.timer.get(h.id)?.mask ?? 0
    return h.site?.kind === 'lord' ? (mask & 1) !== 0 : mask === (1 << h.size) - 1
  }
  living(h: Habitat) {
    // The atlas includes the outer ranks even when they are outside the stream radius.
    let n = h.size
    for (let mask = this.timer.get(h.id)?.mask ?? 0; mask; mask &= mask - 1) n--
    return n
  }
  remaining(h: Habitat) {
    return Math.max(0, (this.timer.get(h.id)?.until ?? 0) - this.g.time)
  }
  snapshot(): Expedition {
    const g = this.g,
      j = g.journey,
      v = this.position
    const cooling: Expedition['cooling'] = []
    for (const [id, t] of this.timer) {
      const sec = this.remaining(habitats[id])
      if (sec > 0) cooling.push([id, t.mask, Math.min(respawnTime(habitats[id]), Math.ceil(sec))])
    }
    // Other realms and arenas keep the human return point, while the
    // respawn clocks continue to advance with this character's game time.
    if (g.voyage.active) return { ...this.save, cooling }
    let pos: Expedition['pos'] = null
    if (g.mode === 'fallen' && !j.encounter) {
      const rest = places[this.save.home]
      pos = [rest.x, rest.z, false]
    } else if (g.mode === 'ready' && !j.escort) {
      // Before the opening lines finish there is no live destination to resume.
      // A later visit to this same village is a regular location, even at step 0.
      const opening = j.active && !g.save.step && !this.save.pos && !this.flying && g.time === 0
      if (!opening) pos = [v.x, v.z, this.flying]
    }
    return { ...this.save, cooling, pos }
  }
  resume() {
    const pos = this.save.pos
    if (!pos) return
    const p = this.g.player
    Object.assign(p, this.local({ x: pos[0], z: pos[1] }))
    this.flying = pos[2]
    confineToLand(p, this.g.index, 0.45, this.flying)
    this.last = this.region
    this.grace = this.g.time + 2
  }
  toggle() {
    if (!this.canRide) {
      this.g.notice('脱离战斗或完成护送后可御剑')
      return false
    }
    this.g.journey.stop()
    if (this.flying) this.land()
    else this.lift()
    return true
  }
  lift() {
    this.flying = true
    this.g.notice('dash', 'sound')
    this.g.player.dash = 0
    this.g.dirty = true
  }
  land() {
    if (!this.flying) return
    this.flying = false
    this.travel = false
    const g = this.g
    if(g.voyage.active)g.voyage.clamp(g.player,.45)
    else confineToLand(g.player, g.index)
    g.fx('pulse', g.player, 0x71efe4, 1.68)
    this.nextCheck = 0
    g.dirty = true
  }
  mark(pt: Pos, label: string) {
    const g = this.g
    if (g.mode !== 'ready' || g.journey.escort || dist(pt, this.position) < 2.35) return false
    g.journey.stop()
    this.pin = { x: pt.x, z: pt.z, label }
    g.notice('路标 · ' + label + '　点方向箭头可御剑前往')
    return true
  }
  headFor(pt: Pos, name: string) {
    if (!this.canRide) return false
    const target: Marker = {
      ...this.local(pt),
      id: 'field',
      label: name,
      action: '御剑前往',
      prop: 'none',
      priority: 'echo',
    }
    if (dist(target, this.g.player) < 1.7) return false
    const j = this.g.journey
    j.stop()
    j.guide(false, target)
    j.course = target
    return true
  }
  warp(s: Place) {
    if (!this.canRide || !s || !waystone(s) || !this.visits[s.id]) return false
    const g = this.g
    g.journey.stop()
    this.land()
    g.collect()
    this.reset()
    Object.assign(g.player, this.local(s), { move: false, a: Math.PI })
    this.save.home = s.id
    this.rest()
    g.notice('乘风抵达 · ' + s.name)
    g.dirty = true
    return true
  }
  private rest() {
    const g = this.g
    g.player.life = g.stat.life
    g.player.mp = g.stat.mp
    g.player.bottles = 3
    g.fx('level', g.player, 0x7eedff, 1.68)
    g.notice('dash', 'sound')
  }
  private explore(p: Pos) {
    const g = this.g
    if (this.pin && !g.autoHunt.active && dist(this.pin, p) < 2.35) {
      g.notice('抵达路标 · ' + this.pin.label)
      this.pin = undefined
    }
    for (const s of placeGroup[district(p.x, p.z)]) {
      if (
        waystone(s) &&
        dist(s, p) < (s.kind === 'town' ? 8 : 3.65) &&
        (!this.visits[s.id] || this.save.home !== s.id)
      ) {
        const first = !this.visits[s.id]
        this.save.home = s.id
        this.visits[s.id] = 1
        this.rest()
        g.notice(s.name + (first ? ' · 已点亮传送点' : ' · 已休整'), first ? 'banner' : 'toast')
        g.dirty = true
      }
      if (s.kind === 'cache' && !this.visits[s.id] && dist(s, p) < 2.35) {
        this.visits[s.id] = 1
        const set = lands[s.zone].set
        g.spawnItem(this.local(s), 3, set, s.slot % 4, Math.min(g.save.level, fieldLevel(g, s.zone)), 3)
        g.gain(30 + g.save.level * 4)
        g.save.stones += 60
        g.earnedStones += 60
        g.notice(s.name + ' · ' + sets[set].name + '遗宝', 'banner')
        g.fx('level', this.local(s), 0xffcd57, 2)
        g.dirty = true
      }
    }
  }
  afterTrial() {
    // Patrols are loaded again outside a story fight. Give the player time to
    // read the outcome or pick a direction. A deliberate attack ends this grace.
    this.grace = this.g.time + 2.5
  }
  reset() {
    this.g.autoHunt.stop(true)
    this.pin = undefined
    this.loaded.clear()
    this.expanded.clear()
    this.surge = undefined
    this.nextLunge.clear()
    this.nextCheck = 0
    this.combat = false
    this.g.mobs = []
    this.g.player.shield = 0
    this.g.zones = []
    this.g.shots = []
  }
  private populate(p: Pos) {
    const g = this.g
    const chasing = new Set<number>()
    for (const e of g.mobs) if (e.hp > 0 && e.wild?.state === 'chase') chasing.add(e.wild.pack.id)
    for (const id of this.loaded) {
      if (chasing.has(id)) continue
      const d = dist(p, habitats[id])
      if (d > 38) this.loaded.delete(id)
      if (d > 22) this.expanded.delete(id)
    }
    for (const [id, t] of this.timer) {
      if (t.until > g.time || chasing.has(id)) continue
      this.timer.delete(id)
      this.loaded.delete(id)
      this.expanded.delete(id)
      g.dirty = true
    }
    g.mobs = g.mobs.filter(({ wild: w }) => !w || (w.swarm ? this.expanded : this.loaded).has(w.pack.id))
    for (const h of around(p, 30)) {
      if (!this.loaded.has(h.id)) {
        this.loaded.add(h.id)
        this.fill(h, false)
      }
      // Only stream the outer ranks into the near field. A long-range pull can
      // wake them earlier. Both paths use the same slots and respawn timer.
      if (dist(p, h) <= (this.flying ? 12 : 16)) this.expand(h)
    }
  }
  private expand(h: Habitat) {
    if (this.expanded.has(h.id) || h.core === h.size) return
    this.expanded.add(h.id)
    this.fill(h, true)
  }
  private fill(h: Habitat, swarm: boolean) {
    const g = this.g
    const mask = this.timer.get(h.id)?.mask ?? 0
    const origin = this.local(h)
    const level = huntLevel(h.zone, g.save.cycle, h)
    const count = swarm ? h.size - h.core : h.core
    for (let k = 0; k < count; k++) {
      const i = swarm ? k + h.core : k
      if (mask & (1 << i)) continue
      const lord = h.site?.kind === 'lord' && i === 0
      const elite = i === 0 && (!!h.site || (h.id >= firstDeepPack && hash(h.id, i, 907) < 0.135))
      const phase = TAU * (k / count + hash(h.id, 4, 16))
      const meta: Roamer = { pack: h, slot: i, level, lord, swarm, origin, state: 'patrol', phase }
      const type = (h.variant + (i % 3 === 2 ? 1 : 0) + (h.site ? i : 0)) % 3
      const species = swarm
        ? outriders[h.zone][k % 4 === 0 ? 1 : 0]
        : lord
          ? chiefs[h.zone]
          : earthly[h.zone][(h.id>=firstDeepPack||h.site?.kind==='den')&&i>0&&i<=2?2+i:type]
      const e = g.spawn(0, this.patrol(meta), false, elite, true, species, meta)
      e.a = phase + 1.57
    }
  }
  private patrol(w: Roamer) {
    const k = this.g.time + w.pack.id * 17
    const a = w.phase + k * 0.235 + Math.sin(k * 0.49) * 0.24
    return along(
      w.origin,
      a,
      (w.swarm ? (w.pack.site ? 6.25 : 4.95) : w.lord ? 0.75 : w.pack.site ? 3.72 : 2.91) +
        Math.sin(k * 0.51 + w.slot * 2) * 0.96
    )
  }
  update() {
    const g = this.g,
      p = this.position
    const area = biome(p.x, p.z)
    if (area !== this.last) {
      g.notice(lands[area].name + '　·　' + fieldLevel(g, area) + ' 级起', 'banner')
      this.last = area
    }
    if (this.surge && g.time - this.surge.started > 2.4) this.surge = undefined
    if (g.time >= this.nextCheck) {
      this.nextCheck = g.time + 0.14
      this.populate(p)
      if (!this.flying) this.explore(p)
    }
    if (g.time >= this.lastSave + 2.5 && (g.player.move || this.timer.size)) {
      g.dirty = true
      this.lastSave = g.time
    }
    const j = g.journey
    this.patrolSafe =
      this.shelter ||
      g.time < this.grace ||
      j.guiding ||
      (this.home && j.route.sites.some(a => dist(a, g.player) < 9.3))
  }
  conduct(hit: Enemy, art: number) {
    if (this.canConduct) {
      const next = Surge.start(this.g, art, hit)
      if (next) this.surge = next
    }
  }
  alert(w: Roamer) {
    const g = this.g
    if (w.state === 'chase' || this.shelter) return
    this.expand(w.pack)
    g.journey.stop()
    this.grace = 0
    // An oath follows its province. A second pack joining an ongoing fight cannot refill it.
    if (!this.combat) runeShield(g, w.pack.zone)
    this.combat = true
    for (const e of g.mobs) {
      const t = e.wild
      if (!t || t.pack !== w.pack || t.state === 'chase' || e.hp <= 0) continue
      t.state = 'chase'
      e.cd = (t.swarm ? 1.62 : 0.25) + hash(e.uid, w.pack.id, 23) * 0.85
    }
  }
  // Approach on both flanks, then close into two staggered ranks around a moving
  // target. An attacker must actually reach the player before its bite lands.
  private encircle(e: Enemy, w: Roamer, dt: number, d: number) {
    if (e.stun > 0) {
      e.attack = 0
      return
    }
    const g = this.g,
      p = g.player
    const n = w.slot - w.pack.core
    if (d < 4.35 && e.cd <= 0 && (this.nextLunge.get(w.pack.id) ?? 0) <= g.time) {
      this.nextLunge.set(w.pack.id, g.time + 0.53)
      e.attack = 0.37
      e.cd = 2.9
      e.struck = false
      e.a = angle(e, p)
    }
    if (e.attack > 0) {
      if (e.attack < 0.28 && d > 0.91) {
        const pace = Math.min(d - 0.91, dt * 12)
        e.x += Math.sin(e.a) * pace
        e.z += Math.cos(e.a) * pace
      }
      if (!e.struck && e.attack < 0.22 && d <= 1.55) {
        e.struck = true
        g.hurtPlayer(g.multiplier(e) * (gate(w.pack) ? 0.52 : 0.79))
      }
      return
    }
    const bearing = angle(p, e)
    const gap = turn(bearing, w.phase + 0.21 * Math.sin(g.time * 1.7 + w.pack.id))
    const arc = bearing + clamp(gap, -1.18, 1.18)
    const radius = (n % 2 ? 3.91 : 2.21) + 0.46 * Math.sin(2.86 * g.time + w.slot) + Math.min(1.8, Math.abs(gap))
    const to = along(p, arc, radius)
    const left = dist(e, to)
    const a = left > 0.41 ? angle(e, to) : angle(e, p)
    e.a += turn(e.a, a) * clamp(dt * 14)
    if (left < 0.11) return
    const pace = Math.min(left, dt * (6.7 + (n % 5) * 0.43) * (e.chill > 0 ? 0.39 : 1))
    const x = e.x,
      z = e.z
    e.x += ((to.x - e.x) * pace) / left
    e.z += ((to.z - e.z) * pace) / left
    g.bound(e, e.r)
    if (Math.hypot(e.x - x, e.z - z) < pace * 0.48) {
      const side = n % 2 ? -1 : 1
      e.x += Math.cos(a) * pace * side
      e.z -= Math.sin(a) * pace * side
    }
    e.moving = true
  }
  chase(e: Enemy, w: Roamer, dt: number) {
    const g = this.g,
      p = g.player,
      d = dist(e, p),
      leash = w.pack.site ? 32 : 24
    if (w.state === 'patrol' && !this.patrolSafe && d < (w.lord ? 12 : w.swarm ? 7.6 : 8.8)) this.alert(w)
    if (w.state === 'chase') {
      if (!this.shelter && d < (w.swarm ? 25 : 20) && dist(w.origin, p) < leash) {
        if (!w.swarm) return true
        this.encircle(e, w, dt, d)
        return false
      }
      w.state = 'return'
      e.cast = null
      e.dash = 0
    }
    if (e.stun > 0) return false
    const to = this.patrol(w),
      gap = dist(e, to)
    if (w.state === 'return') {
      e.hp = Math.min(e.max, Math.ceil(e.hp + dt * e.max * 0.32))
      if (gap < 1.65) {
        e.hp = e.max
        e.phase = false
        w.state = 'patrol'
      }
    }
    if (gap > 0.12) {
      const a = angle(e, to),
        speed = Math.min(gap, dt * (w.state === 'return' ? 5.6 : 1.32))
      e.x += Math.sin(a) * speed
      e.z += Math.cos(a) * speed
      e.a += turn(e.a, a) * clamp(dt * 6)
      e.moving = true
    }
    return false
  }
  get hasPursuers() {
    return this.g.mobs.some(e => e.hp > 0 && (e.wild?.state === 'chase'||e.away?.active))
  }
  settle() {
    if (!this.combat || this.hasPursuers) return
    this.combat = false
    const g = this.g
    this.nextLunge.clear()
    if (!g.zones.some(z => z.kind === 'shield')) g.player.shield = 0
    g.shots = g.shots.filter(q => !q.hostile)
    g.zones = g.zones.filter(q => q.kind !== 'hazard' && q.kind !== 'toxin')
    g.dirty = true
  }
  slay(e: Enemy, w: Roamer, first: boolean) {
    const g = this.g,
      h = w.pack,
      s = h.site
    const mask = (this.timer.get(h.id)?.mask ?? 0) | (1 << w.slot)
    this.timer.set(h.id, { mask, until: g.time + respawnTime(h) })
    const reward = lands[h.zone].set
    let prize = ''
    if (s && (s.kind === 'lord' ? w.lord : mask === (1 << h.size) - 1)) {
      const firstClear = this.visits[s.id]++ === 0
      const item = g.spawnItem(e, w.lord ? 4 : 3, reward, w.lord ? undefined : s.slot, w.level)
      const win = w.lord ? (firstClear ? '首斩' : '击败') : firstClear ? '首破' : '荡平'
      prize = win + s.name + ' · ' + rarity[item.quality] + slotNames[item.slot]
      g.notice('victory', 'sound')
    }
    if (first || e.elite || g.random() < (w.swarm ? 0.022 : 0.16))
      g.spawnItem(
        e,
        first || e.elite ? 2 : 0,
        g.random() < 0.65 ? reward : undefined,
        undefined,
        w.level,
        e.elite ? 3 : 2
      )
    // Finishing the patrols around town fills missing slots. Include drops still in flight.
    const patrol = gate(h) && this.cleared(h)
    if (patrol) {
      const slot = g.save.items.findIndex(
        (item, i) => !item && !g.save.stash.some(t => t.slot === i) && !g.drops.some(d => d.item.slot === i)
      )
      if (slot >= 0) g.spawnItem(e, 1, reward, slot, w.level, 2)
    }
    const rate = w.lord ? 10 : e.elite ? 2.5 : 1
    const xp = w.swarm ? 1 + Math.floor(w.level / 12) : Math.round(rate * (9 + w.level * 1.45))
    // Returning to an old hunting ground is great for clearing crowds, less so for levelling.
    const gap = Math.max(0, g.save.level - w.level - 3)
    const bonus = patrol ? Math.round(18 / (1 + gap * 0.35)) : 0
    if (bonus) g.notice('修为 +' + bonus + ' · 清退门外妖群', 'pickup', '#bff5e3')
    g.gain(Math.round(xp / (1 + gap * 0.35)) + bonus)
    // Keep the trophy visible even when this kill also unlocks a new skill.
    if (prize) g.notice(prize, 'banner')
    if (g.kills % 6 === 0)
      g.player.life = Math.min(g.stat.life, g.player.life + g.stat.life * (w.swarm ? 0.01 : 0.035))
  }
  state() {
    const p = this.position,
      zone = this.region
    return {
      x: fmt(p.x),
      z: fmt(p.z),
      zone,
      name: lands[zone].name,
      extent: edge,
      flying: this.flying,
      combat: this.combat,
      threat: this.threat(),
      crowd: crowd(this.g),
      borrowed: this.borrowed,
      surge: this.surge && {
        skill: this.surge.art,
        kills: this.surge.kills,
        age: fmt(this.g.time - this.surge.started),
      },
      shelter: this.shelter,
      home: this.save.home,
      sites: this.visits,
      pin: this.pin,
      course: this.g.journey.course?.label,
      level: fieldLevel(this.g, zone),
      localOrigin: globalPoint(this.g.index, { x: 0, z: 0 }),
      solids: nearbySolids(this.g.index, this.g.player, 14).map(v => ({ x: fmt(v.x), z: fmt(v.z), r: fmt(v.r) })),
      places: places
        .filter(b => dist(b, p) < 50)
        .map(b => ({ id: b.id, name: b.name, kind: b.kind, x: fmt(b.x), z: fmt(b.z) })),
    }
  }
}
