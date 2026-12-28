import { strict as assert } from 'node:assert'
import { test } from 'node:test'
import {
  Game,
  idle,
  newSave,
  parseProgress,
  spellIds,
  skills,
  books,
  Chart,
  district,
  lands,
  places,
  villages,
  biome,
  radius,
  edge,
  globalPoint,
  fromGlobal,
  habitats,
  around,
  groupAt,
  fieldLevel,
  confineToLand,
  validExpedition,
  respawnTime,
  sanctuary,
  waystone,
} from './logic.mjs'

const dist = (a, b) => Math.hypot(a.x - b.x, a.z - b.z)
const high = (level = 23) => {
  const s = newSave()
  s.level = level
  s.spellbook = spellIds.filter(n => skills[n].lv <= level).slice(0, 5)
  const g = new Game(s, 31)
  if (level >= 23) g.equipThunder(22)
  return g
}
const tick = (g, frames, keys = {}) => {
  const input = { ...idle(), ...keys }
  for (let n = 0; n < frames; n++) g.step(1 / 60, input)
}
const read = g => {
  const s = parseProgress(JSON.stringify(g.snapshot()))
  assert(s)
  return s
}
const resume = g => new Game(read(g), 443)
function fly(g, p) {
  assert(g.wild.headFor(p, p.name ?? '自定落点'))
  assert(g.wild.flying)
  for (let k = 0; k < 6800 && g.journey.guiding; k++) g.step(1 / 60, idle())
  assert(!g.journey.guiding && !g.wild.flying)
  tick(g, 10)
}
const pack = (g, h) => g.mobs.filter(e => e.hp > 0 && e.wild?.pack === h)
const direct = (g, s) => {
  Object.assign(g.player, fromGlobal(g.index, s))
  tick(g, 12)
}
const down = (g, e) => {
  g.hurt(e, 100000, 0xffffff)
  if (e.hp > 0) {
    tick(g, 2)
    g.hurt(e, 100000, 0xffffff)
  }
  assert.equal(e.hp, 0)
}

test('陆地横跨九域。所有地标可落地，区域交界和章节坐标互换不挪动落点', () => {
  assert.equal(lands.length, 9)
  assert.equal(places.length, 135)
  for (const p of places) {
    assert.equal(biome(p.x, p.z), p.zone)
    assert(radius(p.x, p.z) < edge)
    for (let i = 0; i < 8; i++) {
      const q = fromGlobal(i, p)
      confineToLand(q, i)
      assert(dist(globalPoint(i, q), p) < 0.01)
    }
  }
  const s = { x: 240, z: -240 }
  for (let i = 0; i < 8; i++) assert.deepEqual(globalPoint(i, fromGlobal(i, s)), s)
  for (const k of [-1, 1]) {
    const pt = { x: k * 2010, z: k * 1701 }
    confineToLand(pt, 5, 0.45, true)
    const v = globalPoint(5, pt)
    assert(Math.abs(radius(v.x, v.z) - (edge - 0.45)) < 0.001)
  }
})

test('野怪覆盖腹地和海边。加载半径之外的妖群不会占用活动角色数', () => {
  assert.equal(new Set(habitats.map(h => h.id)).size, habitats.length)
  const g = new Game()
  g.wild.toggle()
  let close = 0,
    n = 0,
    max = 0
  for (let x = -720; x <= 720; x += 8)
    for (let z = -720; z <= 720; z += 8) {
      if (radius(x, z) > 719.5) continue
      const d = Math.min(...around({ x, z }, 36).map(h => dist({ x, z }, h)))
      assert(d < 34)
      close += Number(d <= 20)
      n++
      if (x % 80 === 0 && z % 80 === 0) {
        direct(g, { x, z })
        max = Math.max(max, g.mobs.length)
        assert(g.mobs.every(e => dist(e.wild.pack, { x, z }) <= 38.01))
      }
    }
  assert(close / n > 0.99)
  assert(max > 15 && max < 90)
  assert(!g.inCombat)
  assert.equal(g.player.life, g.stat.life)
})

test('一级从四门步行出镇，整群追击，连续普攻可清怪、获得修为灵石和首件装备，主线不动', () => {
  for (const [dx, dz] of [
    [1, 0],
    [-1, 0],
    [0, -1],
    [0, 1],
  ]) {
    const g = new Game(undefined, 42)
    for (let frame = 0; frame < 220 && !g.inCombat; frame++) tick(g, 1, { dx, dz })
    assert(g.inCombat)
    assert.equal(g.mode, 'ready')
    assert.equal(g.mobs.filter(e => e.wild.state === 'chase').length, 18)
    assert(!g.wild.toggle())
    assert(!g.wild.warp(places[0]))
    assert(!g.journey.travel(0, true))
    g.journey.guide()
    assert(!g.journey.guiding)
    for (let n = 0; n < 720 && g.inCombat; n++) tick(g, 1, { attack: true })
    g.collect()
    const s = read(g)
    assert(!g.inCombat)
    assert.equal(s.kills, 18)
    assert(s.stones > 0 && s.exp > 0 && s.stash.length > 0)
    assert.equal(s.step, 0)
    assert.deepEqual(s.clears, Array(8).fill(0))
    assert.equal(s.wild.cooling.length, 1)
  }
})

test('一级御剑跨越大河、山林和任务点，自由选点可在中途接手，空中存档读回原处', () => {
  const g = new Game()
  const w = g.wild
  assert(w.headFor(places[124], '雷龙'))
  tick(g, 590)
  assert(w.flying && g.journey.guiding && g.mobs.length > 0)
  tick(g, 30, { dx: -1 })
  assert(!g.journey.guiding && w.flying)
  const h = resume(g)
  assert(h.wild.flying && dist(w.position, h.wild.position) < 0.001)
  assert.equal(h.save.step, 0)
  assert(!h.wild.combat)
  assert(h.wild.toggle())
  const old = h.wild.position
  tick(h, 12)
  assert(dist(old, h.wild.position) < 0.05)
  assert(!h.wild.flying)
  assert.equal(h.journey.encounter, undefined)
})

test('自由探索路过剧情触发点不会被拉进试炼，按 E 明确进入后保留副本规则', () => {
  const s = newSave()
  s.step = books[0].steps.findIndex(q => q.auto)
  assert(s.step >= 0)
  const g = new Game(s),
    j = g.journey
  direct(g, globalPoint(g.index, j.main))
  assert(!g.inCombat)
  assert.equal(j.near?.id, 'main')
  j.interact()
  assert.equal(j.encounter.trial, 'hunt')
  assert(g.mobs.every(e => !e.wild))
  assert(!g.wild.toggle())
  assert(!g.wild.warp(places[0]))
})

test('一级逐个飞抵全部 135 个地标，跨区保留章节，妖王与妖寨无需解锁', () => {
  for (const p of places) {
    const g = new Game()
    fly(g, p)
    assert(dist(g.wild.position, p) < 1.8, p.name)
    assert.equal(g.index, 0)
    assert.equal(g.wild.region, p.zone)
    assert(!g.journey.encounter)
    assert.equal(g.save.step, 0)
    if (waystone(p)) {
      assert(sanctuary(g.wild.position) && !g.inCombat)
      assert.equal(g.wild.save.home, p.id)
    } else if (p.kind === 'cache') {
      assert.equal(g.wild.visits[p.id], 1)
      assert.equal(read(g).stash.length, 1)
    } else {
      assert(g.inCombat)
      assert.equal(pack(g, groupAt(p)).length, p.kind === 'lord' ? 3 : 30)
      if (p.kind === 'lord') assert.equal(g.wild.lord.species.name, p.name)
    }
    read(g)
  }
})

test('追兵没有副本围墙。撤回镇内后追兵折返，不会穿过安全区继续伤害', () => {
  const g = new Game(undefined, 14)
  tick(g, 148, { dx: 1 })
  assert(g.inCombat && g.player.x > 7)
  const enemy = g.mobs.find(e => e.wild.state === 'chase')
  const home = enemy.wild.origin
  tick(g, 118, { dx: -1 })
  assert(!g.inCombat && g.wild.shelter)
  assert(!enemy.cast && !g.shots.some(s => s.hostile))
  tick(g, 380)
  assert.equal(enemy.wild.state, 'patrol')
  assert(dist(home, enemy) < 5)
  const hp = g.player.life
  tick(g, 700)
  assert(g.player.life >= hp)
  assert(g.wild.toggle())
  assert(g.wild.flying)
})

test('半队和整队阵亡在跨区、存档、换章回访后继续倒计时，到时重新巡逻', () => {
  let g = new Game()
  const first = around(villages[0], 23).find(h => h.x === 12)
  tick(g, 1)
  const list = pack(g, first)
  assert.equal(list.length, first.core)
  tick(g, 133, { dx: 1 })
  down(g, list[0])
  tick(g, 130, { dx: -1 })
  const killed = list[0].wild.slot
  assert(g.wild.toggle())
  tick(g, 200, { dz: -1 })
  assert(!pack(g, first).length)
  g = resume(g)
  assert.equal(g.save.wild.cooling[0][1], 1 << killed)
  assert(g.wild.warp(places[0]))
  tick(g, 15)
  assert.equal(pack(g, first).length, first.core - 1)
  assert(!pack(g, first).some(m => m.wild.slot === killed))
  tick(g, 148, { dx: 1 })
  assert(g.inCombat)
  for (const m of pack(g, first)) down(g, m)
  tick(g, 6)
  const cool = read(g).wild.cooling.find(row => row[0] === first.id)
  assert.equal(cool[1], (1 << first.size) - 1)
  assert.equal(cool[2], respawnTime(first))
  assert(g.enter(0))
  tick(g, 36 * 60 - 25)
  assert.equal(pack(g, first).length, 0)
  tick(g, 50)
  assert.equal(pack(g, first).length, 3)
  assert.equal(read(g).wild.cooling.length, 0)
})

test('跨区开箱和点亮传送碑只结算一次，战败保留所得并在最后的石碑复活', () => {
  let g = new Game()
  const cache = places[129],
    stone = places[121]
  assert(!g.wild.warp(stone))
  assert(!g.wild.warp(cache))
  fly(g, stone)
  assert(g.wild.warp(stone))
  assert.equal(g.save.wild.home, stone.id)
  assert(!g.wild.warp(places[122]))
  fly(g, cache)
  const inv = read(g)
  assert.equal(inv.stash.length, 1)
  assert.equal(inv.stash[0].set, 4)
  assert(inv.stash[0].quality >= 3)
  g = resume(g)
  tick(g, 20)
  assert(dist(g.wild.position, cache) < 2)
  assert.deepEqual(inv.stash, read(g).stash)
  assert.equal(inv.stones, g.save.stones)
  assert(g.wild.warp(stone))
  fly(g, places[124])
  assert(g.wild.lord)
  tick(g, 1800)
  assert.equal(g.mode, 'fallen')
  const saved = resume(g)
  assert(dist(saved.wild.position, stone) < 0.01)
  assert(g.enter(0))
  tick(g, 140)
  assert(dist(g.wild.position, stone) < 0.01)
  assert(!g.inCombat && g.player.life === g.stat.life)
  assert.equal(g.save.step, 0)
  assert(g.wild.warp(villages[0]))
  assert.deepEqual(g.save.stash, inv.stash)
})

test('四个妖寨各自保底指定部位。妖王有二阶段且必掉天品，不会代替主线首领', () => {
  for (const l of lands) {
    const i = lands.indexOf(l)
    for (const site of places.filter(p => p.zone === i && ['den', 'lord'].includes(p.kind))) {
      const g = high()
      const h = groupAt(site)
      direct(g, site)
      assert(g.inCombat)
      const group = pack(g, h)
      const lord = site.kind === 'lord'
      assert(group.length === h.size)
      if (lord) {
        const boss = g.wild.lord
        assert(boss)
        g.hurt(boss, 999999, 0xcceeff)
        assert(boss.hp > 0)
        tick(g, 2)
        assert(boss.phase)
        assert(g.zones.length > 0)
      }
      for (const mob of group) down(g, mob)
      tick(g, 1)
      const v = read(g)
      assert(
        v.stash.some(
          item =>
            item.set === l.set &&
            (lord ? item.quality === 4 : item.slot === site.slot && item.quality >= 3) &&
            item.level >= fieldLevel(g, i)
        )
      )
      assert.equal(v.wild.visits[site.id], 1)
      assert.equal(v.clears[i] ?? 0, 0)
      assert.equal(v.step, 0)
      assert.equal(g.mode, 'ready')
      assert.equal(g.cleared, -1)
      assert.equal(v.wild.cooling[0][2], lord ? 150 : 75)
      const next = resume(g)
      tick(next, 10)
      assert.equal(pack(next, h).length, 0)
      assert.equal(next.wild.visits[site.id], 1)
    }
  }
})

test('野外升级在脱战后提示。高阶雷法能引爆多个目标，不让死亡或落雷跨场结算两次', () => {
  const g = new Game()
  g.gain(112)
  tick(g, 135, { dx: 1 })
  const crowd = g.mobs.filter(m => m.wild.state === 'chase')
  down(g, crowd[0])
  assert.equal(g.save.level, 2)
  assert(!g.journey.newArt)
  for (const e of crowd.slice(1)) down(g, e)
  tick(g, 2)
  assert.equal(g.journey.newArt, 1)
  g.journey.dismissArt()
  assert(g.cast(1, idle()))
  const t = high()
  const den = places[125]
  direct(t, den)
  const enemies = pack(t, groupAt(den))
  assert.equal(enemies.length, 30)
  assert(t.cast(22, idle()))
  tick(t, 121)
  assert(enemies.filter(e => e.hp < e.max).length >= 4)
  assert.equal(t.save.kills, t.mobs.filter(m => m.hp <= 0).length + enemies.filter(e => e.hp === 0).length)
  assert(!t.journey.encounter)
})

test('v3 升级保留全部原字段，探索进度拒绝越界坐标、无效重生点、重复计时和残缺记录', () => {
  const s = read(high())
  const { wild, ...base } = s
  const parse = v => parseProgress(JSON.stringify(v))
  const old = { ...base, v: 3 }
  const upgraded = parse(old)
  assert(validExpedition(upgraded.wild))
  assert.deepEqual(upgraded, s)
  assert(!parse({ ...old, wild }))
  const visits = [...wild.visits]
  visits[9] = 1
  const marked = visits.slice()
  marked[9] = 2
  for (const invalid of [
    { home: 1 },
    { home: 9, visits },
    { visits: marked },
    { visits: [] },
    { pos: [720, 720, false] },
    { pos: [1, 2, 1] },
    { cooling: [[0, 8, 1]] },
    { cooling: [[0, 1, 152]] },
    {
      cooling: [
        [0, 1, 1],
        [0, 2, 1],
      ],
    },
    { cooling: [null] },
    { bad: true },
  ]) {
    assert.equal(parse({ ...s, wild: { ...wild, ...invalid } }), null)
  }
})

test('章节中途传回起点、在村里散步或中断引路，重载保留实际位置', () => {
  const s = newSave()
  s.step = 4
  s.choices[0] = 1
  const g = new Game(s)
  assert(dist(g.wild.position, places[0]) > 25)
  assert(g.wild.warp(places[0]))
  assert(dist(resume(g).wild.position, places[0]) < 0.01)
  tick(g, 30, { dx: 1 })
  assert(dist(resume(g).wild.position, g.wild.position) < 0.01)
  g.journey.guide(false)
  tick(g, 55)
  assert(g.journey.guiding)
  assert(dist(resume(g).wild.position, g.wild.position) < 0.01)
})

test('临时护盾与施法场同时清理，传送和乘风返回不保留永久护盾', () => {
  for (const wide of [true, false]) {
    const g = high(8)
    assert(g.bind(9, 0))
    assert(g.cast(9, idle()))
    assert(g.player.shield > 0)
    assert(wide ? g.wild.warp(places[0]) : g.journey.travel(0, true))
    assert(!g.zones.length)
    assert.equal(g.player.shield, 0)
    tick(g, 720)
    assert.equal(g.player.shield, 0)
  }
})

test('舆图中“我的位置”始终落在含人物的分图上，包括地貌交界', () => {
  const g = new Game()
  const chart = new Chart()
  assert.notEqual(biome(-690, -213), district(-690, -213))
  for (const x of [-690, -248, -220, 221, 248, 678])
    for (const z of [-451, -243, -213, 0, 238, 300]) {
      const v = { x, z }
      Object.assign(g.player, fromGlobal(g.index, v))
      chart.reset()
      const my = /data-do="(province-\d+)"[^>]*>我的位置/.exec(chart.html(g))
      assert(my)
      assert(
        chart.handle(
          g,
          my[1],
          () => {},
          () => {}
        )
      )
      assert.equal(chart.area, district(x, z))
      assert(chart.html(g).includes('id="here-now"'))
    }
})

test('雷笺约定按怪群所在地域生效，野外连战不刷新护弦，也不覆盖金光护体', () => {
  function damage(oath, other) {
    const g = high()
    g.save.oaths[0] = other
    g.save.oaths[1] = oath
    const camp = places[20]
    direct(g, camp)
    const [mob] = pack(g, groupAt(camp))
    const before = mob.hp
    g.hurt(mob, 1.14, 0xaaddff, 0, g.player, { art: 16 })
    return before - mob.hp
  }
  const normal = damage(0, 0)
  assert.equal(damage(0, 1), normal)
  assert(Math.abs(damage(1, 0) - normal * 1.15) < 1.2)
  for (const casting of [true, false]) {
    const g = high()
    g.save.oaths[1] = 2
    const camp = places[20]
    if (casting) {
      assert(g.bind(9, 0))
      assert(g.cast(9, idle()))
    }
    const expected = casting ? g.player.shield : Math.round(g.stat.life * 0.19)
    direct(g, camp)
    assert(g.wild.combat && g.player.shield === expected)
    g.player.shield -= 5
    for (const mob of pack(g, groupAt(camp))) g.wild.alert(mob.wild)
    assert.equal(g.player.shield, expected - 5)
    direct(g, places[15])
    assert(!g.wild.combat)
    assert.equal(g.player.shield, casting ? expected - 5 : 0)
  }
})

test('路标不触发代走、不挡巡逻，能步行到达，手动御剑在落地时收起路标', () => {
  const g = new Game()
  const p = g.wild.position
  const a = { x: p.x + 4, z: p.z }
  assert(g.wild.mark(a, '城内'))
  tick(g, 35, { dx: 1 })
  assert(!g.wild.pin && !g.wild.flying && !g.journey.guiding)
  assert(g.wild.mark(places[5], places[5].name))
  tick(g, 120, { dx: 1 })
  assert(g.wild.combat && g.wild.pin && !g.journey.guiding)
  tick(g, 120, { dx: -1 })
  assert(!g.wild.combat && g.wild.pin)
  g.wild.toggle()
  assert(g.wild.pin && g.wild.flying)
  direct(g, places[5])
  assert(g.wild.pin)
  g.wild.toggle()
  tick(g, 15)
  assert(!g.wild.pin && g.wild.combat)
})
