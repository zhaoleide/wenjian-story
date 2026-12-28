import { test } from 'node:test'
import assert from 'node:assert/strict'
import { Game, celestial, domains, idle, markersByDomain, realmOf, nearbyNests } from './logic.mjs'
import { advanced, snapshot, tactic } from './pilgrim.mjs'

function start(zone, point) {
  const s = advanced()
  const realm = realmOf(zone)
  s.sky.realm = realm
  s.sky.stops[realm - 1] = [point.x, point.z, false]
  const g = new Game(s, 819 + zone)
  g.step(1 / 60, idle())
  assert.equal(g.voyage.zone, zone)
  return g
}
for (const [zone, domain] of domains.entries()) {
  test(domain.name + ' · 妖寨与巡逻怪可遇，群战清场后计时，重载不重复领取或提前刷新', () => {
    const seen = new Set()
    const points = markersByDomain[zone].filter(p => p.kind === 'den')
    assert.equal(points.length, 3)
    for (const q of points) {
      const g = start(zone, q)
      const den = nearbyNests(realmOf(zone), q, 3).find(n => n.den?.id === q.id)
      assert(den)
      const group = g.mobs.filter(e => e.away.patrol.id === den.id)
      assert.equal(group.length, 30)
      assert(group.some(e => e.elite))
      for (const e of group) if (!e.elite) seen.add(e.species.name)
    }
    const outposts = nearbyNests(realmOf(zone), markersByDomain[zone][0], 86)
    for (const camp of outposts.filter(n => !n.den && n.zone === zone).slice(0, 8)) {
      const g = start(zone, camp)
      for (const e of g.mobs) if (!e.elite && e.away.patrol.zone === zone) seen.add(e.species.name)
    }
    assert.deepEqual(seen, new Set(celestial[zone].map(s => s.name)))
    const den = points[0],
      g = start(zone, den)
    for (let i = 0; i < 199; i++) g.step(1 / 60, idle())
    assert(g.inCombat)
    assert(g.mobs.filter(e => e.away.active).length >= 30)
    for (let i = 0; i < 3000 && g.inCombat && g.mode !== 'fallen'; i++) tactic(g, i)
    assert.equal(g.mode, 'ready')
    assert(!g.inCombat)
    const end = snapshot(g)
    assert.equal(end.sky.marks[den.id], 1)
    const id = nearbyNests(realmOf(zone), den, 3).find(n => n.den?.id === den.id).id
    const [, bits, left] = end.sky.cool.find(r => r[0] === id)
    assert.equal(bits, 0x3fffffff)
    assert(left > 0 && left <= 82)
    const back = new Game(end, 20)
    back.step(1 / 60, idle())
    assert(!back.mobs.some(e => e.away.patrol.id === id))
    assert.equal(back.save.sky.marks[den.id], 1)
    const before = snapshot(back)
    assert(back.voyage.travel(0))
    assert(back.voyage.travel(realmOf(zone)))
    back.step(1 / 60, idle())
    assert(!back.mobs.some(e => e.away.patrol.id === id))
    assert.equal(snapshot(back).stash.length, before.stash.length)
    back.time += left + 0.5
    back.step(1 / 60, idle())
    assert.equal(back.mobs.filter(e => e.away.patrol.id === id).length, 30)
    assert.equal(snapshot(back).sky.marks[den.id], 1)
  })
}
