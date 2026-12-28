import { test } from 'node:test'
import assert from 'node:assert/strict'
import { Game, markersByDomain, dungeonGate, trials, otherHeight, domains } from './logic.mjs'
import { advanced } from './pilgrim.mjs'
import { graphics, THREE as T } from './graphics.mjs'

const locations = [
  ['treehouse', 'bridge', 'spring'],
  ['moonfall', 'lotus', 'submerged', 'reflection'],
  ['caps', 'crystals', 'river'],
  ['blood-moon', 'dead-grove', 'barracks'],
  ['titan', 'bone-tower', 'ribs'],
  ['ramparts', 'molten', 'black-palace'],
  ['golden-roofs', 'jade-stairs', 'heaven-pool'],
  ['blade-storm', 'split-peaks', 'forge'],
  ['thunderhead', 'sky-towers', 'inductor'],
  ['galaxy', 'meteorites', 'observatory'],
  ['colossus', 'fallen-shrine', 'steles'],
  ['sky-isles', 'broken-halo', 'void-rift'],
]
function at(zone) {
  const s = advanced()
  const site = markersByDomain[zone][0]
  s.sky.realm = 1 + Math.floor(zone / 3)
  s.sky.stops[s.sky.realm - 1] = [site.x - 2, site.z + 1, false]
  const g = new Game(s, 132)
  const view = new graphics.RealmScene()
  const visit = p => {
    Object.assign(g.player, { x: p.x, z: p.z })
    view.update(g, 1, 0.016)
    view.root.updateMatrixWorld(true)
  }
  visit(g.player)
  return { g, view, visit, find: name => view.root.getObjectByName(name) }
}
for (const [zone, parts] of locations.entries()) {
  test(domains[zone].name + ' · 驿站有独有立体景物，旷野沿途有成批地貌', () => {
    const { view, visit, find } = at(zone)
    for (const part of parts) {
      const obj = find(part)
      assert(obj, 'missing ' + part)
      const bounds = new T.Box3().setFromObject(obj)
      assert(!bounds.isEmpty() && Number.isFinite(bounds.max.y) && bounds.max.x - bounds.min.x > 1)
      if (part === 'submerged') assert(bounds.max.y < 0 && bounds.min.y < -2)
    }
    const camp = markersByDomain[zone][0]
    visit({ x: camp.x + 147, z: 152 })
    let instances = 0,
      vertices = 0
    view.root.traverse(o => {
      if (o instanceof T.InstancedMesh) {
        instances += o.count
        vertices += o.count * o.geometry.index.count
      }
    })
    assert(instances > 20 && vertices > 1600)
    assert(!find(parts[0]), 'distant camp geometry retained')
  })
}
test('主阵、妖王、妖寨、入口与空中宝匣在进入互动距离前可见，开匣后不再显示', () => {
  const { g, view, visit, find } = at(0)
  const m = markersByDomain[0]
  for (const point of [m[1], m[3], m[9], m[4]]) {
    visit({ x: point.x, z: point.z + 31 })
    const obj = find(point.kind)
    assert(obj, 'missing ' + point.kind)
    assert(Math.abs(obj.position.x - point.x) < 1)
  }
  visit(m[4])
  const box = new T.Box3().setFromObject(find('canopy'))
  assert(box.max.y - otherHeight(m[4].x, m[4].z) > 4.4)
  g.save.sky.marks[m[4].id] = 1
  visit(m[4])
  assert(!find('canopy'))
  const p = dungeonGate(trials.findIndex(d => d.realm === 1))
  visit({ x: p.x, z: p.z + 31 })
  assert(find('entrance'))
  const resources = new Set()
  view.root.traverse(o => {
    if (o.isMesh) resources.add(o.geometry)
    if (o.isInstancedMesh) resources.add(o)
  })
  assert(resources.size > 25)
  resources.forEach(r => r.addEventListener('dispose', () => resources.delete(r)))
  assert(g.voyage.travel(0))
  view.update(g, 2, 0.016)
  assert.equal(resources.size, 0)
})
