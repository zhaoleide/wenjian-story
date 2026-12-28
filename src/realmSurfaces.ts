import * as T from 'three'
import atlas from '../assets/realm-grounds.webp'

export const surfaces:T.MeshStandardMaterial[]=[]
export const fieldTile=[0,1,2,4,5,6,8,9,10,12,13,14]
export const vaultTile=[0,15,10,9,11,0,1,2,4,5,7,6,9,10,8,12,13,14]
export async function loadSurfaces(renderer:T.WebGLRenderer){
  const a=await new T.TextureLoader().loadAsync(atlas)
  for(let i=0;i<16;i++){
    const w=a.image.width/4,s=Math.floor(w)-7
    const c=document.createElement('canvas')
    c.width=c.height=s
    c.getContext('2d')!.drawImage(a.image,w*(i%4)+3,w*(i>>2)+3,s,s,0,0,s,s)
    const map=new T.CanvasTexture(c)
    map.colorSpace=T.SRGBColorSpace
    map.wrapS=map.wrapT=T.MirroredRepeatWrapping
    map.anisotropy=6
    renderer.initTexture(map)
    const polished=[1,3,8,9,11].includes(i)
    surfaces.push(new T.MeshStandardMaterial({map,roughness:polished?.34:.9,metalness:polished?.23:.06,
      emissiveMap:map,emissive:0xffffff,emissiveIntensity: [1,6,10,12,14].includes(i)?.27:.06}))
  }
  a.dispose()
}
