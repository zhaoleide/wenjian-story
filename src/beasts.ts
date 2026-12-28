import * as T from 'three'
import { anatomy } from './creatures'
import type { Species } from './data'
import { Model, gold, lit, unlit, dark, type V } from './geometry'
import { clamp } from './common'
import { dragonHead, scaledLink } from './spirits'
type Piece = { mesh: T.Mesh; point: V; phase: number; kind: string }
const bone = 0xffe4b0
const defCache = new Map<string, { body: T.Mesh; parts: Piece[] }>()
function design(spec: Species, boss: boolean) {
  // Ranks use the same geometry at different scales. Reuse the uploaded meshes.
  const threeTails = spec.name.startsWith('花影妖狐')
  const device=spec.device
  const key = [device,spec.shape, spec.color, spec.rune, spec.crest, boss, threeTails].join('/')
  const found = defCache.get(key)
  if (found) return found
  const { shape, color: c, rune: r } = spec
  const group = new T.Group(),
    m = new Model(),
    glow = new Model(),
    trim = boss ? gold : new T.Color(c).lerp(new T.Color(0x66494c), 0.37).getHex()
  const parts: Piece[] = []
  function part(model: Model, point: V, kind: string, phase: number) {
    const mesh = model.mesh(group, lit, kind, point)
    parts.push({ mesh, point, phase, kind })
    return mesh
  }
  const ends = [-1, 1]
  function eyes(y: number, z: number, span: number) {
    for (const s of ends) {
      m.oval(0x150e27, [s * span, y, z], [0.089, 0.079, 0.042], [0, 0, s * 0.36])
      glow.oval(r, [s * span, y, z + 0.024], [0.068, 0.042, 0.032], [0, 0, s * 0.36])
      glow.gem(0xfffceb, [s * span, y + 0.009, z + 0.054], [0.017, 0.028, 0.015])
    }
  }
  if(device==='rod'){
    const at=(y:number):V=>[0,y,0]
    m.rod(0x774226,at(0),at(1.8),.33,.29,8)
    for(const [y,w] of [[0,.59],[.16,.47],[.34,.39],[1.53,.36],[1.71,.53]]){
      m.rod(gold,at(y),at(y+.11),w,w,8)
      glow.rod(r,at(y+.11),at(y+.135),w*.94,w*.94,8)
    }
    for(let i=0;i<6;i++){
      const x=.37*Math.sin(i*1.047),z=.37*Math.cos(i*1.047)
      m.rod(gold,[x,1.77,z],[x*1.51,2.27,z*1.51],.112,0)
      glow.rod(r,[x*.87,.47,z*.87],[x*.79,1.53,z*.79],.023)
    }
    glow.gem(r,at(2.07),[.23,.54,.23])
    m.torus(gold,at(2.15),.35,.034,[0,0,0])
  }else if(device){
    const base=0x324456
    m.rod(base,[0,-.06,0],[0,.16,0],.72,.62,8)
    if(device==='ice'){
      for(let i=0;i<6;i++)glow.gem(i%2?0x64ceff:0xbdeaff,[.39*Math.cos(i),.42,.38*Math.sin(i)],[.23,.69+.21*(i%3),.22],[.31,i,.13])
    }else if(device==='web'){
      for(const s of [-1,1])m.rod(0x66351f,[s*.84,0,0],[s*1.25,2.37,0],.082,.04)
      const node=(i:number,j:number):V=>[Math.cos(i*.628)*j,1.22+Math.sin(i*.628)*j,.14*Math.sin(i*.628)]
      for(let i=0;i<10;i++){
        glow.rod(0x6af6ff,node(0,0),node(i,1.21),.024,.012,4)
        for(let j=1;j<6;j++)glow.rod(0xd0fff2,node(i,j*.193),node(i+1,j*.193),.021,.021,4)
      }
    }else if(device==='sluice'){
      for(const s of [-1,1])m.box(base,[s*.59,.83,0],[.2,1.88,.67])
      for(let i=0;i<4;i++){
        m.box(0xa9481a,[0,i*.39+.32,0],[1.15,.32,.49])
        glow.box(0xff680a,[0,i*.39+.47,.14],[1.03,.065,.16])
      }
      m.torus(gold,[0,1.62,.37],.44,.057)
      glow.gem(0xff942a,[0,1.66,.47],[.18,.33,.14])
    }else if(device==='sword'){
      m.gem(0x91bfff,[0,1.07,0],[.21,1.3,.1])
      m.rod(gold,[-.64,1.94,0],[.64,1.94,0],.067)
      m.rod(0x62244d,[0,1.95,0],[0,2.64,0],.11)
      glow.gem(r,[0,1.94,.12],[.19,.31,.12])
      glow.rod(r,[0,.16,.087],[0,1.81,.081],.042)
    }else if(device==='egg'){
      m.oval(0x35678e,[0,.94,0],[.67,.92,.67])
      for(let i=0;i<4;i++)glow.torus(r,[0,.51+i*.22,0],.65,.031,[Math.PI/2,.13*i,.14*i])
      glow.gem(0xc1f5ff,[0,1.15,.65],[.19,.32,.14])
    }else if(device==='briar'){
      for(let i=0;i<7;i++){
        const a=Math.sin(i*2.4),z=Math.cos(i*2.4)
        m.path(0x45683a,[[a*1.63,.03,z*1.63],[a*.42,.38,z*.42],[0,1.17,0],[a*.69,2.14,z*.79]],[.031,.26,.15,.008])
        m.gem(0x48d179,[a*.56,1.32,z*.46],[.23,.61,.22],[z*.76,i,-a*.76])
      }
      glow.oval(r,[0,1.48,0],[.41,.62,.43])
    }else if(device==='lock'||device==='armor'){
      m.box(gold,[0,1.01,0],[1.35,1.37,.53],[0,0,device==='lock'?0:.78])
      m.box(0x3f3151,[0,1.01,.07],[1.16,1.17,.52],[0,0,device==='lock'?0:.78])
      if(device==='lock')m.torus(gold,[0,1.63,0],.47,.116)
      else for(const s of [-1,1])m.rod(gold,[s*.64,1,0],[s*1.17,1.89,0],.22,0)
      glow.gem(r,[0,1.04,.4],[.27,.47,.16])
    }else{
      m.rod(base,[0,.14,0],[0,.64,0],.64,.34,8)
      for(let i=0;i<4;i++)m.gem(gold,[.42*Math.cos(i*1.57),.92,.42*Math.sin(i*1.57)],[.13,.65,.13])
      glow.gem(r,[0,1.35,0],[.45,.91,.45])
      glow.torus(0xffefa2,[0,1.21,0],.76,.034,[1.3,0,.2])
    }
  }else if(spec.crest==='whale'){
    // The whale replaces the small flying rig completely.
  } else if (shape === 'fox') {
    m.oval(c, [0, 0.67, -0.086], [0.32, 0.355, 0.716])
      .oval(c, [0, 0.788, 0.334], [0.383, 0.423, 0.417])
      .oval(bone, [0, 0.76, 0.44], [0.294, 0.36, 0.359])
      .oval(c, [0, 1, 0.587], [0.329, 0.273, 0.307])
      .oval(bone, [0, 0.927, 0.742], [0.227, 0.143, 0.276])
      .gem(dark, [0, 0.951, 1.011], [0.083, 0.056, 0.073])
      .torus(trim, [0, 0.826, 0.382], 0.35, 0.049, [0.67, 0, 0])
    eyes(1.021, 0.851, 0.158)
    glow.gem(r, [0, 1.17, 0.841], [0.055, 0.093, 0.018])
    for (const s of ends) {
      m.rod(c, [s * 0.176, 1.158, 0.52], [s * 0.323, 1.558, 0.381], 0.148, 0.006, 5).tri(
        0x442032,
        [s * 0.12, 1.195, 0.648],
        [s * 0.27, 1.214, 0.631],
        [s * 0.298, 1.508, 0.457]
      )
      for (let j = 0; j < 3; j++)
        m.rod(
          j === 1 ? trim : c,
          [s * 0.21, 0.88 + j * 0.091, 0.501],
          [s * (0.448 - j * 0.041), 0.78 + j * 0.152, 0.107],
          0.126,
          0,
          5
        )
      for (const h of ends) {
        const limb = new Model()
          .oval(c, [0, -0.08, 0], [0.128, 0.223, 0.155])
          .rod(c, [0, -0.22, 0], [0, -0.467, 0.021], 0.096, 0.056)
          .oval(dark, [0, -0.479, 0.07], [0.087, 0.074, 0.132])
        part(limb, [s * 0.194, 0.559, h * 0.358], 'leg', s * h)
      }
    }
    const count = boss ? 7 : threeTails ? 3 : 1
    for (let j = 0; j < count; j++) {
      const a = (j - (count - 1) / 2) * 0.38
      const tail = new Model()
        .path(
          c,
          [
            [0, 0, 0],
            [0, 0.121, -0.342],
            [0, 0.41, -0.59],
            [0, 0.63, -0.681],
          ],
          [0.085, 0.172, 0.202, 0.139],
          9
        )
        .rod(bone, [0, 0.59, -0.673], [0, 0.94, -0.934], 0.15, 0.004)
      part(tail, [0, 0.676, -0.494], 'tail', a)
    }
  } else if (shape === 'spider') {
    m.oval(c, [0, 0.523, -0.268], [0.467, 0.401, 0.574], [0.29, 0, 0]).oval(
      dark,
      [0, 0.42, 0.234],
      [0.31, 0.24, 0.296]
    )
    m.torus(trim, [0, 0.465, -0.243], 0.449, 0.054, [0.27, 0, 0])
    glow.gem(r, [0, 0.912, -0.344], [0.18, 0.079, 0.294], [0.17, 0, 0.2])
    eyes(0.473, 0.491, 0.137)
    for (const s of ends) {
      m.rod(bone, [s * 0.118, 0.359, 0.425], [s * 0.129, 0.122, 0.672], 0.073, 0)
      for (let i = 0; i < 4; i++) {
        const d = (i - 1.52) * 0.31,
          b: V = [s * (0.67 - 0.19 * Math.abs(d)), 0.295, d]
        const limb = new Model()
          .rod(c, [0, 0, 0], b, 0.086, 0.05, 5)
          .gem(trim, b, [0.107, 0.137, 0.109])
          .rod(dark, b, [s * 0.83, -0.403, d * 1.31], 0.081, 0, 5)
        part(limb, [s * 0.167, 0.427, d * 0.68], 'claw', s * (i % 2 ? 1 : -1))
      }
    }
  } else if (shape === 'golem') {
    m.rock(c, [0, 1.041, -0.063], [0.64, 0.648, 0.464], [0.24, 0.48, 0.05], 0)
      .rock(trim, [0, 0.65, -0.081], [0.49, 0.29, 0.42])
      .rock(0x323443, [0, 1.609, 0.112], [0.366, 0.317, 0.298])
      .torus(trim, [0, 1.083, 0.363], 0.248, 0.064)
    glow.gem(r, [0, 1.079, 0.437], [0.193, 0.268, 0.098]).gem(r, [0, 1.643, 0.39], [0.226, 0.045, 0.031])
    for (const s of ends) {
      m.rock(c, [0.61 * s, 1.394, -0.064], [0.394, 0.419, 0.431], [0, 0.44, s * 0.25]).gem(
        c,
        [0.53 * s, 1.73, -0.164],
        [0.214, 0.429, 0.25],
        [0, 0.5, -s * 0.55]
      )
      const arm = new Model()
        .rod(trim, [0, 0, 0], [s * 0.13, -0.421, 0.123], 0.182, 0.191)
        .rock(c, [s * 0.151, -0.655, 0.129], [0.29, 0.45, 0.355])
        .rod(trim, [s * 0.153, -0.658, 0.129], [s * 0.153, -0.767, 0.129], 0.33, 0.31)
      part(arm, [0.679 * s, 1.342, 0], 'arm', s)
      part(
        new Model().rock(c, [0, -0.273, 0], [0.254, 0.371, 0.31]).rock(trim, [0, -0.46, 0.114], [0.239, 0.174, 0.34]),
        [s * 0.274, 0.612, 0],
        'leg',
        s
      )
    }
  } else if (shape === 'bat') {
    m.oval(c, [0, 0.985, 0], [0.245, 0.425, 0.28]).oval(c, [0, 1.27, 0.162], [0.268, 0.241, 0.248])
    eyes(1.308, 0.381, 0.116)
    for (const s of ends) {
      m.rod(c, [s * 0.152, 1.417, 0.136], [s * 0.241, 1.79, 0.038], 0.109, 0).rod(
        bone,
        [s * 0.073, 1.205, 0.368],
        [s * 0.077, 1.067, 0.381],
        0.039,
        0
      )
      const wing = new Model()
      const points: V[] = [
        [0, 0, 0],
        [s * 0.48, 0.27, 0.112],
        [s * 1.17, 0.575, -0.067],
        [s * 0.986, 0.239, -0.29],
        [s * 1.07, 0.076, -0.63],
        [s * 0.646, 0, -0.412],
        [s * 0.555, -0.23, -0.709],
        [s * 0.32, -0.117, -0.39],
        [0, -0.29, -0.38],
      ]
      for (let j = 2; j <= points.length; j++)
        wing.tri(j % 2 ? trim : c, points[1], points[j - 1], points[j % points.length])
      for (const j of [0, 2, 4, 6, 8]) wing.rod(j === 2 ? bone : dark, points[1], points[j], 0.057, 0.012)
      wing.gem(r, points[1], [0.076, 0.12, 0.08])
      part(wing, [0.162 * s, 1.094, 0], 'wing', s)
    }
  } else if (shape === 'dragon') {
    const h = 1.637
    const face = dragonHead(c, r)
    const head = part(face.m, [0, h, 0.288], 'drake', 0)
    face.eyes.mesh(head, unlit)
    m.path(
      c,
      [
        [0, 0.473, -0.251],
        [0, 0.91, 0.096],
        [0, 1.31, -0.04],
        [0, h, 0.24],
      ],
      [0.366, 0.368, 0.319, 0.291],
      12
    ).path(
      0xffd395,
      [
        [0, 0.528, -0.098],
        [0, 0.891, 0.283],
        [0, 1.291, 0.121],
        [0, h, 0.351],
      ],
      [0.211, 0.244, 0.217, 0.194],
      9
    )
    for (let i = 0; i < 5; i++) {
      m.rod(gold, [0, 0.662 + i * 0.174, -0.177], [0, 0.878 + i * 0.174, -0.606], 0.127, 0)
      m.torus(gold, [0, 0.631 + i * 0.18, 0.034], 0.337, 0.026, [1.34, 0, 0], 14)
    }
    for (let i = 0; i < 13; i++) {
      const link = part(scaledLink(c, gold, i === 0 || i === 6), [0, 0.47, -0.25 - i * 0.349], 'coil', i)
      const v = 1.053 - (i / 13) ** 1.381
      link.scale.set(v, v, 0.93)
    }
  } else if (shape === 'snake') {
    const h = 1.28
    m.path(
      c,
      [
        [0, 0.23, -0.22],
        [0, 0.42, 0.167],
        [0, 0.85, -0.1],
        [0, h, 0.047],
      ],
      [0.327, 0.264, 0.22, 0.21],
      11
    )
      .oval(c, [0, h, 0.264], [0.32, 0.247, 0.387])
      .oval(trim, [0, h - 0.083, 0.508], [0.258, 0.157, 0.308])
    eyes(h + 0.047, 0.513, 0.197)
    for (let i = 0; i < 5; i++) {
      const rad = (1 - i * 0.145) * 0.334
      const piece = new Model().oval(c, [0, 0, 0], [rad, rad, 0.41]).torus(trim, [0, 0, 0], rad, 0.027)
      piece.gem(gold, [0, rad, 0], [rad * 0.34, rad * 0.89, rad * 0.41])
      part(piece, [0, 0.313, -0.33 - i * 0.31], 'coil', i)
    }
    for (const s of ends) {
      m.rod(bone, [s * 0.137, h - 0.166, 0.649], [s * 0.153, h - 0.372, 0.644], 0.045, 0)
      for (let k = 0; k < 5; k++)
        m.gem(
          k % 2 ? c : trim,
          [s * (0.39 - 0.042 * k), h - 0.032 - k * 0.099, -0.095],
          [0.153, 0.466, 0.162],
          [-0.38, 0, -s * (0.81 + k * 0.178)]
        )
    }
    glow.gem(r, [0, h + 0.232, 0.316], [0.093, 0.057, 0.104])
  } else {
    const ghost = shape === 'wisp',
      mage = shape === 'mage',
      h = ghost ? 1.21 : 1.673
    if (!ghost) {
      m.loft(
        c,
        [
          [0.308, 0.45, 0.379, -0.097],
          [0.98, 0.239, 0.18],
          [1.313, 0.417, 0.276],
          [1.487, 0.206, 0.196],
        ],
        14,
        0.066
      )
        .loft(trim, [
          [0.317, 0.46, 0.388, -0.097],
          [0.418, 0.424, 0.365, -0.086],
        ])
        .rod(trim, [0, 0.846, 0], [0, 0.963, 0], 0.316, 0.309)
        .gem(gold, [0, 0.919, 0.31], [0.127, 0.133, 0.048])
        .gem(r, [0, 1.267, 0.255], [0.08, 0.134, 0.038])
    } else {
      m.loft(
        c,
        [
          [0.167, 0.014, 0.007, -0.392],
          [0.576, 0.22, 0.179, -0.092],
          [0.85, 0.376, 0.292],
          [1.176, 0.428, 0.43],
        ],
        12,
        0.144
      )
      glow.torus(r, [0, 1.365, -0.017], 0.392, 0.016, [1.61, 0, 0])
    }
    m.oval(dark, [0, h, 0.068], [0.22, 0.247, 0.229])
      .oval(c, [0, h + 0.061, -0.041], [0.292, 0.321, 0.296])
      .rod(trim, [0, h + 0.132, 0.017], [0, h + 0.206, 0.017], 0.316, 0.259)
    eyes(h + 0.01, 0.271, 0.093)
    if (mage || ghost) {
      m.rod(c, [0, h + 0.158, 0], [0, h + 0.483, 0], ghost ? 0.39 : 0.648, 0.021, 12).rod(
        trim,
        [0, h + 0.13, 0],
        [0, h + 0.171, 0],
        ghost ? 0.403 : 0.652,
        ghost ? 0.413 : 0.626,
        12
      )
      const brim = ghost ? 0.39 : 0.648
      for (let i = 0; i < 8; i++) {
        const a = (i * Math.PI) / 4
        m.rod(0xd5994e, [Math.cos(a) * brim, h + 0.168, Math.sin(a) * brim], [0, h + 0.487, 0], 0.012, 0.009, 4)
      }
      glow.gem(r, [0, h + 0.498, 0], [0.065, 0.118, 0.065])
    }
    for (const s of ends) {
      m.rod(trim, [s * 0.173, h + 0.169, 0], [s * 0.407, h + 0.451, -0.145], 0.095, 0)
      if (ghost) {
        const tendril = new Model().path(
          r,
          [
            [0, 0, 0],
            [s * 0.124, -0.287, -0.11],
            [s * 0.276, -0.44, -0.31],
            [s * 0.159, -0.685, -0.436],
          ],
          [0.032, 0.051, 0.034, 0]
        )
        part(tendril, [s * 0.332, 0.933, 0.022], 'silk', s)
        continue
      }
      m.gem(trim, [s * 0.377, 1.337, 0], [0.265, 0.207, 0.346], [0, 0, s * 0.294])
      const arm = new Model()
        .rod(c, [0, 0.02, 0], [s * 0.086, -0.565, 0.189], 0.133, mage ? 0.245 : 0.139)
        .oval(dark, [s * 0.09, -0.592, 0.23], [0.108, 0.116, 0.119])
      if (s === -1 && mage) {
        arm
          .rod(gold, [-0.105, -1.2, 0.245], [-0.105, 0.359, 0.245], 0.038)
          .torus(gold, [-0.105, 0.479, 0.245], 0.195, 0.034)
          .gem(r, [-0.105, 0.486, 0.245], [0.087, 0.138, 0.095])
      } else if (s === -1 || boss) {
        arm
          .rod(trim, [s * 0.084, -0.687, 0.01], [s * 0.087, -0.504, 0.568], 0.041)
          .gem(bone, [s * 0.088, -0.318, 0.845], [0.054, 0.138, 0.56], [-0.41, 0, 0])
          .gem(r, [s * 0.088, -0.238, 0.826], [0.057, 0.082, 0.404], [-0.41, 0, 0])
      }
      part(arm, [s * 0.414, 1.303, 0], 'arm', s)
      part(
        new Model().rod(dark, [0, 0, 0], [0, -0.391, 0], 0.119).oval(dark, [0, -0.49, 0.06], [0.128, 0.114, 0.19]),
        [s * 0.177, 0.59, 0.013],
        'leg',
        s
      )
    }
  }
  if(!device)anatomy(spec,m,glow,part)
  if (boss) {
    if (shape === 'golem' && spec.crest === 'idol') {
      for (const side of ends) {
        const plates = new Model()
        for (let i = 0; i < 3; i++) {
          const x = (.19 + .074 * i) * side, y = .35 - i * .18
          plates.gem(i === 1 ? dark : c, [x, y, 0], [.49, .35, .55], [.11, 0, .43 * side])
            .rod(gold, [x - .34 * side, y - .17, .36], [x + .39 * side, y + .15, .28], .068, .024)
          if (!i) plates.rod(gold, [x, y, 0], [x + .58 * side, y + .53, -.23], .18, .006)
        }
        for (let j = 0; j < 6; j++) {
          plates.torus(gold, [.5 * side, -.02 - j * .127, .22], .095, .022, [0, (j % 2) * 1.35, 0], 9)
        }
        part(plates, [side * .67, 1.37, 0], 'pauldron', side)
      }
    } else if (shape === 'mage' && spec.crest === 'eye') {
      // Broken seal. Each of the six eyes revolves on its own axis, then
      // spreads outward as the cracks and paired portals open.
      for (let i = 0; i < 6; i++) {
        const eye = new Model().torus(gold, [0, 0, 0], .198, .028)
          .gem(dark, [0, 0, .02], [.178, .162, .084])
          .gem(r, [0, 0, .097], [.049, .126, .023])
          .rod(gold, [0, .17, 0], [0, .54, -.05], .069, 0)
        part(eye, [0, 1.53, -.42], 'orbit', i * Math.PI / 3)
      }
    }
    const h = shape === 'fox' ? 1.21 : shape === 'spider' ? 0.82 : shape === 'dragon' ? 1.99 : 1.59
    m.torus(gold, [0, h, -0.34], 0.741, 0.036, [0.073, 0, 0], 32)
    glow.torus(r, [0, h, -0.34], 0.677, 0.014, [0.073, 0, 0], 36)
    for (let i = -3; i <= 3; i++)
      m.gem(
        gold,
        [Math.sin(i * 0.41) * 0.747, h + Math.cos(i * 0.41) * 0.747, -0.334],
        [0.054, i === 0 ? 0.222 : 0.112, 0.049],
        [0, 0, -i * 0.41]
      )
  }
  const body = m.mesh(new T.Group(), lit)
  glow.mesh(body, unlit)
  for (const p of parts) body.add(p.mesh)
  const result = { body, parts }
  defCache.set(key, result)
  return result
}
export const height = (s: Species) =>
  s.device?(s.device==='ice'?1.97:s.device==='sword'||s.device==='rod'?2.99:2.59):({
    fox: 1.46,
    wisp: 1.72,
    guard: 2.04,
    spider: 1.05,
    bat: 1.69,
    golem: 2.05,
    snake: 1.68,
    mage: 2.21,
    dragon: 2.45,
  })[s.shape] * s.size
let crown:T.BufferGeometry|undefined
function boneCrown(){
  if(!crown){
    const m=new Model()
    for(let j=0;j<9;j++){
      const a=j*Math.PI*2/9
      const tip=(r:number,y:number):V=>[r*Math.sin(a),y,r*Math.cos(a)]
      m.rod(j%2?0xffdfa3:0x55f9b5,tip(.42,1.35),tip(.78,1.85+(j%3)*.155),.113,.004,5)
      m.gem(0x77fede,tip(.69,1.66),[.068,.13,.068])
    }
    crown=m.torus(0x51d696,[0,1.49,0],.55,.033,[Math.PI/2,0,0],24).geometry()
  }
  return new T.Mesh(crown,unlit)
}
export class Beast {
  root = new T.Group()
  body: T.Mesh
  readonly meshes: T.Mesh[] = []
  parts: Piece[]
  stopped = false
  readonly size: number
  material = lit.clone()
  private crown?: T.Mesh
  constructor(
    public spec: Species,
    public boss: boolean,
    elite: boolean
  ) {
    const def = design(spec, boss)
    this.body = def.body.clone(true)
    this.body.traverse(m => {
      if (!(m instanceof T.Mesh)) return
      this.meshes.push(m)
      if (m.material === lit) m.material = this.material
    })
    this.root.add(this.body)
    this.parts = def.parts.map((p, i) => ({ ...p, mesh: this.body.children[i + 1] as T.Mesh }))
    this.size = spec.size * (elite ? 1.22 : 1)
    this.root.scale.setScalar(this.size)
  }
  pose(t: number, moving: boolean, wind: number, hit: number, attack: number, frozen: boolean, devoured = 0, stage = 0) {
    if(devoured>=3){
      if(!this.crown){
        this.crown=boneCrown()
        this.crown.name='bone-crown'
        this.root.add(this.crown)
      }
      this.crown.rotation.y=t*.84
      this.crown.position.y=.07*Math.cos(t*3.6)
      this.root.scale.setScalar(this.size*1.27)
    }
    const stride = moving ? 1 : 0
    const w = t * (this.spec.speed * 3.5 + (this.boss ? 0 : 2)),
      step = Math.sin(w) * stride
    if(this.spec.device)return
    const fly = this.spec.shape === 'bat' || this.spec.shape === 'wisp'
    this.body.position.y = fly ? 0.107 * Math.sin(4 * t) : Math.abs(step) * 0.046 + 0.012 * Math.sin(t * 3)
    this.body.rotation.x = (-0.23 * wind + 0.37 * attack - 0.06 * hit) * (this.spec.shape === 'dragon' ? 0.17 : 1)
    this.body.rotation.z = step * 0.056
    if (this.spec.crest === 'whale') {
      this.body.position.y = .12 + .14 * Math.sin(t * 2.44)
      this.body.rotation.x += .069 * Math.sin(t * 2.44 - .63)
      this.body.rotation.z += .113 * Math.sin(t * 1.64)
    } else if (this.boss && this.spec.crest === 'eye') {
      this.body.position.y += .28 + .11 * Math.sin(t * 2.1) + wind * .14
    }
    this.body.scale.set(1 + 0.045 * hit, 1 - 0.112 * hit, 1 + 0.045 * hit)
    this.material.emissive
      .setHex(frozen ? 0x50b5dc : devoured>=3 ? 0x35e795 : 0xffd6ae)
      .multiplyScalar(frozen ? 0.36 + 0.27 * hit : hit * 0.51 + devoured*.039)
    for (const p of this.parts) {
      const { kind, mesh, point, phase } = p
      if(kind==='fin')mesh.rotation.z=phase*(.11+.21*Math.sin(t*(this.spec.crest==='whale'?2.4:4.6))+wind*.38)
      else if (kind === 'fluke') {
        mesh.rotation.set(.32 * Math.sin(t * 2.44 + .89) + .46 * wind - .37 * attack,
          .13 * Math.sin(t * 1.64), phase * .12 * Math.sin(t * 2.44))
      } else if (kind === 'pauldron') {
        mesh.visible = stage < 2
        mesh.rotation.z = phase * (.07 * step + .33 * wind + .15 * stage)
        mesh.rotation.x = .21 * attack - .17 * wind
      } else if (kind === 'orbit') {
        const a = phase + t * (.48 + .18 * stage) + .53 * wind
        const r = .97 + .11 * stage + .19 * wind + .08 * Math.cos(3 * t + phase)
        mesh.position.set(r * Math.sin(a), point[1] + r * Math.cos(a), point[2] + .23 * Math.sin(a * 2))
        mesh.rotation.set(-.23, Math.sin(a) * .29, -a)
      } else if(kind==='dial')mesh.rotation.z=t*.61+wind
      else if(kind==='flower')mesh.rotation.y=t*.82
      else if(kind==='maul')mesh.rotation.x=1.21+attack*1.67-wind*1.42
      else if(kind==='scythe')mesh.rotation.x=phase*step*.45-wind*.6+attack*.94
      else if (kind === 'wing') mesh.rotation.z = phase * (0.56 * Math.sin(t * 11) + wind * 0.51)
      else if (kind === 'tail')
        mesh.rotation.set(0.17 * Math.sin(3 * t + phase) - 0.146, phase + 0.173 * Math.cos(t * 4), phase * 0.51)
      else if (kind === 'leg') mesh.rotation.x = phase * step * 0.49
      else if (kind === 'arm') mesh.rotation.x = 0.36 * phase * step - wind * 2.1 - attack * 0.72
      else if (kind === 'claw') mesh.rotation.z = 0.28 * step * phase
      else if (kind === 'drake') {
        mesh.rotation.set(0.094 * Math.sin(t * 3) - wind * 0.23 + attack * 0.49, 0.145 * Math.sin(t * 2.11), 0)
      } else if (kind === 'silk') mesh.rotation.x = Math.sin(t * 5 + phase) * 0.29
      else if (kind === 'coil') {
        const a = t * 2.61 - phase * 0.508,
          amp = clamp(phase * 0.142, 0, 0.795)
        mesh.position.x = Math.sin(a) * amp
        mesh.position.y = point[1] + (this.boss ? 0.151 : 0.05) * Math.sin(t * 3 + phase * 0.615)
        mesh.rotation.set(-0.213 * Math.cos(t * 3 + phase * 0.615), Math.cos(a) * amp, 0, 'YXZ')
      }
    }
  }
  dispose() {
    this.root.removeFromParent()
    this.material.dispose()
  }
}
