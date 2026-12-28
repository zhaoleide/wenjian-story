import { strict as assert } from 'node:assert'
import { test } from 'node:test'
import { trial } from './balance.mjs'
import {
  Game,
  Drill,
  lessons,
  newSave,
  idle,
  frontier,
  books,
  parseProgress,
  learned,
  threshold,
  spellIds,
  skills,
  wishesDone,
  roads,
  at,
  wall,
  routeTo,
  eraLevels,
} from './logic.mjs'
const snap = g => parseProgress(JSON.stringify(g.snapshot()))
const tick = (g, n, input = idle()) => {
  for (let i = 0; i < n; i++) g.step(1 / 60, input)
}
const away = (p, q) => Math.hypot(p.x - q.x, p.z - q.z)

test('照水镇是安全区，只有基础剑术、闪避和丹药。1 至 23 级逐次解锁，未学会时不可释放或装配', () => {
  const g = new Game(undefined, 411),
    s = g.save
  assert.equal(g.journey.q.action, '找唐梨取灯')
  assert.equal(g.mobs.length, 0)
  tick(g, 960)
  assert.equal(g.player.life, g.stat.life)
  assert(
    g.mobs.length > 0 && g.mobs.every(e => e.wild?.state === 'patrol' && away(g.journey.route.sites[0], e) >= 12.8)
  )
  assert(!g.inCombat)
  for (let level = 1; level <= 23; level++) {
    assert.equal(s.level, level)
    const known = learned(level)
    assert.deepEqual(s.spellbook, known.slice(0, 5))
    assert(snap(g))
    for (const n of spellIds)
      if (!known.includes(n)) {
        assert(!g.bind(n, 0))
        assert(!g.train(n))
        assert(!g.cast(n, idle()))
      }
    assert(!g.bind(1, 5))
    if (level < 23) g.gain(threshold(level))
  }
  assert.equal(learned(23).length, 20)
  assert.deepEqual(
    spellIds.map(n => skills[n].lv),
    [2, 3, 4, 4, 5, 6, 7, 8, 9, 10, 11, 12, 14, 15, 16, 18, 19, 20, 22, 23]
  )
})
test('八条主路和岔路均可通行。桥两端和中心不越界，人物没有生成在建筑里', () => {
  for (let i = 0; i < 8; i++) {
    const road = roads[i]
    assert.equal(road.bridges.length, 12)
    assert.equal(road.sites.length, 10)
    for (const b of road.bridges) {
      for (let t = b.start - 1.4; t < b.end + 1.4; t += 0.08) {
        const p = { x: b.from.x + t * b.dx, z: b.from.z + t * b.dz },
          v = { ...p }
        wall(v, road.island)
        assert(away(p, v) < 0.001, 'bridge blocked ' + i + ' ' + b.to.id)
      }
    }
    for (const a of road.sites)
      for (const z of road.sites) {
        const path = routeTo(road, a, z)
        assert(away(path.at(-1), z) < 0.001)
        assert(path.every(p => Number.isFinite(p.x + p.z)))
      }
    for (const q of books[i].steps) {
      const p = at(i, ...q.at)
      const a = { ...p }
      wall(a, road.island)
      assert(away(p, a) < 1.6)
    }
  }
})
test('全主线无需刷级，八位首领按序解锁，所有任务点可恢复，初入第一重天不能跳章', () => {
  const keys = new Set()
  const r = trial(17, {
    record(g) {
      const s = snap(g),
        j = g.journey
      const key = g.index + '-' + s.step
      if (!keys.has(key)) {
        keys.add(key)
        const restored = new Game(s, 684)
        assert.equal(restored.index, g.index)
        assert.equal(restored.journey.q.type, j.q.type)
        assert.equal(restored.journey.q.action, j.q.action)
        assert.deepEqual(restored.save.choices, s.choices)
        assert.equal(frontier(restored.save), g.index)
        assert.equal(restored.mobs.length, 0)
        assert(!restored.unlocked(g.index + 1, 0))
        assert(!restored.unlocked(0, 1))
      }
    },
  })
  assert.equal(
    keys.size,
    books.reduce((t, b) => t + b.steps.length, 0)
  )
  assert.equal(r.game.mode, 'clear')
  assert.equal(r.game.save.ending, 2)
  assert.equal(wishesDone(r.game.save), 0)
  assert.deepEqual(r.game.save.clears, Array(8).fill(1))
  assert.equal(r.game.save.choices[0], 2)
  assert.equal(r.game.save.choices[3], 2)
  assert.equal(r.game.save.choices[6], 2)
  assert(r.game.save.level >= 23)
  assert.equal(r.learnedAt.length, 20)
  assert.equal(r.learnedAt[0][0], 1)
  assert.equal(r.learnedAt[19][0], 8)
  assert(r.game.enter(0, 1))
  assert.equal(r.game.level, 1 + eraLevels)
  assert(!r.game.enter(1, 1))
})
test('护送途中纸鹤会等候，敲错顺序只重置阵法，离开守阵区域计时暂停', () => {
  let escort = false,
    seal = false,
    lantern = false
  trial(4, {
    stop: 3,
    record(g) {
      const j = g.journey
      if (j.escort && !escort) {
        const p = g.player
        const old = { x: p.x, z: p.z }
        Object.assign(p, at(1, 1, 0, 5))
        const where = { ...j.escort }
        tick(g, 180)
        assert(away(where, j.escort) < 0.01)
        Object.assign(p, old)
        escort = true
      }
      if (g.save.seals === 2 && !seal) {
        const wrong = j.markers().find(m => m.priority === 'bell' && m.id !== j.target.id)
        const old = g.save.step
        Object.assign(g.player, { x: wrong.x, z: wrong.z })
        j.interact()
        assert.equal(g.save.seals, 1)
        assert.equal(g.save.step, old)
        seal = true
      }
      if (j.encounter?.trial === 'guard' && !lantern) {
        const z = j.encounter,
          old = { x: g.player.x, z: g.player.z }
        Object.assign(g.player, at(g.index, z.site, 6, 2))
        assert(away(z.center, g.player) > 4.6)
        const n = z.defend
        tick(g, 24)
        assert.equal(z.defend, n)
        Object.assign(g.player, old)
        tick(g, 2)
        assert(z.defend < n)
        lantern = true
      }
    },
  })
  assert(escort && seal && lantern)
})
test('八段可选灯愿写入独立信物，达成第三种结局，回访早期章节不重复赠送', () => {
  const r = trial(12, { side: true })
  const g = r.game
  assert.equal(g.save.ending, 3)
  assert.equal(g.save.wishes.filter(n => n === 2).length, 8)
  assert.equal(r.results.at(-1).result, 'clear')
  assert(g.enter(0, 0))
  assert(!g.journey.active && !g.journey.sideOpen)
  assert(!g.journey.markers().find(m => m.id === 'wish'))
  assert(snap(g))
  const s = g.snapshot()
  s.wishes.fill(0)
  assert(!parseProgress(JSON.stringify(s)))
})
test('角色死亡或回访旧地图不会重置主线、抢先完成尚未作答的章节或污染灯愿', () => {
  let checked = false
  trial(7, {
    stop: 2,
    record(g) {
      if (g.index !== 1 || g.save.step !== 3 || checked) return
      const test = new Game(snap(g), 2)
      assert(test.enter(0))
      assert(!test.journey.active)
      assert(!test.enter(2))
      assert(test.enter(1))
      assert.equal(test.save.step, 3)
      test.player.life = 1
      test.hurtPlayer(50)
      assert.equal(test.mode, 'fallen')
      assert(test.enter(1))
      assert.equal(test.save.step, 3)
      assert.equal(test.journey.q.type, 'carry')
      assert(test.player.life === test.stat.life)
      checked = true
    },
  })
  assert(checked)
})
test('旧版或无效状态拒绝导入，未到达章节无法标记支线完成，终章条件不能越过', () => {
  const v = newSave()
  for (const change of [
    { v: 1 },
    { step: 15 },
    { step: 4 },
    { seals: 1 },
    { choices: [2, ...Array(7).fill(0)] },
    { wishes: Array(8).fill(2) },
    { ending: 1 },
    { opened: Array(8).fill(true) },
    { spellbook: [1] },
    { level: 4 },
  ]) {
    assert(!parseProgress(JSON.stringify({ ...v, ...change })))
  }
  const g = trial(16, { ending: 0 }).game
  assert.equal(g.save.ending, 1)
  const f = g.snapshot()
  assert(parseProgress(JSON.stringify(f)))
  f.clears[7] = 0
  f.ending = 0
  f.step = books[7].steps.length - 1
  const j = new Game(f).journey
  Object.assign(j.g.player, { x: 0, z: 1 })
  j.interact()
  j.advance(-1, true)
  assert(j.asking)
  j.advance(2)
  assert(j.asking)
  assert.equal(j.s.ending, 0)
})

test('走到桥对岸或回到村中后仍能召回纸鹤，一步步继续护送', () => {
  const checked = new Set()
  trial(45, {
    record(g) {
      if (!g.journey.escort || checked.has(g.index)) return
      checked.add(g.index)
      const save = snap(g)
      for (const site of [0, 2, 4]) {
        const w = new Game(structuredClone(save), 8)
        const j = w.journey
        Object.assign(w.player, { x: j.main.x, z: j.main.z + 1.55 })
        j.interact()
        j.advance(-1, true)
        assert(j.escort)
        Object.assign(w.player, at(g.index, site, 0, -1))
        j.guide()
        for (let k = 0; k < 1750 && j.escort; k++) w.step(1 / 60, idle())
        assert(
          !j.escort,
          JSON.stringify({ chapter: g.index, site, path: j.path, fox: j.escort, hero: w.state().hero })
        )
        assert.equal(w.save.step, save.step + 1)
      }
    },
  })
  assert.equal(checked.size, 3)
})
test('通关后重看三段结局，原结局、进度和所有装备保持原样', () => {
  const { game: g } = trial(6, { side: true })
  const j = g.journey,
    save = snap(g)
  for (const choice of [0, 1, 2]) {
    j.recall()
    j.advance(-1, true)
    assert(j.asking && j.scene.memory)
    j.advance(choice)
    assert.equal(j.scene.painting, 'end' + (choice + 1))
    while (j.scene) j.advance()
    assert.deepEqual(snap(g), save)
  }
})
test('护盾在进入遭遇后不会失去时限，重新开盾仍会正常结束', () => {
  const s = newSave()
  s.level = 6
  s.spellbook = learned(s.level).slice(0, 5)
  const g = new Game(s, 6)
  const j = g.journey
  assert(g.bind(9, 4))
  assert(g.cast(9, idle()))
  assert(g.player.shield > 0)
  j.startBattle('hunt', at(0, 1), 3, 1)
  tick(g, 311)
  assert.equal(g.player.shield, 0)
})

test('未学会的功法无法试招。20 招分别在单敌和群敌下可命中，不写回人物与战利品', () => {
  const g = new Game(undefined, 23)
  assert.throws(() => new Drill(g, 1, false), /尚未领悟/)
  g.gain(1e7)
  g.spawnItem(g.player, 3)
  g.player.life = 12
  const state = g.state(),
    v = snap(g)
  for (const id of spellIds)
    for (const single of [true, false]) {
      assert(lessons[id])
      const drill = new Drill(g, id, single)
      for (let n = 0; n < 430; n++) {
        drill.step(1 / 60)
        drill.game.events = []
      }
      const s = drill.state()
      assert(s.hits > 0 && s.damage > 0, JSON.stringify(s))
      assert(s.targets <= (single ? 1 : 5))
      if (id === 1) assert.equal(s.hits, 7)
      if (id === 15) assert.equal(s.hits, 24)
      assert.deepEqual(snap(g), v)
      assert.deepEqual(g.state(), state)
    }
})

test('通关后在旧章答错可以再试。领取前后分别读档，四盏灯能在回想中照亮另一条归路', () => {
  let g = trial(20, { ending: 1 }).game
  assert.equal(g.save.ending, 2)
  for (const i of [1, 2, 5, 7]) {
    assert(g.enter(i))
    const visit = () => {
      const p = g.journey.side
      Object.assign(g.player, { x: p.x, z: p.z + 1.55 })
      assert.equal(g.journey.near.id, 'wish')
      g.journey.interact()
    }
    const j = g.journey
    const opts = books[i].wish.options
    // v4 保存实际落脚点。先走到委托人身边，再对照答错前后的所有字段。
    const p = j.side
    Object.assign(g.player, { x: p.x, z: p.z + 1.55 })
    const before = snap(g)
    visit()
    j.advance(-1, true)
    assert(j.asking)
    const wrong = opts.findIndex(o => o.retry)
    if (wrong >= 0) {
      j.advance(wrong)
      assert(j.scene && !j.asking)
      j.advance()
      assert.equal(j.scene.cursor, 0)
      assert.deepEqual(snap(g), before)
      j.advance(-1, true)
    }
    if (i === 7) {
      j.scene = undefined
      for (const n of [0, 1]) {
        const other = new Game(structuredClone(before))
        Object.assign(other.player, { x: g.player.x, z: g.player.z })
        other.journey.interact()
        other.journey.advance(-1, true)
        other.journey.advance(n)
        assert.equal(other.journey.read[1], opts[n].response[0][1])
        other.journey.advance()
        assert.equal(other.save.wishes[i], 1)
      }
      visit()
      j.advance(-1, true)
    }
    j.advance(opts.findIndex(o => !o.retry))
    j.advance()
    assert.equal(g.save.wishes[i], 1)
    assert.equal(g.save.stones, before.stones)
    g = new Game(snap(g), i)
    visit()
    while (g.journey.scene) g.journey.advance()
    assert.equal(g.save.wishes[i], 2)
    assert.equal(g.save.stones, before.stones + 70 + i * 18)
    assert.equal(g.drops.length, 1)
    const after = snap(g)
    assert.equal(after.stash.length, before.stash.length + 1)
    g = new Game(after, i)
    assert(!g.journey.sideOpen)
    assert(!g.journey.markers().some(m => m.id === 'wish'))
    assert.equal(g.save.ending, 2)
    const k = g.journey
    k.recall()
    k.advance(-1, true)
    k.advance(2)
    if (i !== 7) assert(k.asking)
    else {
      assert.equal(k.scene.painting, 'end3')
      assert(k.scene.lines.some(([, str]) => str.includes('阿蒲、杜三、柳师傅、照夜')))
      while (k.scene) k.advance()
    }
    assert.deepEqual(snap(g), after)
  }
})

test('宝箱开过即记录，切到旧章再回来不重抽掉落，也不改动当前任务', () => {
  const seen = new Set()
  trial(71, {
    record(g) {
      const i = g.index
      if (seen.has(i) || g.save.step < 2) return
      const copy = new Game(snap(g))
      assert(!copy.chest.open)
      const step = copy.save.step
      Object.assign(copy.player, { x: copy.chest.x, z: copy.chest.z })
      tick(copy, 1)
      assert(copy.chest.open && copy.save.opened[i])
      assert.equal(copy.drops.length, 1)
      const restored = new Game(snap(copy))
      assert(restored.enter(0) && restored.enter(i))
      assert.equal(restored.save.step, step)
      assert(restored.chest.open)
      Object.assign(restored.player, { x: copy.chest.x, z: copy.chest.z })
      tick(restored, 1)
      assert.equal(restored.drops.length, 0)
      assert.deepEqual(restored.save.stash, snap(copy).stash)
      seen.add(i)
    },
  })
  assert.equal(seen.size, 8)
})
