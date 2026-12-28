import { divineCamp, divineWild } from './divineViews'
import { immortalCamp, immortalWild } from './immortalViews'
import * as T from 'three'
import { dist, type Pos } from './common'
import { lit, unlit } from './geometry'
import { hash } from './land'
import { domainAt, dungeonGate, trials, zoneId } from './realms'
import { markersByDomain, otherHeight } from './otherworld'
import { clearGeometry } from './realmArt'
import { buildLandmark, type LandmarkKind } from './realmSites'
import { Sculpture } from './realmNature'
import { demonCamp, demonWild } from './demonViews'
import { spiritCamp, spiritWild } from './spiritViews'
import type { Game } from './sim'

// Cut away only the part of foreground scenery that blocks the player or
// obscures a warning. View space also works for the sideways dialogue camera.
function cutaway(source: T.Material, focus: T.Vector4) {
  const material = source.clone()
  material.onBeforeCompile = shader => {
    shader.uniforms.center = { value: focus }
    shader.vertexShader =
      'uniform vec4 center; varying vec3 relative;\n' +
      shader.vertexShader.replace(
        '#include <project_vertex>',
        `
      #include <project_vertex>
      relative=mvPosition.xyz-(viewMatrix*vec4(center.xyz,1.)).xyz;
    `
      )
    shader.fragmentShader =
      'uniform vec4 center; varying vec3 relative;\n' +
      shader.fragmentShader.replace(
        '#include <clipping_planes_fragment>',
        `
      #include <clipping_planes_fragment>
      float margin=length(relative.xy)-center.w;
      float cover=(1.-smoothstep(-.5,.45,margin))*smoothstep(.12,1.16,relative.z);
      if(cover>.0 && fract(dot(floor(gl_FragCoord.xy),vec2(.25,.625)))<cover)discard;
    `
      )
  }
  return material
}

const grid = 8
type Entry = Pos & { kind: LandmarkKind; zone: number; id: number }
type Patch = { meshes: T.InstancedMesh[]; used: number }
export class RealmScenery {
  readonly root = new T.Group()
  private readonly focus = new T.Vector4()
  private readonly stone = cutaway(lit, this.focus)
  private readonly light = cutaway(unlit, this.focus)
  private readonly sites = new Map<Entry, T.Group>()
  private readonly patches = new Map<number, Patch>()
  private readonly cursor = new T.Object3D()
  private entries: Entry[] = []
  private cell = ''
  private realm = 0
  clear() {
    for (const patch of this.patches.values()) for (const mesh of patch.meshes) mesh.dispose()
    clearGeometry(this.root)
    this.entries = []
    this.patches.clear()
    this.sites.clear()
    this.realm = 0
    this.cell = ''
  }
  private landmark(p: Entry) {
    const node = new T.Group()
    node.name = p.kind
    node.position.set(p.x, otherHeight(p.x, p.z), p.z)
    if (p.kind === 'camp') {
      if (p.zone < 3) spiritCamp(node, p.zone)
      else if (p.zone < 6) demonCamp(node, p.zone)
      else if (p.zone < 9) immortalCamp(node, p.zone)
      else divineCamp(node, p.zone)
    } else buildLandmark(node, p.zone, p.kind)
    node.traverse(o => {
      if (!(o instanceof T.Mesh)) return
      if (o.material === lit) o.material = this.stone
      if (o.material === unlit) o.material = this.light
    })
    this.sites.set(p, node)
    this.root.add(node)
  }
  private patch(zone: number, variant: number) {
    const id = zone * 3 + variant
    const cached = this.patches.get(id)
    if (cached) return cached
    const art = new Sculpture()
    if (zone < 3) spiritWild(art, zone, variant)
    else if (zone < 6) demonWild(art, zone, variant)
    else if (zone < 9) immortalWild(art, zone, variant)
    else divineWild(art, zone, variant)
    const patch: Patch = { meshes: [], used: 0 }
    for (const part of [art.m, art.b])
      if (part.indices.length) {
        const mesh = new T.InstancedMesh(part.geometry(), part === art.m ? this.stone : this.light, 110)
        mesh.instanceMatrix.setUsage(T.DynamicDrawUsage)
        mesh.receiveShadow = mesh.castShadow = part === art.m
        patch.meshes.push(mesh)
        this.root.add(mesh)
      }
    this.patches.set(id, patch)
    return patch
  }
  private wild(p: Pos) {
    const cx = Math.round(p.x / grid),
      cz = Math.round(p.z / grid)
    const key = cx + ':' + cz
    if (key === this.cell) return
    this.cell = key
    for (const patch of this.patches.values()) patch.used = 0
    for (let i = cx - 5; i <= cx + 5; i++)
      for (let j = cz - 6; j <= cz + 3; j++) {
        const x = (i + 0.76 * (hash(i, j, 1) - 0.5)) * grid,
          z = (j + 0.76 * (hash(i, j, 2) - 0.5)) * grid
        const zone = zoneId(this.realm, domainAt({ x, z }))
        const variant = Math.floor(hash(i, j, 3) * 3)
        // Leave the inn and the floor of each encounter free for combat.
        if (
          markersByDomain[zone].some(
            m =>
              dist({ x, z }, m) <
              (m.kind === 'camp'
                ? 15
                : m.kind === 'den' || m.kind === 'ward' || m.kind === 'lord' || m.kind === 'rift'
                  ? 14
                  : 5.4)
          )
        )
          continue
        if (this.entries.some(e => e.kind === 'entrance' && dist({ x, z }, e) < 8)) continue
        const t = this.cursor,
          patch = this.patch(zone, variant)
        t.position.set(x, otherHeight(x, z) - 0.04, z)
        t.scale.setScalar(0.62 + 0.73 * hash(i, j, 4))
        t.rotation.y = 6.28 * hash(i, j, 5)
        t.updateMatrix()
        for (const mesh of patch.meshes) mesh.setMatrixAt(patch.used, t.matrix)
        patch.used++
      }
    for (const patch of this.patches.values())
      for (const mesh of patch.meshes) {
        mesh.visible = patch.used > 0
        mesh.count = patch.used
        mesh.instanceMatrix.needsUpdate = true
        mesh.computeBoundingSphere()
      }
  }
  update(g: Game) {
    const v = g.voyage,
      p = g.player
    if (this.realm !== v.realm) {
      this.clear()
      this.realm = v.realm
      this.entries = [...v.localPoints]
      trials.forEach((d, id) => {
        if (d.realm === v.realm)
          this.entries.push({ ...dungeonGate(id), zone: zoneId(v.realm, d.zone), id: -1 - id, kind: 'entrance' })
      })
    }
    this.focus.set(
      p.x,
      otherHeight(p.x, p.z) + (v.airborne ? 4.45 : g.wild.flying ? 4.9 : 0.95),
      p.z,
      g.inCombat ? 9.5 : 3.24
    )
    this.wild(p)
    for (const point of this.entries) {
      const prior = this.sites.get(point)
      const gone = (point.kind === 'canopy' || point.kind === 'cache') && v.sky!.marks[point.id]
      if (!gone && dist(p, point) < (prior ? 63 : 54)) {
        if (!prior) this.landmark(point)
      } else if (prior) {
        this.root.remove(prior)
        clearGeometry(prior)
        this.sites.delete(point)
      }
    }
  }
}
