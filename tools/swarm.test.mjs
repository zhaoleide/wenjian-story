import assert from 'node:assert/strict'
import { test } from 'node:test'
import {
  Game,
  Chart,
  newSave,
  parseProgress,
  idle,
  learned,
  skills,
  habitats,
  places,
  groupAt,
  recommend,
  gate,
  gateName,
  huntLevel,
  suggested,
} from './logic.mjs'

const read = s => parseProgress(JSON.stringify(s))
const dist = (a, b) => Math.hypot(a.x - b.x, a.z - b.z)
const pack = (g, h) => g.mobs.filter(e => e.hp > 0 && e.wild?.pack === h)
const chasing = g => g.mobs.filter(e => e.hp > 0 && e.wild?.state === 'chase')
const east = { dx: 1 },
  diagonal = { dx: 1, dz: 1 }
function novice(level = 1, seed = 213) {
  const s = newSave()
  s.level = level
  s.spellbook = learned(level).slice(0, 5)
  return new Game(s, seed)
}
function tick(g, frames, action = {}) {
  const input = { ...idle(), ...action }
  for (let i = 0; i < frames; i++) g.step(1 / 60, input)
}
function field(g, p, frames = 96) {
  Object.assign(g.player, g.wild.local(p))
  tick(g, frames)
}
function note(g, place) {
  const chart = new Chart()
  chart.handle(
    g,
    'spot-' + place.id,
    () => {},
    () => {}
  )
  return chart.html(g)
}
test('照水镇东门，18 名追兵从八面合围，借雷消耗一次并恢复原技能栏', () => {
  for (const level of [1, 2, 3]) {
    const g = novice(level)
    const book = [...g.save.spellbook]
    if (level < 3) assert(!g.cast(2, idle()))
    tick(g, 135, east)
    const enemies = chasing(g)
    assert.equal(enemies.length, 18)
    assert.equal(enemies.filter(e => e.wild.swarm).length, 15)
    const initial = enemies.filter(e => dist(e, g.player) < 4.6).length
    tick(g, 125)
    const close = enemies.filter(e => dist(e, g.player) < 5.6)
    const bearings = close.map(
      e => Math.floor(4 + (4 * Math.atan2(e.z - g.player.z, e.x - g.player.x)) / Math.PI) % 8
    )
    assert.equal(new Set(bearings).size, 8)
    assert(close.length > initial && close.length >= 16)
    assert(g.player.life > g.stat.life * 0.64)
    assert.equal(g.wild.borrowed, level < 3)
    g.player.mp = 30
    const mp = g.player.mp
    assert(g.cast(2, idle()))
    assert(!g.cast(2, idle()))
    assert.equal(mp - g.player.mp + 3 * g.kills, skills[2].cost)
    assert.equal(g.cds[2], g.cooldown(2))
    assert(g.kills < 18)
    tick(g, 34)
    assert.equal(g.wild.surge.kills, g.kills)
    if (level < 3) assert(g.kills > 0 && g.kills < 18)
    for (let i = 0; i < 720 && g.inCombat; i++) tick(g, 1, { attack: true })
    assert.equal(g.kills, 18)
    assert.equal(g.events.filter(v => v.kind === 'death').length, 18)
    assert.equal(g.notices.filter(n => n.text === 'surge').length, 1)
    assert(!g.inCombat && !g.wild.borrowed)
    assert.deepEqual(g.save.spellbook, book)
    const s = read(g.snapshot())
    assert(s.stash.length > 0 && s.stones > 0)
    assert.equal(s.exp, 63)
    assert(s.stash.some(t => t.slot === 0) && s.stash.some(t => t.slot === 1))
    assert.equal(s.level, level)
    assert.deepEqual(s.wild.cooling, [[enemies[0].wild.pack.id, (1 << 18) - 1, 36]])
    tick(g, 320)
    if (level < 3) assert(!g.cast(2, idle()))
    assert.equal(g.kills, 18)
    assert(!g.wild.surge)
  }
})
function earnThunder(seed) {
  const g = novice(1, seed)
  let last = g.stat.power
  const gates = new Set()
  for (const level of [1, 2, 2, 3]) {
    const h = recommend(g)
    assert(h && gate(h) && h.zone === 0)
    gates.add(h.id)
    assert(g.wild.headFor(h, gateName(h)))
    for (let i = 0; i < 300 && g.journey.guiding; i++) tick(g, 1)
    tick(g, 26)
    assert.equal(chasing(g).length, 18)
    for (let i = 0; i < 900 && g.inCombat; i++) {
      if (i % 18 === 0) {
        if (g.player.life < g.stat.life * 0.55) g.cast(7, idle())
        if (!g.cast(2, idle())) g.cast(1, idle())
      }
      tick(g, 1, { attack: i > 5 })
    }
    assert(!g.inCombat && g.mode === 'ready')
    tick(g, 190)
    if (g.journey.newArt) g.journey.dismissArt()
    g.collect()
    const stored = JSON.stringify(g.save)
    const gain = g.box.bestGain()
    assert.equal(JSON.stringify(g.save), stored)
    const power = g.stat.power
    g.box.best()
    g.refresh()
    assert.equal(g.stat.power, power + gain)
    assert(g.stat.power >= last)
    last = g.stat.power
    assert.equal(g.save.level, level)
  }
  assert.equal(gates.size, 4)
  assert.equal(g.save.kills, 72)
  assert(g.save.items.every(Boolean))
  assert(g.save.items.every(it => it.quality <= 2))
  assert(g.train(2) && g.train(2))
  assert(g.wild.warp(places[0]))
  tick(g, 2300)
  return new Game(read(g.snapshot()), seed)
}
test('零装备引三群不能秒，清退四门换装再战一雷斩五十余妖，脱战后才弹出领悟', () => {
  for (const wait of [0, 60, 180]) {
    const rookie = novice(1, 47 + wait)
    tick(rookie, wait)
    tick(rookie, 180, diagonal)
    tick(rookie, 110)
    assert.equal(chasing(rookie).length, 58)
    assert(rookie.cast(2, idle()))
    tick(rookie, 33)
    assert(rookie.kills < 12 && rookie.inCombat)
    const g = earnThunder(47 + wait)
    tick(g, wait)
    tick(g, 180, diagonal)
    tick(g, 110)
    const group = chasing(g)
    assert.equal(new Set(group.map(e => e.wild.pack)).size, 3)
    assert.equal(group.length, 58)
    const quiet = g.mobs.filter(e => e.wild.state === 'patrol')
    assert(g.cast(2, idle()))
    tick(g, 33)
    assert(g.kills >= 50 && g.kills <= 58)
    assert.equal(g.wild.surge.kills, g.kills)
    assert(!g.journey.newArt)
    assert(quiet.every(e => e.hp === e.max))
    for (let t = 0; t < 420 && g.inCombat; t++) {
      assert(!g.journey.newArt)
      tick(g, 1, { attack: true })
    }
    assert(!g.inCombat)
    assert.equal(g.kills, 58)
    assert.equal(g.save.level, 4)
    assert.equal(g.events.filter(v => v.kind === 'death').length, 58)
    assert.deepEqual(g.save.spellbook, learned(4))
    tick(g, 54)
    assert.equal(g.journey.newArt, 8)
    assert(g.journey.dismissArt() !== false)
    assert.equal(g.journey.newArt, 16)
    g.journey.dismissArt()
    const s = read(g.snapshot())
    assert.equal(s.step, 0)
    assert.equal(s.wild.cooling.length, 3)
    const restored = new Game(s)
    tick(restored, 150)
    assert.equal(restored.save.kills, 72 + 58)
    assert(!restored.inCombat && !restored.wild.surge)
    assert.deepEqual(read(restored.snapshot()).stash, s.stash)
  }
})
test('八门雷法各自独立击破赤狐窟 29 妖，精英仍在，地图显示剩余数量，清寨保底只发一次', () => {
  const h = groupAt(places[5])
  for (const id of [2, 16, 17, 18, 19, 20, 21, 22]) {
    const g = novice(23, 23 + id)
    assert(g.bind(id, 0))
    assert(note(g, h.site).includes('30 只'))
    field(g, h)
    assert.equal(pack(g, h).length, 30)
    assert(g.cast(id, idle()))
    tick(g, 60)
    assert.equal(g.wild.surge?.art, id)
    assert.equal(g.wild.surge.kills, 29, skills[id].name)
    const left = pack(g, h)
    assert.equal(left.length, 1)
    assert(left[0].elite)
    assert.equal(g.wild.visits[h.site.id], 0)
    assert(note(g, h.site).includes('剩 1 只'))
    const one = read(g.snapshot())
    assert(one.wild.cooling.some(row => row[0] === h.id && row[1] === (1 << 30) - 2))
    const copy = new Game(one)
    tick(copy, 30)
    assert.equal(pack(copy, h).length, 1)
    assert.equal(copy.wild.living(h), 1)
    const leader = pack(copy, h)[0],
      before = copy.save.next
    copy.hurt(leader, 100000, 1)
    copy.hurt(leader, 100000, 1)
    tick(copy, 3)
    const result = read(copy.snapshot())
    assert.equal(result.wild.visits[h.site.id], 1)
    assert.equal(copy.wild.living(h), 0)
    assert(note(copy, h.site).includes('秒后刷新'))
    assert(result.stash.some(i => i.uid >= before && i.quality >= 3 && i.slot === h.site.slot))
  }
})
test('不足八敌时不借雷，未装配时不能借用，非雷法不引群雷', () => {
  const g = novice()
  tick(g, 135, east)
  for (const e of chasing(g).slice(7)) g.hurt(e, 100000, 1)
  tick(g, 2)
  assert.equal(chasing(g).length, 7)
  assert(!g.wild.borrowed && !g.cast(2, idle()))
  const v = novice(23)
  assert(v.bind(22, 1) && !v.save.spellbook.includes(2))
  field(v, places[5])
  assert(!v.wild.borrowed && !v.cast(2, idle()))
  assert(v.cast(1, idle()))
  tick(v, 120)
  assert(!v.wild.surge)
  assert(pack(v, groupAt(places[5])).length > 0)
  const r = novice(1)
  tick(r, 135, east)
  r.player.mp = skills[2].cost - 1
  assert(r.wild.borrowed && !r.cast(2, idle()))
  assert.equal(r.cds[2], 0)
})
test('借雷不波及安全区，不在御剑、妖王或剧情战生效，远超自身等级的群妖可扛住雷击', () => {
  const g = novice()
  tick(g, 124, east)
  assert(g.cast(2, idle()))
  const at = g.kills
  tick(g, 60, { dx: -1 })
  assert(g.wild.shelter && !g.wild.borrowed && !g.inCombat)
  assert.equal(g.kills, at)
  assert(g.wild.toggle())
  field(g, places[5])
  assert(!g.cast(2, idle()) && !g.wild.borrowed)
  const r = novice()
  field(r, places[4], 12)
  assert(r.wild.lord && !r.cast(2, idle()))
  const f = novice(3)
  f.mode = 'fight'
  for (let i = 0; i < 16; i++) f.spawn(0, { ...f.player, x: f.player.x + 0.1 * i }, false, false, true)
  assert(f.cast(2, idle()))
  assert(!f.wild.surge && f.kills <= 8)
  const red = novice(1)
  field(red, places[110], 5)
  assert(red.wild.borrowed && red.cast(2, idle()))
  tick(red, 31)
  assert.equal(red.kills, 0)
})
test('越级战斗中雷光散去后，引雷提示与二次扩散共用 1.75 秒间隔', () => {
  for (const frames of [90, 106]) {
    const g = novice(17)
    assert(g.bind(16, 0))
    field(g, places[95], 34)
    assert(g.wild.canConduct && g.cast(16, idle()))
    for (let i = 0; i < 60 && !g.wild.surge; i++) tick(g, 1)
    const first = g.wild.surge
    assert(first && !g.wild.canConduct)
    tick(g, frames)
    assert(!g.wild.aftermath && first.kills < 3)
    assert.equal(chasing(g).length, 30)
    assert.equal(g.wild.canConduct, frames === 106)
    assert(g.cast(2, idle()))
    tick(g, 34)
    assert.equal(g.wild.surge !== first, frames === 106)
  }
})
test('v4 原整队和半队按旧槽位迁移，v5 支持第 30 位，越界或伪装版本拒绝', () => {
  const v = newSave()
  const [, den] = habitats
  const gate = habitats.find(h => h.core === 3 && !h.site)
  assert.equal(den.site.kind, 'den')
  assert(habitats.every(h => h.core <= h.size && h.size <= 30))
  v.wild.cooling = [
    [den.id, 255, 55],
    [gate.id, 5, 17],
  ]
  const old = read({ ...v, v: 4 })
  assert.deepEqual(old.wild.cooling, [
    [den.id, (1 << 30) - 1, 55],
    [gate.id, 5, 17],
  ])
  assert.deepEqual(read(v).wild.cooling, v.wild.cooling)
  const g = new Game(old)
  field(g, den, 5)
  assert.equal(pack(g, den).length, 0)
  assert.equal(g.wild.living(gate), gate.size - 2)
  assert.deepEqual(read(g.snapshot()).wild.cooling, old.wild.cooling)
  v.wild.cooling = [[den.id, 1 << 29, 1]]
  assert(!read({ ...v, v: 4 }) && read(v))
  v.wild.cooling = [[den.id, 1 << 30, 1]]
  assert(!read(v))
  assert(!read({ ...newSave(), v: 6 }))
})

test('同样的三级修为与雷法，空装折在赤狐窟，四门装备撑过首领，换上掉落的仙剑重返三群', () => {
  const g = earnThunder(47),
    s = read(g.snapshot())
  s.stash.push(...s.items)
  s.items.fill(null)
  const bare = new Game(s, 47)
  const attack = a => {
    assert(a.wild.headFor(places[5], places[5].name))
    for (let i = 0; i < 4200 && a.journey.guiding; i++) tick(a, 1)
    tick(a, 26)
    assert.equal(a.wild.threat().level, 3)
    assert.equal(a.wild.threat().count, 30)
    const power = a.stat.power,
      rating = a.wild.threat().rating
    assert.equal(power < rating, a === bare)
    for (let t = 0; t < 1600 && a.inCombat && a.mode !== 'fallen'; t++) {
      if (t % 18 === 0 && !(a.player.life < a.stat.life * 0.55 && a.cast(7, idle()))) {
        if (!a.cast(2, idle())) for (const id of a.save.spellbook) if (a.cast(id, idle())) break
      }
      tick(a, 1, { attack: t > 5 })
    }
  }
  attack(bare)
  assert.equal(bare.mode, 'fallen')
  assert.equal(bare.wild.visits[5], 0)
  attack(g)
  assert.equal(g.mode, 'ready')
  assert.equal(g.wild.visits[5], 1)
  assert(g.notices.some(n => /^首破赤狐窟 · (地|天)品仙剑$/.test(n.text)))
  tick(g, 200)
  while (g.journey.newArt) g.journey.dismissArt()
  g.collect()
  const power = g.stat.power
  g.box.best()
  g.refresh()
  assert(g.stat.power > power && g.save.items[0].quality >= 3)
  const before = g.stat.atk
  assert(g.box.refine(g.save.items[0]))
  g.refresh()
  assert(g.stat.atk > before)
  assert(g.wild.warp(places[0]))
  tick(g, 2300)
  const back = new Game(read(g.snapshot()), 47)
  tick(back, 180, diagonal)
  tick(back, 110)
  assert.deepEqual(back.wild.threat(), { count: 58, packs: 3, level: 2, rating: suggested(2) + 200 })
  assert(back.cast(2, idle()))
  tick(back, 33)
  assert.equal(back.wild.surge.kills, 58)
  assert(!back.inCombat)
})
test('丹枫原由门外至妖寨再到妖王逐级变难，强者回乡不抬高原地怪物的等级和气血', () => {
  const g = novice(),
    higher = novice(23)
  const start = recommend(g)
  assert.equal(huntLevel(0, 0, start), 1)
  assert.deepEqual(
    [5, 6, 7, 8, 4].map(i => huntLevel(0, 0, groupAt(places[i]))),
    [3, 4, 5, 6, 7]
  )
  assert.equal(huntLevel(0, 1, start), 23)
  assert.equal(huntLevel(0, 98, groupAt(places[4])), 99)
  for (const a of [g, higher]) field(a, start, 12)
  assert.deepEqual(
    pack(g, start).map(e => [e.max, e.wild.level]),
    pack(higher, start).map(e => [e.max, e.wild.level])
  )
  assert(suggested(3, places[5]) > g.stat.power)
})
test('首领剑阵有预警，受雷击和冰封仍会落下，离开标记可无伤躲过', () => {
  for (const move of [false, true]) {
    const g = novice(5)
    g.mode = 'fight'
    const boss = g.spawn(0, { x: g.player.x + 3, z: g.player.z }, true, false, true)
    g.windup(boss, 'slam')
    assert.equal(g.zones.filter(z => z.element === 'sword').length, 3)
    assert(g.cast(2, idle()))
    g.freeze(boss, 3)
    assert(boss.cast && boss.frozen <= 0.7)
    const life = g.player.life
    for (let i = 0; i < 65; i++) g.field(1 / 60)
    assert.equal(g.player.life, life)
    if (move) g.player.x -= 3
    for (let i = 0; i < 30; i++) g.field(1 / 60)
    assert.equal(g.player.life === life, move)
    boss.phase = true
    boss.seq = 2
    g.windup(boss, 'slam')
    assert.equal(g.zones.filter(z => z.element === 'sword').length, 5)
  }
})

test('西门自动剑雨集中在追兵，按住普攻收招不误拉第二群，再次主动出剑仍能拉怪', () => {
  const g = novice(2)
  const west = habitats.find(h => gate(h) && gateName(h) === '照水镇西门')
  field(g, west, 32)
  const other = g.mobs.find(e => e.wild.pack !== west && dist(g.player, e) < 11)
  assert(other && other.wild.state === 'patrol')
  const foes = pack(g, west).sort((a, b) => dist(a, g.player) - dist(b, g.player))
  for (const e of foes.slice(1)) g.hurt(e, 5000, 1)
  assert(g.cast(1, idle()))
  assert(g.zones.filter(z => z.kind === 'blade').every(z => z.target === foes[0]))
  tick(g, 200, { attack: true })
  assert.equal(g.kills, 18)
  assert(!g.inCombat)
  tick(g, 1)
  tick(g, 65, { attack: true, aim: other })
  assert(g.inCombat && other.wild.state === 'chase')
})

test('收尾的穿透剑气不会在战斗中或脱战后越过东门误拉林地巡逻队', () => {
  for (const seed of [6, 19]) {
    const g = novice(1, seed)
    for (const total of [18, 36]) {
      const h = recommend(g)
      assert(g.wild.headFor(h, gateName(h)))
      for (let n = 0; n < 300 && g.journey.guiding; n++) tick(g, 1)
      tick(g, 26)
      assert(g.cast(2, idle()))
      tick(g, 33)
      g.cast(0, idle())
      for (let n = 0; n < 1100 && g.inCombat; n++) {
        if (n % 50 === 0 && g.player.life < g.stat.life * 0.5) g.cast(7, idle())
        tick(g, 1, { attack: true })
      }
      assert.equal(g.kills, total)
      while (g.journey.newArt) g.journey.dismissArt()
      tick(g, 160)
      assert(!g.inCombat)
      g.collect()
      g.box.best()
      g.refresh()
      tick(g, 240)
      assert(!g.inCombat)
    }
  }
})

test('最后一击与按住普攻在同一帧，清场后不自动改锁巡逻队', () => {
  const g = novice(2)
  const west = habitats.find(h => gate(h) && gateName(h) === '照水镇西门')
  field(g, west, 32)
  for (const e of pack(g, west)) g.hurt(e, 5000, 1)
  assert(g.inCombat && g.target(null)?.wild.state === 'patrol')
  tick(g, 1, { attack: true })
  assert.equal(g.shots.length, 0)
  tick(g, 80, { attack: true })
  assert.equal(g.kills, 18)
  assert(!g.inCombat)
})
