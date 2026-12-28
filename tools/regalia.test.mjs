import { test } from 'node:test'
import assert from 'node:assert/strict'
import { Game, stages, stageOf, designKey, finish, displayGear, newSave, parseProgress } from './logic.mjs'

const item = (slot, level = 1, quality = 0, plus = 0, set = 4) => ({
  slot,
  level,
  set,
  quality,
  plus,
  uid: slot + 1,
  affix: 0,
  roll: 10,
  lock: false,
})

test('每个部位的外观取自装备等级，首重天至少六类，第二重以后继续进阶', () => {
  assert.deepEqual(
    stages.map(s => s.level),
    [1, 3, 6, 10, 15, 20, 35, 55, 75, 95]
  )
  assert.equal(new Set(stages.map(s => s.name)).size, stages.length)
  for (let lv = 1; lv <= 99; lv++) {
    const i = stageOf(lv)
    assert(lv >= stages[i].level && (!stages[i + 1] || lv < stages[i + 1].level))
  }
  const obj = new Game(newSave(), 41)
  const s = obj.save
  assert.deepEqual(obj.state().glory, [null, null, null, null])
  s.items = [item(0, 3), item(1, 17), item(2, 55), item(3, 99)]
  const names = () => obj.state().glory.map(o => o.stage)
  assert.deepEqual(names(), ['碧波', '丹霞', '绯月', '日冕'])
  s.level = 51
  assert.deepEqual(names(), ['碧波', '丹霞', '绯月', '日冕'])
})

test('1 至 99 级每级穿戴光强和细节递增，同等级提高品质或强化会增益，五套保留各自的配色', () => {
  const keys = new Set()
  for (let lv = 1; lv <= 99; lv++)
    for (let q = 0; q <= 4; q++)
      for (let n = 0; n <= 10; n++) {
        const colors = new Set()
        for (let set = 0; set < 5; set++) {
          const g = item(0, lv, q, n, set)
          const style = finish(g)
          colors.add(style.gem)
          const key = designKey(g)
          assert(!keys.has(key))
          keys.add(key)
          if (!set)
            for (const prop of ['level', 'quality', 'plus']) {
              if (g[prop] > (prop === 'level' ? 1 : 0)) {
                const before = finish({ ...g, [prop]: g[prop] - 1 })
                assert(style.depth > before.depth && style.shine > before.shine)
              }
            }
        }
        assert.equal(colors.size, 5)
      }
  assert.equal(keys.size, 99 * 5 * 11 * 5)
  assert(!keys.has(designKey(null)))
})

test('预览不改属性和存档，穿戴、强化、一键换装、回换与重读后显示当前装备', () => {
  const s = newSave()
  const g = new Game(s, 19)
  s.stash = [item(0, 1), { ...item(0, 20, 4), uid: 9 }, item(1, 10), item(2, 15), item(3, 6)]
  s.next = 10
  s.stones = 3000
  const saved = JSON.stringify(g.snapshot())
  const power = g.stat.power
  for (const it of s.stash) finish(it)
  displayGear(s.stash)
  assert.equal(g.stat.power, power)
  assert.equal(JSON.stringify(g.snapshot()), saved)
  assert(g.box.equip(1))
  g.refresh()
  const old = g.state().glory
  assert(g.box.refine(s.items[0]))
  g.refresh()
  assert.equal(g.state().glory[0].plus, 1)
  assert.equal(old[0].plus, 0)
  assert(g.box.best())
  g.refresh()
  assert.deepEqual(
    g.state().glory.map(t => t.level),
    [20, 10, 15, 6]
  )
  assert(g.box.equip(1))
  g.refresh()
  const raw = JSON.stringify(g.snapshot()),
    read = parseProgress(raw)
  assert(read && !raw.includes('glory'))
  assert.deepEqual(displayGear(read.items), g.state().glory)
  assert.equal(g.state().glory[0].plus, 1)
})

const { build } = await import('esbuild')
const models = await build({
  stdin: {
    contents:
      "export {Swordsman} from './src/hero'; export {RelicLight} from './src/relicLight'; export {Brush} from './src/paint'; export {Scene} from 'three'",
    resolveDir: process.cwd(),
  },
  write: false,
  bundle: true,
  format: 'cjs',
  platform: 'node',
})
const mod = { exports: {} }
new Function('module', models.outputFiles[0].text)(mod)
const { Swordsman, RelicLight, Brush, Scene } = mod.exports
const kit = (lv, q = 2, n = 0) => [0, 1, 2, 3].map(i => item(i, lv, q, n))

test('换装只重建改变的部位，换回空装释放模型并还原衣色和佩剑', () => {
  const h = new Swordsman(),
    r = h.relics
  const dyes = () => h.fabric.map(group => group.attr.array.slice())
  const initial = dyes()
  const size = h.sword.geometry.getAttribute('position').count
  const suit = kit(99, 4, 10)
  r.wear(suit)
  const blade = h.sword.geometry
  const wing = r.wings[0].mesh
  assert(r.crest && r.moons.length === 5 && r.wings.length === 2)
  assert.notDeepEqual(dyes(), initial)
  let disposed = 0
  blade.addEventListener('dispose', () => disposed++)
  wing.geometry.addEventListener('dispose', () => disposed++)
  r.wear(structuredClone(suit))
  assert.strictEqual(r.wings[0].mesh, wing)
  assert.strictEqual(h.sword.geometry, blade)
  assert.equal(disposed, 0)
  r.wear([item(0, 1), ...suit.slice(1)])
  assert.equal(disposed, 1)
  assert.strictEqual(r.wings[0].mesh, wing)
  assert.strictEqual(h.sword.geometry, r.sheathed.geometry)
  assert.strictEqual(h.sword.geometry, r.skySword.geometry)
  r.wear([null, null, null, null])
  assert.equal(disposed, 2)
  assert(!wing.parent && !r.moons.length && !r.crest && !r.wings.length)
  assert.equal(h.sword.geometry.getAttribute('position').count, size)
  assert.deepEqual(dyes(), initial)
})

test('各部位单独穿着也发光，切装和传送清除旧轨迹，满级光效与剑锋跟随动作', () => {
  const h = new Swordsman(),
    scene = new Scene(),
    fx = new RelicLight(scene),
    ground = new Brush(scene, true, 18000)
  const draw = (t, moving = false) => {
    h.pose(t, moving, moving ? 0.19 : 0, 0, false, 0, 0, false)
    fx.draw(h, ground, t, moving, moving, false)
    ground.draw()
    for (const pass of [fx.f, ground]) {
      const n = pass.g.drawRange.count
      assert(n < pass.max)
      assert.equal(n % 3, 0)
      assert(pass.position.array.subarray(0, n * 3).every(Number.isFinite))
      assert(pass.hue.array.subarray(0, n * 4).every(Number.isFinite))
    }
    return fx.f.g.drawRange.count
  }
  for (const it of kit(1, 0)) {
    const items = [null, null, null, null]
    items[it.slot] = it
    h.relics.wear(items)
    fx.reset()
    assert(draw(0) > 0)
    assert.equal(ground.g.drawRange.count > 0, it.slot === 3)
  }
  let previous = 0
  for (const { level } of stages) {
    h.relics.wear(kit(level))
    assert(draw(1) > 0)
    const w = h.relics.wings[0]
    const span = w ? Math.abs(w.tips[0][0]) : 0
    assert(span > previous || level === 1)
    previous = span
    assert.equal(!!h.relics.crest, level >= 55)
  }
  h.relics.wear(kit(99, 4, 10))
  for (let n = 0; n < 36; n++) {
    h.root.position.x = n / 13
    draw(1 + n / 120, true)
  }
  assert(fx.path.length > 10 && fx.path.length <= 18)
  assert(fx.path[0].tip[1] > 0.04)
  h.root.position.x = 200
  draw(1.31)
  assert.equal(fx.path.length, 1)
  h.sit(1.4, 1.72, true, true)
  fx.draw(h, ground, 1.4, true, false, false)
  assert(!h.relics.crest.visible && h.relics.sheathed.visible && !h.hand.visible)
  assert.equal(fx.path.length, 1)
  h.relics.wear([null, null, null, null])
  assert.equal(draw(1.51), 0)
  assert.equal(fx.path.length, 0)
})
