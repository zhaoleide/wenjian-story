import {landmarkFx} from './landmarkFx'
import {angle, clamp, dist, reduced, TAU} from './common'
import type {Game} from './sim'
import {polar,vec,type Brush} from './paint'
import {radiusAt} from './arena'
import {flareOf} from './realms'
import {villages,gatherings} from './land'
import type {FieldSpot} from './encounter'
import type {V} from './geometry'

const warm=0xffce65, mint=0x47ffce, sky=0x68dcff, orchid=0xdb9aff
const spotColor:Record<FieldSpot['kind'],number>={well:0xff496e,sun:warm,soul:mint,ferry:mint,wind:sky,safe:warm,tomb:mint,rift:orchid,crack:0xb5eeff,lamp:warm,rune:warm}
export function thread(f:Brush,from:V,to:V,col:number,t:number,width=.05,opacity=.84){
  const d=Math.hypot(from[0]-to[0],from[1]-to[1],from[2]-to[2])
  const n=Math.min(26,Math.round(4+d*1.61)),anim=Math.floor(t*10)
  let a=from
  for(let i=1;i<=n;i++){
    const r=i/n,k=Math.sin(r*3.14)*.036*d
    const b:V=i===n?to:[from[0]*(1-r)+to[0]*r+k*Math.sin(22*i+anim),from[1]*(1-r)+to[1]*r+k*Math.cos(i*i+anim),from[2]*(1-r)+to[2]*r+k*Math.sin(17*i+anim)]
    f.ray(a,b,width,col,opacity)
    a=b
  }
}
const essential=(o:FieldSpot)=>!o.used||o.kind==='safe'||o.kind==='rift'||o.kind==='well'
function rune(g:Game,f:Brush,base:Brush,t:number,o:FieldSpot){
  if(!essential(o))return
  const r=o.r,k=o.kind
  const c=k==='well'&&o.used?mint:k==='crack'&&g.voyage.zone===3?0xff9625:spotColor[k]
  const p=g.player,within=dist(o,p)<o.r,b=g.voyage.battle!
  const a=t*.82
  base.band(o,r,.135,c,.85,0,TAU,.081)
  f.band(o,r-.18,.14,c,.59,0,TAU,.072,0)
  f.glow(vec(o,.091),r*2.7,c,.41,true)
  f.seal(o,r*.69,c,.42,-a,.085,false)
  if(k==='well'||k==='safe'){
    f.band(o,r,1,c,.32,0,TAU,.09,0)
    if(k==='safe'){
      f.ray(vec(b.center,.1),vec(o,.1),.047,c,.67)
      const progress=b.impactIn
      f.band(b.center,5.33,.03,c,.35,0,TAU,.066)
      if(progress>0){
        f.band(o,r+.23,.19,c,.93,0,TAU*progress/2.23,.15)
        const h=progress*3
        f.sword(vec(b.center,h+3),vec(b.center,h+.1),.34,warm,.91)
        f.glow(vec(b.center,h+.3),2,warm,.9)
      }
    }
    if(within)f.arc(p,1.17,a,2.9,c,.54,.12,1.31)
    return
  }
  if(k==='crack'){
    for(let i=0;i<6;i++)thread(f,vec(o,.07),polar(o,i*1.047,r*.97,.08),c,i,.048)
    return
  }
  if(k==='tomb'){
    for(const i of [-1,1]){
      f.ray([o.x+i*.51,.22,o.z-.82],[o.x+i*.51,.22,o.z+.82],.065,c,1)
      f.ray([o.x-.51,.22,o.z+i*.82],[o.x+.51,.22,o.z+i*.82],.065,c,1)
    }
  }
  if(k==='lamp'||k==='ferry')f.band(o,r-.38,.13,within?mint:warm,1,0,TAU*clamp(o.left/(b.task==='guard'?19:k==='ferry'||b.m.zone===6?8:6)),.16)
  const y=1.33+Math.sin(t*2+o.z)*.22
  if(k==='wind'||k==='rift'){
    for(let j=0;j<3;j++)f.arc(o,r*(.42+.19*j),3.1*t+j*2.094,3.71,c,.61,.08,2+j*.33,1,.29)
  }else{
    f.ray(vec(o,.1),vec(o,y+.49),.13,c,.63,.99,.068)
    f.glow(vec(o,y),1.92,c,1.37)
    f.glow(vec(o,y),.64,0xffffee,1.2)
  }
  if(!reduced)for(let j=0;j<8;j++){
    const u=(t*.71+j*.33)%1
    f.glow(polar(o,a+j*1.91,r*(1-u*.45),u*1.98),.12,c,1-u)
  }
}
export function realmFx(g:Game,f:Brush,base:Brush,t:number){
  const v=g.voyage,r=v.run,b=v.battle,p=g.player
  const c=b?.hue??(r?flareOf(v.realm,v.zone,r.id):v.realm?v.domain.light:warm)
  if(r){
    const color=flareOf(v.realm,v.zone,r.id)
    const storm=[2,13].includes(r.id)
    for(let j=0;j<32;j+=2){
      if(j===16)continue
      const a=j*TAU/32,u=radiusAt(v.physical,a)+1.74
      const h=1.43+Math.sin(t*3+a)*.11
      f.glow(polar({x:0,z:0},a,u,h),3.8,color,.3)
      if(storm&&!reduced){
        const s=(j*.32+t*.74)%1
        if(s<.23){
          const start=polar({x:0,z:0},a,u-.17,1.15)
          thread(f,start,[start[0]+Math.sin(j),8.9,start[2]],color,t+j,.051,1-s*4)
          f.glow(start,3.64,color,.74-s*3)
        }
      }
    }
    if(!reduced)for(let i=0;i<72;i++){
      const u=(i*.173+t*.192)%1,a=i*2.49+t*.047
      f.glow([Math.sin(a)*(7+7*Math.cos(i)),u*5.33,Math.cos(a)*14],.14,color,.78*Math.sin(Math.PI*u))
    }
    if(v.wait||v.finished){
      const goal={x:0,z:v.finished?-2.7:-radiusAt(v.physical,Math.PI)+1.28}
      f.seal(goal,1.91,warm,.83,t*.54)
      f.glow(vec(goal,.64),4.24,warm,.93)
      f.ray(vec(goal,.6),vec(goal,12),.44,warm,1,0,.08)
      for(let i=0;i<14;i++){
        const u=(t*.53+i*.25)%1
        f.glow(polar(goal,t+i*2.4,1.33,u*4.4),.18,warm,1-u)
      }
    }
  }
  if(v.realm&&!r&&!b)landmarkFx(g,f,t)
  for(const e of g.mobs)if(e.away?.role==='feeder'||e.away?.ate){
    const n=e.away.ate
    const hue=n>=3?0x62ff91:0xff8141
    if(!e.away.active||dist(p,e)>21)continue
    f.band(e,e.r+.28,.069,hue,.81,t*1.67,TAU*.84)
    for(let i=0;i<n;i++)f.glow(polar(e,i*TAU/5+t*2.71,e.r+.32,1.28+.19*Math.sin(t*4+i)),.21,hue,1)
    if(n>=3)f.glow(vec(e,1.27),1.48,hue,.39)
  }
  if(!b)return
  if(!r){
    f.band(b.center,14,.12,c,.78,0,TAU,.112)
    f.band(b.center,13.66,.05,c,.61)
  }
  for(const o of b.objects)rune(g,f,base,t,o)
  const target=b.chief??b.captain
  const shield=b.shield
  for(const e of g.mobs){
    const role=e.away?.role
    if(!role||e.hp<=0)continue
    if(role==='rod'){
      const at=vec(e,2.37)
      f.glow(at,2.37,sky,1)
      f.band(e,.71,.104,warm,.81,0,TAU,1.67)
      thread(f,vec(e,.27),at,sky,t+e.uid,.091)
      if(target)thread(f,at,vec(target,1.4),sky,t+e.uid,.051,.69)
    }
    if(!b.chief&&e.elite&&shield&&!e.guardian){
      f.arc(e,1.18,t*1.74,4.1,sky,.63,.35,2.13)
      f.band(e,1.1,.064,sky,.91,0,TAU,1.35)
    }
    if(role==='decoy'){
      f.band(e,1,.092,sky,.84)
      f.band(e,.77,.048,orchid,.85)
      f.glow(vec(e,.09),2.36,sky,.75,true)
    }
    if(role==='part'&&target){
      const a=angle(e,target),d=dist(e,target)
      for(let i=.21;i<d;i+=.37)f.glow(polar(e,a,i,1.19+.21*Math.sin(i*1.5+t)),.32,warm,.85)
    }
    if(e.away!.ate>=3)f.arc(e,1.4,t*3,4,0xff4524,.66,.14,1.77)
    if(role==='vine'&&target&&target!==e)f.ray(vec(e,1),vec(target,1.3),.08,mint,.41)
  }
  if(b.rule==='armor'&&b.phase===2&&b.chief){
    const boss=b.chief,s=boss.species.size
    const core=polar(boss,boss.a,s*.51,s*1.08)
    f.glow(core,s*(reduced?.94:1.06+.16*Math.sin(6*t)),0xff732c,.92)
    f.glow(core,.5*s,0xffefad,.98)
    for(let i=0;i<3;i++)f.arc(boss,1.49,reduced?2.09*i:t*2.12+i*2.09,1.47,warm,.76,.36,2.33)
  }
  if(b.rule==='rod'&&b.phase===2&&b.chief){
    const boss=b.chief
    f.band(boss,2.67,.061,sky,.64,0,TAU,2.92)
    if(!reduced)thread(f,vec(boss,2.8),vec(boss,8.55),sky,t,.098,.81)
  }
  if(v.airborne||v.wind>g.time){
    for(const s of [-1,1]){
      f.arc(p,1.17,t*3.6+1.57*s,3.13,c,.43,.03,1.7)
      f.glow(polar(p,p.a+.4*s,-1.1,.18),1.88,sky,.4)
    }
  }
}
export function earthlyFx(g:Game,f:Brush,t:number){
  const w=g.wild,i=w.region,p=g.player,town=w.local(villages[i]),center=w.local(gatherings[i])
  if(i===8){
    for(const at of [town,center]){
      if(dist(at,p)>30)continue
      for(const s of [-1,1]){
        const x=at.x+s*9.84,z=at.z-7.6
        f.glow([x,6.12,z],5.18,0x58b8ff,.79)
        f.glow([x,.1,z],4.7,0x76adff,.76,true)
        if(!reduced&&Math.sin(t*.92+s)>-.21)thread(f,[x,6.12,z],[x+.43,14,z],0x9a65ff,t,.1)
        if(!reduced&&s>0&&Math.cos(t*1.91)>.44)thread(f,[x,6.12,z],[at.x-9.84,6.12,z],0x78eaff,t,.084)
      }
    }
    for(let j=0;j<7;j++){
      const x=Math.floor(p.x/19)*19+Math.sin(j*54)*13,z=Math.floor(p.z/19)*19+Math.cos(j*31)*18
      const val=(t*.43+j*.36)%1
      if(reduced||val>.27||dist(p,{x,z})>20||dist(town,{x,z})<9)continue
      thread(f,[x,.12,z],[x+1.7,14,z-.74],0x5bc6ff,t,.071,1-val*3.7)
      f.glow([x,.26,z],2.94,0x66bfff,.84-val*3)
    }
  }
  if(i===0){
    for(const a of [town,center]){
      if(dist(p,a)>23)continue
      const z=a.z-(a===town?6.72:8.5)
      for(let j=-5;j<=5;j++){
        const x=a.x+1.39*j
        f.glow([x,3.05+j*j*.025,z],1.77,0xff6535,.58)
        f.glow([x,.18,z],3.51,0xff851a,.186,true)
      }
    }
    const x=town.x-26,z=town.z-16
    if(!reduced&&dist(p,{x,z})<28){
      for(let i=0;i<41;i++){
        const u=(t*1.47+i*.83)%1,side=x+Math.sin(i*1.65)*1.78
        f.line([side,4.3-u*4.15,z+u*.72+.83],[side,5.3-u*4.15,z+u*.72+.73],.085,0xc5f7ff,.73,.02)
        f.glow([side,.21+u*.61,z+2.21],.69,0xb9fcff,.4-u*.36)
      }
    }
  }
}
