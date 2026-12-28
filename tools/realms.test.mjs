import { test } from 'node:test'
import assert from 'node:assert/strict'
import {
  Game, idle, parseProgress, newSave, domains, realms, trials, earthly, celestial, relics, originOf,
  challengeLevel, dungeonGate, gateOpen, journal, canChallenge, transcribe, redeem, attune, sealOf,
  radiusAt, finish, designKey, earthSite, lands, markersByDomain, placesAbove, nearbyNests, nestById,
  worldPoints, realmOf, creatures, fieldLevel, habitats, fromGlobal, villages, threshold, globalPoint, biome
} from './logic.mjs'
import {advanced,equipped,setup,pause,tactic,play,snapshot} from './pilgrim.mjs'
const dist=(p,q)=>Math.hypot(p.x-q.x,p.z-q.z)
const copy=s=>parseProgress(JSON.stringify(s))
const tick=(g,n=1)=>{for(let i=0;i<n;i++) g.step(1/60,idle())}
const list=g=>[...g.save.stash,...g.drops.map(d=>d.item)]
const victory=(g,m)=>assert.equal(m.result,'victory',JSON.stringify({place:g.voyage.place,stop:g.voyage.stop,mode:g.mode,...m}))

test('五界 · 普通怪、地标、装备与副本的编号互相吻合',()=>{
  assert.equal(realms.length,5)
  assert.equal(lands.length+domains.length,21)
  assert.deepEqual([earthly.flat().length,...[1,2,3,4].map(r=>celestial.slice((r-1)*3,r*3).flat().length)],[45,30,35,30,25])
  const all=[...earthly,...celestial].flat()
  assert.equal(new Set(all.map(s=>s.name)).size,165)
  assert.deepEqual(realms.map((_,i)=>trials.filter(t=>t.realm===i).length),[5,3,4,3,3])
  assert.equal(relics.length,32)
  assert.deepEqual(trials.flatMap(t=>t.powers).sort((a,b)=>a-b),relics.map((_,i)=>i))
  assert.equal(new Set(trials.map(t=>t.lord)).size,18)
  assert.equal(new Set(placesAbove.map(t=>t.id)).size,180)
  for(const [i,d] of trials.entries()){
    assert(d.powers.every(n=>originOf[n]===i))
    const p=dungeonGate(i)
    if(!d.realm)assert.equal(biome(p.x,p.z),d.zone)
    assert.equal(d.rooms.length,d.shapes.length)
  }
})

test('五界 · 旧版角色不主动改写字段，非法越界、损坏档及未取得的神通拒绝加载',()=>{
  const s=newSave(),g=new Game(s)
  assert(!('sky' in snapshot(g)))
  assert(!g.voyage.travel(1))
  assert(!g.voyage.enter(5,0))
  assert(!canChallenge(s,2,1))
  assert.equal(g.voyage.enter(2,0),true)
  const a=snapshot(g)
  for(const change of [
    t=>t.sky.run.id=15,t=>t.sky.run.choice=1,t=>t.sky.run.leg=63,t=>t.sky.run.room=3,
    t=>t.sky.run.tier=1,t=>t.sky.wins[0]=-1,t=>t.sky.tokens[1]++,t=>t.sky.archive[2]=1,t=>t.sky.realm=3,
    t=>t.sky.tide[1]=9,t=>t.sky.cool.push([999999,1,12]),t=>t.sky.aspects[1]=8,
    t=>t.sky.chapters[1]=2,t=>t.sky.stops[0]=[800,0,false],t=>t.sky.ending=3
  ]){
    const trial=structuredClone(a)
    change(trial)
    assert.equal(copy(trial),null,String(change))
  }
})

test('沉雷地宫 · 两门四十只，普攻击柱破盾，分段检查点，判官三段，首通必得鸣霆',()=>{
  const g=setup(2),start=g.mobs
  assert.equal(start.length,20)
  assert.deepEqual(start.map(e=>Math.sign(e.x)).slice(0,4),[-1,1,-1,1])
  const data=[],phases=new Set(),posts=new Set(),stops=new Set()
  let fork,firstPause,steps=0
  for(let i=0;i<600*60&&!g.voyage.finished;i++){
    const v=g.voyage,b=v.battle
    assert.notEqual(g.mode,'fallen',v.stop)
    if(g.journey.newArt||g.journey.scene){pause(g,0);continue}
    if(v.wait){
      if(!steps++)firstPause=snapshot(g)
      if(v.needsChoice)fork=snapshot(g)
      assert(v.proceed())
      continue
    }
    assert(b)
    stops.add(v.stop)
    if(v.roomKey===0&&!v.legKey&&g.mobs.length&&b.wave>data.length)data.push(g.mobs.length)
    if(v.roomKey===2){
      phases.add(b.phase)
      if(b.phase===1&&b.shield)posts.add(g.mobs.filter(e=>e.away.role==='rod').length)
    }
    if(v.roomKey===1&&b.wave===1&&b.shield&&b.captain){
      const rod=g.mobs.find(e=>e.away?.role==='rod')
      if(rod){
        const old=b.captain.hp
        g.hurt(rod,30,0,0,{x:0,z:0},{art:1})
        g.hurt(b.captain,30,0)
        assert.equal(rod.hp,1)
        assert.equal(b.captain.hp,old)
      }
    }
    if(i%45===0)for(const obj of [g.player,...g.mobs.filter(m=>!m.pillar)]){
      const r=radiusAt(v.physical,Math.atan2(obj.x,obj.z))
      assert(Math.hypot(obj.x,obj.z)<=r+.2)
    }
    tactic(g,i)
  }
  assert.equal(g.voyage.finished,true)
  assert.deepEqual(data,[20,20])
  assert.equal(stops.size,8)
  assert.deepEqual([...phases],[0,1,2])
  assert.deepEqual([...posts],[1])
  assert.equal(g.save.sky.run.choice,1)
  assert.equal(g.save.sky.tokens[8],1)
  const sword=list(g).filter(it=>it.relic===2)
  assert.equal(sword.length,1)
  assert.deepEqual([sword[0].slot,sword[0].quality,sword[0].level,sword[0].set,sword[0].lock],[0,4,12,4,true])
  const restored=new Game(snapshot(g))
  assert(restored.voyage.finished)
  assert(restored.voyage.proceed())
  assert(!restored.voyage.external)
  assert(dist(restored.wild.position,dungeonGate(2))<.001)
  assert.equal(list(restored).filter(it=>it.relic===2).length,1)
  assert.equal(restored.save.sky.tokens[8],1)
  assert.equal(restored.save.sky.wins[8],1)
  assert.equal(restored.save.sky.run,null)
  const branch=new Game(fork)
  const before=list(branch).length
  assert(branch.voyage.needsChoice&&branch.voyage.proceed())
  pause(branch,1)
  assert.equal(branch.voyage.run.choice,2)
  assert.equal(list(branch).length,before+1)
  assert.equal(list(branch)[0].quality,4)
  const again=new Game(snapshot(branch))
  assert.equal(list(again).length,before+1)
  assert(!again.voyage.needsChoice)
  assert(!again.voyage.proceed())
  const resumed=new Game(firstPause)
  assert.equal(resumed.voyage.stop,'雷池六眼')
  const count=list(resumed).length,stones=resumed.save.stones
  resumed.player.invul=0
  resumed.hurtPlayer(1e5)
  assert.equal(resumed.mode,'fallen')
  assert(resumed.voyage.retry())
  assert.equal(resumed.voyage.stop,'雷池六眼')
  assert.equal(list(resumed).length,count)
  assert.equal(resumed.save.stones,stones)
  snapshot(resumed)
})

test('鸣霆 · 传承保留旧剑属性，三枚雷钉延时炸开，进阶强化改变外观',()=>{
  const g=setup(2)
  const a=g.save.sky
  a.wins[8]=a.tokens[8]=1
  const sword=attune(g,2,0)
  const old=g.save.items[0]
  const original={...old}
  assert(!transcribe(g.save,g.save.items[1],2))
  assert(!transcribe(g.save,old,19))
  assert(!transcribe(g.save,old,15))
  assert(transcribe(g.save,old,2))
  assert.deepEqual(old,{...original,rune:2})
  assert.equal(sealOf(old),2)
  assert.notEqual(designKey(old),designKey(original))
  assert.equal(new Set([0,5,10].map(plus=>designKey({...sword,plus}))).size,3)
  assert.equal(finish({...sword,plus:10}).seal,2)
  assert(g.cast(16,idle()))
  const nails=g.zones.filter(z=>z.kind==='echo'&&z.art===2)
  assert.equal(nails.length,3)
  assert.equal(new Set(nails.map(z=>z.delay)).size,3)
  const remaining=[]
  for(let i=0;i<204;i++){
    tick(g)
    const n=g.zones.filter(z=>z.kind==='echo'&&z.art===2).length
    if(remaining.at(-1)!==n)remaining.push(n)
  }
  assert.deepEqual(remaining,[3,2,1,0])
  assert(snapshot(g))
  assert(transcribe(g.save,old,-1))
  assert.deepEqual(old,original)
  assert.equal(sealOf(sword),2)
})

test('兑换 · 6 枚同本同难度凭证换指定专属，不能跨本、透支或重领',()=>{
  const g=new Game(equipped(12)),a=journal(g.save)
  a.tokens[8]=a.wins[8]=5
  a.tokens[9]=a.wins[9]=1
  assert(!redeem(g,19,0))
  a.tokens[8]=a.wins[8]=6
  assert(!redeem(g,19,1))
  assert(!redeem(g,3,0))
  const jewel=redeem(g,19,0)
  assert.equal(jewel.relic,19)
  assert.equal(a.archive[19],1)
  assert.equal(a.tokens[8],0)
  assert.equal(a.tokens[9],1)
  assert(!redeem(g,19,0))
  assert(g.box.equip(jewel.uid))
  const s=snapshot(g)
  assert.equal(s.items[3].relic,19)
  s.items[3].slot=0
  assert(!copy(s))
})

test('人间 · 九域奇遇在原野触发，关键物件和状态可达，胜利后回原野',()=>{
  const objects=new Set(),kinds=new Set(),enemySkins=new Set()
  for(let i=0;i<9;i++){
    const p=earthSite(i),s=equipped(Math.max(9,lands[i].level+2),2,3,0)
    s.wild.pos=[p.x,p.z,false]
    const g=new Game(s,123+i)
    assert.equal(g.wild.region,i)
    tick(g,120)
    assert.equal(g.journey.near?.id,'festival'+i)
    assert(g.voyage.festival(i))
    assert.equal(g.voyage.battle.m.kind,'festival')
    const check=()=>{
      g.voyage.battle.objects.forEach(o=>objects.add(o.kind))
      for(const e of g.mobs){
        kinds.add(e.away.role)
        if(e.species.device)enemySkins.add(e.species.device)
        if(e.species.device==='ice'||e.species.device==='sluice')
          assert(g.voyage.battle.objects.some(o=>dist(o,e)<.001))
      }
    }
    check()
    const m=play(g,115,0,'auto',check)
    assert.equal(m.result,'land',lands[i].name+JSON.stringify(m))
    assert.equal(g.save.sky?.festivals[i],1)
    assert(!g.wild.flying&&!g.wild.combat)
    assert(dist(g.wild.position,p)<14.1)
    assert(list(g).length>=1)
    assert.equal(g.save.stage,0)
    assert.equal(g.save.step,0)
    snapshot(g)
  }
  for(const k of ['crack','ferry','wind','lamp'])assert(objects.has(k))
  for(const k of ['web','ice','sluice','sword','rod'])assert(enemySkins.has(k))
  assert(kinds.has('decoy'))
})

test('九域 · 原野中的 45 种敌人实际可遇见，回营和重复刷怪保留原编号',()=>{
  const seen=new Set()
  for(let zone=0;zone<9;zone++){
    const packs=habitats.filter(h=>h.zone===zone&&h.site?.kind==='den')
    for(const h of packs){
      const s=equipped(15)
      s.wild.pos=[h.x,h.z,false]
      const g=new Game(s,75)
      tick(g,2)
      for(const e of g.mobs)if(e.wild?.pack.zone===zone&&!e.wild.lord)seen.add(e.species.name)
    }
  }
  assert.deepEqual(earthly.flat().map(e=>e.name).filter(n=>!seen.has(n)),[])
})

test('游玩门槛 · 四档连续解锁，未飞升不能越界，低战力独闯地宫会倒地',()=>{
  const g=new Game(newSave(),5)
  assert(!gateOpen(g.save,1))
  for(const id of [0,2,4]){
    assert(canChallenge(g.save,id,0))
    for(let k=1;k<4;k++)assert(!canChallenge(g.save,id,k))
  }
  assert(!g.voyage.enter(2,1))
  assert(g.voyage.enter(2,0))
  for(let t=0;t<2400&&g.mode!=='fallen';t++)tactic(g,t,'still')
  assert.equal(g.mode,'fallen')
  assert.equal(g.save.sky.wins[8],0)
  assert.equal(g.save.sky.tokens[8],0)
  assert.equal(g.save.sky.archive[2],0)
  assert(g.voyage.exit())
  assert.equal(g.mode,'ready')
  assert(dist(g.wild.position,dungeonGate(2))<1)
  assert(snapshot(g))
})
