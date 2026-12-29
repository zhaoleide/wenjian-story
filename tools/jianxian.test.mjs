import test from 'node:test'
import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'

// Inspect the shipped file, not a temporary scene in Blender. The browser must
// never need a filesystem, a decoder service or a separate texture download.
function model() {
  const file = readFileSync('assets/jianxian.glb')
  assert.equal(file.readUInt32LE(0), 0x46546c67)
  assert.equal(file.readUInt32LE(4), 2)
  assert.equal(file.readUInt32LE(8), file.length)

  return JSON.parse(file.subarray(20, 20 + file.readUInt32LE(12)))
}

test('压缩后的蒙皮在每个顶点保留完整权重，内嵌角色文件在离线预算内', () => {
  const glb = readFileSync('assets/jianxian.glb')
  const g = model()
  const bin = 28 + glb.readUInt32LE(12)
  for (const part of g.meshes.flatMap(m => m.primitives)) {
    const attr = g.accessors[part.attributes.WEIGHTS_0]
    assert.equal(attr.type, 'VEC4')
    assert.equal(attr.componentType, 5121)
    assert.equal(attr.normalized, true)
    const view = g.bufferViews[attr.bufferView]
    const offset = bin + (view.byteOffset ?? 0) + (attr.byteOffset ?? 0)
    for (let n = 0; n < attr.count; n++) {
      const i = offset + n * (view.byteStride ?? 4)
      assert.equal(glb[i] + glb[i + 1] + glb[i + 2] + glb[i + 3], 255)
    }
  }
  assert(glb.length < 4 * 1024 * 1024, '角色文件超出离线版预算')
})

test('女剑仙使用独立骨架、蒙皮权重、内嵌材质和可换装的佩剑', () => {
  const doc = model()
  assert(doc.buffers.every(b => !b.uri))
  assert(doc.images.length >= 2 && doc.images.every(i => i.bufferView != null && !i.uri))
  const names = new Set(doc.skins.flatMap(s => s.joints.map(n => doc.nodes[n].name)))
  for (const bone of ['Hips', 'Spine', 'Chest', 'Head', 'Ponytail3', 'Blade', 'Apron2']) assert(names.has(bone), bone)
  for (const side of ['L', 'R'])
    for (const joint of ['Shoulder', 'Arm', 'Forearm', 'Hand', 'Thigh', 'Calf', 'Foot', 'Ribbon3', 'Hem2', 'Fold'])
      assert(names.has(joint + side), joint + side)
  const parts = doc.meshes.flatMap(m => m.primitives)
  let triangles = 0
  for (const part of parts) {
    for (const attr of ['JOINTS_0', 'WEIGHTS_0', 'POSITION', 'NORMAL'])
      assert.notEqual(part.attributes[attr], undefined)
    triangles += doc.accessors[part.indices].count / 3
  }
  assert(triangles > 4000 && triangles <= 102000, triangles + ' triangles')
  assert(doc.materials.some(m => m.name === 'Jian'))
  const face = doc.meshes.find(m => m.name === 'Face')
  assert(face.extras.targetNames.includes('Blink') && face.primitives[0].targets[0].POSITION != null)
  assert(doc.materials.some(m => m.name === 'Face' && m.pbrMetallicRoughness.baseColorTexture))
})

test('近景保留眼球、睫毛、发丝透明边和带独立 UV 的织锦', () => {
  const g = model()
  const get = name => {
    const mesh = g.meshes.find(m => m.name === name)
    assert(mesh, name)
    return mesh
  }
  const material = name => g.materials[get(name).primitives[0].material]
  const image = name => {
    const index = material(name).pbrMetallicRoughness.baseColorTexture?.index
    assert(index != null, name)
    return g.images[g.textures[index].source]
  }
  assert(get('Lashes').extras.targetNames.includes('Blink'))
  assert(
    material('Eyes').pbrMetallicRoughness.roughnessFactor < material('Face').pbrMetallicRoughness.roughnessFactor
  )
  assert.equal(material('Wisps').alphaMode, 'MASK')
  assert.equal(image('Wisps').mimeType, 'image/png')
  assert.equal(image('Face').name, 'face')
  for (const cloth of ['Crane', 'Porcelain', 'JadeSilk', 'Trim', 'SilkTie']) {
    assert.equal(image(cloth).name, 'brocade')
    assert(get(cloth).primitives.every(p => p.attributes.TEXCOORD_0 != null))
  }
})

test('动作库覆盖步态、挥砍、施法、腾空和骑乘，动作轨道可以混合', () => {
  const { animations, nodes } = model()
  const moving = clip => new Set(clip.channels.map(c => nodes[c.target.node].name))
  for (const name of [
    'Idle',
    'Run',
    'Cut',
    'Return',
    'Cleave',
    'Raise',
    'Thrust',
    'Sweep',
    'Ward',
    'Dodge',
    'Fly',
    'Ride',
  ]) {
    const clip = animations.find(a => a.name === name)
    assert(clip, name)
    assert(moving(clip).has('Hips') && moving(clip).has('Chest'), name)
  }
  const run = moving(animations.find(a => a.name === 'Run'))
  for (const bone of ['ThighR', 'CalfR', 'FootR', 'ForearmL', 'Ponytail3', 'Ribbon3L', 'Hem2R', 'FoldL', 'FoldR'])
    assert(run.has(bone), bone)
})

test('称呼随外观切换，不修改章节原文、主角姓名或原存档', async () => {
  const { Game, parseProgress } = await import('./logic.mjs')
  const g = new Game()
  const before = JSON.stringify(g.snapshot())
  const script = [
    [2, '师弟，你来迟了。师弟五文。'],
    [0, '师姐，我叫云行舟。'],
  ]
  g.journey.show(script)
  assert.equal(g.appearance, 'jianxian')
  assert.deepEqual(g.journey.read, [2, '师妹，你来迟了。师妹五文。'])
  g.appearance = 'swordsman'
  assert.equal(g.journey.read[1], '师弟，你来迟了。师弟五文。')
  g.appearance = 'jianxian'
  g.journey.advance()
  assert.deepEqual(g.journey.read, script[1])
  g.journey.advance()
  assert.equal(JSON.stringify(g.snapshot()), before)
  assert(parseProgress(before))
})

test('终章回想按当前外观称呼两位同门，切换后仍可重读原文', async () => {
  const { Game, endings } = await import('./logic.mjs')
  const g = new Game()
  g.save.ending = 1
  const j = g.journey
  j.recall()
  j.advance(-1, true)
  j.advance(1)
  j.advance(-1, true)
  assert(j.scene.memory)
  assert.match(j.read[1], /师姐妹/)
  g.appearance = 'swordsman'
  assert.match(j.read[1], /师姐弟/)
  assert.deepEqual(j.read, endings[1].response.at(-1))
  j.advance()
  assert.equal(g.save.ending, 1)
})

async function loadCast() {
  const { build } = await import('esbuild')
  const bundle = await build({
    stdin: {
      contents: `
      export {SwordImmortal} from './src/swordImmortal'
      export {swingAt} from './src/swing'
      export {GLTFLoader} from 'three/examples/jsm/loaders/GLTFLoader.js'
      export {Vector3} from 'three'`,
      resolveDir: process.cwd(),
    },
    write: false,
    bundle: true,
    format: 'cjs',
    platform: 'node',
  })
  const mod = { exports: {} }
  // Textures are decoded and drawn in the browser suite. These structural
  // checks need only the geometry, actions, and embedded image containers.
  new Function('module', 'self', 'createImageBitmap', bundle.outputFiles[0].text)(mod, globalThis, async () => ({
    width: 1,
    height: 1,
  }))
  const { SwordImmortal, GLTFLoader, Vector3 } = mod.exports
  const data = readFileSync('assets/jianxian.glb')
  const template = await new GLTFLoader().parseAsync(
    data.buffer.slice(data.byteOffset, data.byteOffset + data.byteLength),
    ''
  )
  return { make: () => new SwordImmortal(template), Vector3, swingAt: mod.exports.swingAt }
}

test('场景和试衣镜的骨骼与染色独立，招式、装备和骑乘挂点跟随动画', async () => {
  const { make, Vector3 } = await loadCast()
  const a = make(),
    b = make()
  const node = (h, n) => h.root.getObjectByName(n)
  const at = o => o.getWorldPosition(new Vector3())
  const pose = (h, t, running = false, attack = 0, combo = 0, cast = 0, art = 0, fly = false) => {
    h.pose(t, running, attack, combo, false, cast, art, false, fly)
    h.root.updateMatrixWorld(true)
  }
  assert.notEqual(node(a, 'Head'), node(b, 'Head'))
  assert.notEqual(node(a, 'Porcelain').material, node(b, 'Porcelain').material)
  assert.equal(node(a, 'Face').geometry, node(b, 'Face').geometry)
  pose(a, 0)
  pose(b, 0)
  const eye = node(a, 'Face')
  const blink = () => eye.morphTargetInfluences[eye.morphTargetDictionary.Blink]
  assert.equal(blink(), 0)
  pose(a, 2.46)
  assert(blink() > 0.9)
  const lashes = node(a, 'Lashes')
  assert.equal(lashes.morphTargetInfluences[lashes.morphTargetDictionary.Blink], blink())
  assert(eye.morphTargetInfluences[eye.morphTargetDictionary.Soft] > 0)
  assert.equal(node(b, 'Face').morphTargetInfluences[0], 0)
  pose(a, 2.63)
  assert.equal(blink(), 0)
  assert.equal(lashes.morphTargetInfluences[lashes.morphTargetDictionary.Blink], 0)
  pose(a, 0)
  const fixed = at(node(b, 'FootL'))
  assert(node(a, 'Jian').visible && !a.sword.visible)
  assert(a.halo.every(s => s.position.y > 1.1 && s.position.z < 0))
  const kit = [0, 1, 2, 3].map(slot => ({ slot, quality: 4, set: 1, level: 95, plus: 10 }))
  const initial = node(b, 'Porcelain').material.color.getHex()
  a.relics.wear(kit)
  pose(a, 0.19, true)
  assert(fixed.distanceTo(at(node(a, 'FootL'))) > 0.115)
  assert(fixed.distanceTo(at(node(b, 'FootL'))) < 1e-5)
  assert.notEqual(node(a, 'Porcelain').material.color.getHex(), initial)
  assert.equal(node(b, 'Porcelain').material.color.getHex(), initial)
  assert(!node(a, 'Jian').visible && a.sword.visible && a.relics.wings.length === 2)
  for (let i = 0; i < 3; i++)
    for (let step = 0; step < 20; step++) {
      pose(a, 1 + i + 0.016 * step, false, 0.32 - 0.016 * step, i)
      assert(at(node(a, 'Blade')).distanceTo(at(a.hand)) < 0.001)
      const tip = new Vector3(0, 2, 0).applyMatrix4(a.sword.matrixWorld)
      assert(tip.y > 0.02, '剑尖穿地 ' + [i, step, tip.y])
    }
  pose(a, 5, false, 0, 0, 0.27, 2)
  assert(at(a.hand).y > 2, '举剑引雷')
  a.sit(8, 1.87, true, false)
  assert(a.seated.visible && a.relics.sheathed.visible && !a.hand.visible && !node(a, 'Jian').visible)
  assert(Math.abs(at(node(a, 'Hips')).y - 1.87) < 0.035)
  assert(at(node(a, 'FootR')).x < -0.4 && at(node(a, 'FootL')).x > 0.4)
  a.hand.visible = true
  a.relics.wear([null, null, null, null])
  pose(a, 10)
  assert(!a.seated.visible && node(a, 'Jian').visible && !a.sword.visible)
  assert.equal(node(a, 'Porcelain').material.color.getHex(), initial)
  assert.equal(a.relics.wings.length, 0)
})

test('跑动、腾空和命中停顿混合时长剑离地，连斩命中段与光轨同向', async () => {
  const { make, Vector3, swingAt } = await loadCast()
  const a = make()
  a.relics.wear([{ slot: 0, quality: 4, set: 4, level: 95, plus: 10 }, null, null, null])
  a.root.position.set(-28, 3.7, 114)
  a.root.rotation.y = -2.35
  for (const [i, mode] of ['walk', 'run', 'fly'].entries())
    for (let n = 0; n < 10; n++) {
      const combo = n % 3,
        contact = n >= 3
      const art = n < 6 ? 0 : [2, 8, 4, 1][n - 6]
      const duration = art ? 0.45 : 0.32
      const start = i * 50 + n * 2 + 0.135
      for (let index = -1; index <= 40; index++) {
        const age = (duration * index) / 40
        const left = index < 0 ? 0 : duration - age
        const advance = () =>
          a.pose(
            start + age,
            mode === 'run',
            art ? 0 : left,
            combo,
            false,
            art ? left : 0,
            art,
            contact,
            mode === 'fly'
          )
        const tip = () => {
          a.root.updateMatrixWorld(true)
          return a.root.worldToLocal(new Vector3(0, 2, 0).applyMatrix4(a.sword.matrixWorld))
        }
        advance()
        const point = tip()
        const at = [mode, art || '连斩', combo, contact, index].join(' ')
        assert(point.y > 0.06, at + ' 剑尖穿地 ' + point.y)
        if (!art && index === 10) {
          const pivot = a.root.worldToLocal(a.hand.getWorldPosition(new Vector3()))
          const { theta, crest, height } = swingAt(combo, age, contact)
          const target = new Vector3(Math.sin(theta(crest)) * 2.87, height, Math.cos(theta(crest)) * 2.87)
          assert(point.clone().sub(pivot).angleTo(target.sub(pivot)) < 0.015, at + ' 剑锋离开剑光')
        }
        advance()
        assert(tip().distanceTo(point) < 0.0001, at + ' 暂停后剑尖漂移')
      }
    }
})

test('连续普攻和施法共用战斗时钟，交替让出权重时手腕和剑尖不会突跳', async () => {
  const { Game, newSave, idle } = await import('./logic.mjs')
  const { make, Vector3 } = await loadCast()
  for (const skill of [1, 2, 4, 8]) {
    const s = newSave()
    s.level = 35
    s.spellbook = [1, 2, 4, 8, 9]
    const g = new Game(s, 304),
      a = make()
    const input = idle()
    input.attack = true
    let hand, tip
    for (let i = 0; i < 60; i++) {
      if (i === 7) assert(g.cast(skill, input))
      g.step(1 / 60, input)
      const p = g.player
      a.pose(i / 60, p.move, p.attack, p.combo, p.dash > 0, p.casting, skill, p.contact)
      a.root.updateMatrixWorld(true)
      const grip = a.hand.getWorldPosition(new Vector3())
      const point = new Vector3(0, 2, 0).applyMatrix4(a.sword.matrixWorld)
      if (i === 7) assert(p.attack > 0 && p.casting > 0)
      if (i >= 18 && i <= 25) {
        assert(grip.distanceTo(hand) < 0.62, [skill, i, '手腕', grip.distanceTo(hand)])
        assert(point.distanceTo(tip) < 2.32, [skill, i, '剑尖', point.distanceTo(tip)])
      }
      hand = grip
      tip = point
    }
  }
})

test('骑乘变速保留发带位置，跑步支撑脚按实走距离保持接地', async () => {
  const { make, Vector3 } = await loadCast()
  const a = make()
  const at = n => a.root.getObjectByName(n).getWorldPosition(new Vector3())
  a.sit(1.1, 1.1, false, false)
  const before = at('Ribbon4R')
  a.sit(1.1 + 1 / 60, 1.1, true, false)
  assert(at('Ribbon4R').distanceTo(before) < 0.055)
  for (const speed of [6.33, 3.5]) {
    const b = make()
    let fixed
    for (let i = 0; i < 7; i++) {
      b.root.position.z = (i * speed) / 60
      b.pose(i / 60, true, 0, 0, false, 0, 0, false, false, i ? speed / 60 : 0)
      const foot = b.root.getObjectByName('FootL').getWorldPosition(new Vector3())
      fixed ??= foot
      assert(Math.abs(foot.z - fixed.z) < 0.022, [speed, i, '滑步', foot.z - fixed.z])
      assert(Math.abs(foot.y - 0.119) < 0.012, [speed, i, '离地', foot.y])
    }
  }
})

test('试衣镜里平视全身，驻足、疾行、三段挥剑和展开翎羽时均为剑尖与靴底留白', async () => {
  const { make, Vector3 } = await loadCast()
  const v = new Vector3()
  for (const level of [0, 1, 10, 20, 95]) {
    const h = make()
    const equipment = [0, 1, 2, 3].map(slot =>
      level ? { slot, set: 4, level, quality: 4, plus: level < 15 ? 0 : 10 } : null
    )
    h.relics.wear(equipment)
    h.halo.forEach(m => (m.visible = false))
    for (const motion of ['idle', 'run', 'attack']) {
      const moving = motion === 'run',
        striking = motion === 'attack'
      const { width, top, low, rise } = h.wardrobeFrame(moving, striking, false)
      const tilt = Math.atan2(rise, 11),
        c = Math.cos(tilt),
        s = Math.sin(tilt)
      // The unadorned actor should fill the available frame at a shallow angle.
      if (!level && motion === 'idle') {
        assert(tilt < 0.15)
        assert(2.35 / (top - low) > 0.81)
      }
      let widest = 0,
        highest = 0,
        lowest = 0
      for (let i = 0; i < (striking ? 36 : 13); i++) {
        const t = i / 21,
          combo = Math.floor(t / 0.56)
        const attack = striking && combo < 3 ? Math.max(0, 0.32 - (t % 0.56)) : 0
        h.pose(t, moving, attack, combo, false, 0, 0, false)
        h.root.updateMatrixWorld(true)
        h.root.traverseVisible(m => {
          if (!m.isMesh) return
          const stride = m.isSkinnedMesh && m.name !== 'Jian' ? 91 : 9
          for (let j = 0; j < m.geometry.attributes.position.count; j += stride) {
            m.getVertexPosition(j, v).applyMatrix4(m.matrixWorld)
            const r = Math.sqrt(v.x * v.x + v.z * v.z)
            widest = Math.max(widest, r * 2)
            highest = Math.max(highest, v.y * c + r * s)
            lowest = Math.min(lowest, v.y * c - r * s)
          }
        })
      }
      const label = level + ' 级 ' + motion
      assert(widest < width, label + ' 左右 ' + widest)
      assert(highest < top, label + ' 上缘 ' + highest)
      assert(lowest > low, label + ' 下缘 ' + lowest)
    }
  }
})
