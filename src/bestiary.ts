import { mobs, type Crest, type Shape, type Species, type Tactic } from './data'
import { domains, trials, zoneId } from './realms'
import { lands } from './land'

function beast(name:string, shape:Shape, crest:Crest, tactic:Tactic, second:Tactic, color:number, rune:number):Species {
  const heavy=['golem','guard','dragon'].includes(shape)
  const air=['wisp','bat'].includes(shape)
  const life=heavy?(shape==='golem'?1.82:1.37):air?.76:1
  const speed=heavy?2.14:air?3.21:2.82
  const size=shape==='dragon'?.76:crest==='rider'?.93:1
  return {name,shape,crest,tactic,second,color,rune,life,speed,size}
}
const extra:Species[][]=[
  [beast('衔灯獐','fox','antlers','swoop','nova',0xb97a39,0xffe081),beast('枫叶刀螳','spider','mantis','cleave','pounce',0xb73712,0xffde77)],
  [beast('竹节刀客','guard','blades','pounce','beam',0x217557,0xabff45),beast('翠翎蝶','bat','fan','toxin','nova',0x0c6c48,0xe3ffaa)],
  [beast('白角冰鹿','fox','antlers','beam','swoop',0xe7efff,0x39bcff),beast('负雪玄龟','spider','shell','slam','shoot',0x367486,0xadf6ff)],
  [beast('铜甲犀','fox','tusk','pounce','slam',0x862e24,0xff9034),beast('丹炉精','wisp','cage','nova','toxin',0x922916,0xffdf64)],
  [beast('引路伞妖','wisp','fungus','toxin','swoop',0x1b525b,0x6cfaed),beast('无首船夫','guard','skull','cleave','beam',0x314452,0xafffee)],
  [beast('折扇花魁','mage','fan','nova','summon',0xbb316c,0xffcefe),beast('春山花熊','golem','blossom','slam','pounce',0x865052,0xff9acc)],
  [beast('背剑白猿','golem','blades','cleave','shoot',0x64557c,0xe8bbff),beast('七星剑魄','wisp','wheel','beam','nova',0x4a3293,0xc77dff)],
  [beast('巡云鹤卫','guard','wings','swoop','cleave',0xf9ecbc,0xffc834),beast('云中宝塔','wisp','pagoda','shoot','beam',0x8a6338,0xffefba)],
  [beast('劫云雷灵','wisp','wheel','beam','shoot',0x362586,0x86faff),beast('裂谷雷犀','fox','horn','pounce','nova',0x33419b,0x66eaff)],
]
const storm=[
  { ...mobs[6], name:'掣电苍狼', tactic:'pounce' as const,color:0x6750ae,rune:0x75faff },
  { ...mobs[7], name:'唤雷妖师', tactic:'beam' as const,color:0x7342aa,rune:0x598bff },
  { ...mobs[21], name:'霹雳天兵',tactic:'nova' as const,color:0x335add,rune:0xe094ff }
]
export const earthly=lands.map((_,i)=>[...(i===8?storm:mobs.slice(i*3,i*3+3)),...extra[i]])
// Body plan and appendages define the silhouette. Two attacks form the
// creature's rhythm. Captains, outriders, summons and bosses aren't counted.
type Form = [string, Shape, Crest, Tactic, Tactic]
const rosters:Form[][]=[
  [
    ['灵角鹿','fox','antlers','pounce','shoot'],['寄生花母','mage','blossom','toxin','summon'],['藤妖','snake','ribbon','cleave','toxin'],['树屋灯灵','wisp','cage','shoot','nova'],['青枝螳螂','spider','mantis','swoop','cleave'],
    ['古木山魈','golem','antlers','slam','pounce'],['扇尾翠鸟','bat','fan','swoop','nova'],['踏青木兵','guard','blossom','cleave','beam'],['荆棘藤蛛','spider','horn','toxin','pounce'],['灵泉蝶使','mage','wings','beam','shoot'],
  ],
  [
    ['镜妖','mage','mirror','beam','nova'],['水灵','wisp','ribbon','shoot','toxin'],['幻蝶','bat','mirror','swoop','summon'],['九尾灵狐','fox','fan','pounce','nova'],['明月蚌女','mage','shell','shoot','beam'],
    ['碧鳞水将','guard','tusk','cleave','pounce'],['荷灯鱼灵','wisp','lotus','nova','swoop'],['映月白螭','dragon','antlers','swoop','beam'],['湖底岩蟹','spider','shell','slam','toxin'],['瀑下巨灵','golem','mirror','slam','shoot'],
  ],
  [
    ['毒孢兽','fox','fungus','pounce','toxin'],['岩晶虫','spider','shard','swoop','shoot'],['地脉巨猿','golem','shard','slam','beam'],['菌伞侍童','mage','fungus','toxin','beam'],['荧火蜉蝣','bat','ribbon','nova','shoot'],
    ['磷晶蝎','spider','tusk','cleave','toxin'],['洞主眼','wisp','eye','beam','summon'],['石髓蛇','snake','shard','pounce','cleave'],['长夜菌人','guard','fungus','cleave','nova'],['流萤蜃蛟','dragon','veil','shoot','toxin'],
  ],
  [
    ['血狼','fox','horn','pounce','cleave'],['食尸鬼','guard','skull','swoop','cleave'],['血翼魔','bat','bone','swoop','toxin'],['断旗鬼骑','fox','rider','pounce','beam'],['吞心獠','golem','tusk','pounce','slam'],['血眼妖','wisp','eye','beam','toxin'],
    ['猩红妖姬','mage','veil','summon','shoot'],['黑月刀螳','spider','mantis','cleave','swoop'],['残月魔蛛','spider','wheel','toxin','shoot'],['血池水蟒','snake','blossom','toxin','pounce'],['祭月歌者','mage','wheel','nova','summon'],['夜巡屠夫','guard','hammer','slam','cleave'],
  ],
  [
    ['骷髅刀兵','guard','bone','cleave','shoot'],['骨龙','dragon','bone','beam','swoop'],['噬魂魔','wisp','skull','swoop','nova'],['深渊骨犬','fox','bone','pounce','toxin'],['断肋魔蝠','bat','skull','shoot','cleave'],['尸陀罗','mage','skull','summon','beam'],
    ['骸塔力士','golem','pagoda','slam','nova'],['冥火骨骑','fox','rider','swoop','shoot'],['深谷骨蛇','snake','bone','shoot','toxin'],['千足骨卫','spider','bone','pounce','slam'],['镇魂钟灵','wisp','cage','nova','beam'],['葬骨判官','guard','veil','beam','cleave'],
  ],
  [
    ['天魔将','guard','horn','pounce','slam'],['魔骑兵','fox','rider','cleave','pounce'],['深渊祭司','mage','horn','summon','nova'],['天牢狱卒','golem','cage','slam','cleave'],['熔河赤蛟','dragon','tusk','toxin','swoop'],['铁狱刀轮','wisp','blades','swoop','beam'],
    ['魔宫夜叉','guard','wings','pounce','shoot'],['冥河飞蛇','snake','wings','swoop','toxin'],['熔金魔虫','spider','skull','shoot','slam'],['帝座掌灯人','mage','cage','toxin','shoot'],['黑焰龙鸦','bat','horn','nova','swoop'],
  ],

  [
    ['堕仙官','mage','wheel','beam','summon'],['云甲天兵','guard','mirror','cleave','swoop'],['仙鹤卫','guard','wings','swoop','beam'],['玉阶灵狮','fox','lotus','pounce','slam'],['流金鸾','bat','wings','shoot','swoop'],
    ['含珠玉螭','snake','antlers','swoop','beam'],['天池莲华','wisp','lotus','shoot','summon'],['白玉神将','golem','idol','slam','shoot'],['侍香玉女','mage','lotus','nova','shoot'],['金铃鲸','bat','whale','nova','beam'],
  ],
  [
    ['剑灵','wisp','blades','beam','pounce'],['剑傀','golem','blades','pounce','cleave'],['御剑仙魂','guard','blades','swoop','shoot'],['碎剑灵貂','fox','blades','swoop','nova'],['七星飞燕','bat','blades','shoot','beam'],
    ['飞刃螳','spider','mantis','pounce','shoot'],['试剑人','mage','blades','summon','swoop'],['匣中游龙','dragon','blades','pounce','nova'],['斩风剑客','guard','fan','beam','pounce'],['锻剑灵猿','golem','hammer','slam','beam'],
  ],
  [
    ['雷鹰','bat','shard','swoop','beam'],['风灵','wisp','fan','nova','shoot'],['雷霆巨人','golem','hammer','slam','summon'],['雷池蛟','dragon','horn','beam','nova'],['风眼阵使','mage','eye','shoot','summon'],
    ['霆杖仙官','guard','hammer','cleave','nova'],['踏电雷兽','fox','shard','pounce','beam'],['云缨飞蛇','snake','fan','cleave','swoop'],['疾电螳','spider','shard','beam','pounce'],['鸣雷翼神','mage','wings','nova','swoop'],
  ],
  [
    ['星灵','wisp','wheel','shoot','swoop'],['陨星兽','fox','wheel','pounce','shoot'],['星辰神卫','guard','wheel','cleave','beam'],['垂星神鸟','bat','ribbon','beam','nova'],['星槎巡游者','mage','pagoda','nova','beam'],
    ['负星鲸','bat','whale','swoop','nova'],['金乌星使','mage','fan','summon','cleave'],['流火天牛','spider','horn','pounce','nova'],
  ],
  [
    ['神傀','guard','idol','slam','shoot'],['远古巨人','golem','idol','pounce','nova'],['镇狱神兽','fox','tusk','cleave','beam'],['金甲神龟','spider','shell','beam','slam'],
    ['衔碑神龙','dragon','pagoda','shoot','cleave'],['缚神狱使','mage','cage','summon','swoop'],['祭祀之眼','wisp','idol','nova','toxin'],['持天杵卫','guard','hammer','pounce','cleave'],
  ],
  [
    ['虚空兽','fox','eye','swoop','beam'],['混沌魔眼','wisp','eye','nova','beam'],['时空守卫','guard','mirror','beam','slam'],['虚隙蝶','bat','eye','toxin','nova'],['无极星蛟','dragon','eye','nova','summon'],
    ['颠倒行者','mage','mirror','summon','toxin'],['碎界之手','golem','eye','slam','swoop'],['太初灵蛇','snake','wheel','shoot','pounce'],['幻空之蛛','spider','mirror','beam','swoop'],
  ],
]
const variations = [0x144949,0x5281b4,0x693987,0x931938,0x5f6266,0x64273d,0xcc9860,0x655fad,0x2b43bc,0x663aac,0x905322,0x542191]
export const celestial = rosters.map((list,i)=>list.map(([name,shape,crest,first,next],j)=>{
  const d=domains[i]
  const c=[variations[i],d.edge,d.color,0xe5dac2,0x1d1f45][j%5]
  return beast(name,shape,crest,first,next,c,[d.light,0xffd580,0x95eaff][j%3])
}))
export const creatures=(realm:number,zone:number)=>realm?celestial[zoneId(realm,zone)]:earthly[zone]
const rulers:[Shape,Crest][]=[
  ['golem','blossom'],['fox','mirror'],['dragon','shard'],['guard','horn'],['golem','skull'],['guard','rider'],
  ['mage','lotus'],['guard','blades'],['golem','hammer'],['bat','whale'],['golem','idol'],['mage','eye']
]
const lords:[Shape,Crest][]=[
  ['fox','fan'],['mage','skull'],['guard','hammer'],['guard','blades'],['dragon','antlers'],
  ['mage','blossom'],['fox','mirror'],['fox','shard'],['mage','horn'],['dragon','bone'],['wisp','eye'],['guard','wings'],
  ['guard','fan'],['golem','hammer'],['mage','wheel'],['golem','pagoda'],['spider','shell'],['mage','idol'],
]
export function sovereign(id:number,trial:boolean){
  const t=trial?trials[id]:undefined
  const [shape,crest]=(trial?lords:rulers)[id]
  const zone=t?zoneId(t.realm,t.zone):id
  const tint=domains[zone]?.light??lands[t!.zone].air
  const col=variations[zone]??lands[t!.zone].leaf
  const b=beast(t?t.lord:domains[id].boss,shape,crest,'cleave','beam',col,tint)
  b.speed=2.27
  b.size=(zone>=9?3.06:1.91)*(shape==='spider'?1.29:shape==='dragon'?.78:1)
  if(!trial&&id>=9)b.size=[2.87,3.18,2.79][id-9]
  return b
}
