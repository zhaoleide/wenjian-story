import { strict as assert } from 'node:assert'
import { test } from 'node:test'
import {
  Game,
  idle,
  parseProgress,
  legacySteps,
  books,
  learned,
  threshold,
  newSave,
  at,
  roads,
  frontier,
  wall,
} from './logic.mjs'
const snap = g => parseProgress(JSON.stringify(g.snapshot()))
const finish = (j, answer = 0) => {
  for (let k = 0; k < 15 && j.scene; k++) j.advance(j.asking ? answer : -1, true)
  assert(!j.scene)
}
const step = (g, n = 1, input = idle()) => {
  for (let i = 0; i < n; i++) g.step(1 / 60, input)
}
const dist = (a, b) => Math.hypot(a.x - b.x, a.z - b.z)
const high = (stage = 0) => {
  const s = newSave()
  s.stage = stage
  s.clears.fill(1)
  s.ending = 1
  s.choices[0] = s.choices[3] = s.choices[6] = 2
  s.level = 23
  s.spellbook = [16, 17, 19, 21, 22]
  return s
}

test('原版逐级存档保留每个旧键位，补齐第四级新功法，残缺存档拒绝读入', () => {
  for (let level = 1; level <= 23; level++) {
    const old = { ...newSave(), v: 2, level, talents: Array(16).fill(0) }
    for (const key of ['survey', 'storms', 'oaths', 'retell', 'wild']) delete old[key]
    old.spellbook = learned(level)
      .filter(n => n < 16)
      .slice(0, 5)
      .reverse()
    old.talents[1] = Math.min(5, level - 1)
    const s = parseProgress(JSON.stringify(old))
    assert(s)
    assert.equal(s.v, 5)
    assert.deepEqual(s.spellbook.slice(0, old.spellbook.length), old.spellbook)
    assert.equal(s.spellbook.length, Math.min(5, learned(level).length))
    assert.equal(s.talents[1], old.talents[1])
    assert(snap(new Game(s)))
    for (const bad of [
      { talents: Array(15).fill(0) },
      { spellbook: [16, 2] },
      { exp: threshold(level) },
      { retell: [] },
    ])
      assert(!parseProgress(JSON.stringify({ ...old, ...bad })))
    for (const bad of [
      { storms: [-2] },
      { oaths: Array(8).fill(4) },
      { retell: Array(8).fill(1) },
      { survey: Array(8).fill(1024) },
    ])
      assert(!parseProgress(JSON.stringify({ ...s, ...bad })))
  }
  const old = { ...high(), v: 2, talents: Array(16).fill(0), spellbook: [1, 2, 3, 4, 5] }
  for (const key of ['survey', 'storms', 'oaths', 'retell', 'wild']) delete old[key]
  for (let i = 0; i < 8; i++)
    for (const [step, q] of legacySteps[i].entries()) {
      const choices = old.choices.map((c, k) =>
        k < i || (k === i && step > legacySteps[i].findIndex(a => a.choices)) ? c : 0
      )
      const s = parseProgress(
        JSON.stringify({
          ...old,
          stage: i,
          step,
          choices,
          ending: 0,
          clears: old.clears.map((_, k) => +(k < i)),
          seals: q.order ? 2 : 0,
        })
      )
      assert(s)
      assert.equal(books[i].steps[s.step], q)
      assert.equal(new Game(s).journey.q, q)
    }
})

test('全部十景的引路、桥上转向及快速折返，十景奖励只领一次', () => {
  const counts = [0.14, 0.51, 0.91]
  for (const [i, r] of roads.entries()) {
    const g = new Game(high(i), 66),
      j = g.journey
    assert.equal(j.discoveries, 1)
    assert(!j.travel(7, true))
    for (const s of r.sites) {
      assert(j.travel(s.id))
      for (let k = 0; k < 3100 && j.guiding; k++) g.step(1 / 60, idle())
      assert(j.visited(s.id))
      assert(!j.guiding)
    }
    assert.equal(j.discoveries, 10)
    g.collect()
    const n = g.save.stash.length
    assert(g.save.stash.some(it => it.quality === 4 && it.set === g.region.relic))
    assert(j.travel(3, true))
    step(g, 7)
    g.collect()
    assert.equal(g.save.stash.length, n)
    assert.deepEqual(snap(g).survey, g.save.survey)
    j.startBattle('hunt', at(i, 3), 5, 3)
    assert(!j.travel(1, true))
    j.won()
    j.escort = at(i, 1)
    assert(!j.travel(2, true))
    j.escort = undefined
    const starts = [
      ...r.sites,
      ...r.bridges.flatMap(b =>
        counts.map(k => ({
          x: b.from.x + b.dx * (b.start + k * (b.end - b.start)),
          z: b.from.z + b.dz * (b.start + k * (b.end - b.start)),
        }))
      ),
    ]
    for (const start of starts)
      for (const site of r.sites) {
        if (start === site) continue
        Object.assign(g.player, { x: start.x, z: start.z })
        j.guide(false, { ...site, id: 'go', prop: 'none', priority: 'echo' })
        for (let t = 0; t < 1700 && j.guiding; t++) {
          const v = j.direction(1 / 30)
          if (!v) break
          g.player.x += (v.dx * 6.33) / 30
          g.player.z += (v.dz * 6.33) / 30
          wall(g.player, g.region)
        }
        assert(dist(g.player, site) < 1.5, '第' + i + '境卡在' + start.x + ',' + start.z + '到' + site.name)
      }
  }
})

const go = (g, m) => {
  g.journey.stop()
  Object.assign(g.player, { x: m.x, z: m.z })
  assert.equal(g.journey.near?.id, m.id)
  g.journey.interact()
  assert(g.journey.scene)
}
// Isolate transitions, including the delay after killing the boss. Campaign tests drive normal combat.
const win = g => {
  const j = g.journey,
    sequence = []
  for (let k = 0; k < 1700 && g.mode === 'fight'; k++) {
    const b = j.encounter
    if (b.run && sequence.at(-1) !== b.run.round) sequence.push(b.run.round)
    if (b.defend > 0) Object.assign(g.player, b.center)
    for (const e of [...g.mobs]) if (!e.boss || !g.shielded) g.hurt(e, 1e6, 0xfff)
    g.step(1 / 30, idle())
    if (b.run && g.cleared > 1.38) {
      const checkpoint = snap(g)
      assert(checkpoint)
      assert.equal(checkpoint.storms[g.index], checkpoint.stash.filter(a => a.set === 4).length)
      assert.equal(new Game(checkpoint).journey.tempest.pact, 0)
    }
  }
  assert.equal(g.mode, 'ready')
  return sequence
}
const challenge = (g, contract) => {
  const j = g.journey,
    t = j.tempest
  while (j.newArt) j.dismissArt()
  if (contract) {
    go(g, t.altar)
    finish(j, contract - 1)
    assert.equal(t.pact, contract)
    assert.equal(j.target.id, 'tempest')
    assert(j.guiding)
  }
  go(g, t.gate)
  finish(j)
  assert.equal(g.mode, 'fight')
  assert.equal(j.encounter.trial, 'tempest')
  assert.equal(j.encounter.run.blessing, t.pact)
}
test('风雷试炼可重复完成，四场四件并保留主线和灯愿，连续破阵只发一次奖励', () => {
  for (let i = 0; i < 8; i++) {
    const g = new Game(high(i), 120 + i),
      j = g.journey,
      t = j.tempest
    const before = snap(g)
    assert(before)
    go(g, t.gate)
    finish(j)
    assert.equal(j.target.id, 'pact')
    const kinds = new Set()
    for (let run = 0; run < 4; run++) {
      assert.equal(t.tier, run + 1)
      const reward = t.slot
      assert.equal(reward, (i + run) % 4)
      challenge(g, [1, 0, 2, 3][run])
      assert.equal(new Game(snap(g)).journey.tempest.count, run)
      assert.equal(t.count, run)
      assert.equal(j.encounter.run.order.length, 2)
      j.encounter.run.order.forEach(n => kinds.add(n))
      assert.notEqual(j.encounter.run.order[0], j.encounter.run.order[1])
      assert.deepEqual(win(g), [1, 2, 3])
      assert.equal(t.count, run + 1)
      assert(j.scene)
      assert.equal(frontier(g.save), 8)
      finish(j)
      step(g, 3)
      assert.equal(g.save.stash.filter(e => e.set === 4).length, run + 1)
      const item = g.save.stash.find(e => e.set === 4 && e.slot === reward)
      assert(item.quality >= (run < 2 ? 3 : 4))
      const after = snap(g)
      assert(after)
      for (const key of [
        'stage',
        'cycle',
        'choices',
        'step',
        'wishes',
        'clears',
        'ending',
        'seals',
        'oaths',
        'retell',
      ])
        assert.deepEqual(after[key], before[key])
    }
    assert(kinds.size >= 4)
    assert.equal(new Set(g.save.stash.filter(e => e.set === 4).map(e => e.slot)).size, 4)
    assert(g.enter(i))
    assert.equal(g.journey.tempest.pact, 0)
    assert.equal(g.journey.tempest.count, 4)
  }
})

test('挑战要三级，退出或身陨后重新立契，恢复进行中的主线，途中可以改换引路目标', () => {
  const g = new Game(),
    j = g.journey
  assert(!j.tempest.open)
  assert(!j.markers().some(m => m.priority === 'trial'))
  g.gain(threshold(1) + threshold(2))
  while (j.newArt) j.dismissArt()
  assert(j.tempest.open)
  assert(j.travel(5))
  j.tempest.guide()
  assert.equal(j.target.id, 'pact')
  j.guide(false)
  assert.equal(j.target.id, 'main')
  j.tempest.guide()
  for (let k = 0; k < 2500 && j.guiding; k++) g.step(1 / 60, idle())
  assert.equal(j.near.id, 'pact')
  j.interact()
  finish(j, 2)
  for (let k = 0; k < 2500 && j.guiding; k++) g.step(1 / 60, idle())
  assert.equal(j.near.id, 'tempest')
  j.interact()
  finish(j)
  assert.equal(j.encounter.run.blessing, 3)
  assert.equal(g.level, g.save.level)
  g.player.invul = 0
  g.hurtPlayer(1e6)
  assert.equal(g.mode, 'fallen')
  const s = snap(g)
  assert(s)
  assert.equal(s.storms[0], 0)
  assert(!s.stash.some(v => v.set === 4))
  assert(g.enter(0))
  assert(g.journey.active)
  assert.equal(g.journey.tempest.pact, 0)
  challenge(g, 2)
  assert.deepEqual(win(g), [1, 2, 3])
  finish(g.journey)
  assert.equal(g.journey.q, books[0].steps[0])
  assert.equal(g.journey.target.id, 'main')
  assert.equal(g.save.clears[0], 0)
  assert(snap(g))
})

test('穿上两件增强雷印，四件两击引爆，爆发只结算一次', () => {
  const hits = n => {
    const g = new Game(high(), 71)
    for (let k = 0; k < 4; k++) g.spawnItem(g.player, 4, 4, k)
    g.collect()
    for (let k = 0; k < n; k++) assert(g.box.equip(g.save.stash[0].uid))
    assert.equal(g.stat.count[4], n)
    const e = g.spawn(1, at(0, 1))
    e.hp = e.max = 100000
    const marks = [],
      dmg = []
    for (let k = 0; k < 3; k++) {
      const hp = e.hp
      g.hurt(e, 1, 0, 0, g.player, { art: 16, weight: 1 })
      marks.push(e.charges)
      dmg.push((hp - e.hp) / g.stat.atk)
    }
    assert.equal(g.notices.filter(a => a.text === 'discharge').length, 1)
    assert(snap(g))
    return { marks, dmg }
  }
  const old = hits(0),
    two = hits(2),
    four = hits(4)
  assert.deepEqual(old.marks, [1, 2, 0])
  assert.deepEqual(two.marks, old.marks)
  assert(two.dmg[2] > old.dmg[2] + 0.2)
  assert.deepEqual(four.marks, [1, 0, 1])
})

test('旧档补走八章雷笺，途中重载、试错和三场新战不改结局、主线与灯愿', () => {
  for (let i = 0; i < 8; i++) {
    const s = high(i)
    s.wishes.fill(2)
    s.ending = 3
    const before = structuredClone(s)
    let g = new Game(s, 50 + i)
    assert(g.journey.retell())
    let battles = 0
    for (let n = 1; n <= 8; n++) {
      const j = g.journey,
        q = j.q
      assert.equal(j.s.retell[i], n)
      assert(j.retelling)
      go(g, j.main)
      const right = q.choices?.findIndex(c => !c.retry)
      if (q.type === 'riddle') {
        j.advance(-1, true)
        assert(j.asking)
        j.advance(1 - right, true)
        j.advance(-1, true)
        assert(j.scene)
        assert.equal(j.s.retell[i], n)
      }
      finish(j, q.type === 'oath' ? i % 2 : (right ?? 0))
      if (g.mode === 'fight') {
        assert.equal(j.encounter.trial, 'raid')
        win(g)
        battles++
      }
      const saved = snap(g)
      assert(saved, '失效的补走存档 ' + i + ' / ' + n)
      g = new Game(saved, 226 + n)
    }
    assert.equal(battles, 3)
    assert.equal(g.save.oaths[i], 1 + (i % 2))
    assert(!g.journey.retelling)
    assert(!g.journey.retell())
    for (const key of ['stage', 'cycle', 'step', 'wishes', 'choices', 'seals', 'clears', 'ending'])
      assert.deepEqual(g.save[key], before[key])
  }
})

test('通关后的四支游妖允许绕行、普攻与雷法先手，按地点掉落四个不同部位', () => {
  const fresh = new Game()
  assert.equal(fresh.journey.roaming.length, 0)
  for (let i = 0; i < 8; i++) {
    const g = new Game(high(i), 90),
      j = g.journey
    assert.equal(j.roaming.length, 4)
    const before = snap(g)
    for (const [n, m] of [...j.roaming].entries()) {
      assert(j.travel(m.site))
      for (let k = 0; k < 2700 && j.guiding; k++) g.step(1 / 60, idle())
      assert.equal(j.near?.id, m.id)
      assert.equal(g.mode, 'ready')
      assert(g.cast(6, idle()))
      step(g, 245)
      assert.equal(g.mode, 'ready')
      Object.assign(g.player, at(i, m.site, 0, 2))
      if (n === 0) assert(g.cast(0, idle()))
      else if (n === 1) assert(g.cast(17, idle()))
      else j.interact()
      assert.equal(j.encounter.trial, 'wild')
      assert(g.mobs.length >= 3)
      assert.equal(g.mode, 'fight')
      assert.equal(j.encounter.pack, m)
      assert(!j.travel(3))
      win(g)
      assert(!j.roaming.includes(m))
      assert.equal(j.roaming.length, 3 - n)
      const reward = g.rewards.at(-1)
      assert.equal(reward.set, g.region.relic)
      assert.equal(reward.slot, m.slot)
      assert(reward.quality >= (n === 3 ? 4 : 3))
      const after = snap(g)
      assert(after)
      for (const key of ['wishes', 'ending', 'oaths', 'retell', 'storms', 'clears', 'seals', 'step'])
        assert.deepEqual(after[key], before[key])
      assert.equal(g.mode, 'ready')
    }
    g.enter(i)
    assert.equal(g.journey.roaming.length, 4)
    assert(g.journey.retell())
    assert.equal(g.journey.roaming.length, 0)
  }
})

test('三章铜片九次引路和游历图路线一致，跟踪灯愿、雷阵时可改回当前铜片', () => {
  for (const i of [1, 4, 6]) {
    const s = high(i)
    s.clears.fill(0, i)
    s.ending = 0
    s.choices.fill(0, i)
    s.step = books[i].steps.findIndex(q => q.type === 'bells')
    s.seals = 1
    const g = new Game(s),
      j = g.journey,
      q = j.q
    assert(snap(g))
    const initial = s.step
    for (const [k, n] of q.order.entries()) {
      assert.equal(s.seals, k + 1)
      assert.equal(j.target.id, 'bell' + n)
      if (k === 1) j.guide(true)
      if (k === 2) j.tempest.guide()
      const marker = j.destination(q.at[0])
      assert.equal(marker.id, 'bell' + n)
      assert(j.travel(q.at[0]))
      assert.deepEqual(j.target, marker)
      for (let t = 0; j.guiding && t < 800; t++) g.step(1 / 60, idle())
      assert.equal(j.near?.id, 'bell' + n)
      j.interact()
      assert(snap(g))
    }
    assert.equal(s.step, initial + 1)
    assert.equal(s.seals, 0)
  }
})

test('最后一道雷印直接击杀和引爆击杀都要波及近敌，战利品与击杀只计算一次', () => {
  for (const four of [false, true])
    for (const fatal of [true, false]) {
      const g = new Game(high(), 16)
      if (four) {
        for (let k = 0; k < 4; k++) g.spawnItem(g.player, 4, 4, k)
        g.collect()
        for (let k = 0; k < 4; k++) assert(g.box.equip(g.save.stash[0].uid))
      }
      const m = g.spawn(0, at(0, 2), false, true, true)
      const neighbor = g.spawn(1, at(0, 2, 1.5), false, false, true)
      const far = g.spawn(2, at(0, 2, 6), false, false, true)
      const id = g.save.next
      m.hp = m.max = 1e5
      neighbor.hp = neighbor.max = 1e4
      for (let k = 0; k < (four ? 1 : 2); k++) {
        g.hurt(m, 0.01, 0, 0, g.player, { art: 17 })
        g.time += 3.42
      }
      assert.equal(neighbor.hp, neighbor.max)
      m.hp = fatal ? 1 : 5
      g.hurt(m, 0.001, 0, 0, g.player, { art: 2 })
      assert.equal(m.hp, 0)
      assert(neighbor.hp < neighbor.max, '雷印应当炸伤近敌')
      assert.equal(neighbor.charges, 0)
      assert.equal(far.hp, far.max)
      assert.equal(g.notices.filter(a => a.text === 'discharge').length, 1)
      assert.equal(g.kills, 1)
      assert.equal(g.save.next, id + 1)
      assert(snap(g))
    }
})

test('对话、试招与切章后，真实雷印几何仍按战斗时间显示和淡出', async () => {
  const { build } = await import('esbuild')
  const result = await build({
    stdin: {
      contents: "export { Effects } from './src/effects'; export { Scene } from 'three'",
      resolveDir: process.cwd(),
    },
    bundle: true,
    write: false,
    format: 'cjs',
    platform: 'node',
  })
  const mod = { exports: {} }
  new Function('module', result.outputFiles[0].text)(mod)
  const { Effects, Scene } = mod.exports,
    fx = new Effects(new Scene()),
    g = new Game(high())
  g.mode = 'fight'
  const e = g.spawn(0, at(0, 3), false, false, true)
  e.charges = 1
  e.chargedUntil = 4
  // The rendering clock continues while the encounter clock is paused.
  const real = fx.thunder.mark.bind(fx.thunder)
  let max
  fx.thunder.mark = (enemy, clock) => {
    let n = fx.light.n
    real(enemy, clock)
    max = 0
    for (; n < fx.light.n; n++) max = Math.max(max, fx.light.hue.getW(n))
  }
  fx.frame(g, 0, null)
  assert(max > 0.95)
  fx.frame(g, 5, null)
  assert(max > 0.95)
  fx.clear()
  fx.frame(g, 8, null)
  assert(max > 0.95)
  g.time = 3.9
  fx.frame(g, 0, null)
  assert(max > 0 && max < 0.5)
  g.time = 4
  fx.frame(g, 0, null)
  assert.equal(max, 0)
})

test('三种雷契只在阵内生效，九重合围固定预警位置且允许从缺口走出', () => {
  const damages = []
  for (const pact of [1, 2, 3]) {
    const s = high()
    s.storms[0] = 8
    const g = new Game(s, 55)
    const ordinary = g.cooldown(16)
    challenge(g, pact)
    assert.equal(g.journey.tempest.tier, 9)
    assert.equal(g.cooldown(16), ordinary * (pact === 1 ? 0.7 : 1))
    const enemy = g.mobs[0]
    const before = enemy.hp
    g.hurt(enemy, 0.2, 0, 0, g.player, { art: 0 })
    damages.push(before - enemy.hp)
    g.player.mp = 1
    assert(g.cast(0, idle()))
    assert.equal(g.player.mp, pact === 2 ? 9 : 5)
    g.player.life = 100
    for (const e of g.mobs.slice(0, 5)) g.hurt(e, 1e5, 0)
    assert.equal(g.player.life, pact === 3 ? 100 + Math.ceil(0.16 * g.stat.life) : 100)
    assert(g.enter(0))
    assert.equal(g.cooldown(16), ordinary)
  }
  assert.equal(damages[0], damages[2])
  assert(Math.abs(damages[1] - 2 * damages[0]) <= 1)
  for (const evade of [false, true]) {
    const s = high()
    s.storms[0] = 12
    const g = new Game(s, 49),
      j = g.journey
    challenge(g, 1)
    const e = j.encounter
    assert.equal(e.run.tier, 9)
    e.run.round = 2
    g.mobs = []
    j.tempest.next(e)
    g.time = e.run.bossIn + 1
    const boss = g.bossAlive,
      p = g.player
    p.invul = 0
    j.tempest.bossPulse(e.run)
    const cells = g.zones.filter(v => v.kind === 'hazard')
    assert.equal(cells.length, 8)
    assert(cells.every(v => v.life > 1))
    const initial = { x: p.x, z: p.z }
    if (evade) {
      const a = Math.atan2(p.x - boss.x, p.z - boss.z)
      p.x += Math.sin(a) * 4.27
      p.z += Math.cos(a) * 4.27
    }
    assert.equal(dist(cells[0], initial), 0)
    const life = p.life
    for (let k = 0; k < 100; k++) g.field(1 / 60)
    assert.equal(p.life === life, evade)
  }
})
