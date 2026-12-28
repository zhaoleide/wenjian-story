import { along, angle, TAU, type Pos } from './common'
import { at } from './route'
import { heralds, sets, eraLevels } from './data'
import type { Encounter, Journey, Marker } from './journey'
import type { Pattern } from './letters'
import type { Reply } from './story'

export const pacts: Reply[] = [
  { text: '逐电', note: '雷法冷却缩短 30%', response: [[11, '你只管放雷，剩下的灵力我替你接续。']] },
  { text: '破军', note: '普攻伤害翻倍，普攻回灵翻倍', response: [[11, '我替你系紧护腕。趁它们没站稳，出剑！']] },
  { text: '长生', note: '每击败五敌，回复 16% 气血', response: [[11, '这条青绳会把阵里散掉的生机，送回你身上。']] },
]
const mods: Pattern[] = ['storm', 'twins', 'pillars', 'rush', 'siege']
const titles: Record<Pattern, string> = { storm: '引雷', twins: '双生', pillars: '破桩', rush: '百妖', siege: '镇守' }
export interface StormRun {
  tier: number
  level: number
  round: number
  order: Pattern[]
  award: number
  blessing: number
  started: number
  bossIn: number
  volleys: number
}

// Only records and loot survive travel. A contract lasts for the current visit to this chapter.
export class Tempest {
  pact = 0
  tracking = false
  constructor(public j: Journey) {}
  get open() {
    return this.j.s.level >= 3 && !this.j.escort
  }
  get count() {
    return this.j.s.storms[this.j.i]
  }
  get tier() {
    return Math.min(this.count + 1, 9)
  }
  get order() {
    const i = this.j.i + this.count + this.j.s.cycle
    return [mods[i % 5], mods[(i + 2 + (this.count % 3)) % 5]]
  }
  get forecast() {
    return this.order.map(v => titles[v]).join(' · ') + ' · ' + heralds[this.j.i].name
  }
  get slot() {
    return (this.j.i + this.count) % 4
  }
  get reward() {
    return '震泽·' + sets[4].gear[this.slot]
  }
  get title() {
    return '风雷试炼 · ' + this.tier + ' 重'
  }
  get pactName() {
    return pacts[this.pact - 1]?.text ?? '未立契'
  }
  get altar(): Marker {
    return {
      ...at(this.j.i, 8),
      prop: 'bell',
      label: '风雷台',
      id: 'pact',
      priority: 'trial',
      action: this.pact ? '更换雷契' : '选择雷契',
    }
  }
  get gate(): Marker {
    return {
      ...at(this.j.i, 9),
      prop: 'gate',
      label: '风雷试炼',
      id: 'tempest',
      priority: 'trial',
      action: this.pact ? '挑战雷阵' : '查看雷阵',
    }
  }
  get target() {
    return this.pact ? this.gate : this.altar
  }
  guide() {
    if (!this.open || !this.j.ready || this.j.newArt) return
    this.j.guide(false, this.target)
  }
  talk(m: Marker) {
    const j = this.j
    if (!this.open || !j.ready) return
    this.tracking = true
    j.targetWish = false
    if (m.id === 'pact') {
      j.show(
        [
          [11, '两关雷阵，一位守阵妖将。选道雷契吧，走遍九域回来，契也还在。'],
          [
            11,
            '去' +
              j.route.sites[9].name +
              '破阵可得「' +
              this.reward +
              '」。换章、换重天、力竭重来或读档后，记得再来立契。',
          ],
        ],
        m,
        n => {
          this.pact = n
          this.guide()
        },
        pacts,
        this.title
      )
    } else if (!this.pact) {
      j.show(
        [[8, '雷阵未启。到' + j.route.sites[8].name + '敲响铜铃，先选一道雷契。']],
        m,
        () => this.guide(),
        undefined,
        this.title,
        '让纸鹤带路'
      )
    } else {
      j.show(
        [
          [8, this.forecast + '。雷契「' + this.pactName + '」已生效。'],
          [8, '难度随修为与通关次数提高，九重封顶。此战必得「' + this.reward + '」。'],
        ],
        m,
        () => j.startBattle('tempest', at(j.i, 9), 0, 9),
        undefined,
        this.title,
        '开启试炼'
      )
    }
  }
  begin(e: Encounter) {
    const j = this.j
    const level = Math.max(j.s.level, j.g.region.level + j.s.cycle * eraLevels)
    e.run = {
      tier: this.tier,
      round: 0,
      level,
      order: this.order,
      award: this.slot,
      blessing: this.pact,
      started: j.g.time,
      bossIn: 0,
      volleys: 0,
    }
    this.next(e)
  }
  next(e: Encounter) {
    const run = e.run!,
      j = this.j,
      g = j.g
    run.round++
    if (run.round === 3) {
      e.pattern = undefined
      e.duration = e.defend = 0
      g.boss = true
      const boss = g.spawn(0, at(j.i, e.site, 0, g.player.z < e.center.z ? 4.5 : -4.5), true)
      boss.hp = boss.max = Math.round((2600 + run.level * 548 + run.level * run.level * 15) * (1 + run.tier * 0.19))
      g.notice('守阵妖将 · ' + boss.species.name, 'banner')
      g.notice('boss', 'sound')
      run.bossIn = g.time + 3.4
      return
    }
    e.pattern = run.order[run.round - 1]
    e.remaining = 11 + run.round * 3 + Math.min(6, Math.floor(run.level * 0.36)) + run.tier
    e.goal = g.kills + e.remaining
    e.duration = e.defend = e.pattern === 'siege' ? 10 + run.tier : 0
    e.timer = e.waves = 0
    e.pulse = 1.59
    if (run.round === 2) g.player.mp = Math.min(g.stat.mp, g.player.mp + 32)
    g.notice((run.round === 1 ? '初阵' : '再阵') + ' · ' + titles[e.pattern], 'banner')
  }
  // Lock the hazard positions on the warning frame. Stepping out of the lane always works.
  bossPulse(run: StormRun) {
    const g = this.j.g,
      p = g.player
    if (g.time <= run.bossIn || !g.bossAlive) return
    const n = 3 + Math.floor(run.tier / 3)
    const aim = angle(g.bossAlive, p)
    const strike = (where: Pos, r: number, delay: number) =>
      g.zone('hazard', where, r, delay, 1.26 + 0.095 * run.tier, 0x8157ff, { element: 'thunder' })
    const volley = run.volleys++
    if (run.tier >= 7 && volley % 3 === 0) {
      // Leave an opening in a closing circle. A dash through the rim is another way out.
      const gate = (volley + this.j.i) % 8
      strike(p, 2.94, 1.52)
      for (let i = 0; i < 8; i++) if (i !== gate) strike(along(p, aim + (i * TAU) / 8, 4.27), 1.86, 1.46)
      g.notice('合围 · 从缺口冲出或闪避')
    } else if (run.tier >= 4 && volley % 2 === 0) {
      for (let i = -3; i <= 3; i++) strike(along(p, aim, i * 2.33), 1.82, 1.12 + Math.abs(i) * 0.12)
      g.notice('雷矛 · 向两侧避让')
    } else {
      strike(p, 1.86, 1.54)
      for (let k = 1; k < n; k++) strike(along(p, g.time + (k * TAU) / (n - 1), 4.25), 1.86, 1.54 + 0.13 * k)
    }
    run.bossIn = g.time + 6 - run.tier * 0.23
  }
  grant(run: StormRun) {
    const j = this.j,
      g = j.g
    g.spawnItem(g.player, run.tier >= 3 ? 4 : 3, 4, run.award)
    j.s.storms[j.i] = Math.min(1e9, j.s.storms[j.i] + 1)
    g.dirty = true
  }
  finish(run: StormRun) {
    const j = this.j,
      g = j.g
    this.tracking = false
    g.collect()
    j.show(
      [
        [
          11,
          '第' +
            run.tier +
            '重已破！你选了「' +
            this.pactName +
            '」，用时' +
            Math.ceil(g.time - run.started) +
            '秒，斩妖' +
            g.kills +
            '。',
        ],
        [11, '「震泽·' + sets[4].gear[run.award] + '」已经放进行囊。两件增强雷印，四件只需两层就能引爆。'],
        [8, '再战可得「' + this.reward + '」。靠近阵门再战，或从行记前往雷阵。回风雷台可换契。'],
      ],
      this.gate,
      () => {},
      undefined,
      '风雷试炼 · 破阵',
      '收下战利品'
    )
  }
}
