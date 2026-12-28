import { strict as assert } from 'node:assert'
import { test } from 'node:test'
import { Game, Drill, newSave, idle, learned, spellIds, skills } from './logic.mjs'

function practice(id, single = true) {
  const save = newSave()
  save.level = 23
  save.spellbook = learned(23).slice(0, 5)
  return new Drill(new Game(save, 781), id, single)
}
function advance(g, frames, input = idle()) {
  for (let i = 0; i < frames; i++) g.step(1 / 60, input)
}
const impacts = (g, id) => g.events.filter(v => v.kind === 'hit' && v.uid !== undefined && v.art === id)

test('分段命中逐帧落下，末击更重，完整演出只扣一次灵力与冷却', () => {
  for (const [id, timeline, damage] of [
    [1, [31, 41, 51, 61, 71, 81, 96], 840],
    [11, [36, 58, 80, 101, 123], 1489],
    [15, [...Array.from({ length: 23 }, (_, i) => 29 + i * 10), 261], 2774],
  ]) {
    const { game: g, input } = practice(id)
    const before = g.player.mp,
      max = g.mobs[0].hp
    assert(g.cast(id, input))
    assert(!g.cast(id, input))
    assert.equal(g.player.mp, before - skills[id].cost)
    assert.equal(g.cds[id], g.cooldown(id))
    advance(g, 392)
    const contacts = impacts(g, id)
    assert.deepEqual(
      contacts.map(v => Math.round(v.at * 60)),
      timeline
    )
    assert.deepEqual(
      contacts.map(v => v.beat),
      timeline.map((_, i) => i)
    )
    assert(contacts.at(-1).weight > contacts[0].weight)
    assert.equal(
      contacts.reduce((sum, v) => sum + Number(v.val), 0),
      damage
    )
    assert.equal(max - g.mobs[0].hp, damage)
    assert.equal(g.zones.length, 0)
  }
})

test('释放任一功法后可以接普攻、走位和踏云步，闪避结束能立刻再接招', () => {
  for (const id of spellIds) {
    const { game: g, input } = practice(id)
    assert(g.cast(id, input))
    assert(g.cast(0, input))
    const dx = { ...idle(), dx: 1 }
    advance(g, 3, dx)
    assert(g.player.x > 0.25, skills[id].name)
    assert(g.cast(6, dx))
    advance(g, 10, dx)
    assert(g.player.x > 4 && g.player.dash <= 0 && g.player.invul > 0)
    assert(Math.abs(g.cds[id] - (g.cooldown(id) - 13 / 60)) < 1e-6)
    const next = id === 2 ? 1 : 2
    assert(g.cast(next, input))
    advance(g, 270)
    if (id === 1 || id === 15) assert.equal(impacts(g, id).length, id === 1 ? 7 : 24)
  }
})

test('流光剑雨跟随移动目标，陨星只砸原落点，空招没有受击反馈', () => {
  for (const id of [1, 11]) {
    const { game: g, input } = practice(id)
    const e = g.mobs[0]
    assert(g.cast(id, input))
    advance(g, 21)
    e.x = 6
    advance(g, 158)
    const hits = impacts(g, id)
    assert.equal(hits.length, id === 1 ? 7 : 0)
    for (const h of hits) assert(Math.abs(h.x - 6) < 1e-5)
    assert.equal(g.events.filter(v => v.kind === (id === 1 ? 'flare' : 'burst')).length, id === 1 ? 7 : 5)
  }
  const { game: g, input } = practice(15)
  g.mobs = []
  assert(g.cast(15, input))
  advance(g, 331)
  assert.equal(g.events.filter(v => v.kind === 'flare').length, 24)
  assert.equal(impacts(g, 15).length, 0)
})

test('落雷和冰莲瞬间打断，重剑中心两次结算。普攻三斩各有剑势，杀敌先结算再消散', () => {
  for (const id of [2, 4, 5]) {
    const { game: g, input } = practice(id)
    const e = g.mobs[0]
    e.stun = 0
    if (id !== 5) e.cast = { t: 1.28, dur: 1.56 }
    assert(g.cast(id, input))
    if (id === 5) {
      advance(g, 41)
      assert.equal(impacts(g, id).length, 0)
      advance(g, 1)
      assert.equal(impacts(g, id).length, 2)
    } else {
      assert.equal(impacts(g, id).length, 1)
      assert.equal(e.cast, null)
      assert(e.stun > 1)
      if (id === 4) assert(e.frozen > 2.9)
    }
  }
  const { game: g, input } = practice(4)
  const e = g.mobs[0]
  for (let beat = 0; beat < 3; beat++) {
    if (beat > 0) advance(g, 24)
    if (beat === 2) e.hp = 1
    assert(g.cast(0, input))
    const slash = g.events.filter(v => v.kind === 'slash').at(-1)
    assert.equal(slash.beat, beat)
    assert.equal(slash.contact, true)
    assert.equal(impacts(g, 0).at(-1).beat, beat)
  }
  assert.equal(e.hp, 0)
  assert.equal(g.save.kills, 1)
  assert(g.drops.length)
  assert(g.events.some(v => v.kind === 'death' && v.uid === e.uid))
  advance(g, 1)
  assert(!g.mobs.includes(e))
})

test('30、60 和 120 Hz 分帧试招下命中、伤害及目标数一致', () => {
  for (const id of spellIds) {
    const results = [30, 60, 120].map(rate => {
      const d = practice(id, false)
      for (let i = 0; i < 7 * rate; i++) {
        d.step(1 / rate)
        d.game.events.length = 0
        d.game.notices.length = 0
      }
      return d.state()
    })
    assert.deepEqual(results[0], results[1])
    assert.deepEqual(results[2], results[1])
  }
})

test('七剑追击锁定边缘的移动敌人，保留近敌分配与锁定上限', () => {
  for (const range of [10.95, 11, 11.1, 11.8, 12, 12.1]) {
    const { game: g } = practice(1),
      e = g.mobs[0]
    Object.assign(g.player, { x: 0, z: 0 })
    Object.assign(e, { x: range, z: 0 })
    const input = { ...idle(), aim: { x: range, z: 0 } }
    assert.equal(g.target(input.aim), range <= 12 ? e : undefined)
    assert(g.cast(1, input))
    advance(g, 12)
    e.z = 3.2
    advance(g, 94)
    assert.equal(impacts(g, 1).length, range <= 12 ? 7 : 0, '锁定距离 ' + range)
  }
  const { game: g } = practice(1, false)
  g.mobs.length = 3
  const [near, other, far] = g.mobs
  Object.assign(far, { x: 11.8, z: g.player.z })
  assert(g.cast(1, { ...idle(), aim: far }))
  assert(g.zones.every(z => z.target === near || z.target === other))
  assert.equal(new Set(g.zones.map(z => z.target)).size, 2)
})

test('环身剑风随身回旋。金光护体的回响在提前破盾时终止', () => {
  for (const id of [8, 9]) {
    const { game: g, input } = practice(id)
    assert(g.cast(id, input))
    advance(g, 92, { ...idle(), dx: 0.22 })
    const type = id === 8 ? 'wind' : 'shield',
      sound = id === 8 ? 'gust' : 'ward'
    const zone = g.zones.find(z => z.kind === type)
    assert.equal(zone.x, g.player.x)
    assert.equal(zone.z, g.player.z)
    assert(g.notices.some(n => n.text === sound))
    g.notices.length = 0
    if (id === 9) g.player.shield = 0
    advance(g, 240)
    assert(!g.zones.some(z => z.kind === type))
    if (id === 9) {
      assert(!g.notices.some(n => n.text === sound))
      assert.equal(g.notices.filter(n => n.text === 'shatter').length, 1)
    } else assert(g.notices.some(n => n.text === sound))
  }
})

test('七式雷法的每段命中、雷印叠放、群攻与余波都有结束时间', () => {
  for (const [id, times, n] of [
    [16, 2, 5],
    [17, 5, 5],
    [18, 2, 5],
    [19, 12, 4],
    [20, 4, 5],
    [21, 2, 5],
    [22, 9, 5],
  ]) {
    const { game: g, input } = practice(id)
    assert(g.cast(id, input))
    advance(g, 360)
    const hits = impacts(g, id)
    assert.equal(hits.length, times, skills[id].name)
    assert(g.zones.every(z => z.art !== id))
    assert.equal(g.events.filter(v => v.kind === 'spark' && v.art === undefined).length, Math.floor(times / 3))
    assert.equal(g.mobs[0].charges, g.time - hits.at(-1).at >= 4 ? 0 : times % 3)
    const hp = g.mobs[0].hp
    advance(g, 240)
    assert.equal(g.mobs[0].hp, hp)
    assert.equal(g.mobs[0].charges, 0)
    const d = practice(id, false)
    d.step(6.5)
    assert(d.victims.size >= n)
  }
})
test('雷印跨技能触发一次范围爆发，旧印过期，五雷阵留在原地，战鼓和雷珠跟随', () => {
  const { game: g, input } = practice(16, false)
  const [e, near, far] = g.mobs
  near.x = e.x + 1.25
  near.z = e.z
  far.x = e.x + 6
  const hit = art => g.hurt(e, 0.2, skills[art].color, 0, g.player, { art })
  hit(2)
  hit(16)
  assert.equal(e.charges, 2)
  const n = near.hp,
    f = far.hp
  hit(17)
  assert.equal(e.charges, 0)
  assert(near.hp < n && far.hp === f)
  assert.equal(near.charges, 0)
  hit(16)
  advance(g, 241)
  hit(2)
  assert.equal(e.charges, 1)
  for (const id of [17, 19, 20]) {
    assert(g.bind(id, 0))
    assert(g.cast(id, input))
  }
  const cage = g.zones.find(z => z.art === 17),
    x = cage.x
  advance(g, 20, { ...input, dx: 1 })
  assert(g.mobs.some(e => e.chill > 0))
  assert.equal(cage.x, x)
  for (const z of g.zones.filter(z => z.art === 19 || z.art === 20)) assert.equal(z.x, g.player.x)
  const before = impacts(g, 20).length
  assert(g.cast(0, input))
  assert.equal(impacts(g, 20).length - before, 3)
  advance(g, 319)
  const end = impacts(g, 20).length
  assert(g.cast(0, input))
  assert.equal(impacts(g, 20).length, end)
})
test('雷法配装只用已领悟的招式，保留指定雷法，原有冷却不变', () => {
  for (let level = 1; level <= 23; level++) {
    const s = newSave()
    s.level = level
    s.spellbook = learned(level).slice(0, 5)
    const g = new Game(s)
    g.cds[2] = 2.4
    assert.equal(g.equipThunder(20), level >= 3)
    assert.equal(new Set(s.spellbook).size, s.spellbook.length)
    assert(s.spellbook.every(id => learned(level).includes(id)))
    assert.equal(g.cds[2], 2.4)
    if (level >= 15) assert(s.spellbook.includes(20))
  }
})
