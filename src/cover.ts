import * as T from 'three'
import keyart from '../assets/river.webp'
import female from '../assets/river-jianxian.webp'
import jianxian from '../assets/jianxian.webp'
import type { Appearance } from './sim'
import faces from '../assets/faces.webp'
import logo from '../assets/logo.webp'
import arts from '../assets/arts.webp'
import courier from '../assets/courier.webp'
import tempest from '../assets/tempest.webp'
import thunder from '../assets/thunder.webp'
import relics from '../assets/relics.webp'
import { $, reduced, rnd } from './common'
import map0 from '../assets/ink-0.webp'
import map1 from '../assets/ink-1.webp'
import map2 from '../assets/ink-2.webp'
import map3 from '../assets/ink-3.webp'
import map4 from '../assets/ink-4.webp'
import map5 from '../assets/ink-5.webp'
import map6 from '../assets/ink-6.webp'
import map7 from '../assets/ink-7.webp'
import end1 from '../assets/end-1.webp'
import end2 from '../assets/end-2.webp'
import end3 from '../assets/end-3.webp'
import ice from '../assets/ink-2-jianxian.webp'
import gate from '../assets/ink-7-jianxian.webp'
import rain from '../assets/end-1-jianxian.webp'
import lake from '../assets/end-2-jianxian.webp'
import reunion from '../assets/end-3-jianxian.webp'

const paintings = {
  swordsman: { map2, map7, end1, end2, end3 },
  jianxian: { map2: ice, map7: gate, end1: rain, end2: lake, end3: reunion },
}

export function startCover(initial: Appearance) {
  $<HTMLImageElement>('logo').src = logo
  const vars: Record<string, string> = {
    faces,
    jianxian,
    arts,
    courier,
    thunder,
    tempest,
    relics,
    map0,
    map1,
    map3,
    map4,
    map5,
    map6,
  }
  for (const key in vars) document.documentElement.style.setProperty('--' + key, 'url("' + vars[key] + '")')
  const ctx = $<HTMLCanvasElement>('game').getContext('webgl2', {
    alpha: false,
    antialias: true,
    preserveDrawingBuffer: true,
    powerPreference: 'high-performance',
  })
  if (!ctx) throw Error('请使用支持 WebGL 2 的浏览器并开启硬件加速，重启浏览器后再试。')
  const renderer = new T.WebGLRenderer({
    canvas: $<HTMLCanvasElement>('game'),
    context: ctx,
    antialias: true,
    preserveDrawingBuffer: true,
  })
  renderer.setClearColor(0x14272d)
  const scene = new T.Scene(),
    camera = new T.OrthographicCamera(-1, 1, 1, -1, 0.1, 60)
  camera.position.z = 20
  const portraits: Partial<Record<Appearance, T.Texture>> = {}
  const poster = new T.Mesh(new T.PlaneGeometry(2, 2), new T.MeshBasicMaterial())
  let chosen = initial
  function choose(value: Appearance) {
    if (value === chosen && portraits[value]) return
    chosen = value
    document.documentElement.dataset.hero = value
    for (const [key, url] of Object.entries(paintings[value]))
      document.documentElement.style.setProperty('--' + key, 'url("' + url + '")')
    for (const button of $('appearance').querySelectorAll('button')) {
      button.setAttribute('aria-pressed', String(value === button.dataset.do))
    }
    const show = (image: T.Texture) => {
      // Switching quickly, entering the game and reduced-motion mode must
      // not let an old image load over the active choice or the 3D stage.
      if (value !== chosen) return
      if (!poster.material.map) poster.material.needsUpdate = true
      poster.material.map = image
      if (!$('loading').hidden) {
        resize()
        $('cover').hidden = false
        $('loading').hidden = true
      }
      if (!$('cover').hidden) render(0)
    }
    const texture = (portraits[value] ??= new T.TextureLoader().load(value === 'jianxian' ? female : keyart, show))
    texture.colorSpace = T.SRGBColorSpace
    if (texture.image) show(texture)
  }
  scene.add(poster)
  const rng = rnd(2000)
  const shards = new T.Shape()
  shards.moveTo(0, -1)
  shards.lineTo(-0.12, -0.45)
  shards.lineTo(-0.85, -0.36)
  shards.lineTo(-0.48, -0.16)
  shards.lineTo(-1, 0.5)
  shards.lineTo(-0.26, 0.21)
  shards.lineTo(0, 1)
  shards.lineTo(0.2, 0.24)
  shards.lineTo(0.89, 0.61)
  shards.lineTo(0.5, -0.13)
  shards.lineTo(0.88, -0.42)
  shards.lineTo(0.06, -0.38)
  const geom = new T.ShapeGeometry(shards)
  const leaves = new T.InstancedMesh(geom, new T.MeshBasicMaterial({ side: T.DoubleSide }), reduced ? 0 : 34)
  const dummy = new T.Object3D()
  const f = Array.from({ length: leaves.count }, (_, i) => {
    leaves.setColorAt(i, new T.Color([0xb5270a, 0xbc250e, 0xda512b, 0xff813f][i % 4]))
    return { x: rng() * 3.5, y: rng() * 2.55, w: rng() * 0.55 + 0.55, s: 0.004 + Math.pow(rng(), 3) * 0.024 }
  })
  leaves.frustumCulled = false
  scene.add(leaves)
  function resize() {
    renderer.setPixelRatio(Math.min(devicePixelRatio, 1.8))
    renderer.setSize(innerWidth, innerHeight, false)
    const aspect = innerWidth / innerHeight,
      ar = 1672 / 941
    camera.left = -aspect
    camera.right = aspect
    camera.updateProjectionMatrix()
    poster.scale.set(Math.max(aspect, ar), Math.max(1, aspect / ar), 1)
    poster.position.x = aspect < 1.1 ? (aspect - ar) * 0.65 : 0
  }
  function render(t: number) {
    const ar = innerWidth / innerHeight
    f.forEach(({ x, y, w, s }, i) => {
      const yn = (y + t * 0.084 * w) % 2.55
      dummy.position.set(
        (1.8 - ((x + t * 0.14 * w) % 3.5)) * ar + 0.15 * Math.sin(t * w + y * 4),
        1.28 - yn + 0.15 * Math.cos(t * 0.65 * w + x * 9),
        2
      )
      dummy.scale.setScalar(s)
      dummy.rotation.set(Math.sin(t * w + x * 9) * 1.9, t * w + y * 7, t * w + x * 20)
      dummy.updateMatrix()
      leaves.setMatrixAt(i, dummy.matrix)
    })
    leaves.instanceMatrix.needsUpdate = true
    renderer.render(scene, camera)
  }
  resize()
  choose(initial)
  return { renderer, resize, render, choose }
}
