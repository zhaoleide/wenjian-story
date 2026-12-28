import { graphics } from './graphics.mjs'
import { test } from 'node:test'
import assert from 'node:assert/strict'
import { Game, idle, markersByDomain, gateOpen, towerRule, shapeAt } from './logic.mjs'
import { advanced, equipped, snapshot, play, setup } from './pilgrim.mjs'

function arrival(zone = 3, slot = 8, pet = -1) {
  const s = advanced()
  s.sky.realm = 2
  s.sky.pet = pet
  const p = markersByDomain[zone][slot]
  s.sky.stops[1] = [p.x, p.z, false]
  return new Game(s, 213)
}
function tide(zone = 3) {
  const g = arrival(zone)
  assert(g.voyage.interact(markersByDomain[zone][8]))
  return g
}
test('魔界入口同时要求续通古森和达到 35 级', () => {
  const s = advanced(equipped(34))
  assert(!gateOpen(s, 2))
  s.level++
  assert(gateOpen(s, 2))
  s.sky.chapters[0] = 4
  assert(!gateOpen(s, 2))
})
test('魔界三域妖寨 · 同群吞尸、三重狂化、五重封顶，其他界不吞噬', () => {
  for (const zone of [3, 4, 5]) {
    const g = arrival(zone, 9)
    for (let i = 0; i < 201; i++) g.step(1 / 60, idle())
    const foe = g.mobs.find(e => e.away.role === 'feeder' && e.away.active)
    assert(foe, zone + ' missing feeder')
    const base = foe.away.power,
      scale = foe.r
    const victims = g.mobs.filter(e => e.away.role === 'mob' && e.away.patrol === foe.away.patrol)
    assert(victims.length > 6)
    foe.hp = Math.floor(0.4 * foe.max)
    for (let j = 0; j < 7; j++) {
      const target = victims[j]
      target.x = foe.x + 0.2
      target.z = foe.z - 0.2
      g.hurt(target, 99999, 0x66ffff)
      assert.equal(foe.away.ate, Math.min(j + 1, 5))
      assert.equal(foe.phase, j >= 2)
    }
    assert(foe.hp > foe.max * 0.58 && foe.away.power > base * 1.8 && foe.away.power < base * 2)
    assert(foe.r > scale)
    assert.equal(g.notices.filter(n => n.text.includes('吞尸三具')).length, 1)
  }
})
test('狂化后怪物出现骨冠、体型增大，普通怪外观不受影响', () => {
  const g = arrival(4, 9)
  g.step(1 / 60, idle())
  const foe = g.mobs.find(e => e.away.role === 'feeder')
  const beast = new graphics.Beast(foe.species, false, true)
  const size = beast.root.scale.x
  beast.pose(5, true, 0, 0, 0, false, 2)
  assert.equal(beast.root.scale.x, size)
  beast.pose(5, true, 0, 0, 0, false, 3)
  assert.equal(beast.root.scale.x, size * 1.27)
  assert(beast.root.getObjectByName('bone-crown').visible)
  beast.dispose()
  for (const zone of [0, 6, 9]) {
    const s = advanced(),
      p = markersByDomain[zone][9],
      r = 1 + zone / 3
    s.sky.realm = r
    s.sky.stops[r - 1] = [p.x, p.z, false]
    const other = new Game(s, 213)
    other.step(1 / 60, idle())
    assert(!other.mobs.some(e => e.away.role === 'feeder'))
  }
})
test('魔界连斩每七层仅亮一次，35 层封顶，断连后回到一层', () => {
  const g = arrival()
  for (let i = 0; i < 47; i++) g.voyage.feast(g.player)
  assert.equal(g.voyage.rage, 35)
  assert.equal(g.voyage.combatBonus, 1.42)
  assert.equal(g.events.filter(e => e.kind === 'pulse' && e.hue === 0xff4f57).length, 5)
  g.time += 4.1
  g.step(1 / 60, idle())
  assert.equal(g.voyage.rage, 0)
  g.voyage.feast(g.player)
  assert.equal(g.voyage.rage, 1)
})
test('百魔潮三地均保持每波 24 只，万骸深渊地刺不能追加召唤', () => {
  for (const n of [3, 4, 5]) {
    const g = tide(n)
    for (let i = 0; i < 150; i++) g.step(1 / 60, idle())
    assert.equal(g.mobs.length, 24, 'zone ' + n + ' after the first attack')
    if (n === 4) assert(g.zones.some(z => z.kind === 'hazard'))
    assert.equal(play(g).kills, 5 * 24, 'zone ' + n + ' full round')
  }
})
test('百魔潮三地开阵首波各 24 只，六阵共 30 波，奖励逐阵领取一次', () => {
  for (const n of [3, 4, 5]) {
    const g = tide(n)
    assert.equal(g.mobs.length, 24, 'zone ' + n)
  }
  const g = tide()
  const a = g.save.sky
  for (let j = 1; j <= 6; j++) {
    const waves = new Set()
    const r = play(g, 720, 0, 'auto', g => {
      const b = g.voyage.battle
      assert.equal(b.m.stake, j)
      if (!waves.has(b.wave)) {
        assert.equal(g.mobs.length, 24)
        waves.add(b.wave)
      }
    })
    assert.equal(r.mode, 'ready')
    assert.deepEqual([...waves], [1, 2, 3, 4, 5])
    assert.equal(a.tide[0], j)
    assert.equal(a.marks[markersByDomain[3][8].id], j)
    assert.equal(g.voyage.more(), j < 6)
    assert(!g.voyage.more())
    snapshot(g)
  }
  assert.equal(g.voyage.goNext, 0)
})
test('百魔潮加码只能在原潮口，离开、阵亡、刷新不丢首阵奖励也不重复发放', () => {
  const g = tide()
  play(g)
  const stamp = game => {
    const s = snapshot(game)
    return [
      s.sky.tide,
      markersByDomain.slice(3, 6).map(sites => s.sky.marks[sites[8].id]),
      s.stones,
      s.exp,
      s.stash.map(it => it.uid).sort(),
    ]
  }
  const prize = stamp(g)
  assert.equal(g.voyage.goNext, 1)
  const copy = new Game(snapshot(g), 1)
  assert(!copy.voyage.more())
  assert.deepEqual(stamp(copy), prize)
  const p = { x: g.player.x, z: g.player.z }
  Object.assign(g.player, markersByDomain[4][8])
  assert(!g.voyage.more())
  Object.assign(g.player, p)
  assert(g.voyage.more())
  assert(g.voyage.exit())
  assert.deepEqual(stamp(g), prize)
  assert(!g.voyage.more())
  const again = tide()
  play(again)
  const before = stamp(again)
  assert(again.voyage.more())
  again.player.invul = 0
  again.hurtPlayer(999999)
  assert.equal(again.mode, 'fallen')
  assert(again.voyage.retry())
  assert(!again.voyage.more())
  assert.equal(again.save.sky.marks[markersByDomain[3][0].id], 1)
  assert.deepEqual(stamp(again), before)
})
test('深渊魔塔的层序、灾变与房形由本轮种子决定，检查点续玩不重抽', () => {
  const layouts = new Set()
  for (const seed of [7, 106, 234, 5608]) {
    const g = setup(10, seed, 0, 99, 9, 4)
    const r = g.voyage.run
    const seq = Array.from({ length: 4 }, (_, room) => [towerRule(r.seed, room), shapeAt(10, room, r.seed)])
    layouts.add(JSON.stringify(seq))
    for (const [room, [rule, shape]] of seq.entries()) {
      r.room = room
      r.leg = 0
      r.choice = room >= 2 ? 1 : 0
      for (const restore of [14, 67]) {
        const v = new Game(snapshot(g), restore).voyage
        assert.equal(v.battle.rule, rule)
        assert.equal(v.physical, shape)
      }
    }
  }
  assert(layouts.size >= 3)
})
test('深渊魔塔前四层按种子洗牌，灾变有提示，塔主固定守在第五层', () => {
  const orders = new Set()
  for (const seed of [9, 68, 115, 905]) {
    const g = setup(10, seed, 0, 99, 9, 4)
    const r = g.voyage.run
    const labels = []
    for (let room = 0; room < 5; room++) {
      r.room = room
      r.choice = room >= 2 ? 1 : 0
      const copy = new Game(snapshot(g), 682)
      labels.push(copy.voyage.stop)
      if (room < 4) assert(copy.voyage.route[0].hint.includes('灾变'))
      else assert.equal(copy.voyage.battle.rule, 'tower')
    }
    assert.equal(labels.pop(), '天渊之眼')
    assert.equal(new Set(labels).size, 4)
    orders.add(labels.join('/'))
  }
  assert(orders.size > 1)
})
