import type {Game} from './sim'
import { type Gear, gearName } from './gear'
import {threshold} from './data'
import { type Pos } from './common'
import { challengeLevel, difficulty, titles, trials } from './realms'
import { journal, type Delve } from './pilgrimage'
import { originOf, relics } from './treasures'

export function attune(g:Game,n:number,tier:number,p?:Pos) {
  const spec=relics[n],id=originOf[n],sky=journal(g.save),lv=challengeLevel(id,tier)
  const item:Gear=p?g.spawnItem(p,4,spec.set,spec.slot,lv):{
    uid:g.save.next++,set:spec.set,slot:spec.slot,level:lv,quality:4,roll:20,plus:0,affix:0,lock:true
  }
  // Relic power is separate from the native affix. Transferring the magic
  // never moves the forge roll, quality, level or dungeon difficulty.
  item.relic=n
  item.depth=tier
  item.level=lv
  item.roll=Math.max(14+2*tier,item.roll)
  item.affix=[0,1,3,2][spec.slot]
  item.lock=true
  if(!p)g.save.stash.unshift(item)
  const unlock=sky.archive[n]===0
  sky.archive[n]=Math.max(sky.archive[n],tier+1)
  g.notice((unlock?'神通入卷 · ':'专属 · ')+gearName(item)+'　'+spec.art,'pickup','#ffe0a4')
  g.dirty=true
  return item
}
export function redeem(g:Game,n:number,tier:number){
  const k=originOf[n]*4+tier,a=g.save.sky
  if(!Number.isInteger(n)||!Number.isInteger(tier)||tier<0||tier>3||!a||!(a.tokens[k]>=6)||g.inCombat)return
  a.tokens[k]-=6
  return attune(g,n,tier)
}
export function progressXp(g:Game,levels:number,source:number) {
  const s=g.save
  if(s.level>=99)return
  const gap=Math.max(0,s.level-source-2)
  let exp=0
  levels/=1+gap*.65
  for(let i=0;i<levels && i+s.level<99;i++)exp+=threshold(s.level+i)*Math.min(1,levels-i)
  g.gain(Math.round(exp))
}
export function awardRoom(g:Game,run:Delve,at:Pos){
  const sky=journal(g.save),d=trials[run.id],k=run.id*4+run.tier,lv=challengeLevel(run.id,run.tier)
  const first=!sky.wins[k]
  const final=++run.room===d.rooms.length
  const stones=Math.round((75+lv*5)*(final?2:1)*(1+run.tier*.4))
  g.save.stones+=stones
  g.earnedStones+=stones
  g.spawnItem(at,final?4:3,relics[d.powers[0]].set,undefined,lv,final?4:3).level=lv
  progressXp(g,(run.id<5?.13:.34)*(final?(first?4:2):1),lv)
  if(run.room===2&&run.choice===0)g.notice('岔路已开 · 救人或寻宝')
  if(!final){
    g.notice('已点亮下一层的灯 · 灵石 +'+stones,'pickup','#98ffce')
    return
  }
  sky.wins[k]++
  sky.tokens[k]++
  let named:number|undefined
  if(first) named=d.powers[0]
  else if(g.random()<.24+.12*run.tier)named=d.powers[Math.floor(g.random()*d.powers.length)]
  if(named!==undefined)attune(g,named,run.tier,at)
  if(run.tier===3 && first){
    sky.title=run.id
    g.notice('获称号「'+titles[run.id]+'」与坐骑灵焰','pickup','#ffbe7c')
  }
  if(d.realm===4)sky.shards+=3+run.tier
  g.notice(d.name+' · '+difficulty[run.tier]+' 凭证 '+sky.tokens[k]+' 枚','pickup','#ffdaa1')
  g.notice((first?'首通 · ':'通关 · ')+d.name,'banner')
  g.fx('bolt',at,0xffdb58,3.2,{art:22,beat:8})
  g.fx('level',at,0xffc455,3.4)
  g.notice('judgement','sound')
  g.notice('victory','sound')
}
