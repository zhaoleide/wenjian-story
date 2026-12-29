import { packs, unleash, settlePack, type Pack } from './bounty'
import { Tempest, type StormRun } from './tempest'
import { letters, readLines, headings, type Pattern } from './letters'
import { raidPulse, raidWave, objective, runeShield } from './raids'
import { angle, along, dist, fmt, type Pos } from './common'
import { at, roads, routeTo, closestSite } from './route'
import {
  books,
  names,
  endings,
  finale,
  location,
  chapterLabel,
  bellOffset,
  type Quest,
  type Line,
  type Reply,
  type Prop,
} from './story'
import { type Game } from './sim'
import { frontier, wishesDone } from './gear'
import { regions, castKeys, skills } from './data'
import { wall } from './bounds'

export interface Marker extends Pos {
  id: string
  label: string
  action: string
  prop: Prop
  face?: number
  treasure?: boolean
  high?: boolean
  atlas?: boolean
  priority: 'main' | 'wish' | 'echo' | 'bell' | 'trial' | 'wild'
}
type Scene = {
  lines: Line[]
  cursor: number
  choices?: Reply[]
  title: string
  after: (n: number) => void
  marker?: Marker
  last?: string
  painting?: string
  memory?: boolean
}
export type Encounter = {
  run?: StormRun
  pack?: Pack
  pattern?: Pattern
  pulse: number
  trial: 'hunt' | 'boss' | 'guard' | 'wish' | 'practice' | 'raid' | 'tempest' | 'wild'
  goal: number
  remaining: number
  defend: number
  duration: number
  center: Pos
  site: number
  waves: number
  timer: number
}
export const chapterXp = [8, 7, 10, 14, 18, 23, 29, 35]
export const questXp = [13, 19, 33, 48, 67, 91, 120, 147]
const pointOf = (i: number, q: Quest) => {
  const p = location(i, q)
  wall(p, regions[i], 1.35)
  return p
}
const trigger = (m: Marker) => (m.prop === 'none' ? 6.85 : 2.55)
const round = (p: Pos) => ({ x: fmt(p.x), z: fmt(p.z) })
export class Journey {
  scene?: Scene
  encounter?: Encounter
  escort?: Pos
  escortStarted = false
  targetWish = false
  tempest = new Tempest(this)
  path: Pos[] = []
  course?: Marker
  guiding = false
  wasClear = false
  unlocked: number[] = []
  private returning = false
  private called = 0
  private blocked = 0
  private last: Pos = { x: 0, z: 0 }
  roam: Pack[] = []
  constructor(public g: Game) {}
  get roaming() {
    return this.retelling ? [] : this.roam
  }
  engage(m: Pack) {
    if (this.ready && !this.newArt && this.roaming.includes(m)) this.startBattle('wild', m, 12 + this.i * 2, m.site)
  }
  get s() {
    return this.g.save
  }
  get i() {
    return this.g.index
  }
  get book() {
    return books[this.i]
  }
  get active() {
    return this.s.cycle === 0 && frontier(this.s) === this.i
  }
  get retelling() {
    return this.s.cycle === 0 && this.s.retell[this.i] > 0
  }
  get canRetell() {
    return (
      this.ready &&
      this.s.cycle === 0 &&
      !!this.s.clears[this.i] &&
      !this.s.oaths[this.i] &&
      !this.retelling &&
      !this.newArt
    )
  }
  retell() {
    if (!this.canRetell) return false
    this.s.retell[this.i] = 1
    this.g.dirty = true
    this.guide(false)
    return true
  }
  get q(): Quest | undefined {
    if (this.retelling) return letters[this.i][this.s.retell[this.i] - 1]
    return this.active ? this.book.steps[this.s.step] : undefined
  }
  get route() {
    return roads[this.i]
  }
  get ready() {
    return this.g.mode === 'ready' && !this.scene && !this.encounter && !this.g.wild.combat
  }
  get newArt() {
    // A trial or defeat can go straight to settlement without a ready frame.
    // A discovery earned just before starting auto-hunt waits for manual play.
    return !this.scene && !this.g.inCombat && !this.g.autoHunt.active && !this.g.wild?.aftermath
      ? this.unlocked[0]
      : undefined
  }
  get sideOpen() {
    return this.s.cycle === 0 && this.s.wishes[this.i] < 2 && (!this.active || this.s.step > 0)
  }
  get short() {
    return this.q && letters[this.i].includes(this.q) ? '雷笺 · ' + headings[this.i] : chapterLabel(this.i)
  }
  dialogueText(text: string) {
    if (this.g.appearance !== 'jianxian' || !text.includes('弟')) return text
    return text.replaceAll('师姐弟', '师姐妹').replaceAll('师弟', '师妹')
  }
  get read(): Line | undefined {
    const d = this.scene
    const line = d && d.lines[d.cursor]
    if (!line) return
    const text = this.dialogueText(line[1])
    return text === line[1] ? line : [line[0], text]
  }
  get asking() {
    const d = this.scene
    return !!(d?.choices && d.cursor === d.lines.length - 1)
  }
  get safe() {
    return !this.encounter && !this.g.wild.combat
  }
  get practice() {
    return this.encounter?.trial === 'practice'
  }
  get main(): Marker {
    const q = this.q
    if (!q)
      return {
        ...at(this.i, 3, 0, 3.6),
        id: 'practice',
        prop: 'gate',
        action: '挑战秘境',
        label: '试剑石',
        priority: 'main',
      }
    if (this.escort)
      return { ...this.escort, id: 'escort', prop: 'crane', action: '跟随纸鹤', label: '引路纸鹤', priority: 'main' }
    return {
      ...pointOf(this.i, q),
      id: 'main',
      label: q.label,
      action: q.action,
      prop: q.prop,
      face: q.face,
      priority: 'main',
    }
  }
  get side(): Marker {
    return {
      ...at(this.i, 4, 0, -0.5),
      label: this.book.wish.title,
      prop: this.s.wishes[this.i] === 1 ? 'crane' : this.book.wish.prop,
      action: this.s.wishes[this.i] === 1 ? '拾回灯愿' : '寻访灯愿',
      id: 'wish',
      priority: 'wish',
    }
  }
  markers(): Marker[] {
    if (!this.safe || !['ready', 'clear'].includes(this.g.mode)) return []
    if(this.g.voyage?.active)return this.g.voyage.points
    const q = this.q,
      list: Marker[] = []
    if (q?.type === 'bells' && this.s.seals) {
      for (let j = 0; j < 3; j++) {
        const pos = bellOffset[j]
        list.push({
          ...at(this.i, q.at[0], pos.x, pos.z),
          label: q.code![j],
          prop: 'bell',
          action: '敲响「' + q.code![j] + '」',
          priority: 'bell',
          id: 'bell' + j,
        })
      }
    } else list.push(this.main)
    if (this.sideOpen && !this.escort) list.push(this.side)
    list.push(...this.roaming)
    if (this.tempest.open) list.push(this.tempest.altar, this.tempest.gate)
    const town = this.book.steps[0]
    if (!this.escort && (!this.active || this.s.step > 0)) {
      list.push({
        ...location(this.i, town),
        id: 'ally',
        label: town.label,
        prop: 'person',
        face: town.face,
        action: '闲聊',
        priority: 'echo',
      })
    }
    if(this.g.voyage&&(this.g.save.level>=3||this.g.wild.region!==0))list.push(...this.g.voyage.points)
    return list
  }
  get target(): Marker {
    if (this.course) return this.course
    if(this.g.voyage?.active)return this.g.voyage.target??{x:0,z:0,id:'beyond',priority:'main',action:'继续探索',prop:'none',label:this.g.voyage.place}
    if (this.escort)
      return {
        ...at(this.i, 2, 0, 4),
        id: 'escort',
        label: '桥的另一头',
        action: '护送纸鹤',
        prop: 'none',
        priority: 'main',
      }
    if (this.tempest.tracking && this.tempest.open) return this.tempest.target
    if (this.targetWish && this.sideOpen) return this.side
    const bell = this.nextBell
    if (bell) return this.markers().find(m => m.id === bell) ?? this.main
    return this.main
  }
  private get nextBell() {
    const k = this.q?.order?.[this.s.seals - 1]
    return k == null ? undefined : 'bell' + k
  }
  get near() {
    const p = this.g.player
    return this.markers()
      .filter(
        m => (m.prop !== 'none' || (m.id === 'main' && this.q?.auto)) && m.id !== 'escort' && dist(m, p) <= trigger(m)
      )
      .sort((a, b) => dist(a, p) - dist(b, p))[0]
  }
  get instruction() {
    if(this.g.voyage?.active)return this.g.voyage.details
    const e = this.encounter,
      q = this.q
    if (e) {
      if (e.pack) return '清剿游妖　' + Math.min(this.g.kills, e.goal) + '/' + e.goal
      if (this.g.shielded) return '优先击破护阵妖兽'
      if (this.g.boss) return '击败' + this.g.bossData.name
      if (e.pattern && e.defend <= 0) return objective(this.g, e)
      if (e.duration > 0)
        return e.defend > 0
          ? (dist(e.center, this.g.player) <= 4.6 ? '守灯中　' : '回到金圈内　') + Math.ceil(e.defend) + ' 秒'
          : '清除剩余妖兽'
      return (
        (e.trial === 'wish' ? '驱散灯中黑影' : e.trial === 'practice' ? '斩除妖兽' : q?.action || '击退妖兽') +
        '　' +
        Math.min(e.goal, this.g.kills) +
        ' / ' +
        e.goal
      )
    }
    if (this.course) return '前往' + this.course.label
    if (this.escort) return dist(this.escort, this.g.player) > 5 ? '靠近纸鹤，陪它过桥' : '护送纸鹤抵达对岸'
    if (this.tempest.tracking && this.tempest.open)
      return this.tempest.target.action + ' · ' + this.tempest.target.label
    if (this.targetWish && this.sideOpen) return this.side.action + ' · ' + this.book.wish.title
    if (q?.order && this.s.seals)
      return q.order.map((v, j) => (j < this.s.seals - 1 ? '✓' : q.code![v])).join('  →  ')
    return q?.action || '前往试剑石再战首领'
  }
  spawn() {
    this.roam = packs(this.g)
    if (this.retelling) return at(this.i, this.q!.at[0], 0, 5.6)
    if (!this.active) {
      this.targetWish = this.sideOpen
      return at(this.i, this.sideOpen ? 1 : 3, 0, 6)
    }
    const current = this.q!
    if (this.s.step === 0) return at(this.i, 0, 0, 3.4)
    if (current.type === 'outro') return at(this.i, 3, 0, 3.2)
    if (this.s.seals) return at(this.i, current.at[0], 0, 4.8)
    const prev = this.book.steps[this.s.step - 1]
    if (prev.type === 'carry') return at(this.i, 2, 0, 4.6)
    return pointOf(this.i, prev)
  }
  show(
    lines: Line[],
    marker: Marker | undefined,
    after: (n: number) => void = () => {},
    choices?: Reply[],
    title = this.short,
    last?: string,
    painting?: string,
    memory = false
  ) {
    if (!lines.length) return
    this.stop()
    this.g.player.move = false
    this.g.player.dash = 0
    const p = this.g.player
    if (marker) {
      if (dist(marker, p) < 1.18) {
        const offset = along(marker, dist(p, marker) > 0.08 ? angle(marker, p) : 0, 1.35)
        wall(offset, this.g.region)
        p.x = offset.x
        p.z = offset.z
      }
      p.a = angle(p, marker)
    }
    this.scene = { lines, cursor: 0, choices, marker, after, title, last, painting, memory }
  }
  recall() {
    if (!this.s.ending || this.scene || this.encounter || this.g.mode === 'fallen' || this.escort) return
    const ending = books[7].steps.at(-1)!
    this.show(ending.lines, undefined, () => {}, endings, '终章回想 · 不改写结局', undefined, 'map7', true)
  }
  advance(chosen = -1, skip = false) {
    const d = this.scene
    if (!d) return
    if (this.asking) {
      if (chosen < 0 || !d.choices?.[chosen]) return
      if (d.choices === endings && chosen === 2 && wishesDone(this.s) < 4) return
      this.scene = undefined
      const response =
        d.choices === endings
          ? finale(chosen + 1, this.s.choices, this.s.wishes, this.s.oaths)
          : d.choices[chosen].response
      const retry = d.choices[chosen].retry
      this.show(
        response,
        d.marker,
        () => {
          if (retry) {
            d.cursor = 0
            this.scene = d
          } else d.after(chosen + 1)
        },
        undefined,
        d.title,
        retry ? '再想一想' : d.choices === endings ? (d.memory ? '结束回想' : '落卷') : '记下此事',
        d.choices === endings ? 'end' + (chosen + 1) : undefined,
        d.memory
      )
    } else if (d.cursor < d.lines.length - 1) {
      d.cursor = skip ? d.lines.length - 1 : d.cursor + 1
    } else {
      this.scene = undefined
      d.after(0)
    }
  }
  dismissArt() {
    const id = this.unlocked.shift()
    if (!id) return
    const i = this.s.spellbook.indexOf(id)
    this.g.notice(i >= 0 ? castKeys[i] + ' · ' + skills[id].name + ' 已装配' : '按 K 装配新法术')
  }
  interact() {
    const g = this.g,
      q = this.q,
      i = this.i
    if (this.newArt) {
      this.dismissArt()
      return
    }
    if (this.scene) {
      this.advance()
      return
    }
    if (!this.ready) return
    if(g.voyage.active){
      if(g.voyage.run)g.voyage.proceed()
      else if(g.wild.flying){this.stop();g.wild.land()}
      else if(g.voyage.target)this.guide()
      return
    }
    if (g.wild.flying) {
      this.stop()
      g.wild.land()
      return
    }
    const m = this.near
    if (!m) {
      if (!g.drops.length) this.guide()
      else g.collect()
      return
    }
    g.wild.pin = undefined
    if(m.id.startsWith('festival')){g.voyage.festival(+m.id.slice(8));return}
    if(m.id.startsWith('gate'))return
    if (m.id === 'main' && q?.auto) {
      this.targetWish = false
      this.startBattle('hunt', m, q.total!, q.at[0])
      return
    }
    if (m.priority === 'wild') {
      const beast = this.roaming.find(v => v.id === m.id)
      if (beast) this.engage(beast)
      return
    }
    if (m.id === 'tempest' || m.id === 'pact') {
      this.tempest.talk(m)
      return
    }
    this.tempest.tracking = false
    if (m.id === 'ally') {
      const rest: Line[] = [
        [
          m.face!,
          this.active
            ? '要是记不住，翻翻随身的行记。上头有你走过的路。'
            : '你回来了。桥那头还亮着的灯，都是认得你的人。',
        ],
        [
          0,
          this.s.wishes[i] === 2
            ? '我把「' + this.book.wish.gift + '」好好收着了。'
            : '天亮前还有些时间，再去桥上走一走。',
        ],
      ]
      this.show(rest, m)
      return
    }
    if (m.id === 'practice') {
      this.startBattle('practice', m, regions[i].need, 3)
      return
    }
    if (m.id === 'wish') {
      this.targetWish = true
      const w = this.book.wish
      if (this.s.wishes[i] === 1) {
        this.show(
          w.reply,
          m,
          () => {
            this.s.wishes[i] = 2
            this.targetWish = false
            g.save.stones += 70 + i * 18
            g.earnedStones += 70 + i * 18
            g.spawnItem(m, 3, regions[i].relic)
            g.gain(questXp[i] * 2)
            g.fx('level', m, 0x60ffdf, 2)
            g.notice('灯愿 ' + wishesDone(this.s) + ' / 8 · ' + w.gift, 'banner')
            g.dirty = true
          },
          undefined,
          '灯愿 · ' + w.title,
          '收下信物'
        )
      } else
        this.show(
          w.request,
          m,
          () => {
            if (w.options) this.lightWish()
            else this.startBattle('wish', m, 5 + i, 4, w.guard)
          },
          w.options,
          '灯愿 · ' + w.title,
          w.guard ? '点火守灯' : '驱散黑影'
        )
      return
    }
    if (!q) return
    this.targetWish = false
    if (m.id.startsWith('bell')) {
      const n = Number(m.id.slice(4))
      if (n === q.order![this.s.seals - 1]) {
        g.fx('pulse', m, 0xffd375, 2.15)
        g.notice('loot', 'sound')
        this.s.seals++
        if (this.s.seals > q.order!.length) this.complete()
        else g.notice('余音相合 · ' + (this.s.seals - 1) + ' / 3')
      } else {
        this.s.seals = 1
        g.notice('余音散了，从「' + q.code![q.order![0]] + '」重新敲起')
      }
      this.stop()
      g.dirty = true
      return
    }
    this.show(
      readLines(q, i, this.s.oaths),
      m,
      n => {
        switch (q.type) {
          case 'bells':
            this.s.seals = 1
            g.dirty = true
            g.notice('依次敲响铜片 · ' + this.instruction)
            break
          case 'carry':
            this.escort = { x: m.x, z: m.z }
            this.escortStarted = false
            break
          case 'raid':
            this.startBattle('raid', at(i, q.at[0]), q.total!, q.at[0], q.pattern === 'siege' ? 12 + i : 0)
            break
          case 'oath':
            this.s.oaths[i] = n
            g.notice(q.choices![n - 1].note)
            this.complete()
            break
          case 'riddle':
            this.complete()
            break
          case 'boss':
            this.startBattle('boss', m, 0, 3)
            break
          case 'guard':
            this.startBattle('guard', m, 8 + i, q.at[0], q.seconds)
            break
          case 'outro':
            this.finish(n)
            break
          default:
            if (n) {
              this.s.choices[i] = n
              g.refresh()
              g.notice(q.choices![n - 1].note)
            }
            this.complete()
        }
      },
      q.type === 'outro' && i === 7 ? endings : q.choices,
      this.short,
      q.type === 'boss'
        ? '拔剑迎战'
        : q.type === 'outro'
          ? '完成本章'
          : q.type === 'guard'
            ? '点火守阵'
            : q.type === 'carry'
              ? '启程'
              : q.type === 'bells'
                ? '开始解阵'
                : q.type === 'raid'
                  ? '拔剑应战'
                  : '继续赶路',
      q.painting
    )
  }
  complete() {
    this.stop()
    const g = this.g,
      q = this.q
    if (!q) return
    const i = this.i
    this.escort = undefined
    this.tempest.tracking = false
    this.targetWish = false
    const extra = letters[i].includes(q)
    if (this.retelling) {
      this.s.retell[i]++
      if (this.s.retell[i] > letters[i].length) {
        this.s.retell[i] = 0
        g.notice('雷笺 · ' + headings[i] + '　已补完', 'banner')
      }
    } else {
      this.s.step++
      this.s.seals = 0
    }
    const xp =
      i === 0 && q.type === 'oath'
        ? 120
        : extra
          ? Math.ceil(questXp[i] * 0.29)
          : i === 0 && this.s.step === 4
            ? 30
            : questXp[i]
    g.gain(xp)
    g.dirty = true
    g.notice('修为 +' + xp + '　' + (this.q?.action || ''), 'pickup', '#bff5e3')
    if (q.type !== 'boss') g.notice('menu', 'sound')
  }
  finish(n: number) {
    const g = this.g
    this.s.clears[this.i] = 1
    this.s.step = 0
    this.s.seals = 0
    if (this.i === 7) this.s.ending = n
    g.collect()
    g.mode = 'clear'
    this.wasClear = true
    g.notice('victory', 'sound')
    g.dirty = true
  }
  startBattle(trial: Encounter['trial'], center: Pos, goal: number, site: number, duration = 0) {
    const g = this.g
    this.stop()
    g.wild.land()
    g.wild.reset()
    this.encounter = {
      trial,
      pattern: trial === 'raid' ? this.q?.pattern : undefined,
      pulse: 1.16,
      goal,
      remaining: goal,
      duration,
      defend: duration,
      center: { x: center.x, z: center.z },
      site,
      waves: 0,
      timer: 0,
    }
    g.mode = 'fight'
    g.kills = 0
    g.focus = 0
    runeShield(g)
    g.player.invul = 0.8
    g.nextHazard = g.time + 8
    g.boss = false
    g.cleared = -1
    if (trial === 'tempest') this.tempest.begin(this.encounter)
    else this.tempest.tracking = false
    if (trial === 'wild') unleash(g, this.encounter, this.roaming.find(p => p.site === site)!)
    this.waves(0)
  }
  waves(dt: number) {
    const e = this.encounter,
      g = this.g
    if (!e || g.boss || g.cleared >= 0) return
    if (e.pattern) raidPulse(g, e, dt)
    if (e.defend > 0 && dist(g.player, e.center) <= 4.6) {
      e.defend = Math.max(0, e.defend - dt)
      if (e.defend === 0) {
        g.fx('level', e.center, 0xffd676, 2.5)
        g.notice('灯火已稳', 'banner')
      }
    }
    if (!e.remaining && !g.mobs.length && e.defend <= 0) {
      if (e.run) {
        this.tempest.next(e)
        return
      }
      if (e.trial === 'boss' || e.trial === 'practice') {
        g.boss = true
        const spot = at(this.i, 3, 0, -2.5)
        if (dist(g.player, spot) < 3.5) spot.z = 3.2
        g.spawn(0, spot, true)
        g.notice(g.bossData.name + ' · 现世', 'banner')
        g.notice('boss', 'sound')
      } else this.won()
      return
    }
    e.timer -= dt
    if (e.timer > 0 && g.mobs.length > 1) return
    if (!e.remaining) return
    if (e.pattern) {
      raidWave(g, e)
      return
    }
    const first = this.i === 0 && this.s.step === 2 && this.active
    const count = Math.min(
      e.remaining,
      first ? 3 : 5 + Math.floor(this.i * 0.57),
      (first ? 4 : 9 + this.i) - g.mobs.length
    )
    if (count <= 0) return
    e.timer = first ? 6.5 : 5.5
    e.waves++
    for (let j = 0; j < count; j++) {
      const a = ((j + 0.5) * Math.PI * 2) / count + 0.6 * e.waves
      let pos = along(this.route.sites[e.site], a, 4.5 + g.random() * 1.2)
      for (let k = 0; k < 12; k++) {
        wall(pos, g.region, 1)
        if (dist(g.player, pos) >= 3.8 && g.mobs.every(o => dist(o, pos) > 1.2)) break
        pos = along(this.route.sites[e.site], a + k * 0.81, 5)
      }
      const elite = !first && j === 0 && (e.trial === 'wish' || e.waves % 2 === 0)
      g.spawn(this.i * 3 + ((j + e.waves - 1) % 3), pos, false, elite)
    }
    e.remaining -= count
  }
  lightWish() {
    this.s.wishes[this.i] = 1
    this.g.fx('pulse', this.side, 0x65ffcf, 2.1)
    this.g.notice('灯火重燃 · 拾回灯愿', 'banner')
    this.g.notice('loot', 'sound')
    this.g.dirty = true
  }
  won() {
    const e = this.encounter,
      g = this.g
    if (!e) return
    g.shots = []
    // Non-hostile storm animations can finish while the player takes the next step.
    g.zones = g.zones.filter(z => z.kind === 'storm')
    for (const z of g.zones) z.fading = true
    g.mobs = []
    g.player.shield = 0
    g.mode = 'ready'
    g.boss = false
    g.cleared = -1
    if (e.pack) settlePack(g, e)
    this.encounter = undefined
    g.player.hurt = 0
    g.player.slow = 0
    g.player.invul = 0.5
    g.wild.afterTrial()
    if (e.pack) return
    if (e.run) {
      this.tempest.finish(e.run)
      return
    }
    if (e.trial === 'practice') {
      g.collect()
      g.mode = 'clear'
      g.dirty = true
      return
    }
    if (e.trial === 'wish') {
      this.lightWish()
      return
    }
    if (e.trial !== 'boss') this.complete()
  }
  visited(id: number) {
    return !!(this.s.survey[this.i] & (1 << id))
  }
  get discoveries() {
    return this.route.sites.filter(t => this.visited(t.id)).length
  }
  discover(silent = false) {
    const p = this.g.player,
      site = closestSite(this.route, p)
    if (this.visited(site.id) || dist(site, p) > Math.min(site.rx, site.rz) * 0.75) return
    this.s.survey[this.i] |= 1 << site.id
    this.g.dirty = true
    if (!silent) this.g.notice('发现' + site.name + ' · ' + this.discoveries + '/10　按 N 查看')
    if (this.discoveries === this.route.sites.length) {
      this.g.spawnItem(p, 4, this.g.region.relic)
      this.g.fx('level', p, 0xffbe52, 2)
      this.g.notice('踏遍十景 · 天品信物', 'banner')
    }
  }
  destination(id: number): Marker {
    const site = this.route.sites[id],
      bell = this.nextBell
    return (
      this.markers().find(
        m => m.priority !== 'echo' && (m.priority !== 'bell' || m.id === bell) && closestSite(this.route, m).id === id
      ) ?? {
        ...at(this.i, id),
        label: site.name,
        action: '前往' + site.name,
        id: 'site-' + id,
        prop: 'none',
        priority: 'echo',
      }
    )
  }
  travel(id: number, fast = false) {
    const site = this.route.sites[id]
    if (!site || !this.ready || this.newArt || this.escort || this.g.player.dash > 0 || (fast && !this.visited(id)))
      return false
    if (fast) {
      this.stop()
      this.g.wild.land()
      this.g.wild.reset()
      this.g.collect()
      this.g.dirty = true
      const p = this.g.player
      Object.assign(p, at(this.i, id, 0, 2.04), { a: Math.PI, move: false })
      wall(p, this.g.region)
      this.g.fx('level', p, 0x6deae2, 1.35)
      this.g.notice('乘风抵达 · ' + site.name)
      this.g.notice('dash', 'sound')
    } else {
      const dest = this.destination(id)
      this.guide(dest.id === 'wish', dest)
      if (this.guiding) this.course = dest
    }
    return true
  }
  stop() {
    this.g.wild.travel = false
    this.course = undefined
    this.guiding = false
    this.returning = false
    this.path = []
    this.blocked = 0
  }
  guide(wish?: boolean, override?: Marker) {
    if (!this.ready || this.newArt) return
    // A hunting detour borrows the route without changing the player's quest.
    const detour = this.g.autoHunt.active && override?.id === 'field'
    if (!detour) this.g.wild.pin = undefined
    if (!detour && wish !== undefined && !this.escort) {
      this.course = undefined
      this.targetWish = wish && this.sideOpen
      this.tempest.tracking = override?.priority === 'trial'
    }
    const m = override ?? this.target
    if (dist(this.g.player, m) < 1.7 && !this.escort) {
      if (m.high && !this.g.wild.flying && this.g.wild.canRide) this.g.wild.lift()
      this.g.notice(m.prop === 'none' ? '已抵达' : '已抵达 · 按 E 或点交互按钮')
      this.stop()
      return
    }
    this.returning = !!this.escort && dist(this.escort, this.g.player) >= 5.1
    const w = this.g.wild
    w.travel = w.canRide && (m.id === 'field' || w.flying || !w.home)
    if (w.travel && !w.flying) w.lift()
    this.path = w.travel
      ? [{ x: m.x, z: m.z }]
      : routeTo(this.route, this.g.player, this.returning ? this.escort! : m)
    this.guiding = true
    this.last = { x: this.g.player.x, z: this.g.player.z }
    this.blocked = 0
    this.called = 0
  }
  direction(dt: number) {
    if (!this.guiding || !this.ready) return
    const p = this.g.player
    if (this.returning && this.escort && dist(p, this.escort) < 4.7) this.guide()
    while (this.path.length && dist(this.path[0], p) < (this.path.length === 1 ? 1.48 : 0.39)) this.path.shift()
    if (!this.path.length) {
      if (this.g.wild.travel && !this.course?.high) this.g.wild.land()
      if (!this.escort) this.stop()
      return
    }
    if (
      !this.returning &&
      this.escort &&
      dist(p, this.escort) > 3.4 &&
      dist(this.escort, this.path[0]) >= dist(p, this.path[0])
    )
      return
    this.called += dt
    if (this.called > 0.43) {
      this.blocked = dist(p, this.last) < 0.28 ? this.blocked + 1 : 0
      this.last = { x: p.x, z: p.z }
      this.called = 0
      if (this.blocked > 3) {
        this.stop()
        this.g.notice('前路有阻，绕开障碍后可再引路')
        return
      }
    }
    let h = angle(p, this.path[0])
    if (this.g.wild.flying) return { dx: Math.sin(h), dz: Math.cos(h) }
    // Steer around the small solids in front of the player. Farther turns stay on the centerline.
    for (const o of this.route.solids) {
      const x = o.x - p.x,
        z = o.z - p.z,
        a = x * Math.sin(h) + z * Math.cos(h)
      if (a <= 0 || a > Math.min(o.r + 1.65, dist(p, this.path[0]))) continue
      const off = x * Math.cos(h) - z * Math.sin(h)
      if (Math.abs(off) < o.r + 0.53) {
        h -= (off < 0 ? -1 : 1) * Math.min(1.5, Math.atan2(o.r + 0.7 - Math.abs(off), a) + 0.36)
        break
      }
    }
    return { dx: Math.sin(h), dz: Math.cos(h) }
  }
  update(dt: number) {
    if (this.g.wild.flying) return
    this.discover()
    const p = this.g.player,
      q = this.q
    if (this.escort) {
      const crane = this.escort
      const b = this.route.bridges[1],
        to = at(this.i, 2, 0, 4)
      if (dist(p, crane) < 5.3) {
        const aim = this.escortStarted
          ? to
          : { x: b.from.x + b.dx * (b.start - 1), z: b.from.z + b.dz * (b.start - 1) }
        if (dist(aim, crane) < 0.25) {
          if (!this.escortStarted) this.escortStarted = true
          else if (dist(p, to) < 4) {
            this.g.fx('level', crane, 0xffd886, 1.8)
            this.complete()
            return
          }
        }
        const a = angle(crane, aim)
        crane.x += Math.sin(a) * Math.min(dist(aim, crane), 4.1 * dt)
        crane.z += Math.cos(a) * Math.min(dist(aim, crane), 4.1 * dt)
        if (this.escortStarted && dist(to, crane) < 0.35 && dist(p, to) < 4) {
          this.g.fx('level', crane, 0xffd886, 1.8)
          this.complete()
        }
      }
      return
    }
    if (
      q?.auto &&
      this.ready &&
      this.guiding &&
      this.target.id === 'main' &&
      dist(p, this.main) <= trigger(this.main)
    ) {
      this.targetWish = false
      this.startBattle('hunt', this.main, q.total!, q.at[0])
    }
  }
  state() {
    const m = this.target,
      e = this.encounter,
      d = this.scene,
      l = this.read,
      q = this.q
    return {
      chapter: this.short,
      active: this.active,
      step: this.s.step,
      total: this.book.steps.length,
      oaths: this.s.oaths,
      retell: this.s.retell,
      tempest: {
        open: this.tempest.open,
        completed: this.tempest.count,
        tier: this.tempest.tier,
        pact: this.tempest.pact,
        reward: this.tempest.reward,
        round: e?.run?.round,
      },
      task: q?.type ?? 'practice',
      instruction: this.instruction,
      target: { ...round(m), id: m.id, action: m.action, name: m.label },
      guide: this.guiding,
      discovered: this.route.sites.filter(site => this.visited(site.id)).map(site => site.name),
      area: closestSite(this.route, this.g.player).id,
      point: this.near?.id,
      markers: this.markers().map(t => ({ ...round(t), id: t.id, name: t.label })),
      seals: this.s.seals,
      escort: this.escort && round(this.escort),
      battle: e && {
        kind: e.trial,
        pattern: e.pattern,
        site: e.site,
        duration: e.duration,
        remaining: e.remaining,
        defend: fmt(e.defend),
        center: round(e.center),
      },
      newSkill: this.newArt && skills[this.newArt].name,
      unlocked: this.unlocked,
      scene:
        d && l
          ? {
              wish: d.marker?.id === 'wish',
              painting: d.painting,
              memory: !!d.memory,
              speaker: names[l[0]],
              text: l[1],
              page: d.cursor + 1,
              pages: d.lines.length,
              choices: this.asking ? d.choices?.map(r => r.text) : undefined,
            }
          : undefined,
      ending: this.s.ending,
      choices: this.s.choices,
      wishes: this.s.wishes,
      side: this.sideOpen && round(this.side),
    }
  }
}
