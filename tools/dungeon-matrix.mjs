import assert from 'node:assert/strict'
import { mkdirSync, writeFileSync } from 'node:fs'
import { Game, challengeLevel, difficulty, trials, dungeonGate } from './logic.mjs'
import { setup, play, snapshot, pause } from './pilgrim.mjs'

// The main run uses regular player input only. To exercise losing, refreshing
// and leaving at every checkpoint, replay a *copy* of the current save.
function purse(s) {
  return {
    stones: s.stones,
    next: s.next,
    shards: s.sky.shards,
    level: s.level,
    exp: s.exp,
    stash: s.stash.map(it => it.uid).sort((a, b) => a - b),
    wins: [...s.sky.wins],
    tokens: [...s.sky.tokens],
    archive: [...s.sky.archive],
  }
}
function checkpoint(g) {
  const saved = snapshot(g)
  const wallet = purse(saved)
  const address = structuredClone(saved.sky.run)
  const fresh = new Game(saved, 43)
  assert.equal(fresh.voyage.stop, g.voyage.stop)
  assert.equal(fresh.voyage.physical, g.voyage.physical)
  assert(!fresh.voyage.proceed())
  assert(!fresh.voyage.enter(address.id, address.tier))
  fresh.player.invul = 0
  fresh.hurtPlayer(10000000)
  assert.equal(fresh.mode, 'fallen')
  const dead = snapshot(fresh)
  assert.deepEqual(dead.sky.run, address)
  assert.deepEqual(purse(dead), wallet)
  assert(fresh.voyage.retry())
  assert.equal(fresh.mode, 'ready')
  assert(fresh.voyage.battle)
  assert(!fresh.voyage.retry())
  assert.deepEqual(snapshot(fresh).sky.run, address)
  assert.deepEqual(purse(snapshot(fresh)), wallet)
  // Reloading a death from disk must enter the same leg, too.
  const back = new Game(dead, 29)
  assert.equal(back.voyage.stop, g.voyage.stop)
  assert(back.voyage.battle)
  assert(back.voyage.exit())
  assert(!back.voyage.run)
  assert(!back.voyage.exit())
  assert.deepEqual(purse(snapshot(back)), wallet)
  const gate = dungeonGate(address.id)
  const p = back.voyage.realm ? back.player : back.wild.position
  assert(Math.hypot(gate.x - p.x, gate.z - p.z) < 0.01, 'did not return to dungeon gate')
}
function fork(g) {
  assert(g.voyage.needsChoice)
  for (const option of [0, 1]) {
    const saved = snapshot(g)
    const branch = new Game(saved, 15)
    const count = saved.stash.length
    assert(branch.voyage.needsChoice)
    assert(branch.voyage.proceed())
    assert(!branch.voyage.proceed())
    assert.equal(branch.journey.scene.choices.length, 2)
    const interrupted = snapshot(branch)
    assert.equal(interrupted.sky.run.choice, 0)
    const reopened = new Game(interrupted, 21)
    assert(reopened.voyage.needsChoice && reopened.voyage.proceed())
    pause(reopened, option)
    assert.equal(reopened.voyage.run.choice, 1 + option)
    assert.equal(reopened.player.shield > 0, option === 0)
    const taken = snapshot(reopened)
    assert.equal(taken.stash.length, count + option)
    if (option) {
      assert.equal(taken.stash[0].quality, 4)
      assert.equal(taken.stash[0].level, challengeLevel(taken.sky.run.id, taken.sky.run.tier))
    }
    const restored = new Game(taken, 39)
    assert(!restored.voyage.needsChoice)
    assert(!restored.voyage.proceed())
    assert.equal(restored.player.shield > 0, option === 0)
    assert.deepEqual(purse(snapshot(restored)), purse(taken))
  }
}

function finish(g, id, tier) {
  const s = snapshot(g),
    d = trials[id],
    k = 4 * id + tier,
    cap = challengeLevel(id, tier)
  assert.equal(g.voyage.mode, 'victory')
  assert.equal(s.sky.wins[k], 1)
  assert.equal(s.sky.tokens[k], 1)
  assert.equal(s.sky.run.room, d.rooms.length)
  assert.equal(s.sky.archive[d.powers[0]], tier + 1)
  if (tier === 3) assert.equal(s.sky.title, id)
  const legendary = s.stash.filter(it => it.relic !== undefined)
  assert.equal(legendary.length, 1)
  assert.equal(legendary[0].relic, d.powers[0])
  assert.equal(legendary[0].depth, tier)
  assert.equal(legendary[0].level, cap)
  assert(s.stash.every(it => it.level <= cap))
  assert.equal(new Set(s.stash.map(it => it.uid)).size, s.stash.length)
  const before = purse(s)
  const restored = new Game(s, 62)
  assert(restored.voyage.finished)
  assert(restored.voyage.proceed())
  assert(!restored.voyage.proceed())
  assert.equal(restored.save.sky.run, null)
  assert.deepEqual(purse(snapshot(restored)), before)
}

function traverse(id, tier, seed) {
  const lv = challengeLevel(id, tier)
  const g = setup(id, seed, tier, lv, 10, 4)
  const choice = (id + tier) % 2
  const legs = new Set(),
    plan = new Set()
  let forks = 0
  const check = g => {
    const v = g.voyage
    if (v.needsChoice) {
      fork(g)
      forks++
      return
    }
    if (!v.battle) return
    const key = v.roomKey + '/' + v.legKey
    if (legs.has(key)) return
    checkpoint(g)
    legs.add(key)
    if (!v.legKey) for (let j = 0; j < v.route.length; j++) plan.add(v.roomKey + '/' + j)
  }
  let retries = 0,
    elapsed = 0,
    minLife = 1
  do {
    const before = g.time
    const res = play(g, 1250, choice, 'auto', check, check)
    elapsed += g.time - before
    minLife = Math.min(minLife, res.min)
    if (g.voyage.finished) break
    assert.equal(g.mode, 'fallen', JSON.stringify(res))
    assert(++retries <= 3, 'three retries exhausted ' + JSON.stringify(res))
    const prior = snapshot(g)
    assert(g.voyage.retry())
    assert.deepEqual(snapshot(g).sky.run, prior.sky.run)
    assert.deepEqual(purse(snapshot(g)), purse(prior))
  } while (true)
  assert.equal(forks, 1)
  assert.equal(g.voyage.run.choice, choice + 1)
  assert.equal(new Set([...plan].map(p => p.split('/')[0])).size, trials[id].rooms.length)
  assert.deepEqual(legs, plan)
  finish(g, id, tier)
  return {
    id,
    dungeon: trials[id].name,
    tier: difficulty[tier],
    seed,
    level: lv,
    choice: choice ? '取宝' : '救人',
    legs: legs.size,
    retries,
    minLife,
    seconds: +elapsed.toFixed(2),
  }
}

const report = { results: [], failed: [] }
mkdirSync('output', { recursive: true })
for (const [id, d] of trials.entries())
  for (let tier = 0; tier < 4; tier++) {
    try {
      const pass = traverse(id, tier, 46)
      console.log(d.name, difficulty[tier], pass.legs + ' 段', pass.retries + ' 次重试')
      report.results.push(pass)
    } catch (e) {
      const why = e.stack?.slice(0, 1100)
      console.error('FAIL', id, tier, why)
      report.failed.push({ id, tier, why })
      if (process.env.FAIL_FAST) throw e
    }
  }
report.legs = report.results.reduce((n, r) => n + r.legs, 0)
report.retries = report.results.reduce((n, r) => n + r.retries, 0)
writeFileSync('output/dungeons.json', JSON.stringify(report, null, 2))
console.log(report.results.length + ' 组通关，共 ' + report.legs + ' 个检查点，重试 ' + report.retries + ' 次')
assert.equal(report.failed.length, 0)
assert.equal(report.results.length, 72)
