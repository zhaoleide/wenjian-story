import type { Gear } from './gear'
import { relics } from './treasures'
import { weaponHue } from './data'

// Level sets the silhouette. The secondary colour belongs to the actual set.
// The first journey spans item levels 1–22, so most changes happen before the first ending.
export const stages = [
  { level: 1, name: '银霜', glow: 0xa7dfef, silk: 0xd6ebed, ink: 0x28516a, edge: 0xd1e5f4 },
  { level: 3, name: '碧波', glow: 0x18ffc0, silk: 0x5fd7ae, ink: 0x06474b, edge: 0xc2fff1 },
  { level: 6, name: '流冰', glow: 0x2abcff, silk: 0x87dafa, ink: 0x152f84, edge: 0xe6faff },
  { level: 10, name: '星罗', glow: 0xc748ff, silk: 0xb895ff, ink: 0x361256, edge: 0xffbbfe },
  { level: 15, name: '丹霞', glow: 0xff5021, silk: 0xeb4340, ink: 0x530d2f, edge: 0xffdc6b },
  { level: 20, name: '金乌', glow: 0xffb521, silk: 0xfff2cf, ink: 0x392042, edge: 0xfff6a5 },
  { level: 35, name: '天雷', glow: 0x448bff, silk: 0x7899ff, ink: 0x101840, edge: 0x60fff4 },
  { level: 55, name: '绯月', glow: 0xff2274, silk: 0xff99a5, ink: 0x370a2c, edge: 0xffcf70 },
  { level: 75, name: '极光', glow: 0x27f7d8, silk: 0x78ffff, ink: 0x411b8a, edge: 0xffa5fe },
  { level: 95, name: '日冕', glow: 0xffad19, silk: 0xfff6e5, ink: 0x741334, edge: 0xfff8bb },
] as const

export function stageOf(level: number) {
  let index = 0
  while (index + 1 < stages.length && level >= stages[index + 1].level) index++
  return index
}

export type Ornament = Pick<Gear, 'set' | 'slot' | 'level' | 'quality' | 'plus' | 'relic' | 'rune' | 'depth'>
export const designKey = (item?: Ornament | null) =>
  item ? ((item.set * 100 + item.level) * 5 + item.quality) * 11 + item.plus + 30000*((item.relic??-1)+1+33*((item.rune??-1)+1)+33*33*(item.depth??0)) : -1

export function finish(g: Ornament) {
  const tier = stageOf(g.level)
  const style = stages[tier]
  const progress = (g.level - style.level) / ((stages[tier + 1]?.level ?? 100) - style.level)
  const craft = g.quality / 4,
    temper = g.plus / 10
  // Keep increasing between milestones. Reduce the growth in size in later journeys.
  const rank = tier + progress
  const scale = Math.min(rank, 5) + Math.max(0, rank - 5) * 0.32
  const n=g.rune??g.relic
  const depth = scale + 1.34 * craft + 1.08 * temper + (g.relic===undefined?0:.68+.28*(g.depth??0))
  const gem=n===2?0x30ceff:n===undefined ? weaponHue(g.set) : relics[n].hue
  const trim = [0x93afc0, 0xbbdef3, 0xe7b56c, 0xffcd6a, 0xffe297][g.quality]
  const shine = 0.22 + scale * 0.076 + craft * 0.28 + temper * 0.25
  return { ...style, ...g, tier, rank, depth, scale, trim, gem, shine, seal:n,
    ...(n===2?{ink:0x172396,glow:0x604dff,edge:0xacffff}:n!==undefined?{glow:gem}:{}) }
}
export type Finish = ReturnType<typeof finish>
export function displayGear(items: (Ornament | null)[]) {
  return items.map(
    g => g && { level: g.level, quality: g.quality, plus: g.plus, set: g.set, stage: stages[stageOf(g.level)].name }
  )
}
