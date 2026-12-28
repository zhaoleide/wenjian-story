import { along, angle, dist, TAU, type Pos } from './common'
import { isThunder } from './data'
import type { Enemy, Game } from './sim'
import { sealOf, relics } from './treasures'

// All secondary damage carries echo. Scripts listen only to casts, basic
// swings and confirmed direct hits, never to the explosions they generate.
export class DivineArts {
  private next = new Map<number,number>()
  private streak = 0
  private bones = 0
  private until = -1
  private swing = 0
  constructor(private g:Game){}
  has(n:number) {return sealOf(this.g.save.items[relics[n].slot])===n}
  ready(n:number,delay:number) {
    if(!this.has(n)||(this.next.get(n)??0)>this.g.time)return false
    this.next.set(n,this.g.time+delay)
    return true
  }
  factor(n:number){return (this.g.save.sky?.archive[n]??0)>=3?1.42:1}
  private heal(n:number) {
    const g=this.g,p=g.player
    p.life=Math.min(g.stat.life,p.life+Math.ceil(g.stat.life*n))
    g.fx('heal',p,0x65ffd2,1.23)
  }
  private shield(n:number){
    const g=this.g,p=g.player
    p.shield=Math.min(Math.max(p.shield,Math.floor(g.stat.life*.42)),p.shield+Math.ceil(g.stat.life*n))
    g.fx('pulse',p,0xbbefff,1.24)
  }
  echo(n:number,at:Pos,delay:number,r:number,power:number,target?:Enemy){
    const g=this.g
    return g.zone('echo',at,r,delay,power*this.factor(n),relics[n].hue,{art:n,target})
  }
  hit(e:Enemy){
    if(this.ready(13,1))this.echo(13,e,.59,2.95,2.15)
  }
  saveLife(){
    if(!this.ready(16,15))return false
    this.heal(.3*this.factor(16))
    this.g.player.invul=2.2
    this.g.notice('太古神甲 · 不灭','banner')
    return true
  }
  defend(){
    const g=this.g,p=g.player
    if(this.ready(1,10)){this.heal(.1*this.factor(1));this.echo(1,p,.23,4.3,3.1)}
    if(this.ready(4,12)){
      this.shield(.22*this.factor(4));this.echo(4,p,.2,4,3)
    }
    if(this.ready(11,2.5)){
      this.echo(11,p,.16,4.5,2.1)
      g.zone('fire',p,4.35,2.9,.53*this.factor(11),0xff4a1a)
    }
    if(this.ready(29,4)){
      g.zone('void',p,5.37,2.25,1.31*this.factor(29),0xbb5aff)
      this.echo(29,p,1.8,4.6,3.7)
    }
  }
  kill(e:Enemy,echo:boolean){
    const g=this.g
    if(!g.save.sky)return
    this.streak=g.time>this.until ? 1 : this.streak+1
    this.until=g.time+4
    if(e.frozen>0&&!echo&&this.has(18))this.echo(18,e,.28,3.4,2.5)
    if(this.has(7))g.player.mp=Math.min(g.stat.mp,g.player.mp+3)
    if (this.has(9) && ++this.bones === 5) {
      this.bones = 0
      this.shield(.11 * this.factor(9))
    }
    if(this.streak>=2&&this.has(21)&&this.ready(21,.3)){
      this.heal(.034*this.factor(21))
      this.shield(.035*this.factor(21))
    }
    if((e.elite||e.boss)&&this.has(24))this.reduce(-1,2.45*this.factor(24))
    if(!echo&&this.streak%5===0&&this.has(25))this.echo(25,g.player,.3,6.7,3.6)
  }
  private reduce(skip:number,n:number){
    const g=this.g
    for(const id of g.save.spellbook)if(id!==skip)g.cds[id]=Math.max(0,g.cds[id]-n)
  }
  tick(){
    const g=this.g,p=g.player
    if(!g.inCombat||!g.save.sky)return
    if(this.ready(5,6)){
      this.heal(.1*this.factor(5));this.echo(5,p,.33,4,1.82)
    }
    if(this.ready(31,8)){
      for(let k=0;k<8;k++)g.launch(p,k*TAU/8,14,3.3*this.factor(31),0xffdc8a,false,16,.73,1,true)
      p.mp=Math.min(g.stat.mp,p.mp+20)
    }
  }
  private spread(n:number,a:number,power:number,count:number){
    const g=this.g
    for(let i=0;i<count;i++)g.launch(g.player,a+(i-(count-1)/2)*.29,14,power*this.factor(n),relics[n].hue,false,17,.54,.89,true)
  }
  cast(id:number,to:Pos,a:number){
    const g=this.g,p=g.player
    if(!g.save.sky||id===7)return
    if(id===6){
      if(this.has(10))g.zone('void',p,4.7,2,.65*this.factor(10),relics[10].hue)
      if(this.has(22))this.echo(22,p,.26,5,2.5)
      // The solver may shorten a dash at a post, a wall or a map edge.
      if(this.has(28))this.echo(28,p,.25,4.8,3.2).tracking=true
      return
    }
    if(id===0){
      if(p.combo!==2)return
      if(this.has(0)||this.has(3)||this.has(26)){
        const targets=g.mobs.filter(e=>e.hp>0&&dist(e,p)<10).sort((u,v)=>dist(u,to)-dist(v,to))
        for(const n of [0,3]){
          if(!this.has(n))continue
          for(let k=0;k<(n===0?3:4);k++){
            const target=targets[k%targets.length]
            const echo=this.echo(n,target??along(to,k*2.4,1.6),.2+k*.137,1.44,1.05,target)
            if(n===0)echo.from={x:p.x,z:p.z}
          }
        }
        if(this.has(26)){
          let from:Pos=p
          for(const [i,target] of targets.slice(0,5).entries()){
            const echo=this.echo(26,target,.2+i*.137,1.8,1.51,target)
            echo.from={x:from.x,z:from.z}
            from=target
          }
        }
      }
      return
    }
    if(this.has(6))this.echo(6,to,.65,3.66,2.3)
    if(this.has(7))p.mp=Math.min(g.stat.mp,p.mp+Math.round(8*this.factor(7)))
    if(this.has(12))this.spread(12,a,2.2,3)
    if(this.has(14))this.echo(14,p,.14,5.5,1.1)
    if(this.has(15)||this.has(17)){
      const n=this.has(17)?17:15, targets=g.mobs.filter(t=>t.hp>0&&dist(t,p)<12)
      for(let i=0;i<(n===15?3:5);i++){
        const t=targets[(i+this.swing)%targets.length]
        this.echo(n,t??along(to,i*2.4,i?2.33:0),.43+i*.22,3,n===15?2.78:3.13,t)
      }
      this.swing++
    }
    if(isThunder(id)&&this.ready(19,5)){
      g.zone('drake',p,2.5,1.35,3.35*this.factor(19),relics[19].hue,{heading:a,struck:new Set(),from:{x:p.x,z:p.z}})
      g.notice('ride-dragon','sound')
    }
    if(id===16&&this.has(2)){
      for(let j=0;j<3;j++)g.zone('echo',along(p,a+j*TAU/3,1.84),3.11,1.1,2.16*this.factor(2),0x82caff,{art:2,delay:1.8+j*.17})
    }
    if(id===15&&this.has(20))g.zone('rain',to,5.68,3,.62*this.factor(20),0xffde88,{delay:4,beat:0})
    if(id===17&&this.has(27))for(let i=0;i<5;i++)this.echo(27,to,.44+.81*i,2.84,1.25)
    if(this.has(30))this.reduce(id,this.factor(30))
  }
  moveDragon(z:Game['zones'][number]){
    const g=this.g,k=1-z.life/z.duration
    Object.assign(z,along(along(z.from!,z.heading!,k*15),z.heading!+Math.PI/2,Math.sin(k*TAU)*1.7))
    for(const e of g.mobs)if(e.hp>0&&!z.struck!.has(e.uid)&&dist(z,e)<e.r+z.r){
      z.struck!.add(e.uid)
      g.hurt(e,z.power,z.hue,4.1,z,{echo:true,weight:1.2})
    }
  }
  detonate(z:Game['zones'][number]){
    const g=this.g,n=z.art!,ice=[4,18,29].includes(n),bolt=[2,13,26,27,28].includes(n)
    if(n===26&&z.from&&z.target){
      const e=z.target
      if(e.hp<=0)return
      g.fx('spark',z.from,z.hue,.82,{art:19,to:{x:e.x,z:e.z},height:.95})
      g.hurt(e,z.power,z.hue,0,z,{echo:true,weight:.96})
      g.notice('peal','sound')
      return
    }
    g.fx(ice?'ice':bolt?'bolt':'burst',z,z.hue,bolt?1.5:z.r)
    if(bolt)g.fx('spark',z,z.hue,z.r,{art:17,beat:4,weight:1})
    if(n===3||n===6)g.fx('cleave',z,z.hue,z.r,{angle:angle(g.player,z)})
    g.area(z,z.r,z.power,z.hue,n===28?7:0,e=>{
      if(ice)g.freeze(e,1.3)
      if(n===5||n===14)e.stun=Math.max(e.stun,e.elite||e.boss?.27:1.1*this.factor(n))
      if(n===22)g.player.mp=Math.min(g.stat.mp,g.player.mp+5)
    },{echo:true,weight:bolt?1.09:.54})
    if(bolt)g.notice('peal','sound')
  }
}
