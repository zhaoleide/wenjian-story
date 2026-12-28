import { clamp, dist } from './common'
import { eraLevels } from './data'
import { lands, villages, type Place } from './land'
import { firstDeepPack, habitats, type Habitat } from './habitats'
import type { Game } from './sim'

export function gate(h: Habitat) {
  return !h.site && h.id < firstDeepPack
}

export function gateName(h: Habitat) {
  const town = villages[h.zone]
  const dx = h.x - town.x,
    dz = h.z - town.z
  const side = Math.abs(dx) > Math.abs(dz) ? (dx > 0 ? '东' : '西') : dz > 0 ? '南' : '北'
  return town.name + side + '门'
}

// The same patrol keeps its level when the hero returns in stronger equipment.
export function huntLevel(zone: number, cycle: number, h?: Habitat) {
  const base = lands[zone].level + cycle * eraLevels
  const site = h?.site
  const extra =
    site?.kind === 'lord' ? 6 : site?.kind === 'den' ? 2 + site.slot : h && !gate(h) ? (h.core >= 6 ? 2 : 1) : 0
  return clamp(base + extra, 1, 99)
}

// Only used to guide the player. Combat uses actual attack, armour and skill ranks.
export function suggested(level: number, site?: Place) {
  const extra = site?.kind === 'lord' ? 220 : site?.kind === 'den' ? 100 : 0
  return 270 + 100 * (level - 1) + extra
}

export function recommend(g: Game, after?: Habitat) {
  const w = g.wild,
    p = w.position
  const options: { target: Habitat; score: number }[] = []
  // The named hunts and town patrols are a short, stable prefix of the world.
  for (let i = 0; i < firstDeepPack; i++) {
    const h = habitats[i]
    if (w.cleared(h)) continue
    const level = huntLevel(h.zone, g.save.cycle, h)
    const goal = suggested(level, h.site)
    if (level > g.save.level || goal > g.stat.power) continue
    // Once equipped, prefer an unclaimed prize close to our strength.
    const fresh = h.site && !w.visits[h.site.id] ? 140 : 0
    const score = goal + fresh - dist(p, h) * 0.14
    options.push({ target: h, score })
  }
  options.sort((a, b) => b.score - a.score)
  const i = after ? options.findIndex(o => o.target === after) + 1 : 0
  return (options[i] ?? options[0])?.target
}
