import { along, dist, type Pos } from './common'
import type { Game,Enemy } from './sim'
import { celestial } from './bestiary'
import { devour, spawnFoe } from './foe'
import { domains } from './realms'
import { threshold } from './data'
import { nearbyNests, nestById, type Nest } from './otherworld'

export class CelestialHunt{
  private active=new Set<number>()
  private timers=new Map<number,{bits:number;end:number}>()
  private check=0
  constructor(private g:Game){
    for(const [id,bits,left] of g.save.sky?.cool??[])this.timers.set(id,{bits,end:g.time+left})
  }
  snapshot(){
    const out:[number,number,number][]=[]
    for(const [id,t] of this.timers)if(t.end>this.g.time)out.push([id,t.bits,Math.ceil(t.end-this.g.time)])
    return out
  }
  reset(){
    this.active.clear()
    this.check=0
  }
  // Partially defeated patrols can still be hunted at their original position.
  refillIn(nest:Nest){
    const entry=this.timers.get(nest.id)
    return entry&&entry.bits===(1<<nest.count)-1?Math.max(0,entry.end-this.g.time):0
  }
  populate(p:Pos,realm:number){
    const g=this.g
    if(g.time<this.check)return
    this.check=g.time+.19
    const current=new Set<number>()
    for(const e of g.mobs)if(e.away?.active&&e.away.patrol)current.add(e.away.patrol.id)
    for(const id of this.active)if(!current.has(id)&&dist(nestById(id)!,p)>26)this.active.delete(id)
    for(const [id,t] of this.timers)if(t.end<=g.time&&!current.has(id)){
      this.active.delete(id)
      this.timers.delete(id)
    }
    g.mobs=g.mobs.filter(e=>e.away?.patrol&&this.active.has(e.away.patrol.id))
    const list=nearbyNests(realm,p,20).filter(q=>dist(q,p)<(g.wild.flying?15:20)).sort((a,b)=>dist(a,p)-dist(b,p))
    for(const a of list){
      if(this.active.has(a.id)||g.mobs.length>=65)continue
      this.active.add(a.id)
      this.fill(a)
    }
  }
  private fill(o:Nest){
    const pool=celestial[o.zone],bits=this.timers.get(o.id)?.bits??0
    for(let j=0;j<o.count;j++){
      if(bits&(1<<j))continue
      const type=(o.id+Math.floor(j*.37)+j%3)%pool.length
      const at=along(o,2.39*j,(j%5)+.86)
      const leader=j===0&&(o.id%4===0||o.den)
      const role=leader?o.zone>=3&&o.zone<=5?'feeder':'captain':'mob'
      const e=spawnFoe(this.g,pool[type],at,o.level,0,role,o,j)
      e.a=e.away!.side
    }
  }
  slay(e:Enemy){
    const g=this.g,meta=e.away!,o=meta.patrol!
    const bits=(this.timers.get(o.id)?.bits??0)|(1<<meta.slot)
    this.timers.set(o.id,{bits,end:g.time+(o.den?82:37)})
    const full=bits===(1<<o.count)-1,d=domains[o.zone]
    if(full&&o.den){
      g.save.sky!.marks[o.den.id]++
      g.spawnItem(e,3,d.set,o.den.slot%4,o.level).level=o.level
      g.notice('攻破'+o.den.name+' · 夺取秘藏','banner')
    }
    if(e.elite||g.random()<.063)g.spawnItem(e,e.elite?3:1,g.random()<.64?d.set:undefined,undefined,o.level,e.elite?4:3).level=o.level
    const xp=threshold(o.level)*(.009+(e.elite?.075:0)+(full?.075:0))
    g.gain(Math.round(xp/(1+.45*Math.max(0,g.save.level-o.level-2))))
    if(g.kills%6===0)g.player.life=Math.min(g.stat.life,g.player.life+g.stat.life*.037)
    if(o.zone>=3&&o.zone<=5){devour(g,e);g.voyage.feast(e)}
  }
}
