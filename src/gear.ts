import { type Pilgrimage, validJourney } from './pilgrimage'
import { relics, validRelic } from './treasures'
import { expedition, habitats, validExpedition, type Expedition } from './habitats'
import { validPact, type Pact } from './mounts'
import { letters } from './letters'
import { sets, spellIds, skills, threshold, slotCount } from './data'
import { books, replyChapters, legacySteps } from './story'
export interface Gear {
  uid: number
  set: number
  slot: number
  quality: number
  level: number
  plus: number
  roll: number
  affix: number
  lock: boolean
  relic?: number
  depth?: number
  rune?: number
}
export interface HeroSave {
  v: 5
  sky?: Pilgrimage
  mount?: Pact
  wild: Expedition
  survey: number[]
  oaths: number[]
  storms: number[]
  retell: number[]
  // Chapter progress is independent of the area currently being revisited.
  step: number
  seals: number
  wishes: number[]
  choices: number[]
  opened: boolean[]
  ending: number
  level: number
  exp: number
  stones: number
  clears: number[]
  stage: number
  cycle: number
  kills: number
  spellbook: number[]
  talents: number[]
  stash: Gear[]
  items: (Gear | null)[]
  next: number
}
export const newSave = (): HeroSave => ({
  v: 5,
  wild: expedition(),
  survey: Array(8).fill(0),
  oaths: Array(8).fill(0),
  storms: Array(8).fill(0),
  retell: Array(8).fill(0),
  step: 0,
  seals: 0,
  wishes: Array(8).fill(0),
  choices: Array(8).fill(0),
  opened: Array(8).fill(false),
  ending: 0,
  level: 1,
  exp: 0,
  stones: 0,
  clears: Array(8).fill(0),
  cycle: 0,
  stage: 0,
  kills: 0,
  spellbook: [],
  talents: Array(skills.length).fill(0),
  stash: [],
  items: [null, null, null, null],
  next: 1,
})
export function parseProgress(raw: string | null): HeroSave | null {
  if (!raw) return null
  const v = JSON.parse(raw) as HeroSave
  if (!v || typeof v !== 'object') return null
  const hasMount = 'mount' in v
  const legacy = (v.v as number) === 2
  const previous = legacy || (v?.v as number) === 3
  const oldPacks = (v?.v as number) === 4
  const int = (a: number, b = 0, e = 999999999) => Number.isSafeInteger(a) && a >= b && a <= e
  const arr = (a: unknown[], count: number) => Array.isArray(a) && a.length === count
  const valid = (g: Gear, i: number) =>
    g &&
    validRelic(g, v) &&
    int(g.slot, 0, 3) &&
    int(g.set, 0, legacy ? 3 : sets.length - 1) &&
    int(g.level, 1, 99) &&
    int(g.quality, 0, 4) &&
    int(g.uid, 1, v.next - 1) &&
    int(g.plus, 0, 10) &&
    int(g.roll, 0, 20) &&
    int(g.affix, 0, 4) &&
    typeof g.lock === 'boolean' &&
    (g.slot === i || i < 0)
  if (
    (!previous && !oldPacks && v.v !== 5) ||
    Object.keys(v).length !== Object.keys(newSave()).length + Number(hasMount) + Number('sky' in v) - (legacy ? 5 : previous ? 1 : 0) ||
    ('sky' in v && !validJourney(v)) ||
    (hasMount && (v.v !== 5 || !validPact(v.mount!, v.level))) ||
    (previous ? 'wild' in v : !validExpedition(v.wild, oldPacks)) ||
    (!legacy &&
      (!arr(v.survey, 8) ||
        !v.survey.every(n => int(n, 0, 1023)) ||
        !arr(v.oaths, 8) ||
        !v.oaths.every(n => int(n, 0, 2)) ||
        !arr(v.retell, 8) ||
        !v.retell.every((n, i) => int(n, 0, letters[i].length)) ||
        !arr(v.storms, 8) ||
        !v.storms.every(n => int(n, 0, 1e9)))) ||
    !int(v.level, 1, 99) ||
    !int(v.exp) ||
    !int(v.stones) ||
    !int(v.next, 1) ||
    !int(v.kills) ||
    !arr(v.clears, 8) ||
    !v.clears.every(n => int(n, 0, 99)) ||
    !int(v.stage, 0, 7) ||
    !int(v.cycle, 0, 98) ||
    !int(v.step, 0, 18) ||
    !int(v.seals, 0, 3) ||
    !int(v.ending, 0, 3) ||
    !arr(v.wishes, 8) ||
    !v.wishes.every(n => int(n, 0, 2)) ||
    !arr(v.choices, 8) ||
    !v.choices.every(n => int(n, 0, 2)) ||
    !arr(v.opened, 8) ||
    !v.opened.every(x => typeof x === 'boolean') ||
    !arr(
      v.spellbook,
      legacy ? Math.min(5, spellIds.filter(id => id < 16 && skills[id].lv <= v.level).length) : slotCount(v.level)
    ) ||
    new Set(v.spellbook).size !== v.spellbook.length ||
    v.spellbook.some(id => !spellIds.includes(id) || (legacy && id >= 16)) ||
    !arr(v.talents, legacy ? 16 : skills.length) ||
    !v.talents.every(n => int(n, 0, 5)) ||
    !arr(v.items, 4) ||
    v.items.some((g, i) => g !== null && !valid(g, i)) ||
    !Array.isArray(v.stash) ||
    v.stash.some(g => !valid(g, -1))
  )
    return null
  // A partial save must not open a locked area or replace the original data.
  if (v.clears.some((n, i) => n > (i ? v.clears[i - 1] : v.clears[7] + 1))) return null
  if (v.stage === 0 ? v.clears[7] < v.cycle : v.clears[v.stage - 1] <= v.cycle) return null
  const ch = frontier(v)
  if (ch < 8) {
    const q = legacy ? legacySteps[ch][v.step] : books[ch].steps[v.step]
    if (legacy && q) v.step = books[ch].steps.indexOf(q)
    if (!q || v.ending || (v.seals > 0 && (!q.order || v.seals > q.order.length))) return null
  } else if (v.step || v.seals || !v.ending || (v.ending === 3 && wishesDone(v) < 4)) return null
  for (let i = 0; i < 8; i++) {
    if (i > ch && (v.wishes[i] || v.opened[i] || (!legacy && (v.survey[i] || v.oaths[i] || v.storms[i])))) return null
    if (
      !legacy &&
      v.retell[i] &&
      (i >= ch || v.retell[i] > letters[i].findIndex(q => q.type === 'oath') + 1 !== !!v.oaths[i])
    )
      return null
    const answered =
      replyChapters.includes(i) && (i < ch || (ch === i && v.step > books[i].steps.findIndex(t => t.choices)))
    if (answered !== !!v.choices[i]) return null
  }
  const ids = new Set<number>()
  for (const gear of [...v.items, ...v.stash]) {
    if (!gear) continue
    if (ids.has(gear.uid)) return null
    ids.add(gear.uid)
  }
  if (v.spellbook.some(id => skills[id].lv > v.level) || points(v) < 0) return null
  if (v.talents.some((n, id) => n > 0 && (!spellIds.includes(id) || skills[id].lv > v.level))) return null
  if (v.level === 99 ? v.exp !== 0 : v.exp >= threshold(v.level)) return null
  if (previous) v.wild = expedition()
  if (oldPacks) {
    // A previously cleared pack stays empty for the rest of its timer. Partial
    // clears retain exactly the defeated original slots, including the chief.
    for (const row of v.wild.cooling) {
      const h = habitats[row[0]]
      if (row[1] === (1 << h.core) - 1) row[1] = (1 << h.size) - 1
    }
  }
  v.v = 5
  if (legacy) {
    v.survey = Array(8).fill(0)
    v.oaths = Array(8).fill(0)
    v.storms = Array(8).fill(0)
    v.retell = Array(8).fill(0)
    v.talents.push(...Array(skills.length - 16).fill(0))
    if (v.spellbook.length < slotCount(v.level)) v.spellbook.push(16)
  }
  return v
}
export const frontier = (s: HeroSave) => s.clears.filter(n => n > 0).length
export const wishesDone = (s: HeroSave) => s.wishes.filter(n => n === 2).length
export const gearName = (g: Gear) => sets[g.set].name + '·' + (g.relic===undefined?sets[g.set].gear[g.slot]:relics[g.relic].name) + (g.plus ? ' +' + g.plus : '')
export const value = (g: Gear) =>
  Math.round((7 + g.level * 2.05) * (1 + g.quality * 0.25 + g.roll * 0.01) * (1 + g.plus * 0.105) * (1+(g.depth??0)*0.065))
export const price = (g: Gear) => Math.round((1 + g.level * 0.16) * (g.quality + 1) * 10 + g.plus * 12)
export const cost = (g: Gear) => (g.plus + 1) * (15 + g.quality * 4)
export const points = (save: HeroSave) => save.level - 1 - save.talents.reduce((s, v) => s + v, 0)
export const affixes = ['锋锐', '长生', '轻灵', '破军', '回元']
export function attrs(g: Gear) {
  const v = value(g)
  const st = { atk: 0, life: 0, def: 0, crit: 0, mp: 0, haste: 0 }
  if (g.slot === 0) st.atk = v
  if (g.slot === 1) {
    st.life = v * 5
    st.def = Math.ceil(v * 0.47)
  }
  if (g.slot === 2) {
    st.atk = Math.round(v * 0.53)
    st.crit = Math.round(v * 0.15)
  }
  if (g.slot === 3) {
    st.life = v * 3
    st.mp = Math.round(v * 0.61)
  }
  if (g.quality > 0) {
    const n = g.quality
    if (g.affix === 0) st.atk += Math.ceil(v * 0.12 + n)
    if (g.affix === 1) st.life += Math.ceil(v * 1.7 + n * 2)
    if (g.affix === 2) st.haste += n * 2
    if (g.affix === 3) st.crit += n + 1
    if (g.affix === 4) st.mp += n * 6
  }
  return st
}
export const attrText = { atk: '攻击', life: '气血', def: '防御', crit: '暴击', mp: '灵力', haste: '冷却缩减' }
export type Attr = keyof typeof attrText
export const describe = (g: Gear) =>
  Object.entries(attrs(g))
    .filter(([, v]) => v)
    .map(([k, v]) => attrText[k as Attr] + ' +' + v + (['crit', 'haste'].includes(k) ? '%' : ''))
    .join('　')
export function stats(items: (Gear | null)[], level: number, choices: number[] = []) {
  const n = level - 1
  let atk = 26 + 4 * n,
    life = 268 + 31 * n,
    def = 4 + n * 1.5,
    mp = 115 + n,
    crit = 8,
    speed = 0,
    regen = 9
  const count: number[] = Array(sets.length).fill(0)
  for (const g of items) {
    if (!g) continue
    const s = attrs(g)
    atk += s.atk
    life += s.life
    def += s.def
    crit += s.crit
    mp += s.mp
    speed += s.haste
    count[g.set]++
  }
  if (count[0] >= 2) regen += 5
  if (count[0] === 4) speed += 25
  if (count[1] >= 2) life = Math.round(life * 1.18)
  if (count[2] >= 2) crit += 12
  if (count[3] >= 2) atk = Math.round(atk * 1.15)
  if (choices[0] === 1) atk = Math.round(atk * 1.06)
  if (choices[0] === 2) life = Math.round(life * 1.12)
  if (choices[3] === 1) crit += 8
  if (choices[3] === 2) regen += 4
  if (choices[6] === 1) speed += 8
  if (choices[6] === 2) def += 15
  crit = Math.min(75, crit)
  const cd = Math.max(0.45, 1 - speed / 100)
  const power = Math.round(
    atk * (5 + crit * 0.067) + life * 0.3 + mp * 0.36 + def * 2 + speed * 3 + count.filter(v => v === 4).length * 90
  )
  return { atk, life, def, crit, mp, regen, cd, power, count }
}
export class Gearbox {
  stats: ReturnType<typeof stats>
  constructor(public save: HeroSave) {
    this.stats = stats(save.items, save.level, save.choices)
  }
  refresh() {
    this.stats = stats(this.save.items, this.save.level, this.save.choices)
  }
  compare(g: Gear) {
    const next = this.save.items.slice()
    next[g.slot] = g
    return stats(next, this.save.level, this.save.choices).power - this.stats.power
  }
  equip(uid: number) {
    const s = this.save,
      i = s.stash.findIndex(t => t.uid === uid)
    if (i < 0) return false
    const g = s.stash[i],
      old = s.items[g.slot]
    if (old) s.stash.splice(i, 1, old)
    else s.stash.splice(i, 1)
    s.items[g.slot] = g
    this.refresh()
    return true
  }
  bestGain() {
    // Equip on separate slot lists so preview and actual set bonuses agree.
    if (!this.save.stash.length) return 0
    const copy = new Gearbox({ ...this.save, items: this.save.items.slice(), stash: this.save.stash.slice() })
    copy.best()
    return copy.stats.power - this.stats.power
  }
  best() {
    const s = this.save
    // Two passes account for two-piece bonuses after filling an empty slot.
    let changes = 0
    for (let pass = 0; pass < 2; pass++)
      for (let slot = 0; slot < 4; slot++) {
        let top = 0,
          best: Gear | undefined
        for (const g of s.stash)
          if (g.slot === slot) {
            const delta = this.compare(g)
            if (delta > top) {
              best = g
              top = delta
            }
          }
        if (best) {
          this.equip(best.uid)
          changes++
        }
      }
    return changes
  }
  refine(g: Gear) {
    if (g.plus >= 10 || this.save.stones < cost(g)) return false
    this.save.stones -= cost(g)
    g.plus++
    this.refresh()
    return true
  }
  salvage(uids: number[]) {
    const ids = new Set(uids)
    let stones = 0
    this.save.stash = this.save.stash.filter(g => {
      if (!ids.has(g.uid) || g.lock) return true
      stones += price(g)
      return false
    })
    this.save.stones += stones
    return stones
  }
}
