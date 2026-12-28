import type {Enemy,Game} from './sim'
import type {Species} from './data'
import type {Nest} from './otherworld'
import {along,angle,clamp,dist,TAU,turn,type Pos} from './common'

export type Role = 'mob'|'captain'|'king'|'rod'|'ward'|'part'|'decoy'|'vine'|'feeder'|'ghost'|'statue'|'rider'
export type Foe = {role:Role;level:number;tier:number;power:number;patrol?:Nest;active:boolean;slot:number;phase:number;ate:number;air:boolean;side:number}
export function spawnFoe(g:Game,s:Species,pos:Pos,level:number,tier:number,role:Role,patrol?:Nest,slot=0){
  const chief=role==='king',elite=['captain','part','feeder','vine','rider'].includes(role)
  const device=['rod','ward','vine','part','statue'].includes(role)
  const e=g.spawn(0,pos,chief,elite,!!patrol,s)
  const scale=(18+level*7.45)
  const bulk=chief? (g.save.sky?.run?295:154):role==='part'?19:role==='ward'||role==='vine'?7:role==='rod'?1:role==='statue'?3:
     elite? (patrol?17:24): (role==='ghost'?1.18:2.53)*s.life
  e.hp=e.max=Math.round(scale*bulk*[1,1.72,2.56,3.55][tier])
  e.pillar=device
  e.guardian=device
  e.away={role,level,tier,power:1+level*.016,active:!patrol,patrol,slot,phase:0,ate:0,air:false,side:g.random()*TAU}
  if(device){
    e.stun=1e7
    e.a=0
  }
  if(chief)g.boss=true
  return e
}
// Consuming a corpse belongs to one nearby living scavenger. A roaming
// scavenger cannot feed across pack boundaries, on summons or on devices.
export function devour(g:Game,corpse:Enemy){
  const source=corpse.away
  if(!source||corpse.pillar||corpse.boss||source.role==='feeder'||source.role==='ghost')return
  const feeder=g.mobs.find(e=>e.hp>0&&e.away?.active&&e.away.patrol===source.patrol&&
    (e.away.role==='feeder'||e.boss)&&dist(e,corpse)<7&&e.away.ate<5)
  if(!feeder)return
  const a=feeder.away!
  a.ate++
  a.power*=1.14
  feeder.hp=Math.min(feeder.max,feeder.hp+Math.floor(feeder.max*.043))
  g.fx('bolt',corpse,0x73f7ad,.54,{to:{x:feeder.x,z:feeder.z}})
  if(a.ate===3){
    feeder.phase=true
    feeder.r*=1.27
    if(!feeder.boss)feeder.species={...feeder.species,name:'狂化 · '+feeder.species.name,second:'nova'}
    g.notice('吞尸三具 · 狂化','pickup')
    g.fx('pulse',feeder,0x6df5b8,2.71)
  }
}
export function packMovement(g:Game,e:Enemy,dt:number){
  const w=e.away!,patrol=w.patrol,p=g.player,d=dist(e,p)
  if(e.pillar)return false
  if(patrol){
    if(!w.active&&!g.wild.shelter&&g.time>g.voyage.safeUntil&&!g.journey.guiding&&d<8.65)g.voyage.alert(e)
    if(w.active && (g.wild.shelter||dist(patrol,p)>33||d>30)){
      w.active=false
      e.dash=0
      e.cast=null
    }
    if(!w.active){
      const to=along(patrol,w.side+g.time*.18,(w.slot%3)+2.9)
      const a=angle(e,to),pace=Math.min(dist(e,to),dt*(dist(e,patrol)>7?5.91:1.38))
      e.a+=turn(e.a,a)*clamp(dt*6)
      e.moving=pace>.003
      e.x+=Math.sin(a)*pace
      e.z+=Math.cos(a)*pace
      e.hp=Math.min(e.max,e.hp+Math.ceil(dt*e.max*.28))
      return false
    }
  }
  // Prevent dozens of simultaneous warning circles. The vanguard streams in
  // on two arcs. Only a portion is committed to a real strike at a time.
  if(e.stun<=0&&!e.cast&&e.dash<=0&&(w.role==='mob'||w.role==='ghost')&&g.mobs.length>=12){
    if(e.cd<.16&&d<5.8 && (g.time*1.46+e.uid*.417)%1<.21)return true
    const a=angle(p,e),to=along(p,a+clamp(turn(a,w.side),-.88,.88),1.57+(e.uid%4)*.76)
    const h=angle(e,to),pace=Math.min(dist(to,e),dt*(6.4+(e.uid%6)*.36)*(e.chill>0?.4:1))
    e.a+=turn(e.a,d<2?angle(e,p):h)*clamp(dt*12)
    e.x+=Math.sin(h)*pace
    e.z+=Math.cos(h)*pace
    e.moving=pace>.002
    return false
  }
  return true
}
