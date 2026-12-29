import * as T from 'three'
import bounds from '../../../output/jianxian/viewer/extents.json'
import { GLTFLoader } from 'three/examples/jsm/loaders/GLTFLoader.js'
import { paintImmortal } from '../../../src/ink'
import hero from '../../../assets/jianxian.glb?url'
import { MountModel } from '../../../src/mountModels'
import { mounts } from '../../../src/mounts'
import { blade, unlit } from '../../../src/geometry'

const list = [
  ['Idle', '驻足'],
  ['Run', '疾行'],
  ['Fly', '御剑'],
  ['Ride', '试骑'],
  ['Cut', '横斩'],
  ['Return', '回斩'],
  ['Cleave', '劈斩'],
  ['Dodge', '闪避'],
  ['Raise', '引雷'],
  ['Thrust', '突刺'],
  ['Sweep', '横扫'],
  ['Ward', '护身'],
]
const id = (key: string) => document.getElementById(key)!
const reduce = matchMedia('(prefers-reduced-motion:reduce)').matches
const clamp = T.MathUtils.clamp,
  tau = Math.PI * 2
const active = (node: Element, state: boolean) => node.setAttribute('aria-pressed', String(state))
function dais(scene: T.Scene) {
  const base = new T.Mesh(
    new T.CylinderGeometry(2.83, 2.79, 0.059, 128),
    new T.MeshStandardMaterial({ color: 0x123744, metalness: 0.28, roughness: 0.47 })
  )
  base.position.y = -0.034
  base.receiveShadow = true
  scene.add(base)
  const ring = (r: number, w: number, c: number, y: number, opacity: number, start = 0, end = tau) => {
    const mesh = new T.Mesh(
      new T.RingGeometry(r - w, r, 160, 1, start, end).rotateX(-Math.PI / 2),
      new T.MeshBasicMaterial({ color: c, transparent: true, opacity, side: T.DoubleSide })
    )
    mesh.position.y = y
    scene.add(mesh)
  }
  ring(2.81, 0.013, 0xf4daa2, 0.001, 0.68)
  ring(2.762, 0.003, 0xe1bc70, 0.001, 0.78)
  ring(2.37, 0.008, 0x8ec8bd, 0.002, 0.44)
  ring(1.293, 0.002, 0x9fcfb4, 0.002, 0.29)
  ring(1.339, 0.006, 0xd8af67, 0.003, 0.53)
  for (let i = 0; i < 12; i++) ring(1.247, 0.015, 0xd5ae67, 0.002, 0.5, (tau * i) / 12 + 0.037, 0.454)
  const ticks = []
  for (let i = 0; i < 192; i++) {
    const a = (tau * i) / 192,
      major = i % 16 === 0
    const inner = 2.676 - (major ? 0.202 : i % 4 === 0 ? 0.111 : 0.053)
    for (const r of [inner, 2.681]) ticks.push(r * Math.sin(a), 0.004, r * Math.cos(a))
    if (major) {
      const pts = [
        [2.387, 0],
        [2.493, 0.055],
        [2.603, 0],
        [2.493, -0.055],
      ]
      for (let j = 0; j < 4; j++)
        for (const [r, dx] of [pts[j], pts[(j + 1) % 4]])
          ticks.push(r * Math.sin(a) + dx * Math.cos(a), 0.005, r * Math.cos(a) - dx * Math.sin(a))
    }
  }
  const geo = new T.BufferGeometry()
  geo.setAttribute('position', new T.Float32BufferAttribute(ticks, 3))
  scene.add(new T.LineSegments(geo, new T.LineBasicMaterial({ color: 0xf7d088, transparent: true, opacity: 0.46 })))
  // Very faint scattered points, behind the heroine.
  const points = []
  for (let i = 0; i < 145; i++) {
    points.push(5 * Math.sin(i * 2.88), 0.25 + 3.31 * ((i * 0.729) % 1), -1.7 - 1.1 * Math.cos(i * 3.78))
  }
  const glint = new T.BufferGeometry()
  glint.setAttribute('position', new T.Float32BufferAttribute(points, 3))
  const sparks = new T.Points(
    glint,
    new T.PointsMaterial({ size: 1.21, transparent: true, opacity: 0.52, color: 0xffde96, depthWrite: false })
  )
  scene.add(sparks)
  return sparks
}
async function show() {
  if (location.protocol === 'https:' || location.protocol === 'http:') {
    const home = document.querySelector<HTMLAnchorElement>('a.title')!
    home.href = '../'
    home.title = '进入游戏'
    home.setAttribute('aria-label', '进入问剑山海 · 归灯')
  }
  const canvas = id('model') as HTMLCanvasElement,
    stage = id('stage')
  const gl = new T.WebGLRenderer({
    canvas,
    antialias: true,
    alpha: true,
    powerPreference: 'high-performance',
    preserveDrawingBuffer: true,
  })
  gl.shadowMap.enabled = true
  gl.shadowMap.type = T.PCFSoftShadowMap
  gl.setClearColor(0x0c2731, 0)
  const world = new T.Scene()
  world.add(new T.HemisphereLight(0xeaf9ff, 0xb7ddda, 1.8))
  const sun = new T.DirectionalLight(0xffe3c6, 2.24)
  sun.position.set(2.8, 6, 3.55)
  sun.castShadow = true
  Object.assign(sun.shadow.camera, { left: -2.8, right: 2.8, top: 3.1, bottom: -2.8, far: 19 })
  sun.shadow.camera.updateProjectionMatrix()
  sun.shadow.normalBias = 0.012
  sun.shadow.mapSize.set(1024, 1024)
  const moon = new T.DirectionalLight(0x91f2ff, 2.82)
  moon.position.set(-2.9, 3, -4)
  const bounce = new T.DirectionalLight(0xffdeb3, 0.65)
  bounce.position.set(-1, 1, 3)
  world.add(sun, moon, bounce)
  const sparks = dais(world)
  const cam = new T.OrthographicCamera(-3, 3, 2, -2, 0.02, 65)
  const pivot = new T.Group()
  world.add(pivot)
  const { scene: actor, animations } = await new GLTFLoader().loadAsync(hero)
  actor.traverse(o => {
    if ((o as T.SkinnedMesh).isSkinnedMesh) {
      o.frustumCulled = false
      o.castShadow = true
      o.receiveShadow = true
      paintImmortal(o as T.SkinnedMesh)
    }
  })
  pivot.add(actor)
  const face = actor.getObjectByName('Face') as T.SkinnedMesh
  const eyes = actor.getObjectByName('Lashes') as T.SkinnedMesh
  const skull = actor.getObjectByName('Head')!
  const eyeLevel = new T.Vector3()
  const hips = actor.getObjectByName('Hips')!.position.y
  const jian = actor.getObjectByName('Jian')!
  const sky = blade().mesh(pivot, unlit)
  sky.rotation.x = Math.PI / 2
  sky.scale.set(1.99, 1.55, 1.04)
  const deer = new MountModel(mounts[1])
  pivot.add(deer.root)
  deer.pose(0, 1 / 3.24, true, false)
  let stride = 0
  const mixer = new T.AnimationMixer(actor)
  const clips = list.map(([name]) => {
    const clip = animations.find(x => x.name === name)!
    const a = mixer.clipAction(clip)
    a.paused = true
    a.enabled = false
    a.play()
    return a
  })
  const buttons = list.map(([name, text], i) => {
    const b = document.createElement('button')
    b.dataset.clip = name
    b.textContent = text
    b.onclick = () => {
      select(i)
    }
    id('actions').append(b)
    return b
  })
  const position = id('position') as HTMLInputElement
  let current = 0,
    auto = false,
    zoom = 1,
    angle = 0.27,
    tilt = 0.122,
    aspect = 1
  let paused = reduce,
    rate = 1,
    phase = 0,
    time = 0,
    duration = 3.6
  let prev: number | undefined,
    blend = 1,
    radius = 3.15,
    focus = 1.19
  let dirty = true,
    last = 0,
    follow = 0,
    freeLeft = 0.05,
    freeRight = 0.95
  let handSet = false,
    speedSet = false
  const action = () => list[current][0]
  function play(pause: boolean) {
    paused = pause
    last = 0
    id('play').setAttribute('aria-label', paused ? '播放' : '暂停')
    id('playicon').setAttribute('d', paused ? 'M6 4 19 12 6 20Z' : 'M7 4v16M17 4v16')
    dirty = true
  }
  function setRate(r: number) {
    rate = r
    document
      .querySelectorAll<HTMLButtonElement>('[data-rate]')
      .forEach(b => active(b, Number(b.dataset.rate) === rate))
  }
  function setZoom(z: number) {
    zoom = clamp(z, 0.63, 4.53)
    active(id('zoom'), zoom > 1.42)
    id('zoom').querySelector('span')!.textContent = zoom > 1.42 ? '全身' : '近看'
    dirty = true
  }
  function select(n: number) {
    const previous = current
    current = (n + list.length) % list.length
    const special =
      action() === 'Ride' || list[previous][0] === 'Ride' || action() === 'Fly' || list[previous][0] === 'Fly'
    prev = !paused && !special && current !== previous ? previous : undefined
    blend = prev === undefined ? 1 : 0
    duration = clips[current].getClip().duration
    phase = paused && duration < 0.9 ? 0.36 : 0
    buttons.forEach((b, i) => active(b, i === current))
    id('label').textContent = list[current][1]
    id('stage').dataset.pose = action()
    if (!handSet && !auto) angle = bestView()
    if (action() === 'Ride' || action() === 'Fly' || duration < 1) setZoom(1)
    if (!speedSet) setRate(duration < 0.5 ? 0.5 : 1)
    dirty = true
  }
  function rotate(value: boolean) {
    auto = value
    active(id('turn'), value)
    dirty = true
  }
  function bestView() {
    return (
      ({ Ride: 0.96, Fly: 0.82, Thrust: 1.18, Sweep: 0.56, Run: 0.61, Dodge: 0.83 } as Record<string, number>)[
        action()
      ] ?? 0.27
    )
  }
  function reset() {
    angle = bestView()
    handSet = false
    tilt = 0.122
    setZoom(1)
    rotate(false)
  }
  id('reset').onclick = reset
  id('turn').onclick = () => rotate(!auto)
  id('zoom').onclick = () => setZoom(zoom > 1.42 ? 1 : 3.23)
  id('play').onclick = () => play(!paused)
  id('prev').onclick = () => select(current - 1)
  id('next').onclick = () => select(current + 1)
  document.querySelectorAll<HTMLButtonElement>('[data-rate]').forEach(
    b =>
      (b.onclick = () => {
        speedSet = true
        setRate(+b.dataset.rate!)
      })
  )
  position.oninput = () => {
    play(true)
    phase = position.valueAsNumber / 1000
    prev = undefined
    blend = 1
    dirty = true
  }
  window.onkeydown = e => {
    if (e.target === position && (e.key.startsWith('Arrow') || e.code === 'Space')) return
    if (e.code === 'Space') {
      e.preventDefault()
      play(!paused)
    }
    if (e.code === 'ArrowLeft' || e.code === 'ArrowRight') {
      e.preventDefault()
      select(current + (e.code === 'ArrowLeft' ? -1 : 1))
    }
    if (e.code === 'KeyR') reset()
    if (e.code === 'KeyZ') id('zoom').click()
  }
  const pointers = new Map<number, [number, number]>()
  const pinch = () => {
    const [a, b] = Array.from(pointers.values())
    return Math.max(1, Math.hypot(a[0] - b[0], a[1] - b[1]))
  }
  canvas.onpointerdown = e => {
    if (e.button !== 0) return
    canvas.setPointerCapture(e.pointerId)
    pointers.set(e.pointerId, [e.clientX, e.clientY])
    handSet = true
    rotate(false)
  }
  canvas.onpointermove = e => {
    const old = pointers.get(e.pointerId)
    if (!old) return
    const d = pointers.size === 2 ? pinch() : 0
    pointers.set(e.pointerId, [e.clientX, e.clientY])
    if (d) {
      setZoom((zoom * pinch()) / d)
      return
    }
    angle += (5.1 * (e.clientX - old[0])) / Math.min(780, stage.clientWidth)
    tilt = clamp(tilt + 0.0037 * (e.clientY - old[1]), 0.039, 0.76)
    dirty = true
  }
  canvas.onlostpointercapture = e => pointers.delete(e.pointerId)
  canvas.addEventListener(
    'wheel',
    e => {
      e.preventDefault()
      setZoom(zoom * Math.exp(-0.00117 * e.deltaY))
    },
    { passive: false }
  )
  function resize() {
    const { clientWidth: w, clientHeight: h } = stage
    if (w > 0 && h > 0) {
      gl.setPixelRatio(Math.min(2, devicePixelRatio))
      gl.setSize(w, h, false)
      aspect = w / h
      dirty = true
      const edge = document.querySelector('aside')!.getBoundingClientRect()
      const name = document.querySelector('.name')!.getBoundingClientRect()
      const portrait = edge.width > 0.5 * innerWidth
      freeLeft = portrait ? 0.043 : (name.right + 9) / w
      freeRight = portrait ? 0.957 : Math.min(0.825, (edge.left - 13) / w)
    }
  }
  new ResizeObserver(resize).observe(stage)
  function render(now: number) {
    requestAnimationFrame(render)
    if (paused && !auto && !dirty) return
    const dt = last ? Math.min(0.0667, (now - last) / 1000) : 0
    last = now
    dirty = false
    if (auto) angle += dt * 0.427
    if (!paused) {
      time += dt * rate
      phase = (phase + (dt * rate) / duration) % 1
    }
    const ride = action() === 'Ride',
      fly = action() === 'Fly'

    const sel = clips[current]
    for (const c of clips) c.enabled = false
    blend = Math.min(1, blend + dt * 6.5)
    if (prev !== undefined && blend < 1) {
      const a = clips[prev]
      a.enabled = true
      a.setEffectiveWeight(1 - blend)
    }
    sel.enabled = true
    sel.time = duration * phase
    sel.setEffectiveWeight(blend)
    mixer.update(0)
    const blink = ((time + 1.4) % 4.35) - 2.51
    face.morphTargetInfluences![face.morphTargetDictionary!.Soft] =
      action() === 'Idle' ? 0.38 + 0.32 * Math.sin(time * ((2 * Math.PI) / 8.68)) : 0
    eyes.morphTargetInfluences![eyes.morphTargetDictionary!.Blink] = face.morphTargetInfluences![
      face.morphTargetDictionary!.Blink
    ] = reduce || paused ? 0 : 1 - T.MathUtils.smoothstep(Math.abs(blink), 0.012, blink < 0 ? 0.078 : 0.113)
    pivot.rotation.y = angle
    jian.visible = !ride && !fly
    deer.root.visible = ride
    sky.visible = fly
    if (ride) {
      const step = (phase * 3) % 1
      deer.pose(phase * duration, ((step - stride + 1) % 1) / 3.24, true, false)
      stride = step
    }
    const height = ride ? deer.seat - hips : fly ? 0.47 + Math.sin(time * 3.1) * 0.055 : 0
    actor.position.y = height
    sky.position.set(0, height - 0.034, -1.06)
    sparks.position.y = reduce ? 0 : 0.077 * Math.sin(time * 0.65)
    const detail = clamp((zoom - 1) / 1.76, 0, 1)
    // Fit against the whole motion's projected bounds at this angle.
    // This keeps a quick sword movement from tugging on the camera.
    const box = bounds[action() as keyof typeof bounds]
    const idx = T.MathUtils.euclideanModulo(angle / tau, 1) * box.lo.length
    const a = Math.floor(idx),
      b = (a + 1) % box.lo.length
    const lerp = T.MathUtils.lerp
    const x = (arr: number[]) => lerp(arr[a], arr[b], idx - a)
    let left = x(box.lo) - 0.036,
      right = x(box.hi) + 0.036
    const p = clamp(
      box.tilts.findIndex(v => v >= tilt),
      1,
      box.tilts.length - 1
    )
    const r = (tilt - box.tilts[p - 1]) / (box.tilts[p] - box.tilts[p - 1])
    const y = (component: number) => lerp(box.values[p - 1][component], box.values[p][component], r)
    let low = y(0),
      high = y(1)
    if (ride) {
      low = -0.06 - 1.57 * Math.sin(tilt)
      high = 3.84 + 0.62 * Math.sin(tilt)
      left = -2.19
      right = 2.19
    } else if (fly) {
      const across = 2.15 * Math.abs(Math.sin(angle)) + 0.24
      left = Math.min(left, -across)
      right = Math.max(right, across)
      low = Math.min(-0.012, 0.28 - 2.17 * Math.sin(tilt))
      high += 0.54
    }
    const bodyHeight = Math.max(2.74, (high - low) / 0.819)
    const bodyWidth = Math.max((right - left) / (freeRight - freeLeft), bodyHeight * aspect)
    const still = bodyWidth / aspect
    const centerX = clamp(0, right - (freeRight - 0.5) * bodyWidth, left + (0.5 - freeLeft) * bodyWidth)
    const centerY = (high + low) / 2 - 0.017 * bodyHeight
    const size = lerp(still, Math.max(2.98, 2.186 / aspect), detail) / zoom
    skull.getWorldPosition(eyeLevel)
    const chest = eyeLevel.y + 0.083 - Math.tan(tilt) * eyeLevel.z
    const center = lerp(centerY / Math.cos(tilt), chest, detail)
    const ease = reduce || paused || dt === 0 ? 1 : 1 - Math.exp(-dt * 17)
    focus += (center - focus) * ease
    radius += (size - radius) * ease
    follow += (lerp(centerX, eyeLevel.x, detail) - follow) * ease
    cam.left = -(cam.right = radius * aspect * 0.5)
    cam.bottom = -(cam.top = radius * 0.5)
    cam.position.set(follow, focus + 11 * Math.sin(tilt), 11 * Math.cos(tilt))
    cam.lookAt(follow, focus, 0)
    cam.updateProjectionMatrix()
    gl.render(world, cam)
    position.valueAsNumber = Math.round(phase * 1000)
    position.style.setProperty('--seek', phase * 100 + '%')
  }
  select(0)
  play(paused)
  resize()
  id('status').hidden = true
  render(performance.now())
}
show().catch(e => {
  id('status').textContent = '模型载入失败。请用开启硬件加速、支持 WebGL 2 的浏览器打开。'
  console.error(e)
})
