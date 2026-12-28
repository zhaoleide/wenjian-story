import { roomNames } from './passages'
import { $, dist } from './common'
import { icon,tile } from './icons'
import {sets,slotNames} from './data'
import {gearName, type Gear} from './gear'
import { gateOpen, canChallenge, clearedRealm } from './pilgrimage'
import { realms,domains, trials,challengeLevel,zoneName,zoneId,earthEvents,dungeonGate,difficulty,boons,titles,rating, widthLimit,heightLimit } from './realms'
import { markersByDomain,placesAbove,worldPoints } from './otherworld'
import { chapterTitle,choiceName,destinies,petNames } from './chronicle'
import { lands } from './land'
import { transcribe,sealOf,relics,originOf,activeSeal,rareAffix } from './treasures'
import { creatures } from './bestiary'
import {redeem} from './rewards'
import type { Game } from './sim'
import type { Panels } from './panels'
import ling from '../assets/beyond-1.webp'
import abyss from '../assets/beyond-2.webp'
import above from '../assets/beyond-3.webp'
import stars from '../assets/beyond-4.webp'

;[ling,abyss,above,stars].forEach((url,k)=>document.documentElement.style.setProperty('--beyond'+(k+1),'url("'+url+'")'))
const picture=(r:number)=>'var(--'+(r?'beyond'+r:'map0')+')'
const row=(k:string,s:string,mode='minor',disabled=false)=>`<button class="${mode}" data-do="${k}" ${disabled?'disabled':''}>${s}</button>`
const selected=(ok:boolean)=>ok?'selected':''
const tabs=['五界','地图','副本','神通','修行']
const colors=['#9be9db','#b788ec','#ffcb64','#ff8056']
const iconOf=(n:number)=>tile(relics[n].set*4+relics[n].slot,true)
export function inscription(it:Gear,g:Game){
  const s=activeSeal(it)
  const n=sealOf(it)
  return `<button class="inscribe" data-do="inscribe-${it.uid}"><span>${s?'<b>'+s.art+((g.save.sky?.archive[n!]??0)>2?' · 真':'')+(it.depth?'　'+rareAffix[it.depth]:'')+'</b>'+s.desc:'神通传承　·　'+(g.save.sky?.archive.filter((v,i)=>v&&relics[i].slot===it.slot).length??0)+' 种可用'}</span>${icon('right',17)}</button>`
}
export class RealmUI{
  tab=0
  r=0
  col=0
  trial=0
  tier=0
  slot=0
  uid=0
  focus=-1
  ritual=''
  back=false
  private get g(){return this.parent.game}
  // The map also shows the active run, even after browsing another realm.
  private get trialTier() { return this.g.voyage.run?.tier ?? this.tier }
  constructor(private parent:Panels){}
  reset(tab?:number,trial?:number,gear?:Gear){
    const g=this.g,v=g.voyage
    this.tab=tab??(v.run?2:0)
    this.r=v.realm
    this.col=v.realm?v.zone%3:g.wild.region
    this.tier=v.run?.tier??0
    this.trial=trial??v.run?.id??Math.max(0,trials.findIndex(t=>t.realm===this.r&&t.zone===this.col))
    if(trials[this.trial].realm!==this.r)this.trial=trials.findIndex(t=>t.realm===this.r)
    this.slot=gear?.slot??0
    this.uid=gear?.uid??0
    this.ritual=''
    this.focus=-1
    this.back=!!gear
  }
  describe(){
    return {tab:tabs[this.tab],realm:this.r,zone:this.col,instance:this.g.voyage.run?.id??this.trial,tier:this.trialTier,slot:this.slot,uid:this.uid,focus:this.focus,confirm:this.ritual}
  }
  open(tab?:number,trial?:number,item?:Gear){
    this.reset(tab,trial,item)
    this.parent.open('realm')
  }
  render(){
    const g=this.g,v=g.voyage
    const page=[()=>this.browse(),()=>this.map(),()=>this.instances(),()=>this.archive(),()=>this.progress()][this.tab]()
    const nav=tabs.map((t,i)=>row('rb-'+i,t,selected(i===this.tab))).join('')
    this.parent.show('五界归灯',`<div class="realms-sheet" style="--chroma:${realms[this.r].tint};--realm-pic:${picture(this.r)}">
      ${this.tab===0||this.tab===2&&!v.run?this.realms():''}${page}
      ${this.ritual?`<div class="ask"><section><h3>${this.ritual==='leave'?'离开当前挑战？':'更换神通？'}</h3><p>${this.ritual==='leave'?'保留已结算的奖励。当前挑战进度会结束，再次进入从头开始。':'只替换此件装备的神通。等级、强化、套装与词缀不变，原神通仍可在图鉴中选回。'}</p><div class="actions">${row('rbno','取消')}${row('rbyes','确定','primary')}</div></section></div>`:''}
    </div>`,`<nav class="realm-tabs">${nav}</nav>`,true)
  }
  private realms(){
    const g=this.g
    return `<div class="realm-rail">${realms.map((r,i)=>row('rr-'+i,`<b>${r.name}${g.voyage.realm===i?'<i>所在</i>':gateOpen(g.save,i)?'':icon('lock',13)}</b><small>${r.levels} 级</small>`,selected(i===this.r)).replace('<button','<button style="--realm:'+picture(i)+';--accent:'+r.tint+'"')).join('')}</div>`
  }
  private browse(){
    const g=this.g,v=g.voyage,a=g.save.sky,r=this.r,realm=realms[r],open=gateOpen(g.save,r),here=v.realm===r
    const col=this.col,id=zoneId(r,col),d=r?domains[id]:undefined
    const name=zoneName(r,col),n=r?3:9
    const area=lands[col]
    const bosses=d?.boss??area.lord
    const status=r? a?.chapters[id]??0:a?.festivals[col]??0
    const pool=creatures(r,col)
    const locations=Array.from({length:n},(_,j)=>{
      const d=r?domains[zoneId(r,j)]:undefined
      const label=(r?a?.chapters[zoneId(r,j)]===5:a?.festivals[j])?icon('check',14):''
      return row('rz-'+j,`<span>${zoneName(r,j)}${label}</span><small>${d?d.start+'–'+d.end:lands[j].level+' 级起'}</small>`,selected(col===j))
    }).join('')
    const portal=trials.map((t,i)=>t.zone===col&&t.realm===r?row('rf-'+i,t.name+' '+icon('right',14),'realm-link'):'').join('')
    const live=here&&!v.active||here&&!!r&&!v.run
    const action=!open?row('travelrealm-'+r,realm.gate,'minor',true):!here?row('travelrealm-'+r,r===1&&!a?.letters?'拆开来信 · 飞升灵界':'前往'+realm.name,'primary',!v.canLeave):
      r?row('rb-1','查看疆域','primary',!live):row('world','九域舆图','primary',!live)
    const quest=r?status===5?'已续灯 · '+choiceName(id,a!.decisions[id]):chapterTitle(id)+' · '+status+'/5':earthEvents[col][0]+(status?' · 已完成 '+status+' 次':' · 奇遇')
    return `<div class="realm-main">
      <div class="realm-vista"><div><small>${r?'横跨三域　·　1536 × 640 丈':'人间九域　·　1440 × 1440 丈'}</small><h3>${realm.motto}</h3><div class="realm-line">${action}${row('rb-2','独立副本 · '+trials.filter(t=>t.realm===r).length)}</div></div></div>
      <div class="realm-column"><div class="realm-zones">${locations}</div>
      <div class="realm-bio"><h3>${name}<small>${d?.weather??earthEvents[col][1]}</small></h3>
      <p>${d?.motif??earthEvents[col][2]}　·　${d?.town??area.town}</p>
      <div class="creature-names">${pool.map(m=>'<span>'+m.name+'</span>').join('')}<b>${icon('crown',14)} ${bosses}</b></div>
      <div class="sub-goal"><b>${quest}</b><p>${d?.feature??earthEvents[col][3]}</p></div>
      <div class="realm-line">${live?(r?row('rgo-'+markersByDomain[id][0].id,'前往'+d!.town,'minor',!v.canLeave):row('revent-'+col,'前往奇遇','minor',!v.canLeave)):''}${portal}</div></div>
      </div></div>
      <div class="realm-note">${here&&r&&v.target?row('rtrack','追踪 · '+v.details,'primary',!v.canLeave):''}<span>${!open?'开启条件　'+realm.gate:r===2?'魔界不会阻挡飞升。完成三域，取回被抹去的姓名。':r?'点亮驿站与灵碑可直接传送。其他地标可御剑寻路。':'人间保留原八章与重天。八章结局后，江小弦会带来一封信。'}</span></div>`
  }
  private map(){
    const g=this.g,v=g.voyage,a=g.save.sky
    if(v.run||v.battle)return this.instances()
    if(!v.realm)return `<div class="realm-empty"><h3>人间 · 九域</h3><p>大地图可查妖群、驿站、妖王与传送碑。</p>${row('world','展开九域舆图','primary')} ${row('rb-0','查看各域奇遇')}</div>`
    const r=v.realm
    const spot=placesAbove[this.focus]??markersByDomain[v.zone][0]
    const position=(p:{x:number;z:number})=>'left:'+(50+50*p.x/widthLimit)+'%;top:'+(50+50*p.z/heightLimit)+'%'
    const choices=worldPoints(r).map(m=>{
      const art={lord:'crown',ward:'target',rift:'star',camp:'town',shrine:'beacon',den:'blade',cache:'chest',canopy:'bird',memory:'arts'}[m.kind]
      return `<button class="charted ${m.kind} ${selected(spot===m)} ${a?.marks[m.id]?'visited':''}" title="${m.name}" aria-label="${m.name}" style="${position(m)}" data-do="rmark-${m.id}">${icon(art,18)}</button>`
    }).join('')
    const lit=a?.marks[spot.id]&&['camp','shrine'].includes(spot.kind)
    const sector=domains[spot.zone]
    const advice={camp:'与江小弦交谈，休整后启程',lord:'野外妖王 · 天品套装',ward:sector.feature,shrine:'灵碑 · 点亮后可传送',cache:'秘藏 · 落地拾取',canopy:'空中秘藏 · 飞近后按 E',rift:r===2?'迎战百魔潮，可连续加码':'击破阵中守卫，获取地品',den:'妖寨 · 三十只守卫',memory:'寻访残简，续写归灯'}[spot.kind]
    return `<div class="realm-map"><div class="realm-chart">
    ${[0,1,2].map(i=>{const d=domains[zoneId(r,i)];return `<div class="map-sector" style="--tint:#${d.color.toString(16).padStart(6,'0')}"><strong>${d.name}</strong><small>${d.start}–${d.end} 级</small></div>`}).join('')}
    <svg aria-hidden="true" viewBox="0 0 900 360" preserveAspectRatio="none"><path d="M0 174 Q109 132 150 180T300 180T450 180T600 180T750 180T900 180" fill="none" stroke="#fae093" stroke-width="2" stroke-dasharray="5 6"/></svg>
    ${choices}<i class="my-pawn" style="${position(g.player)}"></i></div>
    <div class="realm-note"><div><h3>${spot.name}　<small>${Math.round(dist(g.player,spot))} 丈</small></h3><p>${sector.name} · ${advice} ${a?.marks[spot.id]?'· 已到访':''}</p></div>${row('rgo-'+spot.id,lit?'传送':'御剑前往','primary',!v.canLeave)}${row('rtrack','续篇引路','minor',!v.canLeave)}</div></div>
    <p class="realm-legend">${['town','beacon','target','star','arts','blade','crown','chest','bird'].map((k,i)=>'<span>'+icon(k,16)+['驿站','灵碑','主阵','裂隙','残简','妖寨','妖王','秘藏','云匣'][i]+'</span>').join('')}</p>`
  }

  private instances(){
    const g=this.g,v=g.voyage,a=g.save.sky,run=v.run
    const id=run?.id??this.trial,d=trials[id],r=d.realm
    const tier=this.trialTier,k=id*4+tier,wins=a?.wins[k]??0,tokens=a?.tokens[k]??0
    const lv=challengeLevel(id,tier),ratingValue=rating(lv,tier)
    const active=run||v.battle
    const choices=trials.map((t,i)=>t.realm===r?row('rf-'+i,`<span>${t.name} ${a?.wins[i*4]?icon('check',14):''}</span><small>${zoneName(t.realm,t.zone)}　${t.lv} 级</small>`,selected(i===id),!!run):'').join('')
    const ok=canChallenge(g.save,id,tier)
    const action=!gateOpen(g.save,r)?row('rr-'+r,realms[r].gate,'minor',true):
      r!==v.realm?row('travelrealm-'+r,'前往'+realms[r].name,'primary',!v.canLeave):
      row('renter-'+id,ok?'进入'+d.name:'先通关'+difficulty[tier-1],'primary',!ok||!v.canLeave)
    const room=run?.room??0
    const left=!!run&&!v.finished||!!v.battle
    const controls=active?`<div class="sub-goal"><b>${v.badge}</b> · ${v.details}<div class="realm-line">
      ${run&&v.wait?row('rnext',v.needsChoice?'选择岔路':'前往'+v.nextRoom,'primary'):row('close',left?'继续战斗':'查看战利品',left?'primary':'minor')}
      ${row('rleave',left?'离开挑战':'返回入口',left?'minor':'primary')}${row('bag','行囊')}</div></div>`:''
    if(v.battle&&!run)return controls+`<p class="realm-note">${v.battle.direction}　·　离开当前挑战后可重新发起。</p>`
    const rooms=roomNames(id,run?.seed).map((label,j)=>`<i class="${run&&room===j?'now':''}">${j<room?'✓':j+1} ${label}</i>`).join('<span>›</span>')
    return `<div class="realm-instance"><aside>${choices}</aside><div>
    <div class="realm-cover" style="--realm-pic:${picture(r)}"><h3>${d.name}</h3><p>${d.story}</p><strong>${icon('crown',15)} ${d.lord}　·　${run&&id===10?v.route[0].hint:d.hint}</strong></div>
    <div class="realm-line difficulties">${difficulty.map((n,i)=>row('rdiff-'+i,n+(a?.wins[id*4+i]?' ✓':''),selected(i===tier),!!run)).join('')}</div>
    <div class="realm-route">${rooms}</div>
    ${run&&!v.finished?'<div class="realm-route">'+v.route.map((a,i)=>'<i class="'+(i===v.legKey?'now':'')+'">'+(i<v.legKey?'✓ ':'')+a.name+'</i>').join('<span>›</span>')+'</div>':''}
    <div class="realm-line"><b style="color:${colors[tier]}">${boons[tier]} · ${lv} 级</b><span class="${g.stat.power<ratingValue?'low-power':''}">战力 ${g.stat.power} / 建议 ${ratingValue}</span></div>
    ${controls}
    <div class="r-prizes">${d.powers.map((n,j)=>{
      const p=relics[n]
      return `<div><span>${iconOf(n)}</span><div><b>${!j&&!wins?'首通必得　':''}${sets[p.set].name}·${p.name} <small>${slotNames[p.slot]}</small></b><p>${p.desc}</p></div>${row('rex-'+n,'兑换 6 枚','minor',tokens<6||g.inCombat)}</div>`
    }).join('')}</div>
    <div class="realm-note"><span>${difficulty[tier]}凭证 ${tokens} 枚　通关 ${wins} 次</span>
    ${active?'':(r===v.realm?row('rfind-'+id,'寻找入口','minor',!v.canLeave):'')+action}</div>
    <p class="r-foot">不限入场次数。每场通关获得 1 枚本难度凭证，凑齐 6 枚可兑换同档专属。通关噩梦可获「${titles[id]}」和坐骑灵焰。</p>
    </div></div>`
  }
  private get item(){
    const s=this.g.save
    return [...s.items,...s.stash].find(it=>it?.uid===this.uid&&it?.slot===this.slot)??s.items[this.slot]
  }
  private archive(){
    const g=this.g,a=g.save.sky,it=this.item
    const all=slotNames.map((v,i)=>row('rslot-'+i,v,selected(i===this.slot))).join('')
    const owned=a?.archive.filter(Boolean).length??0
    const text=it?gearName(it)+'　'+it.level+' 级':'此部位未穿戴'
    const cards=relics.map((p,n)=>{
      if(p.slot!==this.slot)return ''
      const known=a?.archive[n]??0
      const current=sealOf(it)===n,origin=originOf[n]
      return `<div class="${known?'lit':''}"><span>${iconOf(n)}</span><div><b>${p.art}${known>2?' · 真':''}</b>　<small>${trials[origin].name} · ${p.name}</small><p>${p.desc}</p></div>
      ${known?row('rcopy-'+n,current?'生效中':'传承','minor',current||!it||g.inCombat):row('rf-'+origin,'查看出处','minor',!!g.voyage.run)}</div>`
    }).join('')
    return `<div class="realm-note archive-head"><div class="realm-line difficulties">${all}</div><span>收录 ${owned} / ${relics.length}</span></div>
    <div class="sub-goal"><div class="realm-line"><b>传承给　${text}</b>${it?.rune!==undefined?row('rremove','还原神通','minor',g.inCombat):''}${row('rbag','从行囊选取')}</div>
    <p>每件装备限一种同部位神通，图鉴永久保留。炼狱及以上取得的神通获得进阶效果。</p></div>
    <div class="r-prizes archive">${cards}</div>`
  }
  private progress(){
    const g=this.g,v=g.voyage,a=g.save.sky
    const acts=['神威 · 伤害','金身 · 减伤','天枢 · 雷法减冷却']
    const goals=domains.map((_,i)=>`<div class="chapter-mark"><span>${chapterTitle(i)}</span><small>${a?.chapters[i]===5?'✓ '+choiceName(i,a.decisions[i]):(a?.chapters[i]??0)+' / 5'}</small></div>`).join('')
    return `<div class="cultivation"><div><h3>归灯行卷</h3>${goals}
    <p>${a?.ending?'五界结局 · '+destinies[a.ending-1]:'完成人间八章，从五界图进入灵界续写来信。'}</p>
    ${v.realm&&v.target?row('rtrack','前往 · '+v.target.label,'primary',!v.canLeave):''}</div>
    <div><h3>灵兽随行</h3><p>灵界每域续灯后结契一只灵兽。仅在五界野外与奇遇中协战，间隔 5.4 秒，独立副本中休息。</p>
    <div class="realm-line">${petNames.map((n,i)=>row('rpet-'+i,`${n}<small>${['治疗','冰封','爆发'][i]}</small>`,selected(a?.pet===i),a?.chapters[i]!==5||g.inCombat)).join('')}${row('rrest','收回','minor',(a?.pet??-1)<0||g.inCombat)}</div>
    <h3>仙术</h3><p>${clearedRealm(a,3)?'已悟九霄天罚 · 紫霄神雷追击落雷，九天雷劫随敌群移动。':'续通仙界三域后，紫霄神雷与九天雷劫自动进阶。'}</p>
    <h3>神格碎片　${a?.shards??0}</h3><p>挑战神界主阵、妖王与副本，3 枚可升一重。</p>
    ${acts.map((t,i)=>row('raspect-'+i,t+'　'+(a?.aspects[i]??0)+'/5　＋','minor',!a||a.shards<3||a.aspects[i]>=5||g.inCombat)).join('')}
    <h3>噩梦称号与坐骑灵焰</h3>
    <div class="realm-line">${titles.map((n,i)=>a?.wins[i*4+3]?row('rtitle-'+i,n,selected(a.title===i)):'').join('')||'<p>噩梦通关后可在此切换外观。</p>'}${a&&a.title>=0?row('rhide','隐藏'):''}</div>
    <p>魔潮最高阵数　${(a?.tide??[0,0,0]).join('　/　')}</p>
    ${v.goNext?row('radd','继续加码 · 第 '+(v.goNext+1)+' 阵','primary'):''}</div></div>`
  }
  handle(key:string){
    const [k,index]=key.split('-'),n=Number(index),p=this.parent,g=this.g,a=g.save.sky,v=g.voyage
    const close=()=>{p.open('');return true}
    if(key==='rbno'){this.ritual='';this.render();return true}
    if(key==='rbyes'&&this.ritual){
      const what=this.ritual
      this.ritual=''
      if(what==='leave'){v.exit();return close()}
      if(this.item&&!g.inCombat&&transcribe(g.save,this.item,+what)){
        g.dirty=true
        p.hud.toast('传承完成 · '+gearName(this.item))
      }
      if(this.back){this.back=false;p.menu='bag';p.render();return true}
      this.render()
      return true
    }
    if(this.ritual)return true
    if(k==='rb'){
      if(n===1&&!v.realm&&!v.active){p.open('world');return true}
      if(n===1 || n===2&&v.run){
        this.r=v.realm
        this.col=v.realm?v.zone%3:v.zone
        this.focus=-1
      }
      if(n===2){
        if(v.run){this.r=v.realm;this.trial=v.run.id;this.tier=v.run.tier}
        else if(trials[this.trial].realm!==this.r)this.trial=trials.findIndex(x=>x.realm===this.r)
      }
      this.tab=n
    }else if(k==='rr'){
      this.r=n
      this.col=this.r===v.realm?v.zone%(n?3:9):0
      this.trial=trials.findIndex(t=>t.realm===n);this.tier=0
    }else if(k==='rz')this.col=n
    else if(k==='rf'){
      this.r=trials[n].realm;this.trial=n;this.col=trials[n].zone;this.tab=2;this.tier=0
    }else if(k==='rdiff')this.tier=n
    else if(k==='rmark')this.focus=n
    else if(k==='rslot'){this.slot=n;this.uid=0}
    else if(k==='rgo'){if(v.go(n))return close()}
    else if(k==='rtrack'){
      const m=v.target
      if(m&&v.guide(m,m.label))return close()
    }else if(k==='revent'){if(v.festival(n))return close()}
    else if(k==='rfind'){
      const at=dungeonGate(n)
      if(v.guide(v.realm?at:g.wild.local(at),trials[n].name))return close()
    }else if(k==='travelrealm'){if(v.travel(n))return close()}
    else if(k==='renter'){if(v.enter(n,this.tier))return close()}
    else if(k==='rnext'){if(v.proceed())return close()}
    else if(k==='rleave'){if(v.finished){v.exit();return close()}this.ritual='leave'}
    else if(k==='radd'){if(v.more())return close()}
    else if(k==='rex'){
      const item=redeem(g,n,this.trialTier)
      if(item)p.hud.toast('已兑换 · '+gearName(item))
    }else if(k==='rbag'){
      if(this.back){p.menu='bag';p.render()}else p.open('bag')
      return true
    }else if(k==='rcopy'||k==='rremove'){
      if(this.item&&!g.inCombat)this.ritual=k==='rremove'?'-1':String(n)
    }else if(k==='rpet'&&a&&!g.inCombat&&a.chapters[n]===5){a.pet=n;g.dirty=true}
    else if(k==='rrest'&&a&&!g.inCombat){a.pet=-1;g.dirty=true}
    else if(k==='rtitle')v.wear(n)
    else if(k==='rhide')v.wear(-1)
    else if(k==='raspect')v.enhance(n)
    else return false
    const node=$('screen').querySelector('.sheet'),scroll=node?.scrollTop??0
    p.render()
    if(!['rb','rr','rf','rz'].includes(k))$('screen').querySelector('.sheet')!.scrollTop=scroll
    return true
  }
}
