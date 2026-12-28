import type {Game} from './sim'
import {clamp, reduced} from './common'
import {lands,hash} from './land'
import {weatherAt} from './otherworld'
import type {Brush} from './paint'
import type {V} from './geometry'

const flecks=Array.from({length:148},(_,i)=>({
  x:hash(i,71),z:hash(i,35),y:hash(i,33),k:hash(i,611),speed:.67+hash(i,20)*.54
}))
// Local weather wraps in world space. Three levels of wind and precipitation
// vary over time. The important cast markers stay on their own render pass.
export function weather(g:Game,f:Brush,base:Brush,clock:number){
  if(reduced||g.voyage.run||g.journey.scene)return
  const v=g.voyage,high=v.realm>0
  const i=high?v.zone:g.wild.region,p=g.player
  const dusk=v.battle?2:weatherAt(g.time,i),c=high?v.domain.light:lands[i].air
  const snow=!high&&i===2,rain=high?i===3||i===8:i===8,ash=high?i===4||i===5:i===3,
    flower=!high&&[0,1,5].includes(i),mist=high?i===1||i===6||i===7:i===4||i===1||i===7,
    meteor=high&&(i===9||i===11)
  const fall=rain?-2.81:snow?-.44:flower?-.25:ash?.58:meteor?-.8:.18
  const n=(g.inCombat?.66:1)*(rain||snow?74+dusk*37:high||flower?57+dusk*25:28+dusk*11)
  const wrap=(u:number,center:number,span:number)=>u+Math.round((center-u)/span)*span
  for(let j=0;j<n;j++){
    const q=flecks[j],t=clock*q.speed
    const h=(q.y+fall*t%1+1)%1
    const x=wrap(q.x*38+t*(rain?2.9:meteor?9.2:1.03),p.x,38)
    const z=wrap(q.z*32+t*.22,p.z-2.5,32)
    const d=Math.hypot(p.x-x,p.z-z)
    if(d>22||d<1.62)continue
    const fade=clamp((20-d)*.18)*clamp((d-2)*.17+.33)*clamp(4*h)*clamp(6-6*h)
    if(mist&&j%6===0){
      base.glow([x,.54+q.y*1.54,z],8.83,0xe2efff,.165*fade,true,.43)
      continue
    }
    const pt:V=[x+(rain||meteor?0:.48*Math.cos(t*1.73+q.z*4)),h*8.73,z]
    if(rain||meteor){
      const k=(meteor?.34:.53)*q.speed
      f.line(pt,[pt[0]-(meteor?1.44:.124),pt[1]+k,z+.16],meteor?.039:.02,c,fade*(meteor?.84:.42),0)
      if(meteor)f.glow(pt,.29,c,fade)
    }else if(flower){
      const a=clock*2.8+q.x*41,r=.061+q.k*.07
      const tint=i===0?(q.k<.5?0xe7561b:0xffad33):i===1?0xa9db6e:0xffb5d0
      base.tri(pt,[pt[0]+r,pt[1]+Math.cos(a)*r,z+.7*r],[pt[0]+r*Math.sin(a),pt[1]+r,z-r*.6],tint,.92*fade)
    }else{
      f.glow(pt,(snow?.157:.141)+q.k*.115,snow?0xf2fcff:c,fade*(ash?.77:1.2))
      if(ash)f.line(pt,[pt[0]-.031,pt[1]-.286,z],.047,c,fade*.86,0)
    }
  }
}
