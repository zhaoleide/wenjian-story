import * as T from 'three'
import type { Beast } from './beasts'
import { lit, unlit } from './geometry'

interface Pack {
  actors: Beast[]
  meshes: T.InstancedMesh[]
  seen: number
}

// The body geometry identifies a cached design, including its full hierarchy
// of articulated meshes. Only healthy copies share the default materials.
export class BeastBatch {
  private packs = new Map<T.BufferGeometry, Pack>()
  private region?: number
  private frustum = new T.Frustum()
  private projection = new T.Matrix4()
  constructor(private scene: T.Object3D) {}

  private release(pack: Pack) {
    for (const mesh of pack.meshes) {
      mesh.removeFromParent()
      mesh.dispose()
    }
    pack.meshes.length = 0
  }

  clear() {
    for (const pack of this.packs.values()) {
      this.release(pack)
      for (const actor of pack.actors) actor.root.visible = true
    }
    this.packs.clear()
  }

  draw(actors: Iterable<Beast>, time: number, region: number, camera?: T.Camera) {
    if (this.region !== region) {
      this.clear()
      this.region = region
    }
    for (const pack of this.packs.values()) {
      for (const actor of pack.actors) actor.root.visible = true
      pack.actors.length = 0
    }
    if (camera) {
      camera.updateMatrixWorld()
      this.frustum.setFromProjectionMatrix(
        this.projection.multiplyMatrices(camera.projectionMatrix, camera.matrixWorldInverse)
      )
    }
    for (const actor of actors) {
      if (
        actor.boss ||
        actor.spec.device ||
        actor.root.children.length !== 1 ||
        !actor.material.emissive.equals(lit.emissive) ||
        actor.meshes.some(m => !m.visible)
      )
        continue
      actor.root.updateMatrixWorld(true)
      // Off-camera actors still use Three's usual per-mesh shadow culling.
      if (camera && !this.frustum.intersectsObject(actor.body)) continue
      const key = actor.body.geometry
      let pack = this.packs.get(key)
      if (!pack) this.packs.set(key, (pack = { actors: [], meshes: [], seen: time }))
      pack.actors.push(actor)
      pack.seen = time
    }
    for (const [key, pack] of this.packs) {
      const { actors, meshes } = pack
      if (actors.length < 2) {
        for (const mesh of meshes) mesh.visible = false
        if (time - pack.seen > 2) {
          this.release(pack)
          this.packs.delete(key)
        }
        continue
      }
      if (!meshes.length || meshes[0].instanceMatrix.count < actors.length) {
        this.release(pack)
        const capacity = Math.ceil(actors.length / 8) * 8
        for (const part of actors[0].meshes) {
          const mesh = new T.InstancedMesh(part.geometry, part.material === unlit ? unlit : lit, capacity)
          mesh.instanceMatrix.setUsage(T.DynamicDrawUsage)
          mesh.castShadow = part.castShadow
          mesh.receiveShadow = part.receiveShadow
          meshes.push(mesh)
          this.scene.add(mesh)
        }
      }
      for (const actor of actors) actor.root.visible = false
      for (let i = 0; i < meshes.length; i++) {
        const mesh = meshes[i]
        mesh.visible = true
        mesh.count = actors.length
        for (let j = 0; j < actors.length; j++) mesh.setMatrixAt(j, actors[j].meshes[i].matrixWorld)
        mesh.instanceMatrix.needsUpdate = true
        mesh.computeBoundingSphere()
      }
    }
  }
}
