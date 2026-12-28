import assert from 'node:assert/strict'
import { test } from 'node:test'
import { Game, idle, markersByDomain, gateOpen, parseProgress, sovereign } from './logic.mjs'
import { advanced, pause, play, setup, snapshot } from './pilgrim.mjs'
import { graphics } from './graphics.mjs'

function field(zone, slot = 3) {
  const s = advanced()
  s.sky.realm = 4
  const pt = markersByDomain[zone][slot]
  s.sky.stops[3] = [pt.x, pt.z, false]
  const g = new Game(s, 639)
  assert(g.voyage.interact(pt))
  return g
}
test('吞星神鲲 · 同一轮星落，在旋转金圈内免伤、离开则受伤', () => {
  for (const follow of [false, true]) {
    const g = field(9),
      b = g.voyage.battle
    const safe = b.objects.find(o => o.kind === 'safe')
    assert(safe)
    const start = { x: safe.x, z: safe.z }
    for (let i = 0; i < 300; i++) {
      g.time += 1 / 60
      if (follow) Object.assign(g.player, { x: safe.x, z: safe.z })
      else Object.assign(g.player, b.center)
      g.player.invul = 0
      b.step(1 / 60)
    }
    assert(Math.hypot(start.x - safe.x, start.z - safe.z) > 5)
    assert.equal(g.player.life === g.stat.life, follow)
  }
})
test('太古战神 · 双肩神甲、断天断地锁与护心镜可击破，终式弱点受伤提高', () => {
  const g = field(10),
    b = g.voyage.battle,
    chief = b.chief
  const parts = () => g.mobs.filter(e => e.hp > 0 && e.away.role === 'part')
  assert.equal(parts().length, 2)
  for (const e of parts()) assert.equal(e.species.device, 'armor')
  assert.equal(b.incoming(chief, 100), 0)
  const kill = e => g.hurt(e, 100000, 0xffdd88)
  for (const e of parts()) kill(e)
  assert.equal(b.incoming(chief, 100), 100)
  kill(chief)
  g.step(1 / 60, idle())
  assert.equal(b.phase, 1)
  assert.deepEqual(
    parts().map(e => e.species.name),
    ['断天锁', '断地锁', '护心镜']
  )
  assert.equal(b.incoming(chief, 100), 0)
  for (const e of parts()) kill(e)
  b.step(1.5)
  kill(chief)
  b.step(1 / 60)
  assert.equal(b.phase, 2)
  assert.equal(b.incoming(chief, 100), 0)
  b.step(1.5)
  assert.equal(b.incoming(chief, 100), 170)
  assert.match(b.direction, /弱点/)
})
test('混沌天尊的成对时隙允许换位并保护落点，冷却中不会来回弹跳', () => {
  const g = field(11),
    b = g.voyage.battle
  const [left, right] = b.objects.filter(o => o.kind === 'rift')
  const place = o => Object.assign(g.player, { x: o.x, z: o.z })
  place(left)
  g.time += 0.1
  b.step(0.1)
  assert(g.player.x > b.center.x && g.player.invul > 0)
  place(right)
  b.step(0.1)
  assert.equal(g.player.x, right.x)
  g.time += 2.2
  b.step(0.1)
  assert(g.player.x < b.center.x)
})
test('混沌之门首通与回访重写 · 原有人间结局保留，魔界未完成前仅有两个选择', () => {
  const s = advanced()
  s.sky.realm = 4
  s.sky.chapters.fill(0, 3, 6)
  s.sky.decisions.fill(0, 3, 6)
  const g = new Game(s, 816)
  assert.equal(g.voyage.target.id, 'gate17')
  assert(g.voyage.enter(17, 0))
  const r = play(g, 750)
  assert(g.voyage.finished, JSON.stringify(r))
  assert.equal(g.save.sky.wins[68], 1)
  assert(g.save.sky.shards >= 3)
  assert(g.voyage.exit())
  const home = markersByDomain[11][0]
  for (const pick of [0, 1, 2, 0]) {
    if (pick === 2) {
      const a = g.save.sky
      a.chapters.fill(5, 3, 6)
      a.decisions.fill(2, 3, 6)
    }
    const spy = g.voyage.target
    assert.equal(spy.id, 'fate')
    g.voyage.guide(spy, spy.label)
    for (let i = 0; i < 4000 && g.journey.guiding; i++) g.step(1 / 60, idle())
    assert.equal(g.journey.near.id, 'fate')
    assert(g.voyage.interact(home))
    assert.equal(g.journey.scene.choices.length, g.save.sky.chapters[5] === 5 ? 3 : 2)
    pause(g, pick)
    const stored = snapshot(g)
    assert.equal(stored.sky.ending, pick + 1)
    assert.equal(stored.ending, 3)
    assert(g.voyage.travel(0))
    assert(g.voyage.travel(4))
  }
})
test('神格碎片三项各需 3 枚，五重封顶，战斗中无法升级；冷却只影响雷法', () => {
  const s = advanced()
  s.sky.shards = 2
  const g = new Game(s, 59)
  const v = g.voyage
  const normal = g.cooldown(1),
    thunder = g.cooldown(2)
  assert(!v.enhance(2))
  s.sky.shards = 46
  g.wild.combat = true
  assert(!v.enhance(0))
  g.wild.combat = false
  for (let j = 0; j < 3; j++) {
    for (let k = 0; k < 5; k++) assert(v.enhance(j))
    assert(!v.enhance(j))
  }
  assert.equal(s.sky.shards, 1)
  assert(Math.abs(g.cooldown(2) - thunder * 0.825) < 1e-8)
  assert.equal(g.cooldown(1), normal)
  assert.equal(v.reduction, 0.79)
  assert.equal(v.combatBonus, 1.27)
  assert.deepEqual(snapshot(g).sky.aspects, [5, 5, 5])
})
test('噩梦首通获得对应称号与灵焰，藏起后可恢复，未解锁称号不能装备', () => {
  const g = setup(15, 615, 3, 99, 10, 4)
  const r = play(g, 1200)
  assert(g.voyage.finished, JSON.stringify(r))
  assert.equal(g.voyage.honor.name, '陨星使')
  assert(g.voyage.honor.hue > 0)
  assert(!g.voyage.wear(17))
  assert(g.voyage.wear(-1))
  assert.equal(g.voyage.honor, undefined)
  assert(g.voyage.wear(15))
  const data = snapshot(g)
  assert.equal(new Game(data).voyage.honor.name, '陨星使')
  data.sky.title = 14
  assert(!parseProgress(JSON.stringify(data)))
})
test('神界三个首领拥有各自的关节和不同动作，护甲状态会改变外形', () => {
  for (const [zone, kind] of [
    [9, 'fluke'],
    [10, 'pauldron'],
    [11, 'orbit'],
  ]) {
    const body = new graphics.Beast(sovereign(zone, false), true, false)
    const joint = body.parts.find(p => p.kind === kind)
    assert(joint, kind)
    body.pose(1, false, 0.1, 0, 0, false, 0, 0)
    const before = joint.mesh.rotation.toArray()
    body.pose(1.4, true, 0.88, 0, 0.7, false, 0, 2)
    assert.notDeepEqual(joint.mesh.rotation.toArray(), before)
    if (zone === 10) assert(!joint.mesh.visible)
    body.dispose()
  }
})
test('不足 73 级或未完成仙界三域都不能进入神界', () => {
  const s = advanced()
  s.level = 72
  assert(!gateOpen(s, 4))
  s.level++
  assert(gateOpen(s, 4))
  s.sky.chapters[8] = 4
  assert(!gateOpen(s, 4))
})
