import assert from 'node:assert/strict'
import test from 'node:test'
import { graphics, THREE as T } from './graphics.mjs'
import { celestial, sovereign } from './logic.mjs'

function party(n = 30) {
  const group = new T.Group()
  const batches = new graphics.BeastBatch(group)
  const members = Array.from({ length: n }, (_, i) => {
    const b = new graphics.Beast(celestial[0][i % 3], false, false)
    b.root.position.set((i % 6) - 3, 0.01 * i, Math.floor(i / 6) - 2)
    b.root.rotation.y = i * 0.166
    b.pose(i * 0.44, true, 0.12, 0, 0.33, false)
    group.add(b.root)
    return b
  })
  const instances = () => group.children.filter(x => x.isInstancedMesh && x.visible)
  return { group, batches, members, instances }
}
test('同种妖兽分批绘制，体态、鳞光和每个关节保留独立世界矩阵', () => {
  const { batches, members, instances, group } = party()
  const before = members.reduce((n, m) => n + 1 + m.body.children.length, 0)
  batches.draw(members, 1, 1)
  const merged = instances()
  assert(merged.length > 0 && merged.length <= before / 7)
  assert(members.every(m => !m.root.visible))
  group.updateMatrixWorld(true)
  const matrix = new T.Matrix4()
  for (let i = 0; i < members.length; i++) {
    const model = members[i]
    for (const mesh of [model.body, ...model.body.children]) {
      const copy = merged.find(other => other.geometry === mesh.geometry)
      assert(copy && copy.count === 10)
      copy.getMatrixAt(Math.floor(i / 3), matrix)
      assert(matrix.elements.every((v, j) => Math.abs(v - mesh.matrixWorld.elements[j]) < 1e-5))
      assert.equal(copy.castShadow, mesh.castShadow)
      assert.equal(copy.receiveShadow, mesh.receiveShadow)
    }
  }
})
test('受击、冰封、吞尸狂化和首领仍用独立材质，离开区域释放缓冲，不销毁共享几何', () => {
  const { members, batches, instances, group } = party()
  batches.draw(members, 1, 1)
  const refs = new Set(instances())
  for (const mesh of refs) {
    mesh.addEventListener('dispose', () => refs.delete(mesh))
    mesh.geometry.addEventListener('dispose', () => assert.fail('shared geometry disposed'))
  }
  members[0].pose(1, true, 0, 1, 0, false)
  members[1].pose(1, false, 0, 0, 0, true)
  members[2].pose(1, false, 0, 0, 0, false, 3)
  const lord = new graphics.Beast(sovereign(10, false), true, false)
  group.add(lord.root)
  batches.draw([...members, lord], 1.1, 1)
  assert(lord.root.visible && members.slice(0, 3).every(m => m.root.visible))
  assert(instances().every(m => m.count === 9))
  batches.draw(members.slice(0, 4), 2, 2)
  assert.equal(refs.size, 0)
  assert.equal(instances().length, 0)
  assert(members.slice(0, 4).every(m => m.root.visible))
  batches.draw(members, 2.5, 2)
  assert(instances().length > 0)
  batches.clear()
  assert.equal(instances().length, 0)
})
test('保留龙首下的眼睛，出画后仍能投影，回到视野时重算包围球', () => {
  const scene = new T.Scene(),
    batches = new graphics.BeastBatch(scene)
  const camera = new T.PerspectiveCamera(40, 1, 0.1, 150)
  const dragon = celestial.flat().find(s => s.shape === 'dragon')
  const flock = Array.from({ length: 3 }, (_, i) => {
    const b = new graphics.Beast(dragon, false, false)
    b.root.position.set(i, 0, -15)
    b.pose(0.7 * i, true, 0, 0, 0, false)
    scene.add(b.root)
    return b
  })
  const eye = flock[0].body.children.flatMap(x => x.children)[0]
  assert(eye)
  const find = () => scene.children.find(x => x.isInstancedMesh && x.visible && x.geometry === eye.geometry)
  batches.draw(flock, 0.5, 3, camera)
  let copy = find()
  assert(copy && copy.material === eye.material)
  const previous = copy.boundingSphere.clone()
  assert.equal(copy.count, 3)
  for (const b of flock) b.root.position.x += 60
  batches.draw(flock, 0.7, 3, camera)
  assert(!find() && flock.every(b => b.root.visible))
  camera.position.x += 60
  batches.draw(flock, 1.2, 3, camera)
  assert.equal(find(), copy)
  assert(Math.abs(copy.boundingSphere.center.x - previous.center.x - 60) < 1e-3)
  batches.draw([], 3.9, 3, camera)
  assert(!copy.parent)
})
