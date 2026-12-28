import { strict as assert } from 'node:assert'
import { test } from 'node:test'
import {
  Game,
  idle,
  newSave,
  parseProgress,
  stats,
  cost,
  points,
  price,
  skills,
  spellIds,
  mobs,
  bosses,
  regions,
  wall,
  threshold,
  learned,
  roads,
  shore,
  eraLevels,
  at,
} from './logic.mjs'
const tick = (g, frames, action = idle()) => {
  for (let step = 0; step < frames; step++) g.step(1 / 60, action)
}
const saveCopy = g => parseProgress(JSON.stringify(g.snapshot()))
const item = (slot = 0, set = 0) => ({
  uid: slot + 1,
  slot,
  set,
  quality: 4,
  roll: 14,
  level: 12,
  plus: 0,
  affix: 0,
  lock: false,
})
function practiceSave() {
  const s = newSave()
  s.clears.fill(1)
  s.choices[0] = s.choices[3] = s.choices[6] = 1
  s.ending = 1
  s.level = 23
  s.spellbook = learned(23).slice(0, 5)
  return s
}
function combat(seed, s = practiceSave()) {
  const g = new Game(s, seed)
  g.mode = 'fight'
  Object.assign(g.player, { x: 0, z: 0, a: 0 })
  return g
}
test('八章各三族妖兽与一位首领。通关后第二重天按顺序开启，掉落对应套装', () => {
  const g = new Game(practiceSave(), 45)
  assert.equal(new Set(regions.map(m => m.name)).size, 8)
  assert.equal(new Set(bosses.map(m => m.name)).size, 8)
  assert.equal(new Set(mobs.map(m => m.name)).size, 24)
  for (let i = 0; i < regions.length; i++) {
    assert(g.enter(i, 1))
    assert.equal(g.mode, 'ready')
    assert(!g.enter(i + 1, 1))
    assert(!g.enter(0, 2))
    assert(!g.enter(i, -1))
    const j = g.journey
    Object.assign(g.player, at(i, 3, 0, 3.5))
    j.interact()
    assert(j.practice)
    assert.equal(new Set(g.mobs.map(m => m.species.name)).size, 3)
    for (let k = 0; k < 30 && !g.bossAlive; k++) {
      for (const m of g.mobs) g.hurt(m, 99999, 0)
      tick(g, 2)
    }
    assert(g.bossAlive?.species === bosses[i])
    const e = g.bossAlive
    g.hurt(e, 1000000, 0)
    assert(e.hp > 0, '大招不能跳过二阶段')
    tick(g, 42)
    assert(e.phase)
    assert.equal(g.shielded, i > 0)
    for (const m of g.mobs) if (m.guardian) g.hurt(m, 99999, 0)
    assert(!g.shielded)
    g.hurt(e, 1000000, 0)
    tick(g, 100)
    assert.equal(g.mode, 'clear')
    assert(g.rewards.some(x => x.quality === 4 && x.set === g.region.relic))
    assert(saveCopy(g))
    assert.equal(g.save.clears[i], 2)
  }
  assert(g.enter(0, 2))
  assert.equal(g.level, 1 + 2 * eraLevels)
  assert.equal(g.enter(2, 2), false)
  assert.equal(g.enter(0, 99), false)
  assert(saveCopy(g))
})
test('岛屿、桥面与固体边界。每章的秘藏回访或刷新后不能重复领取', () => {
  const s = practiceSave()
  const g = new Game(s, 632)
  for (let i = 0; i < 8; i++) {
    g.enter(i)
    for (let t = 0; t < 360; t++) {
      const p = { x: 100 * Math.cos(t), z: 48 + 100 * Math.sin(t) }
      wall(p, g.region)
      const after = { ...p }
      shore(after, roads[i])
      assert(Math.hypot(after.x - p.x, after.z - p.z) < 0.0001)
    }
    for (const b of roads[i].solids) {
      const p = { x: b.x, z: b.z }
      wall(p, g.region)
      assert(Math.hypot(p.x - b.x, p.z - b.z) > b.r + 0.445, JSON.stringify({ i, b, p }))
    }
    Object.assign(g.player, { x: g.chest.x, z: g.chest.z })
    const before = s.stones
    tick(g, 5)
    assert(g.chest.open)
    assert.equal(g.earnedStones, 45)
    assert.equal(s.stones - before, 45)
    assert.equal(g.drops.length, 1)
    const snap = saveCopy(g)
    const next = new Game(snap)
    assert(next.chest.open)
    assert(g.enter(i))
    Object.assign(g.player, { x: g.chest.x, z: g.chest.z })
    tick(g, 50)
    assert.equal(s.stones - before, 45)
    assert.equal(g.drops.length, 0)
  }
})
test('修为、法术等级与悟性，天赋满级及装配交换', () => {
  const g = new Game(undefined, 261),
    s = g.save
  assert(!g.bind(12, 0))
  assert(!g.train(1))
  g.gain(threshold(1))
  assert.equal(s.level, 2)
  assert.equal(points(s), 1)
  assert(g.train(1))
  assert(!g.train(2))
  assert(!g.bind(8, 0))
  for (let n = 2; n < 6; n++) g.gain(threshold(n))
  assert(g.bind(8, 0))
  assert(!g.bind(12, 1))
  assert(g.bind(2, 0))
  assert.deepEqual(s.spellbook, [2, 8, 1, 16, 4])
  g.gain(1e8)
  assert.equal(s.level, 99)
  assert.equal(s.exp, 0)
  for (let j = 0; j < 4; j++) assert(g.train(1))
  assert(!g.train(1))
  assert(saveCopy(g))
})
test('20 道法术逐个命中、耗灵、进入冷却，换装技能不清空冷却', () => {
  assert.equal(spellIds.length, 20)
  for (const id of spellIds) {
    const g = combat(301)
    g.boss = true
    const e = g.spawn(0, { x: 0, z: id === 12 ? 3.83 : 2 }, false, false, true)
    e.stun = 99
    e.hp = e.max = 100000
    assert(g.bind(id, 0))
    assert(g.cast(id, idle()))
    assert.equal(g.player.mp, g.stat.mp - skills[id].cost)
    assert(!g.cast(id, idle()))
    assert(g.bind(id, 1))
    assert(!g.cast(id, idle()))
    if (id === 9) assert(g.player.shield > 0)
    if (id === 4) assert(e.chill > 0)
    if (id === 2) assert(e.stun > 0)
    tick(g, 312)
    assert(e.hp < e.max, skills[id].name)
    assert(g.events.some(f => f.kind === 'hit'))
    if (id === 15) {
      assert.equal(g.events.filter(v => v.kind === 'flare').length, 24)
      assert.equal(g.events.filter(v => v.kind === 'hit' && v.x === e.x && v.z === e.z).length, 24)
    }
    assert(saveCopy(g))
  }
})
test('连斩第三式、身法无敌、回血和冷却', () => {
  const g = combat(4)
  assert(!g.cast(7, idle()))
  assert.equal(g.player.bottles, 3)
  g.hurtPlayer(5)
  assert(g.player.life < g.stat.life)
  assert(g.cast(7, idle()))
  assert.equal(g.player.bottles, 2)
  assert.equal(g.player.life, g.stat.life)
  g.cast(6, { ...idle(), dx: 1 })
  tick(g, 11)
  g.hurtPlayer(1000)
  assert(g.player.x > 4 && g.player.x < 4.2)
  assert.equal(g.player.life, g.stat.life)
  assert(!g.cast(6, idle()))
  for (let i = 0; i < 3; i++) {
    assert(g.cast(0, idle()))
    assert.equal(g.player.combo, i)
    tick(g, 24)
  }
  assert(g.events.some(e => e.kind === 'slash' && e.size > 3))
  g.player.mp = 0
  assert(!g.cast(5, idle()))
  assert.equal(g.cds[5], 0)
})
test('护盾换新不会被前一道护盾超时清空，死亡后不再结算伤害', () => {
  const g = combat(87)
  g.spawn(0, { x: 0, z: 5 }, false, false, true)
  g.bind(9, 0)
  g.mobs.forEach(e => (e.stun = 20))
  g.stat.cd = 0.45
  g.cast(9, idle())
  tick(g, 277)
  assert(g.cast(9, idle()))
  tick(g, 30)
  assert(g.player.shield > 0)
  assert.equal(g.zones.filter(z => z.kind === 'shield').length, 1)
  g.hurtPlayer(1e8)
  const target = g.mobs[0],
    before = target.hp
  g.hurt(target, 1e6, 0)
  assert.equal(target.hp, before)
  assert.equal(g.mode, 'fallen')
  assert.equal(g.player.life, 0)
})
test('地面掉落写入快照一次，死亡保留，重试不重复入袋', () => {
  const g = combat(579, newSave())
  g.spawn(0, { x: 0, z: 3 }, false, false, true)
  g.hurt(g.mobs[0], 9999, 0)
  assert.equal(g.drops.length, 1)
  assert.equal(g.save.stash.length, 0)
  const uid = g.drops[0].item.uid
  assert.equal(saveCopy(g).stash[0].uid, uid)
  g.hurtPlayer(1e5)
  assert.equal(g.mode, 'fallen')
  assert.equal(g.drops.length, 0)
  assert.equal(saveCopy(g).stash.length, 1)
  const balance = g.save.stones
  g.enter(0)
  assert.equal(g.save.stash.length, 1)
  assert.equal(g.player.life, g.stat.life)
  assert.equal(balance, g.save.stones)
  assert.equal(g.earnedStones, 0)
})
test('五套装备、加成、强化费用上限、锁定、换装与分解', () => {
  for (let i = 0; i < 5; i++) {
    const items = [0, 1, 2, 3].map(n => item(n, i))
    const out = stats(items, 10)
    assert.equal(out.count[i], 4)
    if (i === 0) {
      assert.equal(out.regen, 14)
      assert.equal(out.cd, 0.75)
    }
    const s = newSave()
    s.next = 5
    s.stones = 10000
    s.stash = items
    const g = new Game(s, 434)
    const locked = items[2]
    locked.lock = true
    assert.equal(g.box.salvage([locked.uid]), 0)
    assert.equal(g.box.best(), 4)
    assert.equal(g.box.best(), 0)
    assert.equal(s.stash.length, 0)
    const weapon = s.items[0]
    for (let k = 0; k < 10; k++) {
      const n = cost(weapon),
        money = s.stones
      assert(g.box.refine(weapon))
      assert.equal(money - s.stones, n)
    }
    assert(!g.box.refine(weapon))
    const other = item()
    other.uid = s.next++
    s.stash.push(other)
    assert(g.box.equip(other.uid))
    assert.equal(g.box.salvage([weapon.uid]), price(weapon))
    assert.equal(g.earnedStones, 0)
    assert(saveCopy(g))
  }
})
test('坏档识别，包括非法阶段、技能、重复编号与数值', () => {
  const s = newSave()
  assert.deepEqual(parseProgress(JSON.stringify(s)), s)
  for (const diff of [
    { stage: 2 },
    { extra: ['unexpected'] },
    { next: 2, stash: [{ ...item(), extra: 1 }] },
    { cycle: 1 },
    { v: 1 },
    { level: 0 },
    { level: 101 },
    { exp: 1e5 },
    { stones: -1 },
    { spellbook: [2, 2, 3, 4, 5] },
    { spellbook: [12, 2, 3, 4, 5] },
    { clears: [1, 1, 1, 0, 1, 0, 0, 0] },
    { talents: [0, 1, ...Array(14).fill(0)] },
    { next: 2, stash: [item(), item()] },
    { next: 4, items: [item(1), null, null, null] },
  ]) {
    assert.equal(parseProgress(JSON.stringify({ ...s, ...diff })), null, JSON.stringify(diff))
  }
})
test('六种环境攻击先预警再命中，离开红圈可躲避', () => {
  const s = practiceSave()
  const g = new Game(s, 1007)
  for (let i = 2; i < 8; i++) {
    g.enter(i)
    Object.assign(g.player, { x: 0, z: 0 })
    g.mode = 'fight'
    g.terrainCast()
    assert.equal(g.zones.length, [0, 0, 3, 4, 2, 6, 5, 5][i])
    const { x, z, element } = g.zones.slice().sort((a, b) => a.duration - b.duration)[0]
    assert.equal(element, ['', '', 'frost', 'lava', 'tide', 'bloom', 'sword', 'thunder'][i])
    Object.assign(g.player, { x, z })
    for (let n = 0; n < 75; n++) g.field(1 / 60)
    assert.equal(g.player.life, g.stat.life)
    for (let n = 0; n < 23; n++) g.field(1 / 60)
    assert(g.player.life < g.stat.life)
    if (i === 2) assert(g.player.slow > 0)
    if (i === 3) assert(g.zones.some(v => v.kind === 'toxin'))
    if (i === 4) assert(g.shots.length === 3)
    g.enter(i)
    Object.assign(g.player, { x: 0, z: 0 })
    g.mode = 'fight'
    g.terrainCast()
    Object.assign(g.player, { x: 9, z: 0 })
    for (let n = 0; n < 180; n++) g.field(1 / 60)
    assert.equal(g.player.life, g.stat.life)
  }
})
test('寒渊四件与冰莲的冰封都能打断冲刺，首支冰枪双倍，单纯眩晕与减速不算冰封', () => {
  const s = practiceSave()
  s.items = [0, 1, 2, 3].map(n => item(n, 1))
  s.next = 5
  const shot = source => {
    const g = combat(1988, structuredClone(s))
    g.bind(14, 0)
    const e = g.spawn(0, { x: 0, z: 2 }, false, false, true)
    e.hp = e.max = 50000
    e.dash = 0.55
    if (source === 'armour') {
      g.armourTime = 0.01
      g.step(1 / 60, idle())
    }
    if (source === 'lotus') g.cast(4, idle())
    if (source === 'debuff') {
      e.chill = 2
      e.stun = 1
    }
    const after = e.hp
    g.random = () => 0.5
    assert(g.cast(14, idle()))
    g.shots = g.shots.filter(q => q.kind === 14 && Math.abs(q.a) < 0.01)
    for (let t = 0; t < 11; t++) g.moveShots(1 / 60)
    return { damage: after - e.hp, dash: e.dash }
  }
  const base = shot('none'),
    ice = shot('lotus'),
    set = shot('armour')
  assert(base.damage > 0)
  assert.equal(ice.damage, set.damage)
  assert(Math.abs(ice.damage - 2 * base.damage) <= 1)
  assert.equal(shot('debuff').damage, base.damage)
  assert.equal(ice.dash, 0)
  assert.equal(set.dash, 0)
})
