import { along, angle, dist, TAU, type Pos } from './common'
import { creatures, sovereign } from './bestiary'
import { domains, earthEvents, realmOf, towerRule, trials, type TrialRule } from './realms'
import { type Role, spawnFoe } from './foe'
import { mobs, type Species } from './data'
import type { Game, Enemy, Tell, Strike, Zone } from './sim'
import { lands } from './land'
import {section} from './passages'

export type EncounterKind='crypt'|'festival'|'story'|'lord'|'trial'|'tide'
export type FieldSpot=Pos&{kind:'well'|'sun'|'soul'|'ferry'|'wind'|'safe'|'tomb'|'rift'|'crack'|'lamp'|'rune';r:number;left:number;used:boolean}
export type Mission= {kind:EncounterKind;zone:number;level:number;origin:Pos;tier:number;stake:number}
const provinceRules:TrialRule[]=['root','mirror','soul','blood','bone','king','duel','swords','chase','orbit','armor','chaos']
const earthRules:TrialRule[]=['fox','root','wyrm','storm','soul','mirror','swords','chase','rod']
const copy=(p:Pos)=>({x:p.x,z:p.z})
const palette:Partial<Record<Role,string>>={rod:'引雷铜柱',ward:'阵眼',vine:'寄生根须',part:'护心神甲',statue:'封印'}
const formations:Record<TrialRule,Tell['pattern'][]>={
  fox:['swoop','nova','barrage','pounce'],
  tomb:['toxin','beam','deluge','slam'],
  rod:['cleave','barrage','slam','beam'],
  swords:['beam','swoop','cleave','barrage'],
  wyrm:['beam','deluge','pounce','nova'],
  root:['toxin','slam','barrage','cleave'],
  mirror:['beam','nova','swoop','shoot'],
  soul:['pounce','cleave','slam','deluge'],
  blood:['swoop','cleave','toxin','nova'],
  bone:['slam','deluge','beam','pounce'],
  tower:['barrage','beam','deluge','swoop'],
  king:['cleave','beam','pounce','slam'],
  chase:['swoop','barrage','swoop','beam'],
  storm:['nova','slam','barrage','deluge'],
  duel:['cleave','pounce','cleave','nova'],
  orbit:['barrage','slam','nova','barrage'],
  armor:['slam','cleave','beam','pounce'],
  chaos:['barrage','beam','swoop','deluge','slam','nova'],
}
export class Encounter {
  readonly run
  readonly d
  readonly stop
  readonly rule:TrialRule
  readonly bossRoom:boolean
  readonly realm:number
  readonly pool:Species[]
  readonly hue:number
  readonly waves:number
  readonly c:Pos
  wave=0
  kills=0
  phase=0
  won=false
  objects:FieldSpot[]=[]
  private pulse=2.12
  private action=0
  private left=0
  private gap=0
  private phaseLock=0
  private arrival=0
  private count=0
  private lastHeal=0
  private penalty=0
  private lit=0
  private stones=0
  get task(){return this.stop?.task}
  get home(){return this.m.kind==='festival'}
  get guided(){return this.m.kind==='story'||this.home}
  get sea(){return this.rule==='chase'||(this.m.zone===7 && this.m.kind==='story')}
  get chief(){return this.g.bossAlive}
  get shield(){
    return this.g.mobs.some(e=>e.hp>0&&e.guardian && ['rod','ward','part','statue'].includes(e.away!.role))
  }
  get impactIn(){return Math.max(this.penalty,0)}
  get center(){return this.c}
  get tag(){
    if(this.stop)return this.stop.name
    if(this.home)return earthEvents[this.m.zone][0]
    if(this.m.kind==='tide')return '百魔潮 · 第 '+this.m.stake+' 阵'
    if(this.bossRoom)return domains[this.m.zone].boss
    return domains[this.m.zone].name+' · '+(this.guided?'续灯':'试道')
  }
  constructor(public g:Game,public m:Mission){
    this.c=copy(m.origin)
    this.run=g.save.sky?.run??undefined
    this.d=this.run&&trials[this.run.id]
    this.stop=this.run&&section(this.run)
    this.bossRoom=this.run?this.task==='chief'||this.run.room===this.d!.rooms.length-1:m.kind==='lord'
    this.realm=this.d?.realm??(this.home?0:realmOf(m.zone))
    this.pool=creatures(this.realm,this.d?.zone??(this.home?m.zone:m.zone%3))
    this.hue=this.realm?domains[m.zone].light:lands[m.zone].air
    const rule=this.d?.rule??(this.home?earthRules:provinceRules)[m.zone]
    this.rule=this.run&&rule==='tower'&&!this.bossRoom?towerRule(this.run.seed,this.run.room):
      this.run&&rule==='chaos'&&!this.bossRoom?(['fox','root','duel','orbit'] as TrialRule[])[this.run.room]:rule
    this.waves=this.bossRoom?1:this.task==='siege'||this.task==='hunt'?4:this.task==='guard'||this.task==='unlock'||this.task==='wisp'?3:m.kind==='tide'?5:this.rule==='rod'&&this.run?.room===0?2:this.rule==='duel'?4:
      this.run?3+(this.run.room===1?1:0):this.guided?2:3
  }
  private spot(kind:FieldSpot['kind'],p:Pos,r=1.8,left=1){
    this.objects.push({kind,...copy(p),r,left,used:false})
  }
  private spawn(spec:Species,p:Pos,role:Role){
    if(this.task==='hunt'&&role==='captain')spec={...spec,size:spec.size*1.2}
    const e=spawnFoe(this.g,spec,p,this.m.level,this.m.tier,role)
    if(this.sea)e.away!.air=true
    if(this.run){
      if(role==='king'){
        const novice=this.m.level<20||this.rule==='tomb'
        e.hp=e.max=Math.round(e.max*(this.task==='chief'?1.21:2.34))
        if(novice)e.away!.power*=.87
      }
      if(role==='captain'||role==='feeder'||role==='rider')e.hp=e.max=Math.round(e.max*(this.task==='hunt'?3.14:1.59))
    }
    if(this.m.kind==='tide'){
      e.hp=e.max=Math.round(e.max*(1+.27*(this.m.stake-1)))
      e.away!.power*=1+.19*(this.m.stake-1)
    }
    return e
  }
  private device(role:Role,n:number,names?:string[],radius=5.7,center=this.c){
    for(let k=0;k<n;k++){
      const a=(k+.5)*TAU/n+(n===1?Math.PI:0),at=along(center,a,radius)
      const name=names?.[k]??palette[role]!
      const spec:Species={...mobs[1],name,shape:role==='part'?'golem':'wisp',crest:role==='vine'?'blossom':role==='part'?'idol':role==='rod'?'cage':'shard',color:role==='rod'?0xac6c30:0x30405c,rune:role==='rod'?0x78eeff:this.hue,speed:0,size:role==='part'?.83:1.08}
      spec.device=role==='rod'?'rod':role==='vine'?'briar':role==='part'?(name.includes('甲')?'armor':'lock'):
        this.home&&this.m.zone===1?'web':this.home&&this.m.zone===2?'ice':this.home&&this.m.zone===3?'sluice':
        this.rule==='swords'?'sword':role==='statue'?'egg':this.rule==='king'?'lock':'seal'
      const e=this.spawn(spec,at,role)
      if(role==='rod')e.hp=e.max=1
    }
  }
  private hazard(p:Pos,r=2,delay=1.32,element:Zone['element']='thunder',power=1.38,hue=this.hue){
    this.g.zone('hazard',p,r,delay,power*(1+this.m.level*.016)*(1+this.m.tier*.28),hue,{element})
  }
  private lightRune(){
    const k=this.lit
    this.spot('rune',along(this.c,2.39*k+1.07*this.m.zone,6.55),1.94)
  }
  private group(n:number,elite:number,spirits=false){
    const g=this.g
    for(let j=0;j<n&&g.mobs.length<56;j++){
      const a=(j+.5)*TAU/n+this.wave*1.8
      const flank=j%2?1:-1
      const at=this.rule==='rod'&&this.run?.room===0&&this.task==='advance'?
        {x:this.c.x+flank*(6.25+g.random()*1.35),z:this.c.z-8.8+17.6*j/n}:along(this.c,a,7.15+g.random()*3.96)
      const slot=(j+this.wave+this.m.zone)%this.pool.length
      let spec=this.pool[slot]
      let role:Role=spirits?'ghost':j<elite?'captain':'mob'
      if(this.rule==='bone'&&j===0)role='feeder'
      if(this.rule==='chase'&&j===0)role='rider'
      if(this.rule==='rod'&&this.run?.room===0&&this.task==='advance')spec=this.pool[j%5===0?4:0]
      if(this.rule==='rod'&&this.run?.room===1&&j<4)spec=this.pool[j===0?2:1]
      if(this.rule==='duel'&&j===0&&!spirits)spec={...spec,name:['执戟仙将','捧印仙将','掌风仙将','镇殿仙将'][this.wave%4],shape:'guard',crest:['blades','mirror','fan','hammer'][this.wave%4] as Species['crest']}
      if(this.home&&this.m.zone===4&&j%3===0)spec={...this.pool[0],name:'夜航水鬼',crest:'veil'}
      if(spirits)spec={...spec,size:spec.size*.85}
      const e=this.spawn(spec,at,role)
      if(this.rule==='duel'&&j===0&&!spirits)e.hp=e.max=Math.round(e.max*1.78)
      if(this.rule==='rod'&&role==='captain'&&this.run?.room===1)e.species={...spec,name:'雷盾校尉',crest:'mirror'}
    }
  }
  begin(){
    const {g,c,m}=this
    g.wild.combat=true
    this.arrival=g.time
    this.left=2.9
    this.wave=1
    g.player.invul=1.43
    g.notice(this.tag,'banner')
    g.notice('gate','sound')
    if(this.sea)g.wild.flying=true
    if(this.task==='guard')this.spot('ferry',along(c,0,6.3),3.66,19)
    if(this.task==='wisp')this.lightRune()
    if(this.task==='unlock')this.device('ward',3,['东门封印','北门封印','西门封印'])
    if(this.home){
      switch(m.zone){
        case 0:this.spot('lamp',c,4.76,6);break
        case 1:this.device('ward',3,['蛛网 · 东','蛛网 · 北','蛛网 · 西']);break
        case 2:case 3:
          for(let j=0;j<3;j++)this.spot('crack',along(c,TAU*(j+.5)/3,4.51),2.91)
          this.device('statue',3,[0,1,2].map(()=>m.zone===2?'薄冰裂痕':'矿井熔闸'),4.51)
          break
        case 4:this.spot('ferry',along(c,0,6.3),3.9,8);break
        case 6:this.device('ward',3,['听雨剑','霜河剑','落梅剑']);break
      }
    }
    if(this.m.kind==='story'&&m.zone===6)this.spot('lamp',c,4.5,8)
    if(this.rule==='blood')this.spot('well',c,3.14)
    if(this.rule==='orbit'||this.rule==='chaos')this.spot('safe',along(c,0,5.3),3.67)
    if(this.rule==='chaos')for(const d of [-1,1])this.spot('rift',along(c,d*1.57,8),1.6)
    if(this.sea)for(let i=0;i<3;i++)this.spot('wind',along(c,i*TAU/3,6),2.2)
    if(this.rule==='tomb')for(const d of [-1,1])this.spot('tomb',along(c,d*1.57,5.5),2.1)
    if(this.rule==='soul'&&!this.home){
      for(let j=0;j<4;j++)this.spot('soul',along(c,j*TAU/4,6),1.84)
    }
    if(this.rule==='storm'&&!this.home)this.spot('sun',along(c,2.3,6),2.23)
    if(this.bossRoom){
      const guard=this.pool[(m.zone+2)%this.pool.length]
      const spec=this.task==='chief'?{...guard,size:1.78,name:this.tag}:sovereign(this.run?.id??m.zone,!!this.run)
      const b=this.spawn(spec,along(c,Math.PI,3.9),'king')
      if(this.rule==='armor'||this.rule==='chaos')this.device('part',2,['左肩神甲','右肩神甲'],3.99,b)
      if(this.rule==='mirror')this.decoys(b)
      if(this.rule==='root')this.device('vine',3)
      if(this.rule==='rod'||this.rule==='wyrm'||this.rule==='king')this.group(8,0,true)
      if(this.rule==='soul')b.away!.power*=1.55
      if(this.rule==='duel')this.device('ward',2,['封仙印','升仙印'])
    }else this.newWave()
  }

  private newWave(){
    const k=this.rule, w=this.wave
    const elite=this.run?Math.min(3,1+(w>1?1:0)+(this.m.tier>=2?1:0)):this.m.kind==='tide'?2:1
    if(this.m.kind==='tide')this.group(24,elite)
    else if(this.task==='siege')this.group(26,elite)
    else if(this.task==='hunt')this.group(10,2)
    else if(this.run?.id===2&&this.run.room===0&&this.task==='advance')this.group(20,0)
    else if(k==='duel')this.group(8,1)
    else this.group(this.run?(k==='bone'?26:16+w):this.home?15:18,elite)
    if(this.task==='unlock'&&w>1)this.device('ward',2,['乾门封印','坤门封印'],6.9)
    if(k==='rod' && (this.run?.room!==0)){
      if(w===1||w===3)this.device('rod',this.run?2:1)
    }
    if(k==='root'&&!this.home&&w%2===1)this.device('vine',2)
    if((k==='king'||k==='swords')&&!this.home&&w===1)this.device('ward',3,k==='king'?['魔锁 · 斗','魔锁 · 兵','魔锁 · 临']:['风阵眼','雷阵眼','剑阵眼'])
    if(k==='wyrm'&&!this.home&&w===1)this.device('statue',3,['逆鳞龙卵','逆鳞龙卵','逆鳞龙卵'])
    if((k==='mirror'||k==='fox')&&!this.objects.some(o=>o.kind==='lamp')){
      const e=this.g.mobs.find(a=>a.away?.role==='captain'&&a.hp>0)
      if(e)this.decoys(e)
    }
    if(k==='armor'&&w===1)this.device('part',2,['玄金左锁','玄金右锁'])
    this.left=2.4
    this.gap=0
  }
  private decoys(e:Enemy){
    const n=this.rule==='mirror'?3:2
    for(let i=0;i<n;i++){
      const at=along(this.c,TAU*i/n+.63,6.7)
      const copy=this.spawn({...e.species,name:'幻身 · '+e.species.name,size:e.species.size*1.04},at,'decoy')
      copy.hp=copy.max=Math.max(1,Math.floor(e.max*(e.boss?.026:.32)))
    }
    this.g.notice('幻影脚下有镜纹，真身受创可破阵')
  }
  incoming(e:Enemy,hit:number,strike?:Strike){
    const a=e.away!,role=a.role
    if(role==='rod')return strike?.art===0?1:0
    if(role==='decoy'&&strike?.echo)return 0
    if(this.shield&&(e.boss||e.elite&&!e.guardian))return 0
    if(!e.boss)return hit
    if(this.phaseLock>0)return 0
    const floor=[.7,.35,0][this.phase]
    let bonus=this.rule==='armor'&&this.phase===2?1.7:1
    if(this.rule==='tomb'&&!this.objects.some(o=>o.kind==='tomb'&&!o.used))bonus*=1.38
    if(this.rule==='root'&&!this.g.mobs.some(t=>t.hp>0&&t.away?.role==='vine'))bonus*=1.18
    if(this.rule==='wyrm'&&this.phase===2)bonus*=1.29
    if(this.rule==='blood'&&this.objects.some(o=>o.kind==='well'&&o.used))bonus*=1.33
    if(this.rule==='soul')bonus*=1+this.count*.16
    return Math.min(Math.round(hit*bonus),e.hp-Math.floor(e.max*floor))
  }
  slay(e:Enemy){
    const g=this.g,role=e.away!.role
    this.kills++
    if(role==='rod'){
      g.fx('bolt',e,0x9aefff,2)
      g.notice('peal','sound')
      for(const other of g.mobs)if(other.hp>0&&(other.boss||other.elite)&&!other.guardian){
        g.fx('bolt',e,0x7eeaff,1.04,{to:copy(other)})
        other.stun=1.32
        other.cast=null
      }
      if(!this.shield)g.notice('天雷破盾 · 进攻','banner')
    }
    if(role==='part'||role==='ward'||role==='statue'||role==='vine'){
      if(role==='ward')this.stones++
      g.fx('burst',e,this.hue,2.1)
      g.notice(e.species.name+' · 已击破','pickup')
      if(this.home&&[2,3,6].includes(this.m.zone)){
        const icy=this.m.zone===2
        const c=this.objects.filter(o=>o.kind==='crack'&&!o.used).sort((u,v)=>dist(u,e)-dist(v,e))[0]
        if(c)c.used=true
        if(this.m.zone===6&&!this.shield)g.zone('rain',this.c,12,4,2.2,this.hue,{beat:0})
        if(c){
          g.fx(icy?'ice':'burst',c,this.hue,4.3)
          g.area(c,5.8,6.8,this.hue,3,t=>{if(icy)g.freeze(t,3)},{echo:true})
          if(!icy)g.zone('fire',c,4.4,6,1.7,this.hue)
        }
      }
    }
    if(role==='decoy')g.fx('burst',e,0x85deff,1.85)
    if(role==='captain'||role==='king'){
      for(const f of g.mobs)if(f.away?.role==='decoy')f.hp=0
    }
    if(this.rule==='bone'&&role!=='feeder'&&role!=='king'){
      const feeder=g.mobs.find(t=>t.hp>0&&(t.away?.role==='feeder'||t.boss)&&dist(t,e)<7 && t.away!.ate<5)
      if(feeder){
        const a=feeder.away!
        a.ate++
        a.power*=1.14
        feeder.hp=Math.min(feeder.max,feeder.hp+Math.floor(feeder.max*.043))
        g.fx('bolt',e,0x73f7ad,.54,{to:copy(feeder)})
        if(a.ate===3){
          feeder.phase=true
          g.notice('吞尸三具 · 狂化','pickup')
        }
      }
    }
    if(role==='king')this.won=true
  }
  private turn(b:Enemy){
    if(this.phase>=2||b.hp>Math.floor(b.max*(this.phase===0?.7:.35)))return
    const {g,rule:k,c}=this
    this.phase++
    // A successful stagger restores a portion of health. This leaves a
    // counterplay window even for short-ranged builds without lifesteal.
    if(this.run){
      this.restore(this.m.tier===0?.154:.079)
      if(this.m.level<=25||this.rule==='tomb')g.player.bottles=Math.min(3,g.player.bottles+1)
    }
    this.phaseLock=1.42
    b.phase=true;b.cast=null;b.dash=0;b.stun=.86;b.cd=.87
    b.away!.phase=this.phase
    g.fx('pulse',b,this.hue,6.72)
    let call='破阵'
    if(this.phase===1){
      if(k==='rod'){this.device('rod',this.run?.choice===1?1:3);call='铜柱引雷'}
      else if(k==='armor'||k==='chaos'){this.device('part',3,['断天锁','断地锁','护心镜']);call='断锁破甲'}
      else if(k==='mirror'||k==='fox'){this.decoys(b);call='分光化影'}
      else if(k==='root'){this.device('vine',this.run?.choice===1?2:4);call='根须回春'}
      else if(k==='king'||k==='swords'||k==='duel'){
        this.device('ward',this.run?.choice===1?1:3)
        this.group(4,2)
      }else if(k==='wyrm'){
        this.device('statue',3,['龙卵 · 炎','龙卵 · 潮','龙卵 · 风'])
        call='龙渊逆鳞'
      }else{
        this.group(13,1)
        call='唤灵'
      }
    }else{
      call=k==='rod'?'雷神降世':k==='armor'?'神甲已破':k==='chaos'?'万象归零':'绝式'
      this.pulse=.32
      if(k==='rod'||k==='tomb'||k==='bone')this.group(14,0,true)
      if(k==='chaos')this.device('ward',2,['过去','未来'])
    }
    g.notice(b.species.name+' · '+call,'banner')
    for(let j=0;j<6;j++)this.hazard(along(c,j*TAU/6,6),1.7,1.69+.09*j,k==='rod'?'thunder':'sword')
  }
  get captain(){return this.g.mobs.find(e=>e.hp>0&&e.away?.role==='captain')}
  get target(){return this.g.mobs.find(e=>e.hp>0&&e.guardian)??this.chief??this.captain}
  get direction(){
    if(this.shield){
      if(this.home&&this.m.zone===2)return '引狼入圈 · 打破冰面'
      if(this.home&&this.m.zone===3)return '击碎熔闸 · 放出熔流'
      if(this.home&&this.m.zone===6)return '唤醒古剑 · '+this.stones+'/3'
      if(this.home&&this.m.zone===1)return '割开蛛网 · '+this.stones+'/3'
      if(this.g.mobs.some(e=>e.away?.role==='rod'&&e.hp>0))return '普攻引雷铜柱 · 击穿雷盾'
      if(this.task==='unlock')return '破除封印 · 已破 '+this.stones
      return '先破'+(this.target?.species.name??'护盾')
    }
    if(this.task==='wisp'&&this.lit<6)return (this.run?.id===2?'触碰雷眼':'追逐灵火')+' · '+this.lit+'/6'
    if(this.task==='guard'&&this.objects.some(o=>o.kind==='ferry'&&!o.used))return '随引路灯向北 · 站进青圈'
    if(this.rule==='soul'&&!this.home&&this.count<4)return '收回灵魂 '+this.count+'/4 · 踏入青光'
    if(this.rule==='blood')return '站入血池反制吸血'
    if(this.rule==='orbit'||this.rule==='chaos')return '星落时进旋转金圈'
    if(this.objects.some(o=>o.kind==='lamp'&&!o.used))return '立于灯阵中守护 '+Math.ceil(this.objects[0].left)+' 秒'
    if(this.objects.some(o=>o.kind==='ferry'&&!o.used))return '护送鬼船至北岸'
    if(this.objects.some(o=>o.kind==='tomb'&&!o.used))return '踩亮棺印，阻止亡灵复苏'
    if(this.rule==='root'&&this.g.mobs.some(e=>e.hp>0&&e.away?.role==='vine'))return '先断寄生根，阻止回血'
    if(this.sea&&this.objects.some(o=>o.kind==='wind'&&!o.used))return '御剑过风眼 · '+this.count+'/3'
    if((this.rule==='mirror'||this.rule==='fox')&&this.g.mobs.some(e=>e.hp>0&&e.away?.role==='decoy'))return '击破脚下没有镜纹的真身'
    if(this.chief)return this.phase===2?'终式 · 避开红圈':'击败'+this.chief.species.name
    if(this.task==='hunt')return '截击精英 · 第 '+this.wave+'/'+this.waves+' 波'
    return '第 '+this.wave+'/'+this.waves+' 波 · 已斩 '+this.kills
  }

  private barrage(){
    const {g,c,rule:k,phase}=this,p=g.player
    const turn=++this.action
    this.pulse=(phase===2?2.7:4.31)-.19*this.m.tier
    const count=phase===2?7:4
    if(this.home){
      if(this.m.zone===2){this.hazard(p,2.23,1.68,'frost');return}
      if(this.m.zone===3){for(let i=0;i<4;i++)this.hazard(along(p,i*1.57,2.8),1.8,1.26+i*.27,'lava');return}
      if(this.m.zone===4){this.hazard(p,2.7,1.63,'tide');return}
    }
    switch(k){
      case 'rod':
      case 'storm':{
        this.pulse=k==='storm'?2.21:phase===2?2.22:3.62
        this.hazard(p,2.05,1.4)
        const total=phase===2?10:k==='storm'?6:3
        for(let i=0;i<total;i++){
          const at=along(c,turn*1.07+i*TAU/total,i%2?8.3:4.5)
          this.hazard(at,2.01,1.46+.14*i)
        }
        if(k==='rod'&&phase===0&&this.bossRoom&&turn%3===0)this.group(6,0,true)
        if(k==='storm'){
          const eye=this.objects.find(o=>o.kind==='sun')!
          if(eye)Object.assign(eye,along(c,turn*1.93,6.5),{used:false})
        }
        break
      }
      case 'swords':case 'chase':{
        const n=k==='chase'?10:count+1
        this.pulse=k==='chase'?2.65:3.57
        const line=turn*1.73
        for(let i=0;i<n;i++){
          const to=along(p,line,(i-(n-1)/2)*2.13)
          this.hazard(to,1.37,1.02+i*.13,'sword')
        }
        break
      }
      case 'soul':
        for(let i=0;i<3;i++)this.hazard(along(p,turn+i*2.09,i?3.44:0),1.81,1.4+i*.28,'bloom')
        if(this.chief&&this.count<4)this.chief.away!.power=Math.min(this.chief.away!.power*1.07,5)
        break
      case 'root':{
        if(g.mobs.some(e=>e.hp>0&&e.away?.role==='vine')){
          for(const e of g.mobs)if(!e.pillar&&e.hp>0){
            e.hp=Math.min(e.max,e.hp+Math.round(e.max*.047))
            g.fx('heal',e,0x72ef6a,1.03)
          }
        }
        this.hazard(p,2.66,1.21,'bloom')
        break
      }
      case 'fox':case 'mirror':{
        const boss=this.chief??this.captain
        if(boss){
          g.fx('cloud',boss,this.hue,1.5)
          Object.assign(boss,along(c,turn*2.4,6.71))
          boss.cast=null
          boss.dash=0
          if(turn%3===2&&this.bossRoom&&!g.mobs.some(e=>e.away?.role==='decoy'))this.decoys(boss)
        }
        this.hazard(p,2.27,1.2,k==='fox'?'lava':'tide')
        break
      }
      case 'bone':case 'tomb':{
        const tombs=this.objects.filter(o=>!o.used&&o.kind==='tomb')
        if((tombs.length||k==='bone'&&turn%2===1)&&turn<=4&&g.mobs.length<28)this.group(k==='bone'?9:4,0,true)
        // A sealed coffin leaves a wider, longer opening between the spikes.
        const sealed=k==='tomb'&&!tombs.length
        for(let i=0;i<6;i++)this.hazard(along(c,(turn%2)*1.57,(i-2.5)*3.4),sealed?1.17:1.58,(sealed?1.86:1.34)+.08*i,'sword',sealed?.81:1.38)
        break
      }
      case 'wyrm':
        for(let i=0;i<count;i++)this.hazard(along(p,turn+i*TAU/count,i?4.6:0),2.08,1.49+i*.12,phase===2?'lava':'tide')
        break
      case 'blood':{
        const owned=this.objects.find(o=>o.kind==='well')?.used
        const b=this.chief??this.captain
        if(!owned&&b){
          b.hp=Math.min(b.max,b.hp+Math.round(b.max*.035))
          g.fx('drain',b,0xff144c,1.2,{art:13,angle:angle(b,p)})
        }
        if(turn%2===0){
          const well=this.objects.find(o=>o.kind==='well')!
          Object.assign(well,along(c,turn*1.11,5.15))
        }
        this.hazard(p,1.9,1.32,'bloom')
        break
      }
      case 'orbit':case 'chaos':
        this.penalty=2.23
        this.pulse=4.92
        for(let i=0;i<count;i++)this.hazard(along(c,i*TAU/count+turn,9.3),1.96,1.32+i*.11,'lava')
        g.notice('陨星将落 · 随金圈移动')
        break
      case 'armor':case 'king':
        if(k==='king'&&turn%3===2&&this.bossRoom)this.group(6,2)
        for(let j=0;j<2;j++)for(let i=-2;i<=2;i++)if(i||!j)this.hazard(along(p,turn*.57+Math.PI/2*j,i*3.21),1.62,1.46+.28*j,'sword')
        break
      case 'duel':
        for(const v of [-1,1])for(let i=0;i<4;i++)this.hazard(along(c,turn+.57*i+Math.PI*v/2,6),1.66,1.12+i*.15,'sword')
        break
      case 'tower':
        this.hazard(p,2.46,1.33,turn%2?'lava':'thunder')
        for(let j=0;j<9;j++)this.hazard(along(c,j*TAU/9+turn,5.87),1.53,1.5+j*.13,turn%2?'sword':'tide')
    }
  }
  get age(){return this.g.time-this.arrival}
  pattern(e:Enemy){
    const a=formations[this.rule]
    return a[(e.seq+this.phase)%a.length]
  }
  monsterTurn(e:Enemy,dt:number){
    const a=e.away!
    if(a.role==='rider'&&e.stun<=0){
      const p=along(this.c,a.side+this.age*.84,7.55)
      const h=angle(e,p)
      e.x+=Math.sin(h)*dt*5
      e.z+=Math.cos(h)*dt*5
    }
  }
  private fields(dt:number){
    const {g,c}=this,hero=g.player
    for(const o of this.objects){
      if(o.kind==='safe'){
        Object.assign(o,along(c,this.age*.49,5.33))
        o.used=dist(o,hero)<=o.r
        if(this.penalty>0 && (this.penalty-=dt)<=0){
          if(!o.used)g.hurtPlayer(4*(1+this.m.level*.018))
          g.fx('pulse',o,this.hue,10)
          g.notice(o.used?'星盘护佑':'星落 · 进入金圈可规避')
        }
        continue
      }
      const d=dist(o,hero)
      if(o.kind==='well'){
        o.used=d<o.r
        if(o.used && g.time>=this.lastHeal){
          this.lastHeal=g.time+1.25
          this.restore(.057)
        }
        continue
      }
      if(o.kind==='rift'){
        if(d<o.r&&this.lastHeal<g.time){
          this.lastHeal=g.time+2.1
          const other=this.objects.find(t=>t!==o&&t.kind==='rift')!
          Object.assign(hero,along(other,angle(other,c),1.98))
          g.fx('cloud',hero,0xcd99ff,1.7)
          hero.invul=.68
        }
        continue
      }
      if(o.used||d>o.r||o.kind==='crack')continue
      if(o.kind==='rune'){
        this.lit++
        if(this.lit<6)this.lightRune()
        g.area(o,5,3.44,this.hue,3.1,undefined,{echo:true})
        this.restore(.046)
      }
      if(o.kind==='lamp'||o.kind==='ferry'){
        o.left=Math.max(0,o.left-dt)
        if(o.kind==='ferry'){
          const u=o.left/(this.task==='guard'?19:8)
          o.z=c.z-6.1+u*12.4
          if(this.task==='guard')o.x=c.x+Math.sin(u*TAU)*3.78
        }
        if(o.left>0)continue
      }
      o.used=true
      if(o.kind==='wind'||o.kind==='soul')this.count++
      g.fx('pulse',o,0xffd662,2)
      g.notice('dash','sound')
      if(o.kind==='sun'||o.kind==='wind'){
        hero.invul=1.6
        g.voyage.wind=g.time+2.06
        g.area(o,5.14,5.1,this.hue,4.2,undefined,{echo:true})
      }
      if(o.kind==='soul'||o.kind==='tomb'||o.kind==='ferry'){this.restore(.12);g.notice(o.kind==='soul'?'归魂 · '+this.count:'灯火已稳','pickup')}
      if(o.kind==='lamp')g.notice('灯阵已稳 · 肃清余敌','pickup')
    }
  }
  private restore(share:number){
    const g=this.g
    g.player.life=Math.min(g.stat.life,g.player.life+Math.ceil(g.stat.life*share))
    g.fx('heal',g.player,0x7dffbe,1)
  }
  step(dt:number){
    if(this.g.mode==='fallen'||this.won)return
    this.phaseLock=Math.max(0,this.phaseLock-dt)
    this.fields(dt)
    const b=this.chief
    if(b)this.turn(b)
    if((this.g.mobs.length||this.task==='wisp'&&this.lit<6)&& (this.pulse-=dt)<=0)this.barrage()
    if(this.bossRoom)return
    if(this.g.mobs.length>0)return
    if(this.wave<this.waves){
      this.gap+=dt
      if(this.gap>=this.left){
        this.wave++
        this.newWave()
      }
    }else if(!this.objects.some(o=>!o.used&&['soul','wind','lamp','ferry','tomb','rune'].includes(o.kind)))this.won=true
  }
  state(){
    return {kind:this.m.kind,zone:this.m.zone,name:this.tag,rule:this.rule,instruction:this.direction,level:this.m.level,tier:this.m.tier,
      phase:this.phase+1,guard:this.shield,wave:this.wave,waves:this.waves,slain:this.kills,center:this.c,objects:this.objects,count:this.count}
  }
}
