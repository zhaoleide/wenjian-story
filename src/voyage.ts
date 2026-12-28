import {clamp,dist,fmt,type Pos} from './common'
import {gateOpen,canChallenge,canRead,journal,type Pilgrimage} from './pilgrimage'
import {challengeLevel,domains,titles,flareOf,domainAt,dungeonGate,earthEvents,earthSite,heightLimit,realmOf,realms,trials,widthLimit,zoneId,type Arena} from './realms'
import {currentAt,spiritTide,finalCamp,markersByDomain,placesAbove,worldPoints,type Point} from './otherworld'
import {Encounter,type Mission} from './encounter'
import {CelestialHunt} from './celestialHunt'
import { keepInside,posts,radiusAt } from './arena'
import { lands } from './land'
import type {Game,Enemy,Strike} from './sim'
import { awardRoom,progressXp } from './rewards'
import { realmStory, readLetter, endingChoice, chapterTitle } from './chronicle'
import type {Marker} from './journey'
import { huntLevel } from './hunt'
import { packMovement,spawnFoe } from './foe'
import {routeFor,roomNames,section,tale} from './passages'

// Leave room for the courier and for the rider's mount at a waystation.
const arrival=(p:Pos)=>({x:p.x-1.85,z:p.z+1.24})
const copy=(p:Pos)=>({x:p.x,z:p.z})
const make=(p:Pos,id:string,label:string,action:string,prop:Marker['prop']='gate',priority:Marker['priority']='trial'):Marker=>({...copy(p),id,label,action,prop,priority})
export class Voyage{
  battle?:Encounter
  wait=false
  finished=false
  safeUntil=0
  wind=0
  boost=0
  rage=0
  next=0
  private combo=0
  private age=0
  private lastSave=0
  petCast?:Pos & {pet:number;at:number}
  private petTime=0
  private drain=0
  private loaded=-1
  private hunt:CelestialHunt
  private landmarks:Point[]=[]
  private shape:Arena='ring'
  private columns:Pos[]=[]
  private passage=-1
  private part=0
  private passageTime=0
  private stopName=''
  private treasury?:{zone:number;stake:number}
  constructor(public g:Game){
    this.hunt=new CelestialHunt(g)
  }
  get sky(){return this.g.save.sky}
  get realm(){return this.sky?.realm??0}
  get run(){return this.sky?.run??null}
  get d(){return this.run?trials[this.run.id]:undefined}
  get zone(){return this.realm?zoneId(this.realm,this.d?.zone??domainAt(this.g.player)):this.d?.zone??this.battle?.m.zone??this.g.wild.region}
  get domain(){return domains[this.zone]}
  get external(){return !!this.run||!!this.realm}
  get active(){return this.external||!!this.battle}
  get place(){
    return this.d?.name??(this.realm?this.domain.name:lands[this.zone].name)
  }
  get level(){
    return this.battle?.m.level??(this.run?challengeLevel(this.run.id,this.run.tier):this.realm?this.domain.start:1)
  }
  get mode(){
    return this.run?this.finished?'victory':this.wait?'rest':'dungeon':this.battle?.m.kind??(this.realm?'explore':'land')
  }
  get canLeave(){
    const g=this.g
    return !g.journey.scene&&!g.journey.newArt&&!g.journey.escort&&!g.journey.encounter&&!g.inCombat&&!this.battle&&!this.run&&g.mode==='ready'
  }
  get physical(){return this.shape}
  get obstacles(){return this.columns}
  get roomKey(){return this.passage}
  get legKey(){return this.part}
  get stop(){return this.stopName}
  get route(){return this.run?routeFor(this.run.id,this.roomKey,this.run.tier,this.run.seed):[]}
  get nextRoom(){return this.run&&!this.finished?section(this.run).name:''}
  get portal(){return {x:0,z:-radiusAt(this.physical,Math.PI)+1.28}}
  get localPoints(){return this.landmarks}
  get airborne(){return !!this.battle?.sea||this.realm===3&&this.g.wild.flying}
  get lift(){return this.airborne?3.93:0}
  // Markers remain on the physical terrain even when the combat plane rises.
  markerHeight(high=false){return (high?4.38:0)-this.lift}
  get shelter(){
    if(this.battle)return false
    if(this.run)return true
    if(this.g.wild.flying&&!this.airborne)return true
    return markersByDomain[this.zone].some(m=>dist(m,this.g.player)<(m.kind==='camp'?15:m.kind==='shrine'?5:0))
  }
  get canRide(){
    return !this.battle&&!this.run&&!this.g.wild.combat&&this.g.mode==='ready'&&!this.g.journey.scene&&!this.g.journey.newArt&&this.g.player.dash<=0
  }
  get windFactor(){
    if(this.wind>this.g.time)return 1.66
    return this.g.wild.flying&&this.realm===3&&currentAt(this.g.player)?1.68:1
  }
  get details(){
    return this.finished?'金匣已开 · 返回入口或继续挑战':this.wait?this.needsChoice?'岔路 · 选择前路':'前往'+this.nextRoom:
      this.battle?.direction??(this.g.inCombat?'肃清追兵 · '+this.g.mobs.filter(e=>e.away?.active).length+' 只':this.target?.action??'五界图 · 可自由探索')
  }
  get badge(){
    if(this.battle)return this.battle.tag
    return this.run?(this.wait?this.stopName+' · 已过':this.place):this.realm?chapterTitle(this.zone):this.place
  }
  get needsChoice(){return this.run?.room===2&&!this.run.choice}
  get goNext(){
    const t=this.treasury
    return t&&this.realm===2&&t.zone===this.zone&&dist(this.g.player,markersByDomain[t.zone][8])<=15?t.stake:0
  }
  get honor(){
    const id=this.sky?.title??-1
    if(id<0)return
    const d=trials[id]
    return {name:titles[id],hue:flareOf(d.realm,zoneId(d.realm,d.zone),id)}
  }
  wear(id:number){
    const a=this.sky
    if(!a||!Number.isInteger(id)||id< -1||id>=trials.length||id>=0&&!a.wins[id*4+3])return false
    a.title=id
    this.g.dirty=true
    return true
  }
  enhance(i:number){
    const a=this.sky
    if(!a||!Number.isInteger(i)||i<0||i>=a.aspects.length||this.g.inCombat||a.shards<3||a.aspects[i]>=5)return false
    a.aspects[i]++
    a.shards-=3
    this.g.dirty=true
    return true
  }
  get combatBonus(){return (1+this.rage*.012)*(1+(this.sky?.aspects[0]??0)*.054)}
  get reduction(){return 1-(this.sky?.aspects[1]??0)*.042}
  snapshot():Pilgrimage|undefined{
    const sky=this.sky
    if(!sky)return
    const a={...sky,stops:sky.stops.slice(),cool:this.hunt.snapshot()}
    if(this.realm&&!this.run){
      const p=this.g.mode==='fallen'?markersByDomain[this.zone][0]:this.battle?.m.origin??this.g.player
      a.stops[this.realm-1]=[p.x,p.z,!this.battle&&this.g.mode!=='fallen'&&this.g.wild.flying]
    }
    return a
  }
  private capture(){
    const g=this.g
    g.collect()
    if(!this.active)g.save.wild=g.wild.snapshot()
    if(this.sky)g.save.sky=this.snapshot()!
  }
  private reset(p:Pos,flying=false){
    const g=this.g
    g.journey.stop()
    g.collect()
    g.wild.reset()
    g.wild.flying=flying
    this.battle=undefined
    this.hunt.reset()
    this.wait=this.finished=false
    this.boost=this.wind=this.rage=this.combo=0
    this.petCast=undefined
    this.safeUntil=g.time+3.1
    this.treasury=undefined
    this.loaded=-1
    this.passage=-1
    this.part=0
    this.stopName=''
    g.clearHero(p)
    this.landmarks=this.realm?worldPoints(this.realm):[]
    this.clamp(g.player,.45)
  }
  // A realm remembers its own coordinates. Leaving the human map never feeds
  // dungeon coordinates into the legacy expedition serializer.
  restore(){
    const g=this.g,r=this.run
    if(!r&&!this.realm)return
    if(r){
      this.reset({x:0,z:5.6})
      if(r.room===this.d!.rooms.length){
        this.finished=true
        this.setRoom(r.room-1)
      }else if(this.needsChoice){
        this.wait=true
        this.setRoom(1,routeFor(r.id,1,r.tier,r.seed).length-1)
      }else this.startRoom()
    }else{
      const pos=this.sky!.stops[this.realm-1]
      const start=markersByDomain[zoneId(this.realm,0)][0]
      this.reset(pos?{x:pos[0],z:pos[1]}:arrival(start),!!pos?.[2])
      this.loaded=this.zone
      const camp=markersByDomain[this.zone][0]
      if(this.safePoint(camp)){
        if(dist(camp,g.player)<1.1)Object.assign(g.player,arrival(camp))
        this.sky!.marks[camp.id]=1
      }
      g.notice(this.place+' · '+this.domain.weather,'banner')
    }
    g.dirty=true
  }
  travel(realm:number){
    const g=this.g
    if(!gateOpen(g.save,realm)||realm===this.realm||!this.canLeave)return false
    if(!this.sky?.letters&&realm===1){
      readLetter(g,()=>{
        journal(g.save).letters=1
        this.travel(1)
      })
      return true
    }
    this.capture()
    const s=journal(g.save)
    s.realm=realm
    if(!realm)g.enter(g.index,g.save.cycle,true)
    else this.restore()
    return true
  }
  setRoom(n:number,leg=0){
    const r=this.run!
    this.passage=n
    this.part=leg
    const room=section({...r,room:n,leg})
    this.stopName=room.name
    this.shape=room.shape
    this.passageTime=this.g.time
    this.columns=posts(this.shape)
  }
  private startRoom(){
    const r=this.run!,g=this.g
    if(r.room>=this.d!.rooms.length||this.needsChoice||this.battle)return
    this.reset({x:0,z:5.37})
    this.setRoom(r.room,r.leg)
    this.begin({kind:'crypt',zone:this.zone,origin:{x:0,z:0},tier:r.tier,level:challengeLevel(r.id,r.tier),stake:0})
    if(r.choice===1)g.player.shield=Math.ceil(g.stat.life*.34)
  }
  // Entering from the atlas places the return point at the actual gate;
  // entering it on foot retains the exact position beside it.
  enter(id:number,tier:number){
    const g=this.g,d=trials[id]
    if(!canChallenge(g.save,id,tier)||!this.canLeave||this.realm!==d.realm)return false
    this.capture()
    const sky=journal(g.save),door=dungeonGate(id)
    const at=this.realm?g.player:g.wild.position,p=dist(at,door)<3?at:door
    if(!this.realm)g.save.wild.pos=[p.x,p.z,false]
    else sky.stops[this.realm-1]=[p.x,p.z,false]
    sky.run={id,tier,room:0,leg:0,choice:0,seed:Math.floor(g.random()*0x7fffffff)}
    this.startRoom()
    return true
  }
  private begin(m:Mission){
    const g=this.g
    g.journey.stop()
    g.wild.reset()
    g.wild.flying=false
    this.hunt.reset()
    this.battle=new Encounter(g,m)
    g.dirty=true
    this.battle.begin()
  }
  private choice(){
    const g=this.g,r=this.run!
    if(!this.needsChoice||g.journey.scene)return
    const thunder=r.id===2
    g.journey.show([[7,tale(r.id,true)],[7,thunder?'雷阵破了。石门后传来急促的叩击，另一端的金匣却正向裂隙中滑落。':'前方有两条路。一名同道被困阵中，远处的藏宝室却在坍塌。'],[11,thunder?'是听雷驿失踪的修士！只能先去一边，你来定。':'阵门只开一次。行舟，你往哪边走？']],undefined,n=>{
      r.choice=n
      if(n===2){
        const item=g.spawnItem(g.player,4,undefined,undefined,challengeLevel(r.id,r.tier))
        item.level=challengeLevel(r.id,r.tier)
        g.collect()
      }
      g.dirty=true
      this.startRoom()
    },[
      {text:thunder?'救下引雷修士':'救下被困的修士',note:'入场获得 34% 护盾'+(thunder?'，判官雷柱从三根减到一根':''),response:[[7,thunder?'他扯断锁链，把铜钉塞进你手中。判官若举锤，就往铜柱上打！':'修士解下护身符，系在你的剑穗上。多谢。此去请带上它。']]},
      {text:'抢救藏宝匣',note:'立刻获得一件同档天品，照常迎战首领',response:[[7,'剑尖挑开金锁。一张压在匣底的薄纸，被风卷入了黑暗。']]}
    ],this.place+' · 岔路')
  }
  proceed(){
    const g=this.g
    if(!this.run||this.battle||g.mode!=='ready'||g.journey.scene||g.journey.newArt)return false
    if(this.finished)return this.exit()
    if(this.needsChoice)this.choice()
    else this.startRoom()
    return true
  }
  exit(){
    const g=this.g
    if(!this.run&&!this.battle)return false
    g.collect()
    if(this.sky)this.sky.run=null
    if(!this.realm)g.enter(g.index,g.save.cycle,true)
    else {
      const saved=this.snapshot()
      if(saved&&!this.d&&this.battle?.m.kind!=='crypt'&&this.passage===-1)g.save.sky=saved
      this.restore()
    }
    g.notice('已离开 · 结算所得已保留')
    return true
  }
  retry(){
    if(this.g.mode!=='fallen')return false
    if(this.run){
      this.battle=undefined
      this.startRoom()
      return true
    }
    if(!this.realm)return this.exit()
    this.g.save.sky=this.snapshot()!
    this.restore()
    return true
  }

  private safePoint(site:Point){
    return !this.g.wild.flying&&dist(this.g.player,site)<(site.kind==='camp'?9:3.1)
  }
  get target():Marker|undefined{
    if(!this.realm||this.run||this.battle)return
    const a=this.sky!,base=zoneId(this.realm,0)
    let zone=base
    while(zone<base+3&&a.chapters[zone]===5)zone++
    if(zone===base+3){
      if(this.realm===4){
        if(!a.wins[68])return make(dungeonGate(17),'gate17','混沌之门','通关普通混沌之门')
        return make(finalCamp,'fate',finalCamp.name,a.ending?'重写五界结局':'决定五界的命运','person','main')
      }
      const advance=this.realm===1?3:this.realm===3?4:0
      if(advance&&!gateOpen(this.g.save,advance)){
        const id=advance===3?7:14
        const gap=(advance===3?48:73)-this.g.save.level
        return make(dungeonGate(id),'gate'+id,trials[id].name,
          '飞升'+realms[advance].name+'还差 '+gap+' 级 · '+trials[id].name+'或同级野外')
      }
      return make(markersByDomain[this.zone][0],'travel','五界图',this.realm===1?'开启仙界之旅':this.realm===3?'前往神界':'自由探索','person','main')
    }
    const point=markersByDomain[zone][[0,1,2,3,0][a.chapters[zone]]]
    const action=['与江小弦交谈','前往'+point.name,'查验'+point.name,'击败'+point.name,'回'+point.name+'交信'][a.chapters[zone]]
    return make(point,'site'+point.id,point.kind==='camp'?'江小弦':point.name,action,point.kind==='camp'?'person':point.kind==='memory'?'tablet':'gate','main')
  }
  get points(){
    const g=this.g
    const all:Marker[]=[]
    if(this.run||this.battle||!g.journey.ready)return all
    if(!this.realm&&g.journey.escort)return all
    const target=this.target
    if(target){
      if(target.prop==='person')target.face=11
      all.push(target)
    }
    for(const [i,d] of trials.entries())if(d.realm===this.realm){
      const at=this.realm?dungeonGate(i):g.wild.local(dungeonGate(i))
      if(target?.id!=='gate'+i&&dist(at,g.player)<30)all.push(make(at,'gate'+i,d.name,'挑战'+d.name))
    }
    if(!this.realm){
      const i=g.wild.region,p=g.wild.local(earthSite(i))
      if(dist(g.player,p)<30)all.push(make(p,'festival'+i,earthEvents[i][0],'发起奇遇','lamp','wish'))
      return all
    }
    for(const m of this.landmarks){
      const id='site'+m.id
      if(id===target?.id||m.kind==='camp'&&target&&dist(m,target)<1||dist(g.player,m)>25||m.kind==='den')continue
      if(this.sky!.marks[m.id]&&['cache','canopy'].includes(m.kind))continue
      const act={camp:'打开五界图',shrine:'点亮灵碑',cache:'开启宝匣',canopy:'御剑取宝',ward:'入阵',memory:'阅读旧事',lord:'挑战妖王',rift:this.realm===2?'开启百魔潮':'开启试道',den:''}[m.kind]
      const marker=make(m,id,m.name,act,m.kind==='memory'?'tablet':m.kind==='lord'||m.kind==='rift'?'gate':'lamp',m.kind==='cache'||m.kind==='canopy'?'wish':'echo')
      if(m.kind==='canopy'||m.kind==='cache')marker.treasure=true
      if(m.kind==='canopy')marker.high=true
      if(m.kind==='camp')marker.atlas=true
      all.push(marker)
    }
    return all
  }
  get nearby(){
    return this.points.filter(p=>dist(p,this.g.player)<=2.55).sort((a,b)=>dist(a,this.g.player)-dist(b,this.g.player))[0]
  }
  guide(p:Pos & {high?:boolean},name:string){
    const g=this.g
    if(!this.canLeave)return false
    const m=make(p,'field',name,'御剑前往','none','echo')
    if(p.high)m.high=true
    g.journey.guide(false,m)
    if(g.journey.guiding)g.journey.course=m
    return true
  }
  go(id:number){
    if(!this.canLeave||!this.realm)return false
    const p=placesAbove[id]
    if(!p||realmOf(p.zone)!==this.realm)return false
    if(['shrine','camp'].includes(p.kind)&&this.sky!.marks[p.id]){
      this.reset(arrival(p))
      this.g.notice('抵达 · '+p.name,'banner')
      return true
    }
    return this.guide(p.kind==='canopy'?{...p,high:true}:p,p.name)
  }
  festival(i:number){
    const g=this.g
    if(!this.canLeave||this.realm||!earthEvents[i])return false
    const c=g.wild.local(earthSite(i))
    if(dist(c,g.player)>3)return this.guide(c,earthEvents[i][0])
    this.capture()
    this.reset(c)
    this.begin({kind:'festival',zone:i,origin:c,level:huntLevel(i,g.save.cycle),tier:0,stake:0})
    return true
  }
  interact(site:Point){
    const g=this.g,a=this.sky
    if(!a||!this.canLeave||!site||realmOf(site.zone)!==this.realm||dist(site,g.player)>3.15)return false
    const n=site.zone,step=a.chapters[n],d=domains[n]
    const ready=canRead(g.save,n)
    g.journey.stop()
    if(site.kind==='canopy'){
      if(!g.wild.flying){g.notice('升空后再来取宝 · Shift');return false}
      if(!a.marks[site.id]){
        a.marks[site.id]=1
        this.treasure(site)
        progressXp(g,.44,d.end)
        g.dirty=true
        g.notice('云顶秘匣 · '+site.name,'banner')
      }
      return true
    }
    if(g.wild.flying)g.wild.land()
    if(site.kind==='camp'||site.kind==='memory'){
      if(!ready){
        g.notice('先完成上一域的故事，再来续灯')
        return false
      }
      if(site.id===finalCamp.id&&step===5)return endingChoice(g)
      return realmStory(g,site)
    }
    if(['shrine','cache'].includes(site.kind)){
      this.discover(site)
      return true
    }
    if(site.kind==='den')return false
    const kind=site.kind==='lord'?'lord':site.kind==='ward'?'story':this.realm===2?'tide':'trial'
    this.capture()
    this.reset({x:site.x,z:site.z+3})
    this.begin({kind,origin:copy(site),zone:n,tier:0,level:kind==='lord'?d.end:kind==='story'?d.start+2:d.start+4,stake:1})
    return true
  }
  private treasure(site: Point) {
    const g = this.g, domain = domains[site.zone], high = site.kind === 'canopy'
    const item = g.spawnItem(high ? g.player : site, 3, domain.set, high ? 2 : site.slot % 4, domain.start + (high ? 2 : 1))
    // Cap the final roll, including its random level bonus, before granting XP.
    item.level = Math.min(item.level, g.save.level, domain.end)
  }
  private discover(m:Point){
    const a=this.sky!,g=this.g
    if(a.marks[m.id])return
    a.marks[m.id]=1
    const chest=m.kind==='cache'
    if(chest)this.treasure(m)
    else{
      g.player.life=g.stat.life
      g.player.mp=g.stat.mp
      g.player.bottles=3
    }
    g.notice(m.name+(chest?' · 遗宝':' · 已点亮'),'banner')
    g.notice('level','sound')
    g.fx('level',m,domains[m.zone].light,1.7)
    progressXp(g,chest?.33:.12,domains[m.zone].end)
    g.dirty=true
  }
  more(){
    if(!this.goNext||!this.canLeave)return false
    const stake=this.goNext+1,n=this.zone,c=markersByDomain[n][8]
    this.treasury=undefined
    this.begin({kind:'tide',zone:n,level:Math.min(99,this.domain.start+4+stake),tier:Math.floor(stake/3),origin:copy(c),stake})
    return true
  }
  private finish(){
    const b=this.battle!,m=b.m,g=this.g
    const at=copy(g.player)
    this.battle=undefined
    g.wild.combat=false
    g.wild.flying=false
    g.wild.reset()
    g.boss=false
    g.dirty=true
    g.player.invul=3
    g.player.shield=0
    g.player.bottles=3
    this.safeUntil=g.time+4
    if(this.run){
      const r=this.run,d=this.d!
      this.passageTime=g.time
      if(r.leg<this.route.length-1){
        r.leg++
        this.wait=true
        const stones=Math.round((23+m.level)*(1+m.tier*.5))
        g.save.stones+=stones
        g.earnedStones+=stones
        g.spawnItem(at,2,undefined,undefined,m.level,3).level=m.level
        g.notice(this.stopName+' · 灵石 +'+stones,'pickup')
        g.fx('level',at,b.hue,1.72)
        if(r.room===0&&r.leg===1)g.notice(tale(r.id,false))
        g.notice('gate','sound')
        return
      }
      r.leg=0
      awardRoom(g,this.run,at)
      this.finished=this.run.room===d.rooms.length
      this.wait=!this.finished
      if(this.wait)g.notice(roomNames(r.id,r.seed)[r.room-1]+' · 已结算','banner')
      return
    }
    const sky=journal(g.save)
    if(m.kind==='festival'){
      sky.festivals[m.zone]++
      g.spawnItem(at,3,lands[m.zone].set,undefined,m.level,3)
      progressXp(g,.32,m.level)
      g.notice(earthEvents[m.zone][4],'banner')
      g.wild.afterTrial()
    }else{
      const d=domains[m.zone],stage=sky.chapters[m.zone]
      const boss=m.kind==='lord',site=markersByDomain[m.zone][boss?3:m.kind==='story'?1:8]
      const advancing=canRead(g.save,m.zone)&&((m.kind==='story'&&stage===1)||(boss&&stage===3))
      if(advancing)sky.chapters[m.zone]++
      const first=!sky.marks[site.id]
      sky.marks[site.id]++
      const attuned=m.kind==='tide'
      if(attuned){
        const k=m.zone%3
        sky.tide[k]=Math.max(sky.tide[k],m.stake)
        this.treasury=m.stake<6?{zone:m.zone,stake:m.stake}:undefined
        g.notice('魔潮 '+m.stake+' 阵已结算 · '+(this.treasury?'Y 加码或离开':'血月退去'),'banner')
      }else g.notice((first?'首破':'再破')+' · '+site.name,'banner')
      if(this.realm===4)sky.shards+=boss?4:1
      const top=boss||attuned
      const lv=attuned?Math.min(d.end,m.level+m.stake):m.level
      g.spawnItem(at,top?4:3,d.set,boss?0:undefined,lv).level=Math.min(99,lv)
      if(attuned||advancing)g.spawnItem(at,3,undefined,1,lv,3)
      if(attuned&&m.stake>=3)g.spawnItem(at,4,undefined,undefined,lv).level=lv
      progressXp(g,advancing?boss?1.64:1.48:attuned?1.14:boss?.78:.53,d.end)
    }
    g.notice('victory','sound')
    g.fx('level',at,0xffdd88,2.1)
  }
  clamp(p:Pos,r:number){
    if(this.run){keepInside(p,this.shape,r,this.columns);return}
    if(this.battle){
      const c=this.battle.center,l=dist(p,c)
      if(l>14-r){
        p.x=c.x+(p.x-c.x)*(14-r)/l
        p.z=c.z+(p.z-c.z)*(14-r)/l
      }
    }
    if(this.realm){
      p.x=clamp(p.x,-widthLimit+r,widthLimit-r)
      p.z=clamp(p.z,-heightLimit+r,heightLimit-r)
    }
  }
  summon(e:Enemy,at:Pos){
    const w=e.away!
    const spirit=spawnFoe(this.g,{...e.species,name:'余魄',shape:'wisp',tactic:'shoot',second:'swoop',size:.67,crest:'shard'},at,w.level,w.tier,'ghost',w.patrol,-1)
    spirit.away!.active=true
  }
  alert(e:Enemy){
    const g=this.g,w=e.away
    if(!w||w.active||this.shelter)return
    g.journey.stop()
    this.safeUntil=0
    for(const a of g.mobs)if(a.away?.patrol===w.patrol&&a.away){
      a.away.active=true
      a.cd=.39+g.random()*1.12
    }
    g.wild.combat=true
  }
  move(e:Enemy,dt:number){
    this.battle?.monsterTurn(e,dt)
    return packMovement(this.g,e,dt)
  }
  harm(e:Enemy,n:number,strike?:Strike){
    if(this.shelter||this.battle?.won)return 0
    this.alert(e)
    return this.battle?this.battle.incoming(e,n,strike):n
  }
  feast(e:Enemy){
    const g=this.g
    this.combo=this.age>=g.time?this.combo+1:1
    this.age=g.time+4
    this.rage=Math.min(35,this.combo)
    if(this.combo<=35&&this.combo%7===0)g.fx('pulse',e,0xff4f57,2)
  }
  slay(e:Enemy){
    if(this.battle){
      this.battle.slay(e)
      if(this.realm===2)this.feast(e)
    }else if(e.away?.patrol&&e.away.slot>=0)this.hunt.slay(e)
  }
  // Companions accompany open-world expeditions, including events. The
  // original campaign, drills and independent dungeons use their own teams.
  get companion(){
    return this.g.mode==='ready'&&!this.run?(this.sky?.pet??-1):-1
  }
  assist(){
    const g=this.g,p=g.player,pet=this.companion
    if(this.petCast&&(this.petCast.pet!==pet||g.time-this.petCast.at>.7))this.petCast=undefined
    if(pet<0||!g.wild.combat||g.wild.shelter||p.life<=0||this.petTime>g.time)return
    let aim:Pos=p
    if(pet===0){
      if(p.life>=g.stat.life)return
      p.life=Math.min(g.stat.life,p.life+Math.ceil(g.stat.life*.076))
      g.fx('heal',p,0x73ffad,1.2)
    }else{
      // Avoid drawing unengaged patrols into a fight by targeting them or
      // clipping them with the area attack. Use a fixed point even on a kill.
      const hostile=(e:Enemy)=>e.hp>0&&(e.away?.active||e.wild?.state==='chase')
      let nearest:Enemy|undefined,range=12
      for(const e of g.mobs)if(hostile(e)&&dist(e,p)<=range){
        nearest=e
        range=dist(e,p)
      }
      if(!nearest)return
      aim=copy(nearest)
      const ice=pet===1,hue=ice?0x6ecbff:0xdd83ff
      g.fx(ice?'ice':'burst',aim,hue,3.33)
      for(const e of g.mobs)if(hostile(e)&&dist(e,aim)<=3.33+e.r){
        if(ice&&!e.pillar)g.freeze(e,1.3)
        g.hurt(e,ice?1.3:3.7,hue,1,aim,{echo:true})
      }
    }
    this.petTime=g.time+5.4
    this.petCast={pet,at:g.time,...copy(aim)}
  }
  step(dt:number){
    const g=this.g,w=g.wild,p=g.player
    if(w.surge&&g.time-w.surge.started>2.4)w.surge=undefined
    if(this.rage&&g.time>this.age)this.rage=0
    if(this.battle){
      this.battle.step(dt)
      if(this.battle.won&&g.mode!=='fallen')this.finish()
    }else if(this.run&&this.wait&&p.move&&g.time>this.passageTime+.76&&dist(p,this.portal)<1.51){
      this.proceed()
    }else if(!this.run&&this.realm){
      if(this.loaded!==this.zone){
        this.loaded=this.zone
        g.notice(this.place+' · '+this.domain.start+' 级起','banner')
      }
      this.hunt.populate(p,this.realm)
      if(this.realm===3)for(const e of g.mobs)if(e.away)e.away.air=this.airborne
      if(w.combat&&!g.mobs.some(e=>e.hp>0&&e.away?.active)){
        w.combat=false
        g.shots=g.shots.filter(q=>!q.hostile)
        g.zones=g.zones.filter(q=>q.kind!=='hazard'&&q.kind!=='toxin')
        g.dirty=true
      }
      if(!w.combat)for(const m of markersByDomain[this.zone]){
        if(!['cache','camp','shrine'].includes(m.kind)||!this.safePoint(m))continue
        this.discover(m)
      }
      if(this.treasury&&!this.goNext)this.treasury=undefined
      if(g.time-this.lastSave>=2.5){g.dirty=true;this.lastSave=g.time}
    }
    if(!this.run&&this.realm===1&&this.zone===2&&spiritTide(g.time)&&g.time>=this.drain){
      this.drain=g.time+.65
      p.mp=Math.min(g.stat.mp,p.mp+7)
      g.fx('pulse',p,0xe392ff,1.72)
    }
  }
  state(){
    const g=this.g,p=g.player
    return {realm:this.realm,realmName:realms[this.realm].name,mode:this.mode,name:this.place,zone:this.zone,
      level:this.level,x:fmt(p.x),z:fmt(p.z),bounds:this.run?this.shape:[widthLimit,heightLimit],localOrigin:{x:0,z:0},
      flying:g.wild.flying,airCombat:this.airborne,combat:g.inCombat,shelter:this.shelter,wind:this.windFactor,
      attackBoost:this.rage,follow:this.target,near:this.nearby,mission:this.battle?.state(),dungeon:this.run,room:this.roomKey,
      leg:this.legKey,roomCount:this.route.length,stop:this.stopName,needsChoice:this.needsChoice,objective:this.details,pet:this.sky?.pet,progress:this.sky?.chapters,
      points:this.points,shards:this.sky?.shards,ending:this.sky?.ending,streak:this.goNext}
  }
}
