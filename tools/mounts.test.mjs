import { test } from 'node:test'
import assert from 'node:assert/strict'
import {
  Game,
  idle,
  mounts,
  newSave,
  parseProgress,
  learned,
  threshold,
  places,
  gateName,
  recommend,
} from './logic.mjs'

function hero(level = 1, seed = 997) {
  const save = newSave()
  save.level = level
  save.spellbook = learned(level).slice(0, 5)
  return new Game(save, seed)
}
const read = save => parseProgress(JSON.stringify(save))
function tick(g, frames, moves = {}) {
  const a = { ...idle(), ...moves }
  for (let i = 0; i < frames; i++) g.step(1 / 60, a)
}

test('原进度默认步行，坐骑等级门槛与每一卷的选择独立，损坏数据被拒绝', () => {
  const g = hero(),
    s = g.stable
  const before = g.snapshot()
  assert.deepEqual(read(before), before)
  assert(!s.riding && !s.active)
  assert(!s.select(2) && !s.select(-1) && !s.select(0.5))
  assert.equal(s.available.length, 2)
  assert(s.next() && s.active.kind === 'horse')
  assert(s.next() && s.active.kind === 'deer')
  assert(s.next() && s.active.kind === 'horse')
  assert(s.toggle() && !s.riding && s.active.kind === 'horse')
  const snap = g.snapshot()
  assert.deepEqual(read(snap), snap)
  assert.equal(before.mount, undefined)
  for (const mount of [
    null,
    9,
    {},
    { id: 2, riding: true },
    { id: 0, riding: 'false' },
    { id: -1, riding: true },
    { id: 1.3, riding: false },
    { id: 0, riding: true, other: 1 },
  ]) {
    assert.equal(read({ ...snap, mount }), null)
  }
  assert.equal(read({ ...snap, x: 1 }), null)
  assert.equal(read({ ...snap, v: 4 }), null)
  assert(s.toggle() && s.riding)
  assert(s.select(null) && !s.riding && !s.active)
  assert.deepEqual(g.snapshot(), before)
  for (let lv = 2; lv <= 8; lv++) {
    g.gain(threshold(g.save.level))
    while (g.journey.newArt) g.journey.dismissArt()
    assert.equal(s.available.length, mounts.filter(m => m.level <= lv).length)
    const id = mounts.findIndex(m => m.level === lv)
    if (id >= 0) {
      assert(g.notices.some(n => n.text === '新坐骑 · ' + mounts[id].name))
      assert(s.select(id))
      assert.deepEqual(read(g.snapshot()).mount, { id, riding: true })
    }
  }
})
test('五骑陆空移速和实走距离匹配，飞行换乘及读档不失去飞行，收起后仍能御剑', () => {
  for (const [id, mount] of mounts.entries()) {
    const g = hero(8)
    assert(g.stable.select(id))
    const z = g.player.z
    tick(g, 12, { dz: 1 })
    assert(Math.abs(g.player.z - z - mount.run / 5) < 0.001)
    assert(g.wild.toggle())
    const x = g.player.x
    tick(g, 60, { dx: 1 })
    assert(Math.abs(g.player.x - x - mount.fly) < 0.001)
    assert(g.wild.flying && !g.inCombat)
    const restored = new Game(read(g.snapshot()))
    assert(restored.wild.flying && restored.stable.riding && restored.stable.active === mount)
    assert(restored.stable.next() && restored.wild.flying)
    assert(restored.stable.toggle() && restored.wild.flying && restored.stable.speed === 21)
    assert(restored.wild.toggle() && !restored.wild.flying && restored.stable.speed === 6.33)
  }
})
test('进战与护送下骑、禁止换乘，牵引至战场、击杀脱战后恢复原坐骑', () => {
  const g = hero(),
    s = g.stable
  assert(s.select(1))
  g.journey.escort = { x: 0, z: 1 }
  assert(!s.riding && !s.next() && !s.toggle() && !s.select(null))
  g.journey.escort = undefined
  const target = recommend(g)
  assert(g.wild.headFor(target, gateName(target)))
  assert(g.wild.flying && s.riding)
  tick(g, 90)
  assert(g.inCombat && !s.riding && !g.wild.flying)
  assert.equal(s.speed, 6.33)
  assert(!s.next() && !s.toggle() && !g.wild.toggle() && !s.select(null))
  assert.equal(s.active.kind, 'deer')
  for (const e of g.mobs) if (e.wild.state === 'chase') g.hurt(e, 9999, 0)
  tick(g, 1)
  assert(s.riding && !g.inCombat)
  assert(g.cast(6, idle()))
  assert(!s.riding && !s.next())
  tick(g, 40)
  assert(s.riding)
})
function duel(id) {
  const g = hero(8)
  if (id !== null) assert(g.stable.select(id))
  g.mode = 'fight'
  g.random = () => 0.5
  assert(!g.stable.riding && !g.stable.canChange)
  const foe = g.spawn(0, { x: 0, z: 0 }, false, false, true)
  foe.hp = foe.max = 100000
  return { g, foe }
}
test('出战加成实测，赤骓增普攻、白虎增雷法、灵鹿减伤、青鸾缩短身法冷却', () => {
  function measure(id) {
    const { g, foe } = duel(id)
    const take = art => {
      const hp = foe.hp
      g.hurt(foe, 5, 0, 0, g.player, { art })
      return hp - foe.hp
    }
    const hp = g.player.life
    g.hurtPlayer(12)
    assert(g.player.life > 0 && g.player.life < hp)
    return [take(0), take(2), hp - g.player.life, g.cooldown(6), take(1)]
  }
  const normal = measure(null)
  for (const [id, factor] of [1.25, 0.82, 1.18, 0.6].entries()) {
    const changed = [0, 2, 1, 3][id],
      actual = measure(id)
    assert(actual.every(n => n > 0))
    for (let k = 0; k < actual.length; k++) {
      if (k === changed) assert(Math.abs(actual[k] - normal[k] * factor) <= (k === 3 ? 1e-8 : 1))
      else assert.equal(actual[k], normal[k])
    }
  }
})
test('龙霆只追击周围参战敌人，间隔五秒且不连锁或刷新雷印', () => {
  const { g, foe } = duel(4)
  const at = x => {
    const e = g.spawn(0, { x, z: 0 }, false, false, true)
    e.hp = e.max = 5000
    return e
  }
  const near = at(3),
    far = at(4.5),
    patrol = at(1.2)
  patrol.wild = { state: 'patrol' }
  const hit = (art, echo = false) => g.hurt(foe, 1, 0, 0, g.player, { art, echo })
  hit(0)
  hit(2, true)
  assert.equal(near.hp, near.max)
  hit(2)
  const after = near.hp
  assert(near.hp < near.max && far.hp === far.max && patrol.hp === patrol.max)
  assert.equal(foe.charges, 1)
  assert.equal(near.charges, 0)
  g.time = 4.99
  hit(16)
  assert.equal(near.hp, after)
  g.time = 5
  hit(17)
  assert(near.hp < after && far.hp === far.max && patrol.hp === patrol.max)
  assert.equal(g.notices.filter(n => n.text === '龙霆 · 追雷').length, 2)
})
test('五骑从照水镇乘骑引路均进入赤狐窟，自动落地迎战，力竭重生保留出战', () => {
  for (const [id, m] of mounts.entries()) {
    const g = hero(8)
    assert(g.stable.select(id) && g.wild.headFor(places[5], places[5].name))
    tick(g, 210)
    assert(g.inCombat && !g.wild.flying && !g.stable.riding)
    g.player.invul = 0
    g.hurtPlayer(9999)
    assert.equal(g.mode, 'fallen')
    assert(!g.stable.riding)
    assert(g.enter(0) && g.stable.riding && g.stable.active === m)
    assert(g.wild.shelter)
  }
})

test('雷龙追击沿用施法来源，群雷连斩只统计实际死去的追兵一次', () => {
  const g = hero(8)
  assert(g.stable.select(4))
  assert(g.wild.headFor(places[5], places[5].name))
  tick(g, 210)
  assert(g.inCombat)
  const group = g.mobs.filter(e => e.wild?.state === 'chase' && Math.hypot(e.x - g.player.x, e.z - g.player.z) < 8)
  assert(group.length >= 8)
  const hit = group[0]
  for (const e of group) e.hp = 1
  const count = group.filter(e => Math.hypot(e.x - hit.x, e.z - hit.z) <= 4).length
  assert(count > 1)
  g.hurt(hit, 1, 0, 0, g.player, { art: 2 })
  assert.equal(g.kills, count)
  assert.equal(g.wild.surge.kills, count)
  assert.equal(g.events.filter(v => v.kind === 'bolt' && v.mount === mounts[4]).length, 1)
  g.hurt(hit, 1, 0, 0, g.player, { art: 2 })
  assert.equal(g.kills, count)
  assert.equal(g.wild.surge.kills, count)
})
test('出战天赋的演出对应触发时的坐骑，出招后换乘不改变旧动作的颜色', () => {
  for (const [id, kind, art] of [
    [0, 'slash', 0],
    [1, 'hit', null],
    [2, 'cast', 2],
    [3, 'cloud', 6],
  ]) {
    const { g } = duel(id)
    if (art === null) g.hurtPlayer(8)
    else assert(g.cast(art, idle()))
    const effect = g.events.find(v => v.kind === kind && v.mount)
    assert.equal(effect?.mount, mounts[id])
    g.mode = 'ready'
    tick(g, 42)
    assert(g.stable.next())
    assert.equal(effect.mount, mounts[id])
    assert.notEqual(g.stable.active, mounts[id])
  }
})
