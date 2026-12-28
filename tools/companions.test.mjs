import test from 'node:test'
import assert from 'node:assert/strict'
import { Game, idle, habitats, markersByDomain } from './logic.mjs'
import { advanced, setup, snapshot } from './pilgrim.mjs'
import { THREE, graphics } from './graphics.mjs'

function field(pet) {
  const s = advanced()
  s.sky.pet = pet
  const g = new Game(s, 1776)
  Object.assign(g.player, g.wild.local(habitats.find(h => h.zone === 7 && !h.site)))
  g.step(1 / 60, idle())
  assert(g.wild.combat)
  return g
}

test('衔枝鹿在人间野外受伤才治疗，两次治疗至少间隔 5.4 秒', () => {
  const g = field(0)
  assert.equal(g.voyage.petCast, undefined)
  g.player.life = 100
  g.player.invul = g.player.hurt = 10
  g.step(1 / 60, idle())
  assert.equal(g.player.life, 100 + Math.ceil(g.stat.life * 0.076))
  assert.equal(g.voyage.petCast.pet, 0)
  const healed = g.player.life
  for (let i = 0; i < 320; i++) g.step(1 / 60, idle())
  assert.equal(g.player.life, healed)
  for (let i = 0; i < 7; i++) g.step(1 / 60, idle())
  assert.equal(g.player.life, healed * 2 - 100)
})

test('灵狐只冰封交战中的敌人，晶蝶爆发更强，收回后不再生效', () => {
  const losses = []
  for (const pet of [1, 2, -1]) {
    const g = field(-1)
    const foe = g.mobs.find(e => e.wild.state === 'chase')
    const neutral = g.mobs.find(e => e.wild.state === 'patrol')
    g.mobs = [neutral, foe]
    for (const e of g.mobs) {
      e.x = g.player.x + (e === foe ? 2 : 1)
      e.z = g.player.z
      e.hp = e.max = 100000
    }
    g.save.sky.pet = pet
    g.voyage.assist()
    assert.equal(neutral.hp, neutral.max)
    assert.equal(neutral.wild.state, 'patrol')
    assert.equal(foe.frozen > 0, pet === 1)
    losses.push(foe.max - foe.hp)
  }
  assert(losses[0] > 0 && losses[1] > losses[0] * 2 && losses[2] === 0)
})

test('灵界妖寨能协战，五界独立副本与人间章节战斗均不借用灵兽', () => {
  const s = advanced()
  s.sky.realm = 1
  s.sky.pet = 1
  const { x, z } = markersByDomain[0][9]
  s.sky.stops[0] = [x, z, false]
  const g = new Game(s, 3)
  for (let i = 0; i < 201; i++) g.step(1 / 60, idle())
  assert(g.voyage.petCast && g.mobs.some(e => e.frozen > 0))
  assert.equal(snapshot(g).sky.pet, 1)
  for (const id of [0, 5, 8, 12, 15]) {
    const d = setup(id)
    d.save.sky.pet = 2
    for (let i = 0; i < 90; i++) d.step(1 / 60, idle())
    assert.equal(d.voyage.petCast, undefined)
    assert.equal(d.voyage.companion, -1)
  }
  g.mode = 'fight'
  assert.equal(g.voyage.companion, -1)
})

test('三种灵兽各有可动骨架，跟随骑乘和御剑高度，传送并切换后不残留旧模型', () => {
  const g = new Game(advanced(), 21)
  const scene = new THREE.Scene()
  const model = new graphics.Companions(scene)
  const floor = (x, z) => 0.1 * x - 0.04 * z
  let times = 0
  const update = (h = 0) => model.pose(g, floor, (times += 0.033), 0.033, h)
  for (let n = 0; n < 2; n++)
    for (const pet of [0, 1, 2]) {
      g.save.sky.pet = pet
      update()
      assert(model.root.visible)
      assert.equal(model.root.children.filter(m => m.visible).length, 1)
      const first = model.root.position.clone()
      const joints = () => {
        const transforms = []
        model.root.children.find(m => m.visible).traverse(o => transforms.push(o.rotation.toArray()))
        return transforms
      }
      const pose = joints()
      g.player.move = true
      g.player.x += 3
      update(4.38)
      assert.notDeepEqual(joints(), pose)
      assert(model.root.position.x > first.x && model.root.position.x < first.x + 3)
      assert(model.root.position.y > first.y + 4)
      g.player.x += 80
      update()
      assert(Math.abs(model.root.position.x - g.player.x) < 3)
      assert(model.root.position.y < floor(g.player.x, g.player.z) + 2)
    }
  assert.equal(model.root.children.length, 3)
  g.save.sky.pet = -1
  update()
  assert(!model.root.visible)
})
