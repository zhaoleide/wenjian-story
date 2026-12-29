import { mkdirSync, readFileSync, writeFileSync } from 'node:fs'
import * as T from 'three'
import { GLTFLoader } from 'three/examples/jsm/loaders/GLTFLoader.js'
globalThis.self = globalThis
globalThis.createImageBitmap = async () => ({ width: 1, height: 1 })
const data = readFileSync('assets/jianxian.glb')
const { scene, animations } = await new GLTFLoader().parseAsync(
  data.buffer.slice(data.byteOffset, data.byteOffset + data.byteLength),
  ''
)
const v = new T.Vector3()
const rows = {}
for (const clip of animations) {
  const mixer = new T.AnimationMixer(scene)
  const action = mixer.clipAction(clip).play()
  const special = ['Fly', 'Ride'].includes(clip.name)
  const tilts = [0.04, 0.122, 0.45, 0.76]
  const values = tilts.map(() => [0, 0, 0, 0, 0, 0])
  const dirs = Array.from({ length: 64 }, (_, i) => (i * Math.PI) / 32)
  const lo = dirs.map(() => 0),
    hi = dirs.map(() => 0)
  const cosine = dirs.map(Math.cos),
    sine = dirs.map(Math.sin)
  const count = Math.min(64, Math.max(32, Math.ceil(clip.duration * 60)))
  for (let i = 0; i <= count; i++) {
    mixer.setTime((clip.duration * i) / count)
    scene.updateMatrixWorld(true)
    scene.traverse(node => {
      if (!node.isSkinnedMesh || (special && node.name === 'Jian')) return
      const n = node.geometry.attributes.position.count
      const stride = node.name === 'Jian' ? 1 : 23
      for (let j = 0; j < n; j += stride) {
        node.getVertexPosition(j, v).applyMatrix4(node.matrixWorld)
        const { x, y, z } = v
        const r = Math.sqrt(x * x + z * z)
        const cy = x * Math.cos(0.27) + z * Math.sin(0.27)
        const fy = z * Math.cos(0.27) - x * Math.sin(0.27)
        for (let k = 0; k < tilts.length; k++) {
          const st = Math.sin(tilts[k]),
            ct = Math.cos(tilts[k])
          const s = values[k]
          s[0] = Math.min(s[0], y * ct - r * st)
          s[1] = Math.max(s[1], y * ct + r * st)
          s[2] = Math.max(s[2], r)
          s[3] = Math.min(s[3], cy)
          s[4] = Math.max(s[4], cy)
          s[5] = Math.max(s[5], y * ct - fy * st)
        }
        if (r < 0.38) continue
        for (let k = 0; k < dirs.length; k++) {
          const w = x * cosine[k] + z * sine[k]
          lo[k] = Math.min(lo[k], w)
          hi[k] = Math.max(hi[k], w)
        }
      }
    })
  }
  action.stop()
  console.log(
    clip.name,
    clip.duration.toFixed(2),
    values[1].map(v => v.toFixed(2)).join(' '),
    values[3]
      .slice(0, 2)
      .map(v => v.toFixed(2))
      .join(' '),
    'maxWidth',
    Math.max(...hi.map((a, j) => a - lo[j])).toFixed(2)
  )
  rows[clip.name] = { tilts, values, lo, hi }
}
mkdirSync('output/jianxian/viewer', { recursive: true })
writeFileSync('output/jianxian/viewer/extents.json', JSON.stringify(rows))
