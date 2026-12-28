import { along, dist, TAU } from './common'
import type { Encounter } from './journey'
import type { Game, Enemy } from './sim'
import { wall } from './bounds'
import { heralds, mobs, type Species } from './data'

export function runeShield(g: Game, zone = g.index) {
  if (g.save.oaths[zone] !== 2 || g.zones.some(z => z.kind === 'shield')) return
  g.player.shield = Math.round(g.stat.life * 0.19)
  g.fx('pulse', g.player, 0x67f4df, 1.65)
}

export function linked(g: Game, e: Enemy) {
  return e.twin && g.mobs.find(m => m !== e && m.twin && m.hp > 0 && dist(m, e) < 5.1)
}

export function objective(g: Game, b: Encounter) {
  const count = '　' + Math.min(g.kills, b.goal) + '/' + b.goal
  if (b.pattern === 'pillars') {
    const left = g.mobs.filter(e => e.pillar && e.hp > 0).length
    if (left) return '摧毁雷印阵眼　' + left + ' 枚'
  }
  if (b.pattern === 'twins' && g.mobs.some(e => linked(g, e))) return '分开双影破减伤' + count
  if (b.pattern === 'storm') return '引雷击妖，避红圈' + count
  return (b.run ? '击退雷阵妖群' : (g.journey.q?.action ?? '扫清妖群')) + count
}

export function raidPulse(g: Game, b: Encounter, dt: number) {
  if ((b.pulse -= dt) > 0 || !g.mobs.length) return
  const p = g.player
  if (b.pattern === 'pillars') {
    const count = g.mobs.filter(e => e.pillar && e.hp > 0).length
    for (let i = 0; i < count; i++)
      g.zone('hazard', i === 0 ? p : along(p, g.time + i * 2.41, 3.92), 1.67, 1.54 + i * 0.22, 1.23, 0x925fff, {
        element: 'thunder',
      })
    b.pulse = 3.63
  }
  if (b.pattern === 'storm') {
    g.zone('hazard', p, 2.36, 1.19, 1.31, 0x8f64ff, { element: 'thunder', wild: true })
    const n = g.target(null, 12)
    if (n && dist(n, p) > 2) g.zone('hazard', n, 2.1, 1.59, 1.12, 0x8f64ff, { element: 'thunder', wild: true })
    b.pulse = 2.78
  }
}

export function raidWave(g: Game, b: Encounter) {
  const first = b.waves === 0
  const count = Math.min(
    b.remaining,
    b.pattern === 'rush' ? 9 + g.index : 7 + Math.floor(g.index * 0.7),
    16 - g.mobs.length
  )
  if (count <= 0) return
  b.waves++
  b.timer = b.pattern === 'rush' ? 3.43 : 5.13
  const site = g.journey.route.sites[b.site]
  for (let j = 0; j < count; j++) {
    const pillar = first && b.pattern === 'pillars' && j < 3
    const twin = first && b.pattern === 'twins' && j < 2
    const a = pillar
      ? (j * TAU) / 3 + Math.PI
      : twin
        ? Math.PI + (j ? -0.36 : 0.36)
        : b.pattern === 'rush'
          ? b.waves * 2.4 + j * 0.28
          : ((j + 0.5) * TAU) / count + b.waves * 0.8
    const d = pillar ? 5.12 : twin ? 4.7 : b.pattern === 'rush' ? 7.35 + (j % 2) * 1.08 : 5.35 + g.random() * 2.61
    let pos = along(site, a, d)
    for (let n = 1; n < 13 && !pillar && !twin; n++) {
      wall(pos, g.region, 1.24)
      if (dist(pos, g.player) > 3.52 && g.mobs.every(e => dist(e, pos) > 1.19)) break
      pos = along(site, a + n * 0.69, 5.42 + g.random() * 2.35)
    }
    const named = !b.run && b.remaining === count && j === count - 1
    const id = g.index * 3 + ((j + b.waves - 1) % 3)
    let spec: Species | undefined = named ? heralds[g.index] : undefined
    if (pillar)
      spec = { ...mobs[1], name: '雷印阵眼', color: 0x4d2377, rune: 0xc780ff, speed: 0, size: 1.23, life: 1.11 }
    if (twin) spec = { ...mobs[id], name: j ? '回声 · 影' : '回声 · 形', life: 1.4 }
    const elite = named || pillar || twin || (b.waves > 1 && j === 0)
    const e = g.spawn(id, pos, false, elite, false, spec)
    const scale = b.run ? (elite ? 1.18 : 1) * (1 + b.run.tier * 0.103) : named ? 2.08 : elite ? 1.53 : 1.29
    e.hp = e.max = Math.round(e.max * scale)
    e.pillar = pillar
    e.twin = twin
    if (named) g.notice('拦路妖将 · ' + e.species.name)
  }
  b.remaining -= count
}
