import * as T from 'three'
import { type Pos } from './common'
import { biome, cell, cellSize, edge, origins, landHeight, radius, river, smooth } from './land'
import { lane } from './range'
import {surfaces} from './realmSurfaces'

// World-aligned UVs, a second scale of moss, and a broken gravel margin keep a
// single road continuous when a new terrain block enters the camera frustum.
const groundFragment = `
  vec2 st=vMapUv;
  vec3 moss=texture2D(map,st).rgb;
  vec3 grit=texture2D(map,st*.433+vec2(moss.b*.43,-.176)).rgb;
  float a=dot(grit,vec3(.43,.52,.18));
  vec3 c=moss*(.63+1.94*a)+grit*.34;
  vec3 tile=mix(c,texture2D(snow,st*.73).rgb,mixType.x);
  tile=mix(tile,texture2D(cinders,st*.82).rgb,mixType.y);
  tile=mix(tile,texture2D(slate,st*.74).rgb,mixType.z);
  if(veins.x>0.){vec3 rock=texture2D(fissure,st*.87+grit.rr*.12).rgb;tile=mix(tile,rock*vec3(.91,1.02,1.29),veins.x*.86);}
  if(veins.y>0.)tile=mix(tile,texture2D(lava,st*.8).rgb*vec3(1.,.71,.57),veins.y*.73);
  if(veins.z>0.)tile=mix(tile,texture2D(jade,st*.9).rgb,veins.z*.5);
  if(veins.w>0.)tile=mix(tile,texture2D(iron,st*.75).rgb,veins.w*.68);
  float path=1.-smoothstep(.02,.76,mixType.w-1.85*a+.06*sin(st.x*22.));
  vec3 dust=vec3(.51,.325,.174)*(a*2.4+.5+dot(moss,vec3(.42)));
  tile=mix(tile,dust,.72*path);
  diffuseColor.rgb*=tile;
`
const tint = [0xe8ffb1, 0x90e0a6, 0xd1e8ff, 0xffc1ad, 0x8bc7d9, 0xffedce, 0xc491ee, 0xffedcc, 0x91bde9].map(
  c => new T.Color(c)
)
const span = cellSize + 1
const indices: number[] = []
for (let i = 0; i < cellSize; i++)
  for (let j = 0; j < cellSize; j++) {
    const k = i * span + j
    indices.push(k, k + span, k + 1, k + 1, k + span, k + span + 1)
  }
const gridSize = 16
const slot = (x: number, z: number) => (x & 15) + gridSize * (z & 15)
type Tile = { x: number; z: number; mesh: T.Mesh; heights: Float32Array }

export class Relief {
  root = new T.Group()
  blocks: Array<Tile | undefined> = Array(gridSize ** 2)
  material: T.MeshLambertMaterial
  origin: Pos
  // Triangles and height queries use the same diagonal, including for hit circles and shadows.
  height = (x: number, z: number) => {
    const a = x + this.origin.x,
      b = z + this.origin.z,
      i = cell(a),
      j = cell(b)
    const tile = this.blocks[slot(i, j)]
    if (!tile || tile.x !== i || tile.z !== j) return 0
    const xx = a - i * cellSize,
      zz = b - j * cellSize,
      u = Math.floor(xx),
      v = Math.floor(zz)
    const k = v * span + u,
      fx = xx - u,
      fz = zz - v,
      h = tile.heights
    return fx + fz < 1
      ? h[k] * (1 - fx - fz) + h[k + 1] * fx + h[k + span] * fz
      : h[k + 1] * (1 - fz) + h[k + span] * (1 - fx) + h[k + span + 1] * (fx + fz - 1)
  }
  constructor(id: number, tiles: T.Texture[]) {
    this.origin = origins[id]
    this.root.position.set(-this.origin.x, 0, -this.origin.z)
    this.material = new T.MeshLambertMaterial({ map: tiles[0], vertexColors: true })
    this.material.onBeforeCompile = shader => {
      shader.uniforms.fissure={value:surfaces[10].map}
      shader.uniforms.lava={value:surfaces[6].map}
      shader.uniforms.jade={value:surfaces[8].map}
      shader.uniforms.iron={value:surfaces[9].map}
      shader.uniforms.snow = { value: tiles[1] }
      shader.uniforms.cinders = { value: tiles[2] }
      shader.uniforms.slate = { value: tiles[3] }
      shader.vertexShader =
        'attribute vec4 cover,vein;varying vec4 mixType,veins;\n' +
        shader.vertexShader.replace('#include <begin_vertex>', '#include <begin_vertex>\n mixType=cover;veins=vein;')
      shader.fragmentShader =
        'uniform sampler2D snow,cinders,slate,fissure,lava,jade,iron;varying vec4 mixType,veins;\n' +
        shader.fragmentShader.replace('#include <map_fragment>', groundFragment)
    }
  }
  private make(x: number, z: number) {
    const geo = new T.BufferGeometry()
    const xyz = [],
      cover = [],vein=[],
      colors = [],
      uv = []
    const heights = new Float32Array(span * span)
    const color = new T.Color()
    for (let v = 0; v <= cellSize; v++)
      for (let u = 0; u <= cellSize; u++) {
        const a = x * cellSize + u,
          b = z * cellSize + v,
          y = landHeight(a, b)
        const id = biome(a, b)
        xyz.push(a, y - 0.035, b)
        heights[v * span + u] = Math.max(-0.105, y)
        uv.push(a * 0.088, b * 0.088)
        const special=.7+.28*Math.sin(a*.078+b*.044)*Math.cos(b*.1)
        vein.push(id===8?special:0,id===3?special:0,id===7?special:0,id===6?special:0)
        const frost = id === 2 ? 1 : id === 7 ? 0.29 : 0
        const lava = id === 3 ? 0.93 : id === 8 ? 0.24 : 0
        const rock = id === 4 ? 0.42 : id === 6 ? 0.67 : id === 7 ? 0.9 : id === 8 ? 0.31 : 0
        const d = lane(a, b)
        cover.push(frost, lava, rock, (Math.min(d, 7) - 0.7) * 0.51)
        const patch =
          0.98 + 0.19 * Math.sin(a * 0.26 + b * 0.032) * Math.sin(b * 0.34) + 0.17 * Math.cos(b * 0.124 - a * 0.13)
        const beach = 1 - smooth(-0.93, 2.46, river(a, b))
        color.copy(tint[id]).multiplyScalar(patch * (id === 7 ? 1.27 : 1))
        color.r += beach * 0.24
        color.g += beach * 0.12
        colors.push(color.r, color.g, color.b)
      }
    geo.setAttribute('position', new T.Float32BufferAttribute(xyz, 3))
    geo.setAttribute('uv', new T.Float32BufferAttribute(uv, 2))
    geo.setAttribute('vein',new T.Float32BufferAttribute(vein,4))
    geo.setAttribute('cover', new T.Float32BufferAttribute(cover, 4))
    geo.setAttribute('color', new T.Float32BufferAttribute(colors, 3))
    geo.setIndex(indices)
    geo.computeVertexNormals()
    const mesh = new T.Mesh(geo, this.material)
    mesh.receiveShadow = true
    this.root.add(mesh)
    this.blocks[slot(x, z)] = { x, z, mesh, heights }
  }
  private lastX = Infinity
  private lastZ = Infinity
  update(p: Pos) {
    const i = cell(p.x),
      j = cell(p.z)
    if (i === this.lastX && j === this.lastZ) return
    this.lastX = i
    this.lastZ = j
    for (const [k, b] of this.blocks.entries()) {
      if (b && (Math.abs(b.x - i) > 4 || Math.abs(b.z - j) > 4)) {
        b.mesh.removeFromParent()
        b.mesh.geometry.dispose()
        this.blocks[k] = undefined
      }
    }
    for (let dx = -3; dx <= 3; dx++)
      for (let dz = -3; dz <= 3; dz++) {
        const x = i + dx,
          z = j + dz
        if (!this.blocks[slot(x, z)] && radius(x * cellSize + 12, z * cellSize + 12) < edge + 18) this.make(x, z)
      }
  }
  dispose() {
    this.root.removeFromParent()
    for (const block of this.blocks) block?.mesh.geometry.dispose()
    this.material.dispose()
  }
}

// A shallow ripple shader over the cut riverbed. Outside the world the water brightens into surf.
export const waterVS = `varying vec3 w;void main(){w=(modelMatrix*vec4(position,1.)).xyz;gl_Position=projectionMatrix*viewMatrix*vec4(w,1.);}`
export const waterFS = `uniform vec3 c;uniform float t;uniform vec2 origin;varying vec3 w;
float hash(vec2 p){return fract(sin(dot(mod(p,24.),vec2(83.42,274.13)))*432.31);}
float n(vec2 p){vec2 f=fract(p);vec2 u=f*f*(3.-2.*f);p=floor(p);return mix(mix(hash(p),hash(p+vec2(1,0)),u.x),mix(hash(p+vec2(0,1)),hash(p+1.),u.x),u.y);}
void main(){
 vec2 flatPoint=w.xz+origin;
 vec2 p=flatPoint*vec2(.89,3.24);float a=n(p*.3+t*.13)+n(.95*p-t*.18)*.42;
 float ripples=smoothstep(.38,.89,n(p*1.8+a*2.+t*.36))*smoothstep(.55,.96,n(p*.6+t*.18));
 vec2 r=pow(abs(flatPoint/720.),vec2(8.));
 float coast=pow(r.x+r.y,.125);
 float surf=1.-smoothstep(.0002,.0024,abs(coast-.998-a*.0015));
 vec3 water=mix(c,vec3(.032,.13,.2),smoothstep(1.,1.047,coast));
 vec3 color=water*(a*.71+.49)+vec3(.56,.82,.85)*(ripples+surf*.42);
 if(flatPoint.x>250. && flatPoint.y>250.){
   float crust=n(flatPoint*.57+vec2(t*.11,-t*.19)+a*.7);
   color=mix(color,mix(vec3(2.7,.78,.035),vec3(.19,.019,.009),smoothstep(.18,.72,crust)) + ripples*vec3(1.,.45,.06),1.-smoothstep(.94,1.,coast));
 }
 if(flatPoint.x>250.&&flatPoint.y< -250.)color=mix(color,vec3(.25,.62,.81)+.15*a, .72);
 if(flatPoint.x< -250.&&flatPoint.y>250.)color=mix(color,vec3(.022,.018,.1)+vec3(.08,.63,1.)*ripples,.84);
 gl_FragColor=vec4(color,1.);
 #include <colorspace_fragment>
}`
