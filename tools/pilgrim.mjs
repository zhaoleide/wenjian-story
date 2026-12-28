import assert from 'node:assert/strict'
import { Game,newSave, idle, learned, parseProgress, journal,trials } from './logic.mjs'

export const pause=(g,choice=0)=>{
  for(let i=0;i<60&&(g.journey.newArt||g.journey.scene);i++){
    if(g.journey.newArt)g.journey.dismissArt()
    else g.journey.advance(g.journey.asking?choice:-1,true)
  }
  assert(!g.journey.scene)
}
export const snapshot=g=>{
  const s=g.snapshot(),verified=parseProgress(JSON.stringify(s))
  assert(verified,'invalid snapshot '+JSON.stringify({level:s.level,run:s.sky?.run,realm:s.sky?.realm,chapters:s.sky?.chapters,stops:s.sky?.stops}))
  return verified
}
export function equipped(level=12,plus=0,quality=3,end=level>=26?1:0,full=false){
  const s=newSave()
  if(end){
    s.stage=7
    s.clears.fill(1)
    s.ending=end
    if(end===3)s.wishes.fill(2)
    s.choices[0]=s.choices[3]=s.choices[6]=2
  }
  s.level=level
  const order=[16,17,19,21,22,2,18,1,4,8]
  s.spellbook=order.filter(n=>learned(level).includes(n)).slice(0,5)
  let points=level-1
  for(const id of s.spellbook){
    s.talents[id]=Math.min(5,points)
    points-=s.talents[id]
  }
  s.mount={id:level>=3?2:0,riding:true}
  s.items=[0,1,2,3].map(i=>({slot:i,set:full?4:i,uid:s.next++,plus,quality,level,lock:false,affix:i,roll:10}))
  s.stones=5000
  return s
}
export function advanced(s=equipped(99,10,4,3,true)){
  const a=journal(s)
  a.letters=1
  a.chapters.fill(5)
  a.decisions.fill(1)
  return s
}
export function setup(id,seed=46,tier=0,level=trials[id].lv,plus=[0,4,7,10][tier],quality=tier?4:3){
  const s=equipped(level,plus,quality,trials[id].realm?1:0,tier>0)
  if(trials[id].realm)advanced(s)
  const a=journal(s)
  if(trials[id].realm<4&&level<73)for(let i=9;i<12;i++)a.chapters[i]=a.decisions[i]=0
  if(trials[id].realm<3&&level<48)for(let i=6;i<9;i++)a.chapters[i]=a.decisions[i]=0
  if(trials[id].realm<2&&level<35)for(let i=3;i<6;i++)a.chapters[i]=a.decisions[i]=0
  for(let j=0;j<tier;j++)a.wins[id*4+j]=a.tokens[id*4+j]=1
  a.realm=trials[id].realm
  const g=new Game(s,seed)
  assert(g.voyage.enter(id,tier),'enter '+id)
  snapshot(g)
  return g
}
const distance=(p,q)=>Math.hypot(p.x-q.x,p.z-q.z)
export function tactic(g,i,style='auto'){
  const p=g.player,b=g.voyage.battle,foes=g.mobs.filter(e=>e.hp>0)
  const input=idle()
  const priority=foes.filter(a=>a.guardian).sort((a,b)=>distance(a,p)-distance(b,p))[0]
  const target=priority??g.bossAlive??g.target(null,45)
  const spots=b?.objects.filter(o=>!o.used&&['rune','soul','lamp','ferry','tomb','wind','safe','well'].includes(o.kind))??[]
  const aim=spots[0]??target
  input.attack=!!target
  input.aim=target??null
  if(aim&&style!=='still'){
    const d=distance(p,aim)
    if(d>(aim===target?2.1:.37)){
      input.dx=(aim.x-p.x)/d
      input.dz=(aim.z-p.z)/d
    }else if(!spots.length&&d>0){
      input.dx=.46*(aim.z-p.z)/d
      input.dz=.46*(p.x-aim.x)/d
    }
  }
  if(style==='auto'&&target){
    if(p.life<g.stat.life*.48&&g.cds[7]<=0)g.cast(7,input)
    const danger=g.zones.some(z=>z.kind==='hazard'&&z.life<.255&&distance(p,z)<z.r+.15)||foes.some(e=>e.cast&&e.cast.t<.22&&distance(e,p)<4)
    if(danger&&g.cds[6]<=0&&p.dash<=0){
      const a=i*.37
      g.cast(6,{...input,dx:Math.sin(a),dz:Math.cos(a)})
    }
    if(i%14===0&&!priority?.away?.role?.startsWith('rod')&&distance(p,target)<11.5){
      for(const id of g.save.spellbook){
        if(id===16&&distance(p,target)>6.1)continue
        if(g.cast(id,input,true))break
      }
    }
  }
  g.step(1/60,input)
  g.events=[]
  g.notices=[]
}
export function play(g,seconds=520,choice=0,style='auto',check=()=>{},atRest=()=>{}){
  let phase=-1,min=1
  for(let i=0;i<seconds*60;i++){
    if(g.mode==='fallen'||g.voyage.finished||!g.voyage.active)break
    if(g.journey.scene||g.journey.newArt){pause(g,choice);continue}
    if(!g.voyage.battle){
      if(!g.voyage.wait)break
      snapshot(g)
      atRest(g)
      if(!g.voyage.proceed())throw Error('cannot proceed')
      continue
    }
    const k=[g.voyage.run?.room,g.voyage.run?.leg,g.voyage.battle.phase,g.voyage.battle.wave].join()
    if(k!==phase){check(g);snapshot(g);phase=k}
    tactic(g,i,style)
    min=Math.min(min,g.player.life/g.stat.life)
  }
  snapshot(g)
  return {time:+g.time.toFixed(2),power:g.stat.power,lv:g.save.level,min:+min.toFixed(2),mode:g.mode,result:g.voyage.mode,kills:g.kills,live:g.mobs.length,room:g.voyage.run?.room,step:g.voyage.details}
}
