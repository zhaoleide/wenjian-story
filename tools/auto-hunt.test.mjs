import assert from 'node:assert/strict'
import { test } from 'node:test'
import {
  Game,
  around,
  gate,
  habitats,
  idle,
  markersByDomain,
  newSave,
  realmOf,
  respawnTime,
  threshold,
} from './logic.mjs'
import { advanced, equipped, setup, snapshot } from './pilgrim.mjs'

function play(g, seconds, inspect = () => {}) {
  const input = idle()
  for (let frame = 0; frame < Math.round(seconds * 60); frame++) {
    g.step(1 / 60, input)
    inspect(frame)
    g.events.length = g.notices.length = 0
  }
  assert.deepEqual(input, idle(), 'the automatic controls must not leak into player input')
}

test('空卷从照水镇挂机，实际出招、拾取、升级，等第一群复活后再刷', () => {
  const g = new Game(newSave(), 47)
  assert.equal(g.autoHunt.active, false)
  const start = { ...g.wild.position }
  const gates = around(start, 25).filter(gate)
  assert.equal(gates.length, 4)
  assert(g.autoHunt.start())
  const casts = new Set(),
    lastKill = new Map(),
    returned = new Set()
  let furthest = 0
  play(g, 120, () => {
    furthest = Math.max(furthest, Math.hypot(g.wild.position.x - start.x, g.wild.position.z - start.z))
    for (const event of g.events) {
      if (event.kind === 'cast') casts.add(event.art)
      if (event.kind === 'slash') casts.add(0)
    }
    for (const h of gates) {
      if (g.wild.cleared(h) && !lastKill.has(h.id)) lastKill.set(h.id, g.time)
      if (lastKill.has(h.id) && g.mobs.some(e => e.wild?.pack === h && e.wild.state === 'chase')) {
        assert(g.time - lastKill.get(h.id) >= respawnTime(h) - 0.001)
        returned.add(h.id)
      }
    }
  })
  const s = snapshot(g),
    report = g.state().autoHunt
  assert.equal(report.active, true)
  assert.equal(g.mode, 'ready')
  assert(!g.journey.newArt && !g.journey.scene)
  assert.deepEqual([s.step, s.ending, s.stage], [0, 0, 0])
  assert.equal(Math.round(g.time), 120)
  assert(casts.has(0) && casts.has(1) && casts.has(2))
  assert(s.level >= 3 && s.kills > 90 && s.stones > 0)
  assert(s.items.every(Boolean) && s.stash.length)
  assert.equal(lastKill.size, 4)
  assert(returned.size > 0)
  assert(furthest < 41)
  let xp = s.exp
  for (let i = 1; i < s.level; i++) xp += threshold(i)
  assert.equal(report.xp, xp)
  assert.equal(report.kills, s.kills)
  assert.equal(report.stones, s.stones)
  assert.equal(report.gear, s.stash.length + 4)
  assert.equal(report.levels, s.level - 1)
  assert.equal(report.seconds, 120)
  const resumed = new Game(s, 42)
  assert(!resumed.autoHunt.active)
  assert.equal(resumed.save.kills, s.kills)
  assert.deepEqual(snapshot(resumed).wild.cooling, s.wild.cooling)
})

test('五界均可按周边普通怪群的独立计时等待、续刷，不替换已有装备或触发章节', () => {
  for (const zone of [-1, 0, 3, 6, 9]) {
    const s = advanced()
    s.items[0].lock = true
    if (zone >= 0) {
      const realm = realmOf(zone),
        point = markersByDomain[zone][0]
      s.sky.realm = realm
      s.sky.stops[realm - 1] = [point.x, point.z, false]
    }
    const g = new Game(s, 200 + zone)
    const equipment = structuredClone(s.items),
      chapters = s.sky.chapters.slice(),
      book = s.spellbook.slice()
    const original = g.voyage.realm
    assert(g.autoHunt.start())
    let beforeWait,
      resumed = false
    play(g, 90, frame => {
      if (frame % 10) return
      const report = g.autoHunt.state()
      if (report.phase === 'wait' && report.remaining > 0) beforeWait = g.kills
      if (beforeWait && g.kills > beforeWait) resumed = true
    })
    assert(resumed, 'waiting for and fighting the next patrol in realm ' + original)
    assert(g.autoHunt.active && !g.journey.scene && !g.voyage.battle && !g.voyage.run)
    assert.equal(g.voyage.realm, original)
    assert.deepEqual(s.items, equipment)
    assert.deepEqual(s.spellbook, book)
    assert.deepEqual(s.sky.chapters, chapters)
    assert.equal(g.autoHunt.state().xp, 0)
    assert(g.kills > 60 && s.stash.length > 0)
    snapshot(g)
  }
})

test('手动接管即时打断寻路，开关不写入存档，副本和对话不接受挂机', () => {
  const g = new Game()
  g.journey.show([[0, '对话中']])
  assert.equal(g.autoHunt.start(), false)
  g.journey.advance()
  assert(g.autoHunt.start())
  play(g, 0.2)
  assert(g.journey.guiding)
  g.step(1 / 60, { ...idle(), dx: 1 })
  assert(!g.autoHunt.active && !g.journey.guiding)
  assert(g.autoHunt.start())
  g.autoHunt.stop()
  assert(!g.autoHunt.active && !g.journey.guiding)
  assert(g.autoHunt.start())
  assert(g.enter(0))
  assert(!g.autoHunt.active)
  const dungeon = setup(5)
  assert(!dungeon.autoHunt.start())
  assert(!dungeon.autoHunt.active)
})

test('四界驿站周围的近邻巡逻队也会轮换，远处营寨不在寻路目标内', () => {
  for (const zone of [0, 3, 6, 9]) {
    const s = advanced(),
      point = markersByDomain[zone][0]
    const r = realmOf(zone)
    s.sky.realm = r
    s.sky.stops[r - 1] = [point.x, point.z, false]
    const g = new Game(s, zone + 400)
    const targets = new Set()
    assert(g.autoHunt.start())
    play(g, 36, () => {
      const state = g.autoHunt.state()
      if (state.phase === 'fight') targets.add(state.target.id)
      assert(Math.hypot(point.x - g.player.x, point.z - g.player.z) < 58)
    })
    assert(targets.size >= 5, 'only ' + targets.size + ' groups in ' + g.voyage.place)
    for (const point of markersByDomain[zone].filter(m => m.kind === 'den')) assert.equal(s.sky.marks[point.id], 0)
  }
})

test('后台推进同一场战斗，丢弃过期音画，受限的时钟不会跨天离线结算', () => {
  const a = new Game(newSave(), 142),
    b = new Game(newSave(), 142)
  a.autoHunt.advanceHidden(10)
  assert.equal(a.time, 0)
  assert(a.autoHunt.start() && b.autoHunt.start())
  a.autoHunt.advanceHidden(12)
  play(b, 12)
  assert(a.kills > 0)
  assert.deepEqual(snapshot(a), snapshot(b))
  assert.deepEqual(a.autoHunt.state(), b.autoHunt.state())
  assert(!a.events.length && !a.notices.length)
  a.autoHunt.advanceHidden(86400)
  assert.equal(a.autoHunt.state().seconds, 72)
  a.autoHunt.stop()
  const end = a.time
  a.autoHunt.advanceHidden(30)
  assert.equal(a.time, end)
})

test('刚领悟功法时从手动战斗转入挂机，旧提示延至手动接管后，自动领悟不打断下一群', () => {
  const g = new Game(newSave(), 219)
  for (let i = 0; i < 134; i++) g.step(1 / 60, { ...idle(), dx: 1 })
  assert(g.inCombat)
  g.gain(threshold(1))
  assert.deepEqual(g.journey.unlocked, [1])
  assert(g.autoHunt.start())
  play(g, 50)
  assert(g.autoHunt.active && !g.journey.newArt && g.kills > 36)
  assert.deepEqual(g.journey.unlocked, [1])
  for (let i = 0; i < 600 && (g.inCombat || g.wild.aftermath); i++) g.step(1 / 60, idle())
  g.autoHunt.stop()
  assert.equal(g.journey.newArt, 1)
})

test('挂机照常消耗还灵丹并受冷却限制，阵亡后停止，复活不会自行重开', () => {
  const g = new Game(newSave(), 131)
  assert(g.autoHunt.start())
  play(g, 1.1)
  assert(g.inCombat)
  g.player.life = 1
  g.player.invul = 1
  play(g, 0.2)
  assert(g.autoHunt.active && g.player.life > 1 && g.cds[7] > 0)
  const after = g.player.bottles
  assert(after < 3)
  g.player.life = 1
  play(g, 0.2)
  assert.equal(g.player.bottles, after)
  g.player.invul = 0
  g.hurtPlayer(1e6)
  assert.equal(g.mode, 'fallen')
  assert(!g.autoHunt.active)
  const kills = snapshot(g).kills
  assert(g.enter(0))
  play(g, 2)
  assert(!g.autoHunt.active && g.save.kills === kills)
})

test('临时挂机航线保留玩家的路标、灯愿和风雷试炼追踪', () => {
  for (const trial of [false, true]) {
    const s = equipped(3)
    s.step = 1
    const g = new Game(s, 45)
    if (trial) g.journey.tempest.guide()
    else g.journey.guide(true)
    g.journey.stop()
    assert(g.wild.mark({ x: 12, z: 75 }, '唐梨'))
    const original = g.journey.target.id
    assert.equal(g.journey.tempest.tracking, trial)
    assert.equal(g.journey.targetWish, !trial)
    assert(g.autoHunt.start())
    play(g, 6)
    assert(g.kills)
    g.autoHunt.stop()
    assert.equal(g.wild.pin?.label, '唐梨')
    assert.equal(g.journey.target.id, original)
    assert.equal(g.journey.tempest.tracking, trial)
    assert.equal(g.journey.targetWish, !trial)
  }
})

test('遇上主动围攻的妖寨，挂机栏显示真实地点', () => {
  const h = habitats.find(h => h.site?.kind === 'den' && h.zone === 0)
  const m = markersByDomain[0].find(p => p.kind === 'den')
  for (const spot of [h, m]) {
    const s = advanced()
    if (spot === m) {
      s.sky.realm = 1
      s.sky.stops[0] = [m.x, m.z, false]
    }
    const g = new Game(s, 42)
    if (spot === h) Object.assign(g.player, g.wild.local(h))
    play(g, 0.1)
    if (spot === m) g.voyage.alert(g.mobs.find(e => e.away?.patrol?.den === m))
    assert(g.inCombat && g.autoHunt.start())
    play(g, 0.02)
    assert.equal(g.autoHunt.state().target.name, spot === h ? h.site.name : m.name)
  }
})
