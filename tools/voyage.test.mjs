import assert from 'node:assert/strict'
import { test } from 'node:test'
import {
  Game,
  newSave,
  saveDestination,
  idle,
  markersByDomain,
  gateOpen,
  journal,
  dungeonGate,
  nearbyNests,
} from './logic.mjs'
import { advanced, equipped, pause, play, snapshot } from './pilgrim.mjs'

const distance = (a, b) => Math.hypot(a.x - b.x, a.z - b.z)
const tick = (g, n = 1) => {
  for (let i = 0; i < n; i++) g.step(1 / 60, idle())
}
function fly(g, id) {
  assert(g.voyage.go(id))
  for (let i = 0; i < 60 * 90 && g.journey.guiding; i++) tick(g)
  assert(!g.journey.guiding)
}
test('三封来信 · 首次抵达和驿站传送都在与江小弦交谈的范围内，避免模型重叠', () => {
  const letters = new Set()
  for (const end of [1, 2, 3]) {
    const g = new Game(equipped(26, 1, 3, end))
    assert(g.voyage.travel(1))
    assert.equal(g.journey.scene.painting, 'beyond1')
    letters.add(g.journey.scene.lines[0][1])
    pause(g)
    assert.equal(g.voyage.realm, 1)
    assert(g.save.sky.letters)
    const camp = markersByDomain[0][0]
    assert.equal(g.save.sky.marks[camp.id], 1)
    for (let i = 0; i < 2; i++) {
      assert.equal(g.journey.near.label, '江小弦')
      assert(distance(g.player, camp) >= 1.4)
      g.player.x += 34
      fly(g, 0)
    }
    assert(g.voyage.interact(camp))
    pause(g)
    assert.equal(g.save.sky.chapters[0], 1)
    assert.equal(g.journey.near.action, '打开五界图')
    snapshot(g)
  }
  assert.equal(letters.size, 3)
})

test('飞行存档 · 野外读档不点亮未到访的驿站，落地后才登记', () => {
  const s = advanced()
  s.sky.realm = 1
  s.sky.stops[0] = [95, 110, true]
  const camp = markersByDomain[1][0]
  const g = new Game(s)
  tick(g)
  assert.equal(g.save.sky.marks[camp.id], 0)
  assert(g.voyage.go(camp.id))
  assert(g.journey.guiding)
  tick(g, 450)
  assert(!g.wild.flying)
  assert.equal(g.save.sky.marks[camp.id], 1)
})

test('树顶遗巢 · 选中云匣会引路升空并悬停，空中仅可领取一次，之后可正常落地', () => {
  const s = advanced()
  s.sky.realm = 1
  const g = new Game(s),
    point = markersByDomain[0][4]
  fly(g, point.id)
  assert(distance(point, g.player) < 2)
  assert(g.wild.flying)
  assert(!g.wild.travel)
  assert.equal(g.journey.near.action, '御剑取宝')
  assert(g.voyage.interact(point))
  assert.equal(g.save.sky.marks[point.id], 1)
  const count = snapshot(g).stash.length
  g.voyage.interact(point)
  assert.equal(snapshot(g).stash.length, count)
  assert(g.wild.flying)
  assert(g.wild.toggle())
  assert(!g.wild.flying)
})

test('野外存档 · 跨界返回时人间、灵界和仙界的坐标、飞行和巡逻冷却彼此独立', () => {
  const s = advanced()
  s.wild.pos = [25, 25, true]
  const g = new Game(s, 188),
    home = g.wild.position
  assert(g.voyage.travel(1))
  const pack = nearbyNests(1, g.player, 55)[0]
  Object.assign(g.player, { x: pack.x, z: pack.z })
  tick(g)
  const mob = g.mobs.find(e => e.away.patrol.id === pack.id)
  g.hurt(mob, 1e6, 0)
  tick(g)
  g.player.x += 65
  tick(g, 60)
  assert(!g.inCombat)
  g.wild.lift()
  const x = g.player.x,
    z = g.player.z
  const cool = snapshot(g).sky.cool
  assert.equal(cool.length, 1)
  assert(g.voyage.travel(3))
  assert(!g.wild.flying)
  assert(g.voyage.travel(0))
  assert(g.wild.flying)
  assert(distance(g.wild.position, home) < 0.01)
  assert(g.voyage.travel(1))
  assert.deepEqual([g.player.x, g.player.z, g.wild.flying], [x, z, true])
  assert.deepEqual(snapshot(g).sky.cool, cool)
})

test('续篇引路 · 三域续灯后按实际等级引导练级，达标后再提示飞升', () => {
  for (const [realm, level, next, id, deficit] of [
    [1, 46, 3, 7, 2],
    [3, 72, 4, 14, 1],
  ]) {
    const s = equipped(level, 2, 4)
    const a = journal(s)
    a.letters = 1
    a.realm = realm
    for (const i of realm === 1 ? [0, 1, 2] : [0, 1, 2, 6, 7, 8]) {
      a.chapters[i] = 5
      a.decisions[i] = 1
    }
    const g = new Game(s)
    assert(!gateOpen(s, next))
    assert.match(g.voyage.details, new RegExp('还差 ' + deficit + ' 级'))
    assert(distance(g.voyage.target, dungeonGate(id)) < 0.1)
    assert(!g.voyage.travel(next))
    g.save.level += deficit
    assert.equal(g.voyage.target.id, 'travel')
    assert(g.voyage.travel(next))
    snapshot(g)
  }
})

test('山门、切卷和暂停按实际落脚点展示异界，未飞升角色仍沿用章节名', () => {
  assert.equal(saveDestination(newSave()), undefined)
  const s = advanced()
  s.sky.realm = 3
  assert.equal(saveDestination(s), '仙界 · 太虚仙宫')
  s.sky.stops[2] = [0, 133, true]
  assert.equal(saveDestination(s), '仙界 · 万剑天域')
  const g = new Game(s, 34)
  assert(g.voyage.enter(13, 0))
  assert.equal(saveDestination(snapshot(g)), '九霄雷狱 1/3')
  g.voyage.exit()
  assert.equal(saveDestination(snapshot(g)), '仙界 · 风雷天海')
  assert(g.voyage.travel(0))
  assert.equal(saveDestination(snapshot(g)), undefined)
  assert(g.voyage.enter(2, 0))
  assert.equal(saveDestination(snapshot(g)), '沉雷地宫 1/3')
  const won = snapshot(g)
  won.sky.run.room = 3
  assert.equal(saveDestination(won), '沉雷地宫 已通关')
})

test('刚入魔界可御剑探宝，云匣和地面遗宝不能零击杀跨越装备等级', () => {
  for (const slot of [4, 14]) {
    const s = equipped(35)
    const a = journal(s)
    a.letters = 1
    a.chapters[0] = 5
    a.decisions[0] = 1
    const g = new Game(s, 213)
    const point = markersByDomain[5][slot]
    assert(g.voyage.travel(2))
    fly(g, point.id)
    assert(g.voyage.interact(point))
    assert.equal(g.kills, 0)
    const save = snapshot(g)
    assert.equal(save.stash.length, 1)
    assert.equal(save.stash[0].level, 35, point.name)
    assert(save.stash[0].quality >= 3)
    assert.equal(save.sky.marks[point.id], 1)
    const restored = new Game(save, 213)
    restored.voyage.interact(point)
    assert.deepEqual(snapshot(restored).stash, save.stash)
  }
})

function sharedClocks() {
  const s = advanced()
  s.sky.cool = [[220, 1, 30]]
  s.wild.cooling = [[1, 1, 30]]
  s.wild.pos = [25, 25, true]
  const g = new Game(s, 213)
  snapshot(g)
  return g
}
test('人间换章沿用当前的异界冷却，切卷时沿用新卷而非原卷的进程', () => {
  const g = sharedClocks()
  tick(g, 630)
  const partial = snapshot(g)
  assert.equal(partial.sky.cool[0][2], 20)
  assert(g.enter(0))
  assert.deepEqual(snapshot(g).sky.cool, partial.sky.cool)
  assert(g.wild.toggle())
  tick(g, 1250)
  assert.deepEqual(snapshot(g).sky.cool, [])
  assert(g.enter(1))
  assert.deepEqual(snapshot(g).sky.cool, [])
  assert(g.voyage.travel(1))
  assert.deepEqual(snapshot(g).sky.cool, [])
  g.save = partial
  assert(g.enter(partial.stage, partial.cycle, true))
  assert.deepEqual(snapshot(g).sky.cool, [[220, 1, 20]])
  assert.deepEqual(snapshot(g).wild.cooling, [[1, 1, 20]])
})
test('游历异界保留人间位置和飞行，双方冷却都按游戏内时间扣减', () => {
  const g = sharedClocks()
  assert(g.voyage.travel(1))
  tick(g, 630)
  const middle = snapshot(g)
  assert.deepEqual(middle.wild.pos, [25, 25, true])
  assert.deepEqual(middle.wild.cooling, [[1, 1, 20]])
  assert.deepEqual(middle.sky.cool, [[220, 1, 20]])
  const reopened = new Game(middle, 213)
  tick(reopened, 1250)
  assert(reopened.voyage.travel(0))
  const end = snapshot(reopened)
  assert.deepEqual(end.wild.pos, [25, 25, true])
  assert.deepEqual(end.wild.cooling, [])
  assert.deepEqual(end.sky.cool, [])
})
test('人间副本中保留入口坐标，撤出与通关都不能把怪群冷却倒回入本时', () => {
  for (const completed of [false, true]) {
    const g = sharedClocks()
    assert(g.voyage.enter(0, 0))
    const entrance = snapshot(g).wild.pos
    if (completed) {
      play(g, 1200)
      assert(g.voyage.finished)
    } else tick(g, 90)
    const before = snapshot(g)
    assert.deepEqual(
      before.wild.cooling.map(x => x[2]),
      before.sky.cool.map(x => x[2])
    )
    assert(g.voyage.exit())
    const after = snapshot(g)
    assert.equal(after.sky.run, null)
    assert.deepEqual(after.sky.cool, before.sky.cool)
    assert.deepEqual(after.wild.cooling, before.wild.cooling)
    assert.equal(after.wild.pos[2], entrance[2])
    assert(Math.hypot(after.wild.pos[0] - entrance[0], after.wild.pos[1] - entrance[1]) < 1e-10)
  }
})
