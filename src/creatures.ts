import {Model, gold, dark, silk, type V} from './geometry'
import { TAU } from './common'
import type {Species} from './data'

type Part = (model:Model,point:V,kind:string,phase:number)=>unknown
// Appendages live on the same articulated rig as the animal. Keep each static
// accessory in the body batch, reserving joints for wings and suspended parts.
export function anatomy(s:Species,m:Model,light:Model,part:Part){
  const {shape,crest:k,rune:r,color:c}=s
  if(!k)return
  const fox=shape==='fox', bug=shape==='spider',mote=shape==='wisp',golem=shape==='golem'
  const top=fox?1.16:bug?.83:mote?1.37:shape==='bat'?1.36:shape==='snake'?1.52:shape==='dragon'?1.72:1.81
  const front=fox?.61:bug?.21:.06
  const bone=0xeee1c3
  if(k==='whale'){
    // Forked flukes, a crescent jaw, long pectoral fins and a flowing dorsal ridge.
    m.oval(c,[0,1,0],[.74,.66,1.71]).oval(bone,[0,.79,.37],[.7,.45,1.39])
    m.path(c,[[0,1,-.75],[0,.91,-1.65],[0,1.18,-2.42],[0,1.4,-2.84]],[.64,.47,.24,.13],11)
    for(let j=0;j<6;j++){
      const z=.42-j*.47
      m.rod(j%2?gold:c,[0,1.29,z],[0,2.17-j*.12,z-.39],.16,0)
      light.gem(r,[0,1.62-.06*j,z-.1],[.08,.18,.11])
    }
    for(const d of [-1,1]){
      m.path(gold,[[0,.91,1.73],[d*.51,.9,1.29],[d*.67,1.03,.69],[d*.49,1.28,-.6]],[.032,.048,.035,.009])
      light.oval(r,[d*.549,1.15,1.01],[.076,.065,.14])
      const fins=new Model()
      for(let j=0;j<3;j++){
        const p:V=[d*(1.89-.23*j),.22-.076*j,-1.1-.32*j]
        fins.tri(j===0?gold:c,[0,.09,.14-j*.24],p,[d*.24,0,-.89])
        fins.rod(j===0?r:gold,[0,0,-.19*j],p,.09,.008)
      }
      part(fins,[d*.46,.93,.12],'fin',d)
      const tip:V=[1.24*d,.38,-1.13]
      const fluke=new Model().tri(c,[0,-.1,.17],tip,[0,.1,-.45])
        .tri(c,[0,.1,-.45],tip,[.47*d,.11,-1.16])
        .rod(gold,[0,0,0],tip,.08,.009)
        .rod(r,[0,.04,-.22],[.47*d,.11,-1.16],.044,.004)
      for(let j=1;j<6;j++)fluke.gem(r,[d*.162*j,.073*j,-.39-.11*j],[.036,.056,.076])
      part(fluke,[0,1.21,-2.46],'fluke',d)
    }
    return
  }
  if(k==='shell'||k==='fungus'){
    const y=top+(bug?.13:.26),w=k==='shell'?.77:.87
    m.oval(k==='shell'?0x22546a:c,[0,y-.19,-.19],[w,.39,w]).torus(k==='shell'?gold:r,[0,y-.18,-.18],w,.041,[1.57,0,0])
    for(let i=0;i<8;i++){
      const a=i*TAU/8,x=Math.sin(a),z=Math.cos(a)
      if(k==='shell'){
        m.gem(i%2?c:gold,[.51*x,y+.04,.51*z-.19],[.23,.19,.26],[0,a,0])
        light.rod(r,[0,y+.2,-.19],[.6*x,y+.05,.6*z-.19],.018)
      }else{
        light.oval(i%2?r:bone,[.64*x,y+.06,.64*z-.19],[.095,.047,.11])
        m.rod(silk,[.68*x,y-.18,.68*z-.19],[.68*x,y-.57-(i%3)*.11,.68*z-.19],.022,0)
      }
    }
    if(k==='shell')m.gem(gold,[0,y+.16,-.19],[.31,.32,.31])
    return
  }
  if(k==='blossom'||k==='lotus'){
    const f=new Model()
    for(let i=0;i<12;i++){
      const a=i*TAU/12,v=i%2?.55:.38
      f.gem(i%2?0xe55489:silk,[Math.sin(a)*v,.18,Math.cos(a)*v],[.16,.27,.36],[-.84,a,0])
      f.rod(0x23966a,[0,-.19,0],[.83*Math.sin(a),.17,.83*Math.cos(a)],.044,0)
    }
    part(f,[0,top,-.2],'flower',1)
    light.oval(r,[0,top+.28,-.18],[.245,.25,.245])
  }
  if(k==='wheel'||k==='mirror'||k==='eye'||k==='idol'){
    const y=top-.29, radius=mote?.76:.92
    const gear=new Model().torus(k==='mirror'?silk:gold,[0,0,0],radius,.054)
    for(let i=0;i<12;i++){
      const a=i*TAU/12, x=Math.sin(a),h=Math.cos(a)
      gear.gem(i%3?c:gold,[x*radius,h*radius,0],[.076,i%3?.16:.39,.071],[0,0,-a])
      if(k==='idol')gear.box(gold,[x*(radius-.17),h*(radius-.17),0],[.106,.18,.06],[0,0,-a])
    }
    part(gear,[0,y,-.3],'dial',1)
    light.torus(r,[0,y,-.29],radius-.076,.019)
    if(k==='mirror')m.oval(0x81d4e6,[0,y,-.37],[radius,.94*radius,.06])
    if(k==='eye'){
      const z=mote?.38:fox?.9:.35
      m.oval(silk,[0,y,z],[.431,.25,.129])
      light.oval(r,[0,y,z+.098],[.206,.22,.066])
      m.gem(dark,[0,y,z+.16],[.067,.198,.022])
    }
    if(k==='idol')m.gem(gold,[0,top-.11,.17],[.38,.58,.22]).gem(r,[0,top-.11,.39],[.09,.32,.08])
  }
  if(k==='pagoda'||k==='cage'){
    const y=mote?.81:top-.48
    for(let i=0;i<(k==='pagoda'?3:1);i++){
      const h=y+.46*i,w=.64-.11*i
      m.box(dark,[0,h,-.28],[w,.49,w])
      for(let j=0;j<4;j++){
        const a=Math.PI*.5*j+.785
        m.rod(gold,[w*.81*Math.sin(a),h-.48,w*.81*Math.cos(a)-.28],[w*.81*Math.sin(a),h+.35,w*.81*Math.cos(a)-.28],.048)
      }
      light.box(r,[0,h,-.28],[w+.013,.22,w+.013])
      m.rod(c,[0,h+.18,-.28],[0,h+.57,-.28],w*1.37,.11,4)
      m.rod(gold,[0,h+.12,-.28],[0,h+.2,-.28],w*1.39,w*1.36,4)
    }
  }
  if(k==='rider'){
    const y=fox?1:1.93
    m.oval(dark,[0,y,-.21],[.38,.21,.41]).rod(c,[0,y,-.22],[0,y+.69,-.1],.28,.19)
    m.oval(bone,[0,y+.8,-.07],[.21,.245,.21]).rod(dark,[0,y+.88,-.06],[0,y+1.15,-.09],.33,.043)
    m.rod(gold,[.38,y-.45,.71],[.38,y+1.55,-.65],.036)
    m.gem(r,[.38,y+1.7,-.77],[.09,.29,.1],[-.6,0,0])
    for(const d of [-1,1]){
      m.rod(dark,[d*.16,y+.51,-.1],[d*.38,y+.29,.24],.113,.084)
      m.rod(0x38202b,[d*.18,y+.21,.07],[d*.35,y-.49,-.18],.13,.088)
      light.gem(r,[d*.09,y+.82,.115],[.082,.024,.04])
    }
  }
  if(k==='hammer'){
    const head=new Model().rod(dark,[0,-.63,0],[0,.84,.17],.067)
    head.box(c,[0,.88,.18],[.82,.42,.48]).box(gold,[0,.91,.18],[.43,.49,.57])
    for(const d of [-1,1])head.gem(r,[.41*d,.87,.18],[.29,.25,.26])
    part(head,[golem?.98:.57,top-.74,.17],'maul',1)
  }
  if(k==='horn'||k==='shard'||k==='blades'){
    for(let i=-2;i<=2;i++){
      const x=i*.19
      const y=top-.61
      const tip:V=[x*2.12,top+.84-Math.abs(x)*.83,-.61]
      if(k==='horn'&&Math.abs(i)!==2) continue
      m.rod(k==='horn'?bone:dark,[x,y,-.36],tip,k==='shard'?.22:.114,.006,5)
      light.rod(r,[x,y+.29,-.33],tip,.037,.006,4)
      if(k==='blades')m.gem(gold,[x*1.32,y+.3,-.39],[.19,.044,.052],[0,0,-x])
    }
  }

  for(const d of [-1,1]){
    if(k==='antlers'){
      m.path(gold,[[d*.12,top,front],[d*.32,top+.32,front-.25],[d*.59,top+.61,front-.43],[d*.61,top+.97,front-.34]],[.083,.065,.049,.009])
      for(let j=0;j<3;j++){
        const y=top+.32+.131*j
        m.rod(bone,[d*(.34+.13*j),y,front-.3],[d*(.22+.36*j),y+.47,front-.18],.051,0)
        light.gem(r,[d*(.22+.36*j),y+.47,front-.18],[.041,.073,.044])
      }
    }
    if(k==='skull'||k==='bone'){
      const z=front+(mote?.34:.26)
      const y=top-.22
      if(k==='skull'){
        m.oval(bone,[0,y,z],[.31,.33,.17]).box(bone,[0,y-.26,z],[.29,.19,.23])
        m.oval(dark,[d*.134,y,z+.14],[.107,.13,.067])
        light.oval(r,[d*.134,y,z+.196],[.057,.056,.013])
        m.rod(bone,[d*.23,y+.13,z],[d*.55,y+.57,z-.21],.114,0)
      }
      for(let i=0;i<5;i++){
        const h=top-.49-.144*i
        m.path(bone,[[0,h,-.31],[d*.49,h+.093,-.2],[d*.43,h,.23],[d*.17,h-.09,.31]],[.049,.042,.036,.009])
      }
    }
    if(k==='wings'||k==='fan'){
      const wing=new Model()
      for(let i=0;i<7;i++){
        const a=.07+i*.22
        const tip:V=[d*(.22+Math.cos(a)*1.11),Math.sin(a)*1.35,-.38-i*.068]
        wing.tri(i%2?c:bone,[0,0,0],tip,[tip[0]-.28*d,tip[1]+.18,tip[2]-.14])
        wing.rod(i%3?r:gold,[0,0,0],tip,.035,.012)
        wing.gem(i%2?r:gold,tip,[.066,.13,.046])
      }
      part(wing,[d*.23,top-.85,-.29],'fin',d)
      if(k==='fan'&&fox)for(let j=0;j<4;j++){
        const tail=new Model().path(c,[[0,0,0],[0,.09,-.39],[0,.37,-.75],[0,.83,-.97],[0,1.09,-1.08]],[.07,.15,.16,.1,.008])
        part(tail,[0,.7,-.47],'tail',d*(j+1)*.27)
      }
    }
    if(k==='veil'||k==='ribbon'){
      const silkBand=new Model()
      for(let i=0;i<5;i++){
        const at=(v:number):V=>[d*(.13+.25*Math.sin(1.1*v)),.17*Math.sin(v)+.12*v,-.38*v]
        silkBand.rod(i%2?c:r,at(i),at(i+1),.081,.051,4)
      }
      part(silkBand,[d*.27,top-.25,0],'silk',d)
      if(k==='veil')m.tri(c,[0,top+.14,.19],[d*.79,top-.74,-.21],[d*.28,top-1.45,.13])
    }
    if(k==='tusk'||k==='mantis'){
      const tusk=new Model().path(k==='mantis'?c:bone,[[0,0,0],[d*.31,-.14,.34],[d*.49,.08,.61],[d*.46,.51,.78],[d*.21,.91,.82]],[.09,.119,.1,.063,.002])
      if(k==='mantis')tusk.tri(r,[d*.46,.51,.78],[d*.23,.91,.82],[0,.26,.61])
      part(tusk,[d*.21,top-.44,front],'scythe',d)
    }
  }
}
