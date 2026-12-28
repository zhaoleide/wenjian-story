import test from 'node:test'
import assert from 'node:assert/strict'
import { Game, Drill, skills, idle, markersByDomain, otherHeight } from './logic.mjs'
import { advanced, snapshot } from './pilgrim.mjs'
import { graphics } from './graphics.mjs'

const tick = (g, frames = 1) => {
  for (let i = 0; i < frames; i++) g.step(1 / 60, idle())
}
function practice(id, after, team = false) {
  const s = advanced()
  if (!after) {
    s.sky.chapters.fill(0, 8)
    s.sky.decisions.fill(0, 8)
    s.sky.chapters[8] = 4
  }
  const d = new Drill(new Game(s), id, !team)
  const { game: g } = d
  assert(g.cast(id, d.input))
  assert.equal(g.player.mp, g.stat.mp - skills[id].cost)
  assert.equal(g.cds[id], g.cooldown(id))
  return g
}
const hits = (g, id) => g.events.filter(e => e.kind === 'hit' && e.art === id)
test('紫霄神雷 · 续通三域后给存活目标追加一次追击，不重复叠印或扣费', () => {
  const before = practice(2, false),
    after = practice(2, true)
  assert.equal(before.mobs[0].hp, after.mobs[0].hp)
  assert.equal(before.cds[2], after.cds[2])
  for (const g of [before, after]) {
    g.mobs[0].x += 4.81
    tick(g, 15)
    assert.equal(hits(g, 2).length, 1)
    tick(g, 80)
  }
  assert.equal(hits(before, 2).length, 1)
  const strikes = hits(after, 2)
  assert.equal(strikes.length, 2)
  assert(strikes[1].echo)
  assert.equal(strikes[1].x, after.mobs[0].x)
  assert(after.mobs[0].hp < before.mobs[0].hp)
  assert.equal(after.mobs[0].charges, 1)
  assert.equal(before.cds[2], after.cds[2])
  assert.equal(after.zones.length, 0)
  const group = practice(2, true, true)
  group.mobs[0].hp = 0
  tick(group, 80)
  assert.equal(hits(group, 2).filter(e => e.echo).length, 4)
})
test('九天雷劫 · 进阶后劫云平滑跟随敌群，末击覆盖移动后的目标，保留九段与冷却', () => {
  const old = practice(22, false, true),
    g = practice(22, true, true)
  for (const d of [old, g]) {
    const z = d.zones.find(z => z.kind === 'storm')
    for (let i = 0; i < 273; i++) {
      const x = z.x
      if (i < 210) for (const e of d.mobs) e.x += 0.048
      tick(d)
      assert(Math.abs(z.x - x) < 0.12)
    }
    assert.equal(d.events.filter(e => e.kind === 'spark' && e.art === 22).length, 9)
  }
  assert(Math.abs(old.zones[0].x) < 0.01)
  assert(g.zones[0].x > 8.53)
  assert.equal(g.cds[22], old.cds[22])
  assert(hits(g, 22).length > hits(old, 22).length)
  assert(g.mobs.reduce((n, e) => n + e.hp, 0) < old.mobs.reduce((n, e) => n + e.hp, 0))
})
test('空战 · 仙界风道内外切换速度与高度，御剑追击全程保持同一战斗层', () => {
  const s = advanced()
  s.sky.realm = 3
  const g = new Game(s, 904),
    view = new graphics.RealmScene()
  assert(g.wild.toggle())
  assert.equal(g.voyage.windFactor, 1.68)
  const slow = g.stable.speed
  Object.assign(g.player, { x: -455, z: 56 })
  assert.equal(g.voyage.windFactor, 1)
  assert(g.stable.speed < slow)
  assert(g.wild.toggle())
  const target = markersByDomain[8][1]
  Object.assign(g.player, { x: target.x, z: target.z })
  assert(g.voyage.interact(target))
  assert(g.voyage.airborne && g.wild.flying)
  assert(g.mobs.length > 0 && g.mobs.every(e => e.away.air))
  assert(!g.wild.toggle())
  view.update(g, 1, 0.016)
  for (const e of [g.player, ...g.mobs]) assert(Math.abs(view.floor(e.x, e.z) - otherHeight(e.x, e.z) - 3.93) < 1e-5)
  assert(!snapshot(g).sky.stops[2][2])
  g.voyage.exit()
  view.update(g, 2, 0.016)
  assert(!g.voyage.airborne)
  assert.equal(view.floor(target.x, target.z), otherHeight(target.x, target.z))
})
test('仙界御剑经过妖寨时，野外敌人与战斗层同步升降，营地和宝箱高度不受影响', () => {
  const s = advanced()
  s.sky.realm = 3
  const p = markersByDomain[7][9]
  s.sky.stops[2] = [p.x, p.z, true]
  const g = new Game(s, 561)
  tick(g, 2)
  assert(g.mobs.length > 0 && g.mobs.every(e => e.away.air))
  assert.equal(g.voyage.markerHeight(true) + g.voyage.lift, 4.38)
  assert.equal(g.voyage.markerHeight(false) + g.voyage.lift, 0)
  assert(g.wild.toggle())
  tick(g, 2)
  assert(g.mobs.length > 0 && g.mobs.every(e => !e.away.air))
  assert.equal(g.voyage.lift, 0)
})
