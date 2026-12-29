import { GLTFLoader, type GLTF } from 'three/examples/jsm/loaders/GLTFLoader.js'
import url from '../assets/jianxian.glb?url'
import { Swordsman, type PlayerModel } from './hero'
import type { Appearance } from './sim'
import { SwordImmortal } from './swordImmortal'

// Appearance is a local preference, independent of the three progress slots.
// A protected or imported save can be used by either character.
const key = 'wenjian.guideng.appearance'
export function preferredAppearance(): Appearance {
  try {
    if (localStorage.getItem(key) === 'swordsman') return 'swordsman'
  } catch {
    // Storage may be disabled for local files.
  }
  return 'jianxian'
}
export function rememberAppearance(value: Appearance) {
  try {
    localStorage.setItem(key, value)
  } catch {
    // The selected character remains available for this page's lifetime.
  }
}

// Load and decode only once. The stage and the gallery need separate bones,
// materials and equipment. Reuse both characters across trips to the title.
export class Cast {
  private source?: GLTF
  private world: Partial<Record<Appearance, PlayerModel>> = {}
  private gallery: Partial<Record<Appearance, PlayerModel>> = {}

  private create(value: Appearance) {
    if (value === 'swordsman') return new Swordsman()
    if (!this.source) throw new Error('剑仙模型尚未加载')
    return new SwordImmortal(this.source)
  }
  async prepare(value: Appearance) {
    if (value === 'jianxian') this.source ??= await new GLTFLoader().loadAsync(url)
    return (this.world[value] ??= this.create(value))
  }
  preview(value: Appearance) {
    return (this.gallery[value] ??= this.create(value))
  }
}
