import { test } from 'node:test'
import assert from 'node:assert/strict'
import {
  Game,
  relics,
  trials,
  originOf,
  sealOf,
  challengeLevel,
  idle,
  attune,
  redeem,
  transcribe,
  parseProgress,
  skills,
} from './logic.mjs'
import { setup, advanced, snapshot, play } from './pilgrim.mjs'

// Each test starts in the first pack in the actual sword tower. Keep three
// durable targets close by, with the same stats and seed for the controls.
function pack(n, tier = 0) {
  const g = setup(12, 166, 0, 99, 10, 4)
  g.save.spellbook = [1, 2, 15, 16, 17]
  if (n !== undefined) {
    const s = g.save,
      id = originOf[n],
      a = s.sky
    for (let i = 0; i <= tier; i++) a.tokens[id * 4 + i] = a.wins[id * 4 + i] = 1
    attune(g, n, tier)
    assert(transcribe(s, s.items[relics[n].slot], n))
    snapshot(g)
  }
  for (const [k, e] of g.mobs.entries()) {
    Object.assign(e, { x: k < 3 ? k * 0.95 : 7, z: k < 3 ? 3.8 : -5, hp: 500000, max: 500000, born: 0, stun: 10 })
  }
  return g
}
function cast(g, id = 1) {
  const aim = g.mobs[0]
  assert(g.cast(id, { ...idle(), aim, dx: 0, dz: -1 }), 'cast ' + id)
}
function cycle(g, t) {
  for (let i = 0; i < Math.round(t * 60); i++) {
    g.moveShots(1 / 60)
    g.field(1 / 60)
  }
}
function struck(g, damage = 10) {
  g.player.invul = 0
  g.hurtPlayer(damage)
}
function kill(g, k = 0) {
  g.hurt(g.mobs[k], 1e7, 0x1177aa)
}
const echoes = (g, id) => g.zones.filter(z => z.kind === 'echo' && z.art === id)
const shots = (g, n) => g.shots.filter(q => q.hue === relics[n].hue && q.pierce)
function combo(g) {
  for (let i = 0; i < 3; i++) {
    if (i) g.cds[0] = 0
    cast(g, 0)
  }
}
const cases = [
  g => {
    combo(g)
    assert.equal(echoes(g, 0).length, 3)
    cycle(g, 0.61)
  },
  g => {
    g.player.life -= 5000
    struck(g)
    assert(g.player.life > g.stat.life - 5000)
    struck(g)
    assert.equal(echoes(g, 1).length, 1)
    g.time += 10.01
    struck(g)
    assert.equal(echoes(g, 1).length, 2)
    cycle(g, 0.28)
  },
  g => {
    cast(g, 16)
    const stakes = echoes(g, 2)
    assert.equal(stakes.length, 3)
    assert(stakes.every(z => z.delay >= 1.8))
    cycle(g, 3.44)
    assert.equal(echoes(g, 2).length, 0)
  },
  g => {
    combo(g)
    assert.equal(echoes(g, 3).length, 4)
    cycle(g, 0.71)
  },
  g => {
    struck(g)
    assert(g.player.shield > 0)
    cycle(g, 0.3)
    assert(g.mobs[0].frozen > 0)
  },
  g => {
    g.player.life -= 5000
    g.mobs[1].stun = 0
    g.step(1 / 60, idle())
    assert(g.player.life > g.stat.life - 4900)
    assert.equal(echoes(g, 5).length, 1)
    cycle(g, 0.5)
    assert(g.mobs[1].stun >= 1)
    assert(!g.divine.ready(5, 6))
  },
  g => {
    cast(g)
    const [z] = echoes(g, 6)
    assert(z && z.life > 0.6 && z.z === g.mobs[0].z)
    cycle(g, 0.72)
  },
  g => {
    g.player.mp = 70
    cast(g)
    assert.equal(g.player.mp, 78 - skills[1].cost)
    const mp = g.player.mp
    kill(g)
    const control = pack()
    control.player.mp = mp
    kill(control)
    assert.equal(control.player.mp, mp + 3)
    assert.equal(g.player.mp, control.player.mp + 3)
  },
  g => damage(g, 1.2, false),
  g => {
    for (let j = 0; j < 4; j++) kill(g, j)
    assert.equal(g.player.shield, 0)
    kill(g, 4)
    assert(g.player.shield > 0)
  },
  g => {
    cast(g, 6)
    const z = g.zones.find(z => z.kind === 'void')
    assert(z && z.z === g.player.z)
    cycle(g, 0.1)
    assert(g.mobs[0].pushZ > 0)
  },
  g => {
    struck(g)
    assert(g.zones.some(z => z.kind === 'fire'))
    cycle(g, 0.42)
  },
  g => {
    cast(g)
    assert.equal(shots(g, 12).length, 3)
    cycle(g, 0.4)
  },
  g => {
    g.hurt(g.mobs[0], 1, 0, 0, g.player, { art: 2 })
    g.hurt(g.mobs[1], 1, 0, 0, g.player, { art: 2 })
    assert.equal(echoes(g, 13).length, 1)
    cycle(g, 0.65)
    g.time += 1.1
    g.hurt(g.mobs[1], 1, 0, 0, g.player, { art: 17 })
    assert.equal(echoes(g, 13).length, 1)
    cycle(g, 0.65)
  },
  g => {
    g.mobs[0].stun = g.mobs[1].stun = 0
    assert(g.mobs[0].elite && !g.mobs[1].elite)
    cast(g)
    cycle(g, 0.18)
    assert(g.mobs[1].stun >= 1 && g.mobs[0].stun > 0 && g.mobs[0].stun < 0.5)
  },
  g => {
    cast(g)
    assert.equal(echoes(g, 15).length, 3)
    cycle(g, 0.96)
  },
  g => {
    struck(g, 1e9)
    assert.equal(g.player.life, Math.ceil(g.stat.life * 0.3))
    assert(g.player.invul > 2)
    g.time += 15.1
    struck(g, 1e9)
    assert(g.player.life > 0)
    struck(g, 1e9)
    assert.equal(g.mode, 'fallen')
  },
  g => {
    cast(g)
    assert.equal(echoes(g, 17).length, 5)
    cycle(g, 1.43)
  },
  g => {
    g.freeze(g.mobs[0], 1)
    kill(g)
    cycle(g, 0.38)
    assert(g.mobs[1].frozen > 0)
  },
  g => {
    cast(g, 16)
    const dragon = g.zones.find(z => z.kind === 'drake')
    const start = dragon.z
    cast(g, 17)
    assert.equal(g.zones.filter(z => z.kind === 'drake').length, 1)
    cycle(g, 0.87)
    assert(dragon.struck.size > 0 && dragon.z < start - 7)
  },
  g => {
    cast(g, 15)
    const residual = g.zones.find(z => z.kind === 'rain' && z.delay)
    assert.equal(residual.delay, 4)
    assert.equal(residual.life, 3)
    cycle(g, 4.38)
    assert(residual.beat > 0)
  },
  g => {
    g.player.life -= 5000
    kill(g)
    assert.equal(g.player.shield, 0)
    kill(g, 1)
    assert(g.player.life > g.stat.life - 5000 && g.player.shield > 0)
  },
  g => {
    g.player.mp = 11
    cast(g, 6)
    const before = g.player.mp
    cycle(g, 0.34)
    assert(g.player.mp > before)
  },
  g => damage(g, 1.5, true),
  g => {
    g.cds[1] = g.cds[6] = 7
    g.mobs[0].elite = true
    kill(g)
    assert(g.cds[1] < 5)
    assert.equal(g.cds[6], 7)
  },
  g => {
    for (let j = 0; j < 4; j++) kill(g, j)
    assert.equal(echoes(g, 25).length, 0)
    kill(g, 4)
    assert.equal(echoes(g, 25).length, 1)
    cycle(g, 0.39)
  },
  g => {
    for (let i = 3; i < 8; i++) Object.assign(g.mobs[i], { x: i - 3, z: 1 })
    combo(g)
    assert.equal(echoes(g, 26).length, 5)
    assert.equal(new Set(echoes(g, 26).map(z => z.target.uid)).size, 5)
    cycle(g, 0.81)
    assert.equal(g.events.filter(e => e.kind === 'hit' && e.echo).length, 5)
  },
  g => {
    cast(g, 17)
    const bolts = echoes(g, 27)
    assert.equal(bolts.length, 5)
    assert(bolts.every(z => Math.abs(z.x - g.mobs[0].x) < 0.01))
    cycle(g, 3.79)
  },
  g => {
    cast(g, 6)
    cycle(g, 0.31)
    assert(Math.abs(g.mobs[0].pushZ) > 0)
  },
  g => {
    struck(g)
    assert(g.zones.some(z => z.kind === 'void'))
    cycle(g, 1.91)
    assert(g.mobs[0].frozen > 0)
  },
  g => {
    g.cds[2] = g.cds[6] = 3
    cast(g)
    assert.equal(g.cds[2], 2)
    assert.equal(g.cds[1], g.cooldown(1))
    assert.equal(g.cds[6], 3)
  },
  g => {
    g.player.mp = 10
    g.step(1 / 60, idle())
    assert.equal(shots(g, 31).length, 8)
    assert(g.player.mp >= 30)
    cycle(g, 0.38)
  },
]
function damage(g, factor, execute) {
  const base = pack()
  for (const t of [g, base]) {
    if (execute) t.mobs[0].hp = t.mobs[0].max * 0.29
    t.hurt(t.mobs[0], 2, 0)
  }
  const hit = t => Number(t.events.find(e => e.kind === 'hit').val)
  assert(Math.abs(hit(g) - factor * hit(base)) <= 2)
}
assert.equal(cases.length, relics.length)
for (const [n, spec] of relics.entries())
  test(spec.name + ' · ' + spec.art + ' 实战触发', () => {
    const g = pack(n)
    assert.equal(g.divine.factor(n), 1)
    cases[n](g)
    if (![7, 16, 24, 30].includes(n))
      assert(
        g.mobs.some(e => e.hp < e.max),
        '没有作用于敌人'
      )
    assert.equal(pack(n, 2).divine.factor(n), 1.42)
  })

test('追魂狐火、追剑与陨星瞄准移动中的活敌，第一击后其他攻击不丢失', () => {
  for (const n of [0, 3, 15]) {
    const g = pack(n)
    if (n === 15) cast(g)
    else combo(g)
    const z = echoes(g, n)[0]
    const t = g.mobs[0]
    assert.equal(z.target?.uid, t.uid, relics[n].art)
    t.x = 5
    t.z = 1
    cycle(g, 0.12)
    assert.equal(z.x, t.x)
    const hp = t.hp
    cycle(g, 0.95)
    assert(t.hp < hp)
  }
})
test('雷斩的弹射不会对同一个目标跳五次，最多落在五名不同敌人身上', () => {
  const g = pack(26)
  g.mobs.splice(2)
  combo(g)
  const arcs = echoes(g, 26)
  assert.equal(arcs.length, 2)
  assert.equal(new Set(arcs.map(z => z.target?.uid)).size, 2)
})
test('踏电落雷以踏云步实际停下的位置为中心，抵墙时不穿出副本边界', () => {
  const g = pack(28)
  g.player.z = 13
  g.bound(g.player)
  assert(g.cast(6, { ...idle(), dz: 1 }))
  for (let i = 0; i < 10; i++) g.step(1 / 60, idle())
  const [z] = echoes(g, 28)
  assert(z)
  assert(Math.hypot(z.x - g.player.x, z.z - g.player.z) < 0.01)
})
test('传承只改变神通，32 种专属在同部位可传可撤，异部位和无归属装备不生效', () => {
  const s = advanced(),
    g = new Game(s, 36)
  const a = s.sky
  for (const [n, spec] of relics.entries()) {
    const k = originOf[n] * 4
    for (let j = k; j < k + 4; j++) a.wins[j] = a.tokens[j] = 1
    const item = s.items[spec.slot]
    const initial = structuredClone(item)
    assert(!transcribe(s, item, n))
    const prize = attune(g, n, 3)
    const source = structuredClone(prize)
    assert(!transcribe(s, initial, n))
    assert(!transcribe(s, s.items[(spec.slot + 1) % 4], n))
    assert(transcribe(s, item, n))
    assert.equal(sealOf(item), n)
    assert.deepEqual(item, { ...initial, rune: n })
    assert(!transcribe(s, item, n))
    assert.deepEqual(snapshot(g).items[spec.slot], item)
    assert(transcribe(s, item, -1))
    assert.deepEqual(item, initial)
    assert.deepEqual(source, prize)
    assert(!transcribe(s, item, -1))
    const sibling = s.stash.find(i => i.slot === spec.slot && i !== prize)
    if (sibling) {
      assert(transcribe(s, prize, sibling.relic))
      assert(transcribe(s, prize, n))
      assert.deepEqual(source, prize)
    }
  }
  const data = snapshot(g)
  assert(data.sky.archive.every(v => v === 4))
  assert.equal(data.stash.length, 32)
})
test('同本同难度六凭证兑换全部 32 种专属，保留其他难度，禁止战中重复兑换', () => {
  for (const [n, gear] of relics.entries()) {
    const g = new Game(advanced(), 10)
    const a = g.save.sky,
      id = originOf[n],
      base = id * 4
    for (let tier = 0; tier < 4; tier++) {
      const k = base + tier
      a.wins[k] = a.tokens[k] = 5
      assert(!redeem(g, n, tier))
      a.wins[k] = a.tokens[k] = 6
      g.wild.combat = true
      assert(!redeem(g, n, tier))
      g.wild.combat = false
      assert(!redeem(g, n, (tier + 1) % 4))
      assert(!redeem(g, trials[(id + 1) % trials.length].powers[0], tier))
      const item = redeem(g, n, tier)
      assert(item && item.lock)
      assert.equal(item.relic, n)
      assert.equal(item.slot, gear.slot)
      assert.equal(item.level, challengeLevel(id, tier))
      assert.equal(item.depth, tier)
      assert.equal(a.archive[n], tier + 1)
      assert.equal(a.tokens[k], 0)
      assert(!redeem(g, n, tier))
      assert.equal(snapshot(g).stash.length, tier + 1)
    }
  }
})
test('低级副本不能把玩家等级写入专属，导入时拒绝超出来源难度的装备', () => {
  const g = new Game(advanced(), 19)
  const a = g.save.sky
  a.wins[0] = a.tokens[0] = 1
  const item = attune(g, 0, 0)
  assert.equal(item.level, trials[0].lv)
  const valid = snapshot(g)
  for (const edits of [{ level: 99 }, { depth: 1 }, { set: 0 }, { slot: 1 }, { rune: 0 }, { quality: 2 }]) {
    const data = structuredClone(valid)
    Object.assign(data.stash[0], edits)
    assert(!parseProgress(JSON.stringify(data)), JSON.stringify(edits))
  }
})
test('满级回刷赤狐秘窟，凭证每次只增加一枚，首通保底和后续随机专属都按副本等级', () => {
  const g = setup(0, 867, 0, 99, 10, 4)
  const awards = []
  for (let i = 0; i < 10; i++) {
    if (i) assert(g.voyage.enter(0, 0))
    const res = play(g, 500, i % 2)
    assert(g.voyage.finished, JSON.stringify(res))
    assert(g.voyage.exit())
    const data = snapshot(g)
    assert.equal(data.sky.wins[0], i + 1)
    assert.equal(data.sky.tokens[0], i + 1)
    assert(data.stash.every(x => x.level <= trials[0].lv))
    const count = data.stash.filter(x => x.relic === 0).length
    awards.push(count - awards.reduce((s, k) => s + k, 0))
  }
  assert.equal(awards[0], 1)
  assert(awards.slice(1).includes(1) && awards.includes(0), JSON.stringify(awards))
  assert(redeem(g, 0, 0))
  assert.equal(g.save.sky.tokens[0], 4)
})

test('万骸骨墙每五次击杀叠盾，间隔超过四秒只会中断饮血连斩', () => {
  const bone = pack(9),
    blood = pack(21)
  let layers = 0
  for (let i = 0; i < 10; i++) {
    for (const g of [bone, blood]) {
      g.time += 5
      kill(g, i)
    }
    if ((i + 1) % 5 === 0) layers++
    assert.equal(bone.player.shield, layers * Math.ceil(bone.stat.life * 0.11))
    assert.equal(blood.player.shield, 0)
  }
  kill(blood, 10)
  assert(blood.player.shield > 0)
})
