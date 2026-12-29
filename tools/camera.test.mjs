import test from 'node:test'
import assert from 'node:assert/strict'
import { build } from 'esbuild'

const source = await build({
  entryPoints: ['src/camera.ts'],
  bundle: true,
  write: false,
  format: 'esm',
  platform: 'node',
})
const { CameraRig, viewAxes, bearing, blocksView } = await import(
  'data:text/javascript;base64,' + Buffer.from(source.outputFiles[0].text).toString('base64')
)
const close = (a, b, eps = 0.0001) => assert(Math.abs(a - b) < eps, [a, b].join(' ≠ '))
const walk = { actor: Math.PI, aspect: 1.8, combat: false, guided: false, seat: 0, flying: false }
test('转动视角后，键盘和摇杆沿画面前进，指路箭头仍指向同一个世界坐标', () => {
  for (const yaw of [0, Math.PI / 2, -1.8, Math.PI, 9.137]) {
    const fw = viewAxes(yaw, 0, -1)
    close(fw.x, -Math.sin(yaw))
    close(fw.z, -Math.cos(yaw))
    close(bearing(yaw, fw.x, fw.z), -Math.PI / 2)
    const rt = viewAxes(yaw, 1, 0)
    close(rt.x * fw.x + rt.z * fw.z, 0)
    close(bearing(yaw, rt.x, rt.z), 0)
    const diag = viewAxes(yaw, 0.23, -0.79)
    close(Math.hypot(diag.x, diag.z), Math.hypot(0.23, 0.79))
  }
})
test('看正脸和拉远时保持角色朝向不变，结束后恢复独立的游戏视角与距离', () => {
  const c = new CameraRig()
  assert.equal(c.mode, 'follow')
  c.orbit(1.42, 0.087)
  c.dolly(-0.34)
  const normal = c.tick(1, walk)
  c.inspect(1.35)
  const face = c.tick(1, walk)
  assert.equal(c.mode, 'portrait')
  close(Math.cos(face.yaw - 1.35), 1)
  assert(face.height > 1.94 && face.distance < 1.9)
  c.dolly(-13)
  c.orbit(21, 14)
  const inside = c.tick(1, walk)
  assert(inside.distance > 1 && inside.pitch < 1.15)
  c.restore()
  assert.equal(c.mode, 'follow')
  const returned = c.tick(1, walk)
  for (const k of ['yaw', 'distance', 'height', 'pitch']) close(normal[k], returned[k], 0.01)
  c.toggle()
  assert.equal(c.mode, 'wide')
  c.inspect(-2.92)
  c.restore()
  assert.equal(c.mode, 'wide')
  close(c.yaw, 0)
})
test('战斗、御剑与坐骑扩大构图，离开战斗后收回，主动拖动优先于自动寻路', () => {
  const c = new CameraRig()
  const start = c.tick(1, walk)
  assert(start.distance > 3 && start.distance < 7.4)
  const fight = c.tick(1, { ...walk, combat: true })
  assert(fight.distance > start.distance + 3.5 && fight.pitch > start.pitch)
  const end = c.tick(3, walk)
  close(start.distance, end.distance, 0.06)
  const flight = c.tick(1, { ...walk, flying: true, seat: 2.19 })
  assert(flight.distance > start.distance + 1 && flight.height > start.height + 0.8)
  c.orbit(0.85, 0)
  const dir = c.yaw
  const guide = { ...walk, guided: true, actor: -Math.PI / 2 }
  close(c.tick(0.3, guide).yaw, dir)
  for (let i = 0; i < 50; i++) c.tick(0.2, guide)
  close(Math.cos(c.yaw - Math.PI / 2), 1)
})
test('角色受袭退出近照，横竖屏都不穿过地平线或越过角色', () => {
  for (const aspect of [0.39, 0.65, 1, 1.72, 2.6]) {
    const c = new CameraRig()
    c.inspect(0)
    c.orbit(0, -100)
    const look = c.tick(0.1, { ...walk, aspect })
    assert(look.height + look.distance * Math.sin(look.pitch) > 0.4)
    c.tick(0.2, { ...walk, combat: true, aspect })
    assert.equal(c.mode, 'follow')
    c.dolly(-50)
    const follow = c.tick(2, { ...walk, aspect })
    c.dolly(52)
    const far = c.tick(2, { ...walk, aspect })
    assert(far.distance <= 17 && follow.distance > 2.5 && far.distance > follow.distance)
  }
})

test('全身构图留出发冠和脚下操作栏的空间，转身后仍能切回正脸', () => {
  for (const aspect of [0.395, 0.7, 1, 2.09]) {
    const c = new CameraRig()
    c.inspect(1.135)
    c.orbit(0.31, 0.19)
    const yaw = c.yaw
    c.fullBody()
    const frame = c.tick(1, { ...walk, aspect })
    const h = 2 * Math.tan((frame.fov * Math.PI) / 360) * frame.distance
    assert((2.43 - frame.height) / h < 0.442)
    assert(frame.height / h < 0.344)
    assert(2.32 / h > 0.606)
    close(frame.yaw, yaw)
    c.inspect(1.135)
    close(c.yaw, 1.135)
    assert(c.tick(1, walk).distance < 1.9)
  }
})
test('挂机两波间保持构图，手动拖动镜头优先，关闭后回到原距离', () => {
  const c = new CameraRig()
  const normal = c.tick(1, walk)
  const state = { ...walk, guided: true, hunting: true }
  const first = c.tick(1, state)
  assert(first.distance > normal.distance + 3.2)
  const fight = c.tick(1, { ...state, combat: true })
  const next = c.tick(1, state)
  close(first.distance, fight.distance, 0.1)
  close(first.distance, next.distance, 0.1)
  close(c.tick(3, walk).distance, normal.distance, 0.06)
})

test('近景按镜头实际朝向识别挡住角色的檐角，越过屋顶或转向时恢复', () => {
  const base = { x: 0, y: 0, z: 0 }
  const house = { x: 2.42, z: 2.3, width: 2.76, depth: 2, top: 4.4 }
  assert(blocksView(base, { x: -2, y: 2.51, z: 5 }, house))
  assert(!blocksView(base, { x: 0, y: 2.51, z: -6 }, house))
  assert(blocksView(base, { x: 6, y: 2.1, z: 0.1 }, house))
  assert(!blocksView(base, { x: 6, y: 2.1, z: 0.1 }, { ...house, z: 3.2 }))
  assert(!blocksView({ x: 0, y: 4.1, z: 0 }, { x: 0, y: 6.5, z: 8 }, house))
  assert(!blocksView(base, { x: 0, y: 2.5, z: 3 }, { ...house, z: 7 }))
})

test('竖屏近照继续拉远，可绕剑尖转一周，点全身即恢复原来大小', () => {
  for (const aspect of [0.35, 0.395, 390 / 844, 320 / 568, 0.76, 1, 1.77]) {
    const rig = new CameraRig()
    rig.inspect(Math.PI)
    rig.fullBody()
    const state = { ...walk, aspect }
    const body = rig.tick(0, state)
    close(body.fov, 31)
    rig.dolly(8)
    const far = rig.tick(0, state)
    const halfAngle = Math.atan(Math.tan((far.fov * Math.PI) / 360) * aspect)
    // The longest sword + hand stays within this radius at rest, at any yaw.
    assert(far.distance * Math.sin(halfAngle) > 2.1, '可见半径不足 ' + aspect)
    if (aspect >= 1) close(far.fov, 31)
    rig.fullBody()
    const reset = rig.tick(0, state)
    close(reset.distance, body.distance)
    close(reset.fov, body.fov)
  }
})
