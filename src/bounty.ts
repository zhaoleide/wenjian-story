import { along, type Pos } from './common'
import { at } from './route'
import { mobs, sets, slotNames } from './data'
import type { Marker, Encounter } from './journey'
import type { Game } from './sim'

export interface Pack extends Marker {
  priority: 'wild'
  site: number
  slot: number
  captain: number
  reward: string
}

// The scouts seen on a return visit become live, hittable enemies in those exact positions.
export function packs(g: Game): Pack[] {
  if (!g.save.clears[g.index]) return []
  return [1, 2, 5, 7].map((site, slot) => {
    const captain = g.index * 3 + ((slot + g.save.cycle) % 3)
    const set = sets[g.region.relic]
    return {
      ...at(g.index, site),
      site,
      slot,
      captain,
      prop: 'beast',
      id: 'wild-' + site,
      priority: 'wild',
      action: '讨伐' + mobs[captain].name,
      label: '游猎 · ' + slotNames[slot],
      reward: set.name + '·' + set.gear[slot],
    }
  })
}
export function scout(m: Pack, k: number, t: number): { id: number; p: Pos; a: number } {
  const a = m.slot * 0.78 + t * 0.5 + Math.PI * (k - 1)
  const id = m.captain - (m.captain % 3) + ((m.captain + k) % 3)
  return { id, p: k ? along(m, a, 3.67) : m, a: a + Math.PI / 2 }
}
export function unleash(g: Game, e: Encounter, m: Pack) {
  e.pack = m
  for (let k = 0; k < 3; k++) {
    const { id, p } = scout(m, k, g.time)
    const beast = g.spawn(id, p, false, !k, true)
    if (!k) beast.hp = beast.max = Math.round(beast.max * 1.72)
    e.remaining--
  }
  // The patrol calls reinforcements before the second wave.
  e.timer = 1.34
  g.notice(m.action + ' · ' + m.reward, 'banner')
}
export function settlePack(g: Game, e: Encounter) {
  const m = e.pack!
  g.journey.roam = g.journey.roam.filter(v => v !== m)
  g.collect()
  g.spawnItem(g.player, g.journey.roam.length ? 3 : 4, g.region.relic, m.slot)
  g.notice(g.journey.roam.length ? '游猎得宝 · ' + m.reward : '四方已靖 · 天品 ' + m.reward, 'banner')
  g.collect()
  g.dirty = true
}
