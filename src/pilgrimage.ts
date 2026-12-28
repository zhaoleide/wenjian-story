import type { HeroSave } from './gear'
import {domains, domainAt, realms, heightLimit, realmOf, trials, widthLimit, zoneId} from './realms'
import { relics, originOf } from './treasures'
import { lands } from './land'
import {routeFor} from './passages'

export type Stop = [number,number,boolean]
export type Delve = {id:number;tier:number;room:number;leg:number;choice:number;seed:number}
export const sitesPerZone=15
export type Pilgrimage = {
  realm:number
  letters:number
  chapters:number[]
  decisions:number[]
  ending:number
  stops: (Stop|null)[]
  marks:number[]
  festivals:number[]
  // Progress in a dungeon advances only after the room reward is settled.
  run:Delve|null
  wins:number[]
  tokens:number[]
  archive:number[]
  shards:number
  aspects:number[]
  pet:number
  title:number
  // Paid-out demon waves persist even if the next wave fails.
  tide:number[]
  cool:[number,number,number][]
}
const zeros=(n:number)=>Array(n).fill(0) as number[]
export function newJourney():Pilgrimage {
  return {realm:0,letters:0,chapters:zeros(domains.length),decisions:zeros(domains.length),ending:0,stops:[null,null,null,null],
    marks:zeros(sitesPerZone*domains.length),festivals:zeros(lands.length),run:null,wins:zeros(4*trials.length),tokens:zeros(4*trials.length),archive:zeros(relics.length),
    shards:0,aspects:[0,0,0],pet:-1,title:-1,tide:[0,0,0],cool:[]}
}
export const journal=(s:HeroSave) => (s.sky??=newJourney())
export const clearedRealm=(sky:Pilgrimage|undefined,r:number)=>!!sky&&[0,1,2].every(i=>sky.chapters[zoneId(r,i)]===5)
// Use the persisted position, including the return point of a remote save
// selected on the title screen. Older v5 saves have no journey extension.
export function saveDestination(s: HeroSave) {
  const a = s.sky
  if (a?.run) {
    const { id, room } = a.run
    const d = trials[id]
    return d.name + ' ' + (room === d.rooms.length ? '已通关' : (room + 1) + '/' + d.rooms.length)
  }
  if (!a?.realm) return
  const stop = a.stops[a.realm - 1]
  const column = stop ? domainAt({ x: stop[0], z: stop[1] }) : 0
  return realms[a.realm].name + ' · ' + domains[zoneId(a.realm, column)].name
}

export function gateOpen(s:HeroSave,r:number){
  if(r===0)return true
  if(!s.ending)return false
  switch(r){
    case 1:return true
    case 2:return s.level>=35&&s.sky?.chapters[0]===5
    case 3:return s.level>=48&&clearedRealm(s.sky,1)
    case 4:return s.level>=73&&clearedRealm(s.sky,3)
    default:return false
  }
}
export function canRead(s:HeroSave,id:number){
  return Number.isInteger(id)&&!!domains[id]&&gateOpen(s,realmOf(id))&& (id%3===0||s.sky?.chapters[id-1]===5)
}
export function canChallenge(s:HeroSave,id:number,tier:number){
  const t=trials[id]
  return Number.isInteger(id)&&!!t&&gateOpen(s,t.realm)&&Number.isInteger(tier)&&tier>=0&&tier<=3&&
    (!tier || !!s.sky?.wins[id*4+tier-1])
}
const range=(n:number,hi=999999999,lo=0)=>Number.isSafeInteger(n)&&n<=hi&&n>=lo
const list=(v:number[],n:number,hi?:number)=>Array.isArray(v)&&v.length===n&&v.every(i=>range(i,hi))
export const packStride = 2048
export const packCount = 21*26
export function validJourney(s:HeroSave){
  const a=s.sky
  if(!a||s.v!==5||Object.keys(a).length!==Object.keys(newJourney()).length||
    !range(a.realm,4)|| !range(a.letters,1)|| !range(a.ending,3)||
    !list(a.chapters,domains.length,5)||!list(a.decisions,domains.length,2)||
    !list(a.marks,domains.length*sitesPerZone)|| !list(a.festivals,lands.length)||
    !list(a.wins,4*trials.length)||!list(a.tokens,a.wins.length)|| !list(a.archive,relics.length,4)||
    !range(a.shards)||!list(a.aspects,3,5)||!list(a.tide,3,6)||
    !range(a.pet,2,-1)||!range(a.title,trials.length-1,-1)||
    !Array.isArray(a.stops)||a.stops.length!==4||!Array.isArray(a.cool)||a.cool.length>domains.length*packCount) return false
  if(!gateOpen(s,a.realm) || (a.realm!==0 && !a.letters) || (a.letters && !s.ending))return false
  if(a.stops.some((p,i)=> p!==null && (!Array.isArray(p)||p.length!==3 || !gateOpen(s,i+1) ||
    !Number.isFinite(p[0])||!Number.isFinite(p[1])||Math.abs(p[0])>widthLimit||Math.abs(p[1])>heightLimit||typeof p[2]!=='boolean')))return false
  if(a.chapters.some((n,id)=> (n>0&&(!a.letters||!canRead(s,id))) ||(n===5)!==!!a.decisions[id]))return false
  if(a.tide.some(v=>v>0)&&!gateOpen(s,2))return false
  if(a.pet!==-1&&a.chapters[a.pet]!==5 || a.title!==-1&&!a.wins[a.title*4+3])return false
  if(a.wins.some((n,i)=>n<a.tokens[i] ||(n-a.tokens[i])%6!==0 ||(n>0&&!canChallenge(s,Math.floor(i/4),i%4))))return false
  if(a.archive.some((n,k)=>n&&!a.wins[originOf[k]*4+n-1]))return false
  if(a.ending && (!clearedRealm(a,4)||!a.wins[17*4]||(a.ending===3&&!clearedRealm(a,2))))return false
  const run=a.run
  if(run!==null){
    if(!run||Object.keys(run).length!==6||!canChallenge(s,run.id,run.tier))return false
    const t=trials[run.id]
    if(t.realm!==a.realm||!range(run.seed,0x7fffffff)||!range(run.room,t.rooms.length)||!range(run.choice,2)||
       (run.room<2&&run.choice)||((run.room>2||run.room===2&&run.leg>0)&&!run.choice)||
       !range(run.leg,run.room===t.rooms.length?0:routeFor(run.id,run.room,run.tier,run.seed).length-1)||(run.room===t.rooms.length&&!a.wins[run.id*4+run.tier]))return false
  }
  const ids=new Set<number>()
  for(const row of a.cool){
    if(!Array.isArray(row)||row.length!==3)return false
    const [id,bits,left]=row
    if(!range(id,domains.length*packStride-1)||id%packStride>=packCount||ids.has(id)||!range(bits,0x3fffffff,1)||!range(left,240,1))return false
    ids.add(id)
  }
  return true
}
