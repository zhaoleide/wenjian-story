import { build } from 'esbuild'
import { createRequire } from 'node:module'

// Exercise the real Three.js scene graph without a canvas. The atlas is loaded
// by the browser tests; here each tile gets a distinct, ray-castable material.
const require = createRequire(import.meta.url)
export const THREE = require('three')
const bundle = await build({
  stdin: {
    contents: ['realmSurfaces', 'realmScene', 'companions', 'beasts', 'beastBatch']
      .map(file => "export * from './src/" + file + ".ts'")
      .join('\n'),
    resolveDir: process.cwd(),
  },
  bundle: true,
  format: 'cjs',
  platform: 'node',
  loader: { '.webp': 'empty' },
  external: ['three'],
  write: false,
})
const mod = { exports: {} }
new Function('module', 'require', bundle.outputFiles[0].text)(mod, require)
export const graphics = mod.exports
for (let i = 0; i < 16; i++) graphics.surfaces.push(new THREE.MeshStandardMaterial({ map: new THREE.Texture() }))
