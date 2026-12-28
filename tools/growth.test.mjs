import { test } from 'node:test'
import assert from 'node:assert/strict'
import { trials, challengeLevel } from './logic.mjs'
import { setup, play, snapshot } from './pilgrim.mjs'

for (const [id, tier] of [
  [5, 0],
  [1, 1],
  [1, 2],
  [1, 3],
]) {
  test(trials[id].name + ' · 难度 ' + tier + ' 保留低配压力，升级强化、走位与选择分支能过关', () => {
    const under = setup(id, 46, tier)
    const first = play(under, 800, 0)
    assert.equal(first.mode, 'fallen', JSON.stringify(first))
    const dead = snapshot(under)
    assert.equal(dead.sky.wins[id * 4 + tier], 0)
    assert.equal(dead.sky.tokens[id * 4 + tier], 0)
    assert(under.voyage.retry())
    assert.deepEqual(snapshot(under).sky.run, dead.sky.run)
    const lv = challengeLevel(id, tier) + 2
    for (const option of [0, 1]) {
      const grown = setup(id, 46, tier, lv, 10, 4)
      const res = play(grown, 850, option)
      assert(grown.voyage.finished, JSON.stringify(res))
      assert.equal(grown.voyage.run.choice, option + 1)
      assert.equal(snapshot(grown).sky.wins[id * 4 + tier], 1)
    }
  })
}
