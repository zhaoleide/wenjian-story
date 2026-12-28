import * as T from 'three'
import type { Pos } from './common'
import { lakeBed } from './spiritViews'
import { otherHeight } from './otherworld'
import { domainAt, zoneId } from './realms'
import { fieldTile, surfaces } from './realmSurfaces'

// Center a patch on each of the two borders. Only those patches need a second
// texture. The atlas and the eight possible transition materials are shared.
const size = 64
const pitch = 2
const scale = 13
const borders = new Map<number, T.MeshStandardMaterial>()
function groundMaterial(x: number, realm: number) {
  const left = zoneId(realm, domainAt({ x: x - size / 2, z: 0 }))
  const right = zoneId(realm, domainAt({ x: x + size / 2, z: 0 }))
  const west = surfaces[fieldTile[left]]
  if (left === right) return west
  const existing = borders.get(left)
  if (existing) return existing
  const east = surfaces[fieldTile[right]]
  const material = west.clone()
  material.onBeforeCompile = shader => {
    shader.uniforms.eastTile = { value: east.map }
    shader.uniforms.eastFinish = { value: new T.Vector3(east.roughness, east.metalness, east.emissiveIntensity) }
    shader.uniforms.border = { value: x }
    shader.fragmentShader =
      'uniform sampler2D eastTile; uniform vec3 eastFinish; uniform float border;\n' +
      shader.fragmentShader
        .replace(
          '#include <map_fragment>',
          `
          vec2 st = vMapUv * ${scale.toFixed(1)};
          float margin = st.x - border + 2.3*sin(st.y*.31) + 1.2*sin(st.y*.77+st.x*.43);
          float blend = smoothstep(-9.,9.,margin);
          vec3 tile = mix(texture2D(map,vMapUv).rgb,texture2D(eastTile,vMapUv).rgb,blend);
          diffuseColor.rgb *= tile;
        `
        )
        .replace(
          '#include <emissivemap_fragment>',
          `
          totalEmissiveRadiance = tile * mix(totalEmissiveRadiance,vec3(eastFinish.z),blend);
          roughnessFactor = mix(roughnessFactor,eastFinish.x,blend);
          metalnessFactor = mix(metalnessFactor,eastFinish.y,blend);
        `
        )
  }
  borders.set(left, material)
  return material
}

function patch(cx: number, cz: number, realm: number) {
  const segments = size / pitch
  const geometry = new T.PlaneGeometry(size, size, segments, segments)
  geometry.rotateX(-Math.PI / 2)
  const { position, normal, uv } = geometry.attributes
  const n = new T.Vector3()
  // Sample one row beyond each edge so adjacent meshes agree on normals too.
  const stride = segments + 3
  const h = new Float32Array(stride * stride)
  const x0 = cx - size / 2,
    z0 = cz - size / 2
  for (let j = -1; j <= segments + 1; j++)
    for (let i = -1; i <= segments + 1; i++) {
      const x = x0 + i * pitch,
        z = z0 + j * pitch
      h[(j + 1) * stride + i + 1] =
        otherHeight(x, z) + (realm === 1 && Math.abs(x) < 11 && Math.abs(z) < 12 ? lakeBed(x, z) : 0)
    }
  for (let j = 0; j <= segments; j++)
    for (let i = 0; i <= segments; i++) {
      const k = j * (segments + 1) + i,
        a = (j + 1) * stride + i + 1
      const x = x0 + i * pitch,
        z = z0 + j * pitch
      position.setXYZ(k, x, h[a], z)
      n.set(h[a - 1] - h[a + 1], 2 * pitch, h[a - stride] - h[a + stride]).normalize()
      normal.setXYZ(k, n.x, n.y, n.z)
      uv.setXY(k, x / scale, z / scale)
    }
  const mesh = new T.Mesh(geometry, groundMaterial(cx, realm))
  mesh.receiveShadow = true
  return mesh
}

export class RealmGround {
  private loaded = new Map<string, T.Mesh>()
  private x = Infinity
  private z = Infinity
  clear() {
    // The scene disposes all of its static geometry when it switches maps.
    this.loaded.clear()
    this.x = this.z = Infinity
  }
  update(root: T.Group, p: Pos, realm: number) {
    const x = Math.round(p.x / size),
      z = Math.round(p.z / size)
    if (x === this.x && z === this.z) return
    this.x = x
    this.z = z
    // The camera far plane is 110. At any point in the center patch
    // at least two full patches (128 units) remain on every side.
    const keep = new Set<string>()
    for (let i = x - 2; i <= x + 2; i++)
      for (let j = z - 2; j <= z + 2; j++) {
        const key = i + ',' + j
        keep.add(key)
        if (!this.loaded.has(key)) {
          const mesh = patch(i * size, j * size, realm)
          this.loaded.set(key, mesh)
          root.add(mesh)
        }
      }
    for (const [key, mesh] of this.loaded)
      if (!keep.has(key)) {
        root.remove(mesh)
        mesh.geometry.dispose()
        this.loaded.delete(key)
      }
  }
}
