import type { Gear, HeroSave } from './gear'
import { challengeLevel, trials } from './realms'
function relic(name:string,slot:number,set:number,art:string,desc:string,hue:number){
  return {name,slot,set,art,desc,hue}
}
// Stable ids. The first entry in each dungeon pool is the first-clear prize.
// Two different relics can have the same parent set without sharing their power.
export const relics=[
  relic('狐火',2,3,'狐火逐光','第三段普攻射出三枚追魂狐火。',0xff813d),
  relic('幽冥',1,2,'冥灯护体','受击后反震近敌，回一成气血，每 10 秒一次。',0x95abff),
  relic('鸣霆',0,4,'三钉镇雷','回天雷环收拢后留下三枚雷钉，依次炸开。',0x82caff),
  relic('剑心',3,2,'万刃藏锋','普攻第三式落下四道追剑。',0xffdd76),
  relic('龙鳞',1,1,'逆鳞','受击后展开护盾并冻住近敌，每 12 秒一次。',0x5acbff),
  relic('青木长生',1,0,'花开不息','战斗中每 6 秒绽放灵花，恢复一成气血，缠住近敌。',0x64ff91),
  relic('照影',2,2,'镜里分光','施法后在目标处投下镜像，延迟斩击。',0xa4eaff),
  relic('聚灵',3,0,'归元','施法回灵 8 点，击杀额外回灵 3 点。',0x70ffbf),
  relic('血契',2,3,'血祭','血量高于一半时伤害提高两成。',0xff5a63),
  relic('万骸',1,1,'骨墙','每斩五敌获得一层骨盾。',0xaaffee),
  relic('深渊',0,2,'深渊引力','每次踏云步在原地留下引力旋涡。',0xdc72ff),
  relic('天魔战衣',1,3,'魔焰护身','受击时引爆魔火，持续灼烧周围敌人。',0xff503a),
  relic('太虚',0,0,'一剑化三清','施放非普攻法术时追加三道穿透剑光。',0xfff6d2),
  relic('九霄雷神冠',1,4,'天雷复响','雷法命中后延迟落下第二道天雷，每秒一次。',0xb77aff),
  relic('封仙圣印',3,0,'止戈','施法封住附近敌人一息，精英和首领短暂停顿。',0xffce58),
  relic('星陨',0,2,'星落无涯','施法时召下三枚陨星，追击附近目标。',0x87aaff),
  relic('太古神甲',1,1,'不灭','每 15 秒抵消一次致命攻击并回复三成气血。',0xffdb70),
  relic('混沌神剑',0,4,'混沌开天','施法后五发时空裂刃在目标间绽开。',0xf992ff),
  relic('冰魄',0,1,'碎冰','冰冻的敌人死亡时爆裂并冰封附近敌人。',0x8ce6ff),
  relic('雷龙',3,4,'龙过长空','施放雷法，召雷龙横扫前方，每 5 秒一次。',0x78b7ff),
  relic('万剑',2,2,'剑雨未央','万剑归宗结束后留下持续三秒的残阵。',0xffce72),
  relic('血魔',1,3,'饮血为盾','四秒内连斩可吸血并获得护盾。',0xff3651),
  relic('深渊魔器',3,2,'蚀魂','每次闪避召出一道噬魂弧光，命中恢复灵力。',0xe981ff),
  relic('天魔剑',0,3,'断罪','对血量不足三成的敌人增伤一半。',0xff432b),
  relic('天魔戒',2,3,'斩业','击杀精英削减已装配法术的剩余冷却。',0xff385d),
  relic('天魔佩',3,3,'血月当空','连斩续接血月，每斩五敌爆发一圈血浪。',0xff8d88),
  relic('九霄雷刃',0,4,'雷斩','普攻第三段引出雷链，弹射至多五敌。',0x49e6ff),
  relic('九霄雷戒',2,4,'叠霆','五雷囚阵每次脉冲额外电击中心。',0xeb83ff),
  relic('九霄雷佩',3,4,'踏电','踏云步结束时落雷，震开身边敌人。',0x76deff),
  relic('混沌神袍',1,4,'归墟','受击爆开时空裂隙，聚敌并冻结。',0xbb7aff),
  relic('混沌神戒',2,4,'轮回','施法令其他已装配法术的冷却缩短一秒。',0xff98ee),
  relic('混沌神印',3,4,'造化','每 8 秒向八方射出穿透星芒，回灵 20 点。',0xffdc8a),
]
export const originOf = relics.map((_,i)=>trials.findIndex(t=>t.powers.includes(i)))
export const sealOf = (item?:Gear|null)=>item?.rune ?? item?.relic
export const activeSeal = (item?:Gear|null) => relics[sealOf(item) ?? -1]
export const rareAffix = ['','玉髓','星辉','天铸']
export function transcribe(s:HeroSave, item:Gear, n:number) {
  if(![...s.items,...s.stash].includes(item))return false
  if(n===-1){
    if(item.rune===undefined)return false
    delete item.rune
    return true
  }
  if(!Number.isInteger(n)||!s.sky?.archive[n] || relics[n]?.slot!==item.slot || sealOf(item)===n) return false
  if(n===item.relic)delete item.rune
  else item.rune=n
  return true
}
export function validRelic(g:Gear,s:HeroSave) {
  if(!g||typeof g!=='object')return false
  const special = 'relic' in g
  const matches = (n?:number) => Number.isInteger(n) && !!s.sky?.archive[n!] && relics[n!]?.slot===g.slot
  return Object.keys(g).length===9+Number('rune' in g)+2*Number(special) &&
    (!('rune' in g)|| (matches(g.rune)&&g.rune!==g.relic)) &&
    ('depth' in g)===special &&
    (!special || (matches(g.relic)&&g.set===relics[g.relic!].set&&g.quality===4&& Number.isInteger(g.depth)&&g.depth!>=0&&g.depth!<s.sky!.archive[g.relic!]&&
      g.level<=challengeLevel(originOf[g.relic!],g.depth!)))
}
