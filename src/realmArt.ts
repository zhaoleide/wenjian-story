import * as T from 'three'
import {TAU, rnd, type Pos} from './common'
import {Model,gold,unlit,type V} from './geometry'
import {pagoda,gate} from './world'
import {radiusAt,posts} from './arena'
import {flareOf, type Arena} from './realms'
import {surfaces,vaultTile} from './realmSurfaces'
const slate=0x293550,bronze=0xb47946,ivory=0xf4ecd0
export const flat:V=[Math.PI/2,0,0]
export function pylon(m:Model,l:Model,x:number,z:number,h:number,r:number,c:number,base=slate,trim=bronze,y=0){
  const at=(v:number):V=>[x,v*h+y,z]
  m.rod(base,at(-.14),at(.91),r*.85,r*.76,8)
  for(const [a,b,w] of [[-.12,.08,1.35],[.08,.13,1.05],[.16,.18,.95],[.82,.85,.9],[.87,.94,1.1],[.96,1,1.28]])
    m.rod(a===.08||a===.87?base:trim,at(a),at(b),w*r,w*r,8)
  for(let i=0;i<8;i++){
    const a=(i+.5)*TAU/8
    const line=(v:number,w:number):V=>[x+Math.sin(a)*r*w,y+h*v,z+Math.cos(a)*r*w]
    m.rod(trim,line(.13,.81),line(.91,.73),r*.045,r*.038,5)
    if(i%2){
      m.rod(trim,line(.94,.84),line(1.21,1.3),r*.18,0)
      l.gem(c,line(.52,.85),[r*.081,h*.15,r*.081])
    }
  }
  l.rod(c,at(.94),at(.96),r*1.1,r*1.1,8)
  l.gem(c,at(1.13),[r*.52,.18*h,r*.52])
}
export function skeleton(m:Model,x:number,y:number,z:number,s:number,side=1){
  for(let i=0;i<6;i++){
    const r=s*(.74+.23*Math.sin(i*.77)),w=i*.85*s
    const a:V=[x,y,z+w],b:V=[x+side*r*1.25,y+1.51*r,z+w+.19],c:V=[x+side*r*.97,y+3.12*r,z+w+.33]
    m.path(i%2?0xd9c9ae:ivory,[a,b,c,[x+.22*r*side,y+3.74*r,z+w+.61]],[.36*s,.29*s,.15*s,.008],6)
    m.rock(0xcdb998,a,[.55*s,.64*s,.68*s])
  }
}
export function spikeSword(m:Model,b:Model,x:number,y:number,z:number,h:number,c:number,slant:number){
  const p=(v:number,w=0,d=0):V=>[x+(v*slant+w)*h,y+v*h,z+d*h]
  const steel=0x547086
  for(const sign of [-1,1]){
    for(const t of [-1,1]){
      m.tri(t===sign?0x93aac0:ivory,p(-.1),p(.67,.078*sign),p(.67,0,.042*t))
      m.tri(steel,p(.67,0,.042*t),p(.67,.078*sign),p(.75))
    }
    m.rod(gold,p(.72),p(.685,.17*sign),.045*h,.018*h)
    m.rod(gold,p(.685,.17*sign),p(.61,.19*sign),.018*h,0)
    b.rod(c,p(.14,0,.015*sign),p(.69,0,.044*sign),.005*h,.009*h)
  }
  m.rod(0x292335,p(.72),p(.985),h*.031)
  for(let i=0;i<5;i++)m.rod(bronze,p(.73+i*.05),p(.744+i*.05),h*.035)
  m.gem(gold,p(.98),[.047*h,.08*h,.047*h])
  b.gem(c,p(.701,0,.049),[h*.04,h*.076,h*.02])
}
const ray=(a:number,r:number,h:number):V=>[Math.sin(a)*r,h,Math.cos(a)*r]
function foundation(root:T.Group,kind:Arena,tile:number,m:Model,l:Model,tint:number,stone:number,trim:number){
  const cuts=160,uv=[.5,.5],xyz=[0,0,0],indices:number[]=[]
  const pitch=tile===1||tile===10||tile===12?12:tile===3||tile===8?7:9
  for(let j=0;j<=cuts;j++){
    const a=j*TAU/cuts,r=radiusAt(kind,a)
    const p=ray(a,r,0)
    xyz.push(...p)
    uv.push(.5+p[0]/pitch,.5+p[2]/pitch)
    if(j===cuts)break
    indices.push(0,j+1,j+2)
    const q=a+TAU/cuts,t=radiusAt(kind,q)
    const rim=(color:number,x:number,y:number,w:number,z:number)=>{
      m.tri(color,ray(a,r+x,y),ray(q,t+x,y),ray(q,t+w,z))
      m.tri(color,ray(a,r+x,y),ray(q,t+w,z),ray(a,r+w,z))
    }
    rim(stone,0,0,.18,-3.4)
    rim(stone,-.7,.012,.05,.012)
    rim(trim,-.66,.02,-.58,.02)
    rim(trim,-.24,.02,-.15,.02)
    rim(trim,.025,-.41,.024,-.52)
    if(j%4<3)l.rod(tint,ray(a,r-.35,.036),ray(q,t-.35,.036),.022,.022,4)
    if(j%4===0)m.rod(trim,ray(a,r-.68,.021),ray(a,r-.14,.021),.045,.045,4)
  }
  const g=new T.BufferGeometry()
  g.setAttribute('position',new T.Float32BufferAttribute(xyz,3))
  g.setAttribute('uv',new T.Float32BufferAttribute(uv,2))
  g.setIndex(indices);g.computeVertexNormals()
  const floor=new T.Mesh(g,surfaces[tile]);floor.receiveShadow=true;root.add(floor)
}
function compass(m:Model,l:Model,trim:number,c:number,r:number){
  for(const v of [.24,.79,.94,1])m.torus(trim,[0,.008,0],r*v,v===.94?.044:.028,flat,96)
  for(let i=0;i<8;i++){
    const a=i*TAU/8
    for(let j=0;j<3;j++){
      const u=ray(a,r*(.83+j*.039),.027)
      m.box(trim,u,[.71,.048,.075],[0,a,0])
      if(i&(1<<j))m.box(0x262947,[u[0],.04,u[2]],[.15,.048,.087],[0,a,0])
    }
    for(const d of [-1,1]){
      m.tri(trim,ray(a,r*.34,.011),ray(a+d*.042,r*.47,.011),ray(a,r*.75,.011))
    }
    l.gem(c,ray(a+.389,r*.864,.057),[.064,.038,.143],[0,a+.389,0])
  }
}
export function vault(root:T.Group,kind:Arena,id:number,room:number,zone:number,realm:number,last:boolean,part:number){
  const m=new Model(),l=new Model(),random=rnd(87+id*63+room),c=flareOf(realm,zone,id)
  const marble=id===14||id===4,stone=marble?0xbfc9c3:id===8||id===11?0x421d2e:slate
  const trim=id===1||id===9?0x668b88:marble||last?gold:bronze
  const tile=part>0?[[3,15,10,9,1,3,8,5,7,15,5,7,8,9,11,14,15,12][id],vaultTile[id],3][(part-1)%3]:id===17?[15,0,8,12,14][room]:vaultTile[id]
  foundation(root,kind,tile,m,l,c,stone,trim)
  compass(m,l,trim,c,last?6.9:4.56)
  for(const p of posts(kind))pylon(m,l,p.x,p.z,2.06,.49,c,stone,trim)
  const behind=-radiusAt(kind,Math.PI)
  for(let j=0;j<32;j++){
    const a=j*TAU/32,r=radiusAt(kind,a)
    const [x,,z]=ray(a,r+1.74,0)
    const low=z>3
    const h=low?1.2:2.55+2.95*random()
    if(j%4===2||j%4===0&&j!==16){
      pylon(m,l,x,z,h,.66,c,stone,trim)
      const [x2,,z2]=ray(a+TAU/16,radiusAt(kind,a+TAU/16)+1.74,0)
      if(j!==14&&j!==16)m.path(trim,[[x,.72,z],[(x+x2)*.5,-.48,(z+z2)*.5],[x2,.72,z2]],[.08,.08,.08])
    }
    const [X,,Z]=ray(a,r+4+random()*5,0)
    const k=low?0:random()*7
    m.rock(stone,[X,k-11,Z],[2.85,7.65+random()*5,3.9],[.08,random(),-.08])
    if(low)continue
    if(id===3||id===12||id===14)spikeSword(m,l,X,-4,Z,6+random()*11,c,.35*Math.sin(7*a))
    else if(id===1||id===9){
      if(j%4===0)skeleton(m,X,-2,Z,1.8,X>0?-1:1)
    }else if([5,0,6,7,8].includes(id)){
      const h=(id===0||id===5)?1.5:3.9
      for(let i=0;i<4;i++)m.gem(i===0?c:stone,[X+random()*2,k*.72-1,Z],[1.5,h+random()*4,1.7],[.14,a,.51-random()])
      if(id===5||id===0)m.rock(id===5?0x289580:0xe53516,[X,4,Z],[3.6,2.1,3.4])
    }else if(id===15||id===17) {
      m.rock(0x453c74,[X,k,Z],[1.8,2.12,1.8],[random(),a,1])
      if(j%3===0)l.torus(c,[X,k,Z],2.92,.036,[1.37,0,a*.6],40)
    }else if(id===2||id===13||id===10){
      pylon(m,l,X,Z,5.5+random()*5,.72,c,stone,trim,-2)
    }else if(j%6===0)pagoda(m,X,h-2,Z,3.1,1.53,2,stone)
  }
  // Stone doors on opposite walls cast a pair of rectangular slits across the causeway.
  if(kind==='bridge'||kind==='aisle'){
    for(const sign of [-1,1]){
      const x=sign*(kind==='bridge'?9.8:16.9)
      m.box(stone,[x,1.8,0],[1.4,5.6,7.7]).box(0x100f27,[x-sign*.74,1.8,0],[.32,4.4,4.22])
      m.box(trim,[x,4.29,0],[2.9,.52,9.77])
      for(const f of [-1,1]){
        m.box(trim,[x-sign*.77,2,f*2.18],[.26,4.12,.32])
        l.box(c,[x-sign*.93,2,f*1.77],[.04,3.87,.072])
      }
    }
  }
  gate(m,l,behind-1.56,c)
  if(last||id===2||id>=15){
    for(let j=0;j<3;j++)m.torus(trim,[0,4.4,behind-4.6],5.4+j*.49,.082,[.16,0,0],66)
    for(let i=0;i<28;i++){
      const a=i*TAU/28
      l.gem(c,[Math.sin(a)*5.94,4.4+Math.cos(a)*5.94,behind-4.6],[.112,.37,.14],[0,0,-a])
    }
    if(id===2||id===13)spikeSword(m,l,0,0,behind-3.57,10.5,c,0)
  }
  m.mesh(root)
  l.mesh(root,unlit)
}
export function clearGeometry(parent:T.Object3D){
  parent.traverse(o=>{if(o instanceof T.Mesh)o.geometry.dispose()})
  parent.clear()
}
export const plate=(m:Model,p:Pos,y:number,r:number,stone:number,trim:number)=>{
  const point=(v:number):V=>[p.x,y+v,p.z]
  m.rod(stone,point(-.64),point(-.13),r,r,16).rod(trim,point(-.13),point(-.064),r*.97,r*.97,16).rod(stone,point(-.064),point(0),r*.95,r*.95,16)
}
