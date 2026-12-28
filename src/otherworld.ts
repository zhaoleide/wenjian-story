import { clamp, dist, type Pos } from './common'
import { hash } from './land'
import { anchorOf, breadth, domains, domainAt, heightLimit, realmOf, widthLimit, zoneId } from './realms'
import { packStride, sitesPerZone } from './pilgrimage'
export type Point= Pos & {id:number;zone:number;slot:number;name:string;kind:'camp'|'ward'|'memory'|'lord'|'shrine'|'cache'|'den'|'rift'|'canopy'}
export type Nest=Pos&{id:number;zone:number;count:number;level:number;den?:Point}
const titles=[
  ['断根谷','泉眼的刻痕','树顶遗巢','叶脉','流萤'],
  ['倒影殿','水下碑文','莲华洲','霜镜','月痕'],
  ['地心涌泉','萤石回音','悬菌台','磷晶','荧孢'],
  ['饮血坛','朱砂手印','半月桥','赤旗','泣血'],
  ['千骨祭场','骸上刻名','龙脊台','肋山','空骨'],
  ['三锁宫门','禁宫密旨','黑龙楼','鬼焰','天魔'],
  ['护仙玉坛','空白敕书','琉璃台','鹤影','清虚'],
  ['天剑阵眼','碎剑遗言','御风崖','惊鸿','悬剑'],
  ['九重劫眼','雷狱残简','浮雷塔','奔霆','云霄'],
  ['北斗星盘','星河倒流','月相台','星河','苍穹'],
  ['断链神坛','伐神石刻','神像肩头','金砂','残阳'],
  ['永夜裂隙','最后的钟声','碎界浮岛','太初','无相'],
]
export const markersByDomain=domains.map((d,id)=>{
  const a=anchorOf(id),[ward,memory,high,t1,t2]=titles[id]
  const list:Point[]=[]
  const sign=id%2?-1:1
  function mark(kind:Point['kind'],name:string,x:number,z:number){
    const slot=list.length
    list.push({x:a.x+sign*x,z,kind,name,slot,id:id*sitesPerZone+slot,zone:id})
  }
  mark('camp',d.town,0,0)
  mark('ward',ward,72,-54)
  mark('memory',memory,-117,92)
  mark('lord',d.boss,43,-213)
  mark('canopy',high,-158,-146)
  mark('shrine',t1+'碑',158,87)
  mark('shrine',t2+'碑',-125,226)
  mark('shrine',t1+'关',185,-176)
  mark('rift',realmOf(id)===2?'百魔潮口':t2+'试道场',46,121)
  mark('den',t1+'前哨',-49,-38)
  mark('den',t1+'营',122,39)
  mark('den',t2+'寨',-186,142)
  mark('cache',t1+'宝匣',118,238)
  mark('cache',t2+'遗宝',-72,-246)
  mark('cache',d.town+'旧藏',199,-72)
  return list
})
export const finalCamp = markersByDomain[zoneId(4, 2)][0]
export const worldPoints=(realm:number)=>markersByDomain.slice(zoneId(realm,0),zoneId(realm,0)+3).flat()
export const placesAbove=markersByDomain.flat()
const nests = new Map<number,Nest>()
export const cellWidth = breadth/21
export const cellHeight = heightLimit*2/26
export const denAt = (site:Point) => nests.get(site.zone*packStride+Math.floor((site.x-anchorOf(site.zone).x+breadth/2)/cellWidth)+21*Math.floor((site.z+heightLimit)/cellHeight))
for(const [zone,d] of domains.entries()){
  const a=anchorOf(zone)
  for(let j=0;j<26;j++)for(let i=0;i<21;i++){
    const id=zone*packStride+j*21+i
    const mid={x:a.x-breadth/2+cellWidth*(i+.5),z:-heightLimit+cellHeight*(j+.5)}
    const den=markersByDomain[zone].find(m=>m.kind==='den' && Math.abs(mid.x-m.x)<cellWidth*.5&&Math.abs(mid.z-m.z)<cellHeight*.5)
    const p=den??{x:mid.x+7*(hash(id,23)-.5),z:mid.z+7*(hash(id,54)-.5)}
    if(!den&& (markersByDomain[zone].some(o=>dist(o,p)<(o.kind==='camp'?21:o.kind==='shrine'?11:o.kind==='cache'?6:19))||
      (Math.abs(p.x-a.x)<37&&Math.abs(p.z-14)<12)))continue
    const factor=clamp((Math.abs(p.x-a.x)+Math.abs(p.z)-35)/418)
    const level=clamp(Math.floor(d.start+(d.end-d.start)*(den?.54+.13*(den.slot-9):factor)),d.start,d.end)
    nests.set(id,{x:p.x,z:p.z,id,zone,count:den?30:18+Math.floor(7*hash(id,17)),level,den})
  }
}
export function nearbyNests(realm:number,p:Pos,r:number){
  const list:Nest[]=[]
  for(let z=Math.max(0,Math.floor((p.z-r+heightLimit)/cellHeight));z<=Math.min(25,Math.floor((p.z+r+heightLimit)/cellHeight));z++){
    for(let x=Math.max(0,Math.floor((p.x-r+widthLimit)/cellWidth));x<=Math.min(62,Math.floor((p.x+r+widthLimit)/cellWidth));x++){
      const id=zoneId(realm,Math.floor(x/21))*packStride+z*21+x%21
      const a=nests.get(id)
      if(a&&dist(a,p)<=r+10)list.push(a)
    }
  }
  return list
}
export const nestById=(id:number)=>nests.get(id)
export const magmaZ = (x: number) => -3.4 + Math.sin(x * 0.52) * 0.69
export const spiritTide=(time:number)=>Math.floor(time/17)%2===1
export const weatherAt=(t:number,i:number)=>Math.floor((t+i*37)/54)%3
export const currents=[
  {width:5.8,curve:(x:number)=>19*Math.sin(x*.034)},
  {width:5,curve:(z:number)=>31*Math.sin(z*.022)},
]
export function currentAt(p:Pos){
  const x=p.x-anchorOf(domainAt(p)).x
  return Math.abs(p.z-currents[0].curve(x))<currents[0].width||Math.abs(x-currents[1].curve(p.z))<currents[1].width
}
export function otherHeight(x:number,z:number){
  const e=2.4*Math.sin(x*.034)*Math.cos(z*.037)+1.45*Math.cos(z*.064+x*.024)+.66*Math.sin(x*.13+z*.06)
  return e*clamp((Math.hypot(x-anchorOf(domainAt({x,z})).x,z)-14)/46)
}
