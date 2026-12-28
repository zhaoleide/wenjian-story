import * as T from 'three'
import {clamp,dist,rnd} from './common'
import {Model,lit,gold,unlit,type V} from './geometry'
import {gatherings,villages,fromGlobal,lands} from './land'
import {lantern} from './settlement'
import {clearGeometry,pylon,spikeSword} from './realmArt'
import {gate,pagoda} from './world'
import type {Game} from './sim'
import {humanSites} from './humanSites'

const slate=0x485a61,ink=0x293d4f,wood=0x6f402c,red=0xc72f1d
type Palette={m:Model;b:Model;r:()=>number;tint:number;id:number}
function terrace({m,b,r}:Palette,x:number,z:number){
  for(let j=0;j<3;j++){
    const zz=z+j*3.74,y=.13+j*.091
    m.box(0x977b39,[x,y-.67,zz],[10,1.37,3.6])
    m.box(0x606832,[x,y,zz],[9.85,.14,3.41])
    for(let k=0;k<68;k++){
      const px=x+(k%17-8)*.54,pz=zz+((k/17|0)-1.5)*.66
      for(let i=-1;i<=1;i++){
        const h=.54+r()*.21,ax=px+.19*i
        m.tri(i?0xd5992c:0xffd150,[ax-.07,y,pz],[ax+.072,y,pz],[ax+i*.23,y+h,pz+.17])
        m.tri(0xf0b13d,[ax,y+.34,pz+.04],[ax+.12,y+.42,pz],[ax+i*.23,y+h,pz+.17])
      }
    }
    if(j===1){
      m.rod(wood,[x,0,zz],[x,2.74,zz],.08)
      m.rod(wood,[x-.86,1.79,zz],[x+.86,1.79,zz],.072)
      m.rod(0xa3381a,[x,1.07,zz],[x,1.76,zz],.48,.25)
      m.rock(0xe2ad65,[x,2.04,zz],[.26,.31,.22])
      m.rod(0xb28144,[x,2.14,zz],[x,2.54,zz],.64,0,9)
      lantern(m,b,x+.68,1.38,zz,.62)
    }
  }
}
function falls({m,b,r,id}:Palette,x:number,z:number){
  for(let i=0;i<10;i++){
    const dx=x+(i<5?1:-1)*(3+r()*2),h=2.52+r()*4
    m.rock(i%2?slate:0x657378,[dx,h*.32,z+r()*3.2],[1.53,h*.84,1.69],[.1,r(),.16])
  }
  m.rock(0x465b61,[x,.5,z-.65],[5.4,5.23,2.56])
  for(let i=0;i<17;i++){
    const u=(i-8)*.239,y=4.65+r()*.49
    b.path(i%4?0x61c1dd:0xb5faff,[[x+u,y,z],[x+u,y-.36,z+1.74],[x+u,.1,z+2.41]],[.16,.16,.28],5)
    b.rock(0xd2ffff,[x+u,.06,z+2.5+r()*.44],[.52,.24+r()*.25,.54])
  }
  if(id===0)for(const s of [-1,1])for(let j=0;j<7;j++)m.rock(j%2?0xde410e:0xb7230a,[x+s*(3+r()*2),5+r(),z+r()*2],[1.41,.67,1.37])
}
function fair({m,b}:Palette,z:number){
  for(const side of [-1,1]){
    m.rod(red,[side*8.5,-1,z],[side*8.5,4.46,z],.18,.15,8)
    m.rod(gold,[side*8.5,4.36,z],[side*8.5,4.64,z],.26,.15)
  }
  const wire=(i:number):V=>[i*1.39,3.56+i*i*.025,z]
  for(let i=-5;i<=5;i++){
    m.rod(wood,wire(i),wire(i+1),.028)
    lantern(m,b,i*1.39,3.05+i*i*.025,z,i%2?.89:1.18,i%2?0xff481b:0xff981f)
  }
  m.rod(wood,wire(-6),wire(-5),.028)
}
function thunder({m,b,tint}:Palette,x:number,z:number,scale:number){
  pylon(m,b,x,z,scale,.16*scale,tint,0x243251,0xc78a55)
  for(let i=0;i<3;i++){
    const a=i*2.094
    const X=x+Math.sin(a)*1.19,Z=z+Math.cos(a)*1.19
    m.gem(0x252542,[X,.25,Z],[.55,1.74,.56],[Math.cos(a)*.3,a,.16])
    b.gem(0x7986ff,[X,.76,Z+.1],[.28,1.34,.26],[.17,a,0])
  }
  m.torus(gold,[x,scale*1.16,z],scale*.27,.067)
  b.torus(tint,[x,scale*1.16,z],scale*.228,.02)
}
function addVista(q:Palette,kind:number){
  const {m,b,id}=q
  humanSites(q,kind)
  if(id===0){
    if(kind===0){fair(q,-8.5);gate(m,b,-13.31,0xffbd42)}
    if(kind===1)terrace(q,0,-3.25)
    if(kind===2)falls(q,0,-.84)
    if(kind===3){
      for(const i of [-1,1]){
        m.box(wood,[i*8.42,.61,-7.23],[3.65,1.37,2.4])
        pagoda(m,i*8.42,1.22,-7.23,2.35,1.42,0,ink)
        for(let j=-1;j<=1;j++)lantern(m,b,i*8.42+j,1.45,-5.58,.73)
      }
      fair(q,-6.72)
    }
  }
  if(id===6){
    for(let i=0;i<11;i++){
      const x=(i-5)*1.86
      spikeSword(m,b,x,-.67,(kind===0||kind===3?-9.7:0)+Math.sin(i*.87)*2,2.16+(i===5?7.97:q.r()*3),0xbca3ff,(q.r()-.5)*.83)
    }
  }
  if(id===8){
    if(kind===0||kind===3){
      for(const side of [-1,1])thunder(q,side*9.84,-7.6,5.32)
      for(let i=0;i<13;i++){
        const x=1.7*i-10.2
        m.rock(i%2?0x21233b:0x323453,[x,-1.8,-10.39],[1.23,2.75,1.84],[.13,i,.22])
        b.gem(0x81ccff,[x,.18,-9.62],[.26,.97,.23],[.14,i,-.45])
      }
    }else{
      thunder(q,0,0,6.6)
      for(let i=0;i<8;i++)m.rock(ink,[Math.sin(i*1.36)*3,-.6,Math.cos(i*1.36)*3],[1.27,1.82,1.53],[.12,i,.13])
    }
  }
}
type Piece={group:T.Group;x:number;z:number;front:number;kind:number}
export class EarthScene {
  private set=new Map<number,Piece>()
  private hull=new T.Group()
  private area=-1
  private ferry?:T.Group
  constructor(parent:T.Scene){parent.add(this.hull)}
  update(g:Game,floor:(x:number,z:number)=>number,t:number){
    const v=g.voyage
    this.hull.visible=!v.external
    if(v.external)return
    const id=g.wild.region,p=g.player
    if(this.area!==id*10+g.index){
      this.area=id*10+g.index
      this.hull.traverse(a=>{if(a instanceof T.Mesh)a.material.dispose()})
      clearGeometry(this.hull)
      this.set.clear()
      this.ferry=undefined
    }
    const town=villages[id],site=gatherings[id]
    const list=[site,{x:town.x+23,z:town.z+1},{x:town.x-26,z:town.z-16},town]
    for(let k=0;k<list.length;k++){
      const at=fromGlobal(g.index,list[k])
      if(k===3&&[2,3,4,6].includes(id))at.x+=id%2?-10.8:10.8
      const d=dist(p,at)
      let place=this.set.get(k)
      if(d>53){if(place)place.group.visible=false;continue}
      if(!place){
        const group=new T.Group(),m=new Model(),b=new Model()
        addVista({m,b,r:rnd(1100+k+33*id),id,tint:lands[id].air},k)
        if(m.indices.length)m.mesh(group,lit.clone())
        if(b.indices.length)b.mesh(group,unlit.clone()).castShadow=false
        for(const part of group.children)(part as T.Mesh<T.BufferGeometry,T.Material>).material.transparent=true
        group.position.set(at.x,floor(at.x,at.z),at.z)
        this.hull.add(group)
        place={group,...at,front:k===0||k===3? -7:0,kind:k}
        this.set.set(k,place)
      }
      const dz=place.z+place.front-p.z,dx=Math.abs(place.x-p.x)
      const fade=dz> -1.9&&dz<7.9&&dx<(k===3||k===0?10.72:6.1)
      place.group.visible=true
      for(const part of place.group.children){
        const material=(part as T.Mesh<T.BufferGeometry,T.Material>).material
        material.opacity=fade?clamp((dz-3)*.36,.12,1):1
        material.depthWrite=material.opacity>.61
      }
    }
    const boat=v.battle?.home&&id===4&&v.battle.objects.find(o=>o.kind==='ferry')
    if(this.ferry)this.ferry.visible=!!boat
    if(boat){
      if(!this.ferry){
        const group=new T.Group()
        const m=new Model(),b=new Model()
        for(let i=0;i<9;i++){
          const dz=(i-4)*.51
          m.box(wood,[0,.25+dz*dz*.14,dz],[1.59-.27*Math.abs(dz),.48,.56])
        }
        for(const s of [-1,1])m.path(0xb1743c,[[0,1.3,-2.6],[s*.78,.72,-1],[s*.78,.72,1],[0,1.3,2.6]],[.132,.081,.081,.132])
        m.rod(wood,[0,.1,-.66],[0,2.7,-.66],.084)
        lantern(m,b,.4,1.72,-.74,1,0x56ffd5)
        m.mesh(group,lit.clone());b.mesh(group,unlit.clone())
        this.hull.add(group)
        this.ferry=group
      }
      this.ferry.position.set(boat.x,floor(boat.x,boat.z)+.14+.08*Math.sin(t*3),boat.z)
    }
  }
}
