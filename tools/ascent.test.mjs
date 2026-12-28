import assert from 'node:assert/strict'
import { test } from 'node:test'
import { Game, idle, points, placesAbove, trials, gateOpen, markersByDomain, domains } from './logic.mjs'
import { trial } from './balance.mjs'
import { advanced, pause, snapshot, play } from './pilgrim.mjs'

test('永夜裂隙与混沌野外试道沿用时隙规则，无需副本房间号', () => {
  for (const slot of [1, 8]) {
    const s = advanced()
    s.sky.realm = 4
    const point = markersByDomain[11][slot]
    s.sky.stops[3] = [point.x, point.z, false]
    const g = new Game(s, 861)
    assert(g.voyage.interact(point))
    const b = g.voyage.battle
    assert.equal(b.rule, 'chaos')
    assert.equal(b.objects.filter(o => o.kind === 'rift').length, 2)
  }
})

// Only use real equipment and income from a fresh eight-chapter playthrough.
function prepare(g) {
  pause(g)
  g.collect()
  g.box.best()
  g.box.salvage(g.save.stash.filter(i => !i.lock && i.quality <= 3).map(i => i.uid))
  for (let p = 1; p <= 6; p++) for (const item of g.save.items) if (item && item.plus < p) g.box.refine(item)
  g.equipThunder(22)
  for (const id of g.save.spellbook) while (points(g.save) > 0 && g.save.talents[id] < 5) assert(g.train(id))
}
function chapter(g, zone) {
  for (let j = 0; j < 5; j++) {
    prepare(g)
    const v = g.voyage,
      t = v.target,
      site = placesAbove[+t.id.slice(4)]
    assert.equal(site.zone, zone)
    assert.equal(site.slot, [0, 1, 2, 3, 0][j])
    v.guide(t, t.label)
    for (let i = 0; i < 6000 && g.journey.guiding; i++) g.step(1 / 60, idle())
    assert(!g.journey.guiding && !g.wild.flying && v.nearby?.id === t.id)
    assert(v.interact(site))
    pause(g, zone % 2)
    if (v.battle) {
      const r = play(g, 600)
      assert(g.mode !== 'fallen' && !v.battle, JSON.stringify([site.name, r]))
    }
    assert.equal(snapshot(g).sky.chapters[zone], j + 1)
  }
  assert.equal(g.save.sky.decisions[zone], 1 + (zone % 2))
  if (zone < 3) assert.equal(g.save.sky.pet, zone)
}
function dungeon(g, id) {
  prepare(g)
  const sky = g.save.sky
  assert(g.voyage.enter(id, 0))
  const r = play(g, 920)
  assert(g.voyage.finished, JSON.stringify([trials[id].name, r]))
  assert.equal(sky.wins[id * 4], 1)
  assert.equal(sky.tokens[id * 4], 1)
  assert.equal(sky.archive[trials[id].powers[0]], 1)
  assert(g.voyage.exit())
  snapshot(g)
}
test('从人间八章结局自然升级，完成十二章和十三本，主线可先绕过魔界再回访', { timeout: 180000 }, () => {
  const start = snapshot(trial(19, { thunder: true }).game)
  assert.equal(start.ending, 2)
  assert.equal(start.level, 26)
  let g = new Game(start, 523)
  const levels = []
  for (const [realm, ids] of [
    [1, [5, 6, 7]],
    [3, [12, 13, 14]],
    [4, [15, 16, 17]],
    [2, [8, 9, 10, 11]],
  ]) {
    assert(gateOpen(g.save, realm))
    assert(g.voyage.travel(realm))
    pause(g)
    for (let j = 0; j < 3; j++) chapter(g, (realm - 1) * 3 + j)
    const storyLevel = g.save.level
    if (realm === 1 || realm === 3) {
      const next = realm === 1 ? 3 : 4,
        goal = next === 3 ? 48 : 73
      assert(!gateOpen(g.save, next))
      assert(g.voyage.target.action.includes('还差 ' + (goal - storyLevel) + ' 级'))
      assert(g.voyage.target.action.includes(trials[ids.at(-1)].name))
      assert(g.save.sky.chapters.slice(3, 6).every(step => step === 0))
    }
    for (const id of ids) dungeon(g, id)
    prepare(g)
    levels.push([domains[(realm - 1) * 3].name, storyLevel, g.save.level])
    const pos = snapshot(g).sky.stops[realm - 1]
    assert(g.voyage.travel(0))
    assert.equal(g.save.ending, 2)
    assert.deepEqual(snapshot(g).wild.pos, start.wild.pos)
    g = new Game(snapshot(g), 523)
    assert(g.voyage.travel(realm))
    assert.equal(g.player.x, pos[0])
    assert.equal(g.player.z, pos[1])
  }
  assert(g.save.sky.chapters.every(step => step === 5))
  console.log('各界主线及首通后等级', levels)
})
