import { test } from 'node:test'
import assert from 'node:assert/strict'
import { graphics, THREE as T } from './graphics.mjs'
import { Game, otherHeight } from './logic.mjs'
import { advanced } from './pilgrim.mjs'

const game = realm => {
  const s = advanced()
  s.sky.realm = realm
  return new Game(s, 76)
}
function ground(view, x, z) {
  view.root.updateMatrixWorld(true)
  const ray = new T.Raycaster(new T.Vector3(x, 10, z), new T.Vector3(0, -1, 0))
  const hit = ray.intersectObject(view.terrain, true).find(h => h.object.material.map)
  assert(hit, 'missing ground at ' + x + ',' + z)
  assert(Math.abs(hit.point.y - otherHeight(x, z)) < 0.025, 'ground should match combat height')
  return hit
}

test('四界 · 步行与御剑跨域往返，左右两侧地表同时可见，不沿用入境材质', () => {
  for (let realm = 1; realm <= 4; realm++) {
    const g = game(realm),
      view = new graphics.RealmScene()
    for (const flying of [false, true]) {
      g.wild.flying = flying
      for (const edge of flying ? [256, -256] : [-256, 256]) {
        const col = edge < 0 ? 0 : 1
        g.player.x = edge + (flying ? 2 : -2)
        g.player.z = 15.2
        view.update(g, 1, 0.1)
        for (const dx of [-38, 38]) {
          const id = (realm - 1) * 4 + col + Number(dx > 0)
          const hit = ground(view, edge + dx, 15.2)
          assert.equal(graphics.surfaces.indexOf(hit.object.material), id)
        }
        for (const x of [edge - 0.01, edge, edge + 0.01]) ground(view, x, 15.2)
      }
    }
  }
})

test('跨域长途飞行 · 地形几何在远离时释放，回访不会无限累积', () => {
  const view = new graphics.RealmScene(),
    g = game(1)
  g.player.x = -715
  view.update(g, 0, 0)
  let released = 0
  const first = ground(view, -715, 1.6).object.geometry
  first.addEventListener('dispose', () => released++)
  for (let x = -700; x < 750; x += 40) {
    g.player.x = x
    view.update(g, 1, 0.1)
  }
  assert.equal(released, 1)
  const count = view.terrain.children.length
  for (let x = 720; x > -716; x -= 40) {
    g.player.x = x
    view.update(g, 2, 0.1)
  }
  assert(view.terrain.children.length <= count * 2)
  assert(g.voyage.travel(0))
  view.update(g, 3, 0.1)
  assert.equal(view.terrain.children.length, 0)
})
