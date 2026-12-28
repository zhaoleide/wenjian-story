import { dist, TAU,type Pos } from './common'
import {radiusAt} from './arena'
import {currentAt,otherHeight} from './otherworld'
import {zoneId,domainAt,domains,dungeonGate,trials} from './realms'
import type {Game} from './sim'

export function radar(canvas:HTMLCanvasElement,g:Game,half:number){
  const v=g.voyage,p=g.player,w=canvas.width,ctx=canvas.getContext('2d')!
  ctx.save()
  ctx.fillStyle='#111a2d'
  ctx.fillRect(0,0,w,w)
  const unit=w/(2*half)
  ctx.translate(w/2-p.x*unit,w/2-p.z*unit)
  ctx.scale(unit,unit)
  const circle=(p:Pos,r:number,color:string,fill=true)=>{
    ctx.fillStyle=ctx.strokeStyle=color
    ctx.beginPath()
    ctx.arc(p.x,p.z,r,0,TAU)
    if(fill)ctx.fill()
    else ctx.stroke()
  }
  if(v.run){
    ctx.fillStyle='#234158'
    ctx.strokeStyle='#e6bc74'
    ctx.lineWidth=.38
    ctx.beginPath()
    for(let i=0;i<=96;i++){
      const a=TAU*i/96,r=radiusAt(v.physical,a)
      ctx.lineTo(r*Math.sin(a),r*Math.cos(a))
    }
    ctx.closePath()
    ctx.fill()
    ctx.stroke()
    for(const pos of v.obstacles)circle(pos,.77,'#ced7d9')
    ctx.lineWidth=.19
    circle({x:0,z:0},4.5,'#71868d',false)
  }else{
    const step=4
    for(let i=-Math.ceil(half/step);i<=Math.ceil(half/step);i++)for(let j=-Math.ceil(half/step);j<=Math.ceil(half/step);j++){
      const x=step*(Math.floor(p.x/step)+i),z=step*(Math.floor(p.z/step)+j)
      if(x< -768||x>=768||z< -320||z>=320)continue
      const loc={x,z},d=domains[zoneId(v.realm,domainAt(loc))],h=otherHeight(x,z)
      ctx.fillStyle='#'+(h>0?d.edge:d.color).toString(16).padStart(6,'0')
      ctx.fillRect(x,z,step+.1,step+.1)
      if(v.realm===3&&currentAt(loc)){ctx.fillStyle='#e0fffb38';ctx.fillRect(x,z,step,step)}
    }
    for(const o of v.localPoints)if(dist(p,o)<half){
      const seen=v.sky!.marks[o.id]
      if(seen&&(o.kind==='canopy'||o.kind==='cache'))continue
      const c=['camp','shrine'].includes(o.kind)?(seen?'#44f8dc':'#befaff'):['lord','den','rift'].includes(o.kind)?'#ff6d3e':'#ffcf6f'
      circle(o,1.88,c)
    }
    trials.forEach((a,i)=>{if(a.realm===v.realm)circle(dungeonGate(i),2.1,'#c490ff')})
    if(v.battle){ctx.lineWidth=.76;circle(v.battle.center,14,'#ffebbc',false)}
  }
  if(v.battle)for(const o of v.battle.objects){
    if(!o.used||o.kind==='safe'||o.kind==='well')circle(o,o.r,o.kind==='safe'?'#ffde6d':'#65f5da')
  }
  ctx.restore()
}
