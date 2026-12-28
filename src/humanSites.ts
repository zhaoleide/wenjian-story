import {Model,gold,type V} from './geometry'
import {TAU} from './common'
import {lantern} from './settlement'
import {pagoda} from './world'

const stone=0x586479,dark=0x30425a,red=0xbc392c,wood=0x6e4025,bamboo=0x9ea437
type Setting={m:Model;b:Model;r:()=>number;tint:number;id:number}

function lodge({m,b}:Setting,x:number,z:number,s:number){
  for(const side of [-1,1])for(const end of [-1,1]){
    const p:V=[x+side*2*s,-.5,z+end*1.48*s]
    m.rod(wood,p,[p[0],3.5*s,p[2]],.124*s,.102*s)
    for(let j=0;j<7;j++)m.rod(bamboo,[p[0],j*.54*s,p[2]],[p[0],j*.54*s+.067,p[2]],.169*s)
  }
  m.box(wood,[x,1.16*s,z],[5.04*s,.31*s,3.67*s])
  for(let j=-6;j<=6;j++){
    const px=x+.3*s*j
    m.rod(bamboo,[px,1.2*s,z-.43*s],[px,3.46*s,z-.43*s],.16*s)
    if(j%3===0)m.rod(wood,[px,1.18*s,z+1.68*s],[px,1.91*s,z+1.68*s],.064*s)
  }
  m.box(wood,[x,1.84*s,z+1.68*s],[4.14*s,.1*s,.11*s])
  for(const d of [-1,1]){
    b.box(0xffd445,[x+d*s,2.43*s,z-.25*s],[.76*s,1.07*s,.16*s])
    for(let j=-1;j<=1;j++)m.rod(wood,[x+d*s+j*.21,1.84*s,z-.16*s],[x+d*s+j*.21,3.01*s,z-.16*s],.032)
    lantern(m,b,x+d*2.22*s,2.54*s,z+1.9*s,.84*s,0xff6515)
  }
  pagoda(m,x,3.22*s,z,2.97*s,1.63*s,0,0x1f6553)
}
function web({b}:Setting,x:number,z:number,s:number){
  const pos=(a:number,d:number):V=>[x+Math.sin(a)*d*s,2.46+Math.cos(a)*d*s,z+Math.sin(a*2)*.38]
  for(let i=0;i<10;i++){
    const a=i*TAU/10
    b.rod(0xc0fbee,[x,2.46,z],pos(a,1.21),.024,.009,4)
    for(let j=1;j<=4;j++)b.rod(0x96bfcd,pos(a,j*.25),pos(a+TAU/10,j*.25),.018,.018,4)
  }
}
function cave({m,b,r,id,tint}:Setting,x:number,z:number,w:number){
  const frozen=id===2
  for(let j=0;j<15;j++){
    const a=j*Math.PI/14,h=Math.sin(a)*w*.84
    const u=x+Math.cos(a)*w
    m.rock(frozen?0x84acc7:id===1?stone:0x4f3231,[u,h,z+r()*.44],[1+r()*.5,1.26,1.52],[.2,a,.3])
    if(frozen){
      m.rock(0xf2ffff,[u,h+1,z+.34],[1.23,.58,1.31])
      b.gem(tint,[u,h-.89,z+.95],[.27,.61+r(),.27])
    }
  }
  m.oval(0x0d1626,[x,0,z-.47],[w,w*.93,.75])
  if(id===1)web({m,b,r,id,tint},x,z+1.12,w*.71)
}
function glacier(q:Setting,z:number){
  const {b,r}=q
  for(let j=0;j<19;j++){
    const x=(j-9)*1.1,y=r()*1.2
    b.gem(j%2?0x7abede:0xc7f5ff,[x,y,z-.53],[.71,y*1.2+.74,.65],[.1,j,x*.04])
  }
  cave(q,0,z,4.54)
}
function volcano({m,b,r}:Setting,z:number){
  const center=(y:number):V=>[0,y,z]
  m.rod(0x3a292b,center(-1.4),center(4.4),7.25,2.54,14)
  m.rod(0x631f16,center(3.84),center(4.69),3.1,2.27,14)
  b.rod(0xff6924,center(4.66),center(4.77),2.13,2.15,14)
  for(let i=0;i<21;i++){
    const a=TAU*i/21
    const pos=(d:number,h:number,t=0):V=>[Math.sin(a+t)*d,h,z+Math.cos(a+t)*d]
    b.path(i%2?0xf24d18:0xff9130,[pos(1.88,4.78),pos(2.51,4.69),pos(4,2.96,.18),pos(6.51,0,.02)],[.26,.21,.1,.02])
    m.rock(0x573431,pos(3.1,3.61),[.63,1.13,.67],[.1,r(),.1])
  }
}
function mine(q:Setting,z:number){
  const {m,b}=q
  cave(q,0,z,3.87)
  for(const s of [-1,1]){
    m.box(wood,[s*2,1.77,z+1.15],[.46,4.93,.51],[0,0,s*.146])
    m.box(dark,[s*.7,.08,z+4],[.084,.2,8])
    m.box(gold,[s*.7,.19,z+4],[.12,.035,8])
    lantern(m,b,s*1.37,2.71,z+1.36,.88)
  }
  m.box(wood,[0,3.57,z+1.15],[6,.46,.57])
  for(let i=0;i<10;i++)m.box(wood,[0,-.071,z+.84*i],[2.3,.28,.21])
  m.box(0x473032,[0,.63,z+3.4],[1.65,.7,1.71])
  for(let j=0;j<5;j++)b.rock(0xff5725,[.52*Math.cos(j*1.23),1,z+3.51+.41*Math.sin(j*1.23)],[.45,.48,.38])
}
function temple({m,b,tint}:Setting,z:number){
  m.box(dark,[0,.15,z],[9.31,1.33,4.62])
  for(let j=0;j<4;j++)m.box(stone,[0,.31-.131*j,z+2+.52*j],[3.91,.86,.66])
  for(let k=-2;k<=2;k++){
    const x=k*1.84
    m.rod(wood,[x,.23,z+1.27],[x,4.16,z+1.27],.17,.14,10)
    m.box(0x16262f,[x,2.31,z-.74],[1.89,3.58,.52])
    if(k%2)lantern(m,b,x,2.95,z+1.84,1,tint)
    else m.gem(0x507086,[x,1.86,z+.36],[.65,1.6,.59])
  }
  pagoda(m,0,3.93,z,5.22,1.96,1,0x173444)
}
function cemetery({m,b,r,tint}:Setting,z:number){
  for(let i=0;i<17;i++){
    const x=(i%6-2.5)*2.46,zz=z+(i/6|0)*2.3
    m.box(dark,[x,.04,zz],[1.32,.38,.9])
      .box(stone,[x,.76,zz],[.8,1.52,.33],[.03,0,(r()-.5)*.2])
      .rod(stone,[x,1.42,zz],[x,1.87,zz],.74,.26,4)
    for(let j=0;j<3;j++)b.gem(tint,[x,1.17-.26*j,zz+.17],[.06,.091,.039])
  }
}
function garden({m,b}:Setting,z:number){
  for(const s of [-1,1]){
    m.box(0xffe3c9,[s*6.41,1.46,z],[7.87,3.28,.35])
    m.box(0x4c3b56,[s*6.41,3.18,z],[8.38,.29,.83])
    for(let j=0;j<4;j++)m.box(red,[s*(2.68+j*2.52),1.62,z+.22],[.21,3.56,.31])
    m.torus(0x352032,[s*6.31,1.79,z+.24],.92,.09)
    lantern(m,b,s*3.5,2.31,z+.72,1.06,0xff5f6a)
    for(let j=-1;j<=1;j++)m.box(red,[s*6.31+j*.4,1.79,z+.24],[.055,1.61,.1])
  }
  m.torus(0x60333d,[0,1.48,z],2.78,.31,[0,0,0],42)
  m.torus(gold,[0,1.48,z+.13],2.54,.064,[0,0,0],42)
}
function roseBridge({m,b}:Setting,z:number){
  for(let i=-9;i<=9;i++){
    const h=1.82-.018*i*i,x=i*.58
    m.box(0x995232,[x,h,z],[.59,.28,3.4])
    for(const s of [-1,1]){
      const zz=z+s*1.71
      m.box(red,[x,h+.81,zz],[.71,.13,.12],[0,0,-.061*i])
      if(i%2===0)m.rod(red,[x,h-.26,zz],[x,h+.98,zz],.074).gem(gold,[x,h+1.07,zz],[.14,.19,.11])
      if(Math.abs(i)===8)lantern(m,b,x,h+1.46,zz,.56,0xff8296)
    }
  }
}
function cloudSteps({m,b,r,tint}:Setting,z:number,light:boolean){
  for(let i=0;i<11;i++){
    const a=i*2.4,x=Math.cos(a)*7,zz=z+Math.sin(a)*4.3,h=r()*5.1+1.51
    m.gem(0x605e69,[x,h,zz],[1.24,2.41,1.36])
    m.rod(0xe8ded2,[x,h+.19,zz],[x,h+.58,zz],1.23,1.25,8)
    b.torus(tint,[x,h+.06,zz],1.21,.039,[1.57,0,0])
    if(i%4===0)pagoda(m,x,h+1,zz,1.67,1.41,1,light?0xcda058:dark)
  }
}
export function humanSites(q:Setting,k:number){
  const {m,b,id,r,tint}=q
  const near=k===3||k===0,z=near?-9.12:0
  switch(id){
    case 1:
      if(k===3){for(const d of [-1,1])lodge(q,10.7*d,z,.84)}
      if(k===1)lodge(q,0,0,1.36)
      if(k===0||k===2)cave(q,0,z,4.94)
      break
    case 2:
      if(k===3||k===0)glacier(q,z)
      else for(let j=0;j<11;j++)m.gem(j%2?0xa2def1:0x83d3eb,[(r()-.5)*7,0,z+r()*3],[1.43,r()*5+2,1.44],[r()-.5,j,.17])
      break
    case 3:
      if(k===3||k===2)volcano(q,z-2.6)
      else mine(q,z)
      break
    case 4:
      if(k===3||k===0)temple(q,z-1.12)
      else cemetery(q,z-2.75)
      break
    case 5:
      if(near)garden(q,z+1.65)
      else roseBridge(q,z)
      break
    case 6:
      for(const sign of [-1,1]){
        const x=11.5*sign
        for(let i=0;i<6;i++)m.rock(i%2?0x3a354b:0x645077,[x+(r()-.5)*3,0,z+2*i],[1.92,r()*8+3,1.78],[.18,i,.16])
        m.path(gold,[[x,6,z],[x/2,3,z-.8],[0,2.26,z-.7]],[.047,.046,.044],5)
      }
      break
    case 7:
      cloudSteps(q,z-2.84,near)
      if(near)for(const d of [-1,1]){
        m.rod(0xeee5dc,[d*3.71,-.91,z],[d*3.71,6,z],.53,.43,8)
        for(let i=0;i<4;i++)m.rod(gold,[d*3.71,i*1.8,z],[d*3.71,.18+i*1.8,z],.69,.68,8)
        b.gem(tint,[d*3.71,6.06,z],[.46,1.19,.45])
      }
  }
}
