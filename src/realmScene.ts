import * as T from 'three'
import type { Game } from './sim'
import { flareOf } from './realms'
import { clearGeometry,vault } from './realmArt'
import {surfaces,fieldTile} from './realmSurfaces'
import { otherHeight } from './otherworld'
import { clamp } from './common'

const zero=()=>0
export class RealmScene{
  readonly root=new T.Group()
  readonly fog=new T.Fog(0x294e76,23,49)
  readonly terrain=new T.Group()
  private key=''
  private sun=new T.DirectionalLight(0xffefdf,2.1)
  private sky=new T.HemisphereLight(0xabc7ff,0x685697,1.38)
  private bounce=new T.DirectionalLight(0xffddff,.81)
  private source=new T.PointLight(0x7eeaff,10,15,1.74)
  private rim=new T.PointLight(0x7eeaff,24,22,1.74)
  private fogColor=new T.Color()
  private tint=new T.Color()
  constructor(){
    this.root.visible=false
    const s=this.sun
    s.castShadow=true
    s.shadow.mapSize.set(1536,1536)
    Object.assign(s.shadow.camera,{left:-21,right:21,top:21,bottom:-21,near:.1,far:69})
    s.shadow.bias=-.0004
    s.shadow.normalBias=.022
    s.shadow.camera.updateProjectionMatrix()
    this.bounce.position.set(2,6,9)
    this.root.add(this.terrain,s,s.target,this.sky,this.bounce,this.source,this.rim)
  }
  floor=zero as (x:number,z:number)=>number
  private surface=zero as (x:number,z:number)=>number
  private lift=0
  private readonly high=(x:number,z:number)=>this.surface(x,z)+this.lift
  update(g:Game,time:number,dt:number){
    const v=g.voyage,p=g.player,r=v.run
    const key=r?[r.id,r.seed,v.roomKey,v.legKey].join('-'):String(v.realm)
    const reset=key!==this.key
    this.root.visible=v.external
    if(reset){
      clearGeometry(this.terrain)
      this.key=key
      if(r)vault(this.terrain,v.physical,r.id,v.roomKey,v.zone,v.realm,v.roomKey+1===v.d!.rooms.length,v.legKey)
    }
    if(!v.external)return
    const tone=flareOf(v.realm,v.zone,r?.id??0)
    if(!r&&reset){
      const ground=new T.PlaneGeometry(1590,680,512,254)
      ground.rotateX(-Math.PI/2)
      const attribute=ground.getAttribute('position')
      const uv=ground.getAttribute('uv')
      for(let i=0;i<attribute.count;i++){
        const x=attribute.getX(i),z=attribute.getZ(i)
        attribute.setY(i,otherHeight(x,z))
        uv.setXY(i,x/13,z/13)
      }
      ground.computeVertexNormals()
      const m=new T.Mesh(ground,surfaces[fieldTile[v.zone]])
      m.receiveShadow=true
      this.terrain.add(m)
    }
    this.surface=r?zero:otherHeight
    this.lift=v.airborne?3.93:0
    this.floor=this.lift?this.high:this.surface
    const sky=this.sky,s=this.sun,day=!r&&[1,6,7,10].includes(v.zone)
    const flash=(r?r.id===2||r.id===13:v.zone===8)?Math.pow(Math.max(0,Math.cos(time*1.42)),60)*.7:0
    const fog=this.fogColor.setHex(v.realm?v.domain.air:[0x693749,0x224151,0x344681,0x594767,0x276979][r!.id])
    if(r)fog.multiplyScalar(.42)
    this.fog.color.lerp(fog,reset?1:clamp(dt*3))
    const x=p.x,y=this.floor(x,p.z),z=p.z
    sky.color.setHex(day?0xf1fcff:0xb2cbff).lerp(this.tint.setHex(tone),.17)
    sky.groundColor.setHex(0x9a7885).lerp(fog,.43)
    sky.intensity=(day?1.65:1.21)+flash
    s.position.set(x-10,y+19,z-9)
    s.target.position.set(x,y,z)
    s.color.setHex(day?0xffedc0:r&&r.id===2?0xc2dfff:0xffdfcf)
    s.intensity=(day?2.23:1.92)+flash
    this.bounce.color.setHex(tone)
    this.bounce.intensity=day?.35:.84
    this.source.position.set(x,y+3.77,z+1.6)
    this.source.color.setHex(0xffdca2)
    this.source.intensity=day?0:8+Math.sin(time*3.1)
    this.rim.position.set(r?0:x+5,y+4.1,r?-10:z-6)
    this.rim.color.setHex(tone)
    this.rim.intensity=day?0:r?62:31
  }
}
