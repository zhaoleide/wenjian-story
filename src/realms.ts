import { clamp, type Pos } from './common'
import { lands, villages, gatherings, hash } from './land'

// A realm has a persistent address. Human habitats and chapter-local coordinates
// never use the ids of the other continents.
export const realms = [
  { name: '人间', levels: '1–27', tint:'#ffbd72', motto:'一盏明灯，九域故人', gate:'从照水镇出发' },
  { name: '灵界', levels:'26–49', tint:'#81f9ce', motto:'树下三封信，月中两个人', gate:'完成人间八章的任一结局' },
  { name: '魔界', levels:'35–99', tint:'#ff8d86', motto:'血月照骨，名册之外', gate:'35 级，续通万灵古森的灵脉' },
  { name: '仙界', levels:'48–74', tint:'#ffe495', motto:'登天问道，谁改了天书', gate:'48 级，完成灵界三域' },
  { name: '神界', levels:'73–99', tint:'#b7a4ff', motto:'群星熄灭之前，再点一次灯', gate:'73 级，完成仙界三域' },
]
export const breadth = 512
export const heightLimit = 320
export const widthLimit = breadth * 1.5
export const domainAt = (p:Pos) => clamp(Math.floor((p.x + widthLimit)/breadth),0,2)
export const zoneId = (realm:number, col:number) => (realm-1)*3+col
export const realmOf = (id:number) => 1+Math.floor(id/3)
export const anchorOf = (id:number) => ({x:(id%3-1)*breadth,z:0})
export const difficulty = ['普通','困难','炼狱','噩梦']
export const boons = ['专属神通','淬炼词缀','神通进阶','称号与坐骑灵焰']
export const titles = ['狐火行者','冢中客','执雷判官','剑心独照','驭龙者','长生枝','破镜人','万灵之友','血月客','白骨将','无底行者','天魔破军','凌虚剑仙','九霄雷君','封仙使','陨星使','太古神将','五界执灯人']
function territory(name:string, start:number, end:number, town:string, boss:string, set:number, weather:string, motif:string, feature:string, color:number, edge:number, light:number, air:number) {
  return {name,start,end,town,boss,set,weather,motif,feature,color,edge,light,air}
}
export const domains = [
  territory('万灵古森',26,34,'长生树屋','万年青木尊',0,'萤雨','古木、藤桥、生命泉','斩断寄生根，救回树心',0x174c43,0x116365,0x74ffb6,0x398a83),
  territory('镜月灵湖',34,42,'倒月渡','镜月妖后',1,'月瀑','水镜、白荷、水下宫殿','寻出唯一没有倒影的真身',0x285c95,0x4597c9,0xb3f6ff,0x92b7e6),
  territory('幽荧洞天',42,49,'石萤市','地脉吞灵兽',2,'灵潮','荧光菌林、晶簇、暗河','追逐灵潮，踏泉平息兽群',0x352566,0x552c86,0xec82ff,0x393780),
  territory('血月荒原',35,52,'断旗营','血月魔君',3,'血雨','枯林、白骨、血月','守住血池，截断魔君汲血',0x562333,0x8a2731,0xff4044,0x983442),
  territory('万骸深渊',60,79,'葬骨渡','万骨魔尊',2,'骨尘','巨骸、白骨塔、深渊','斩杀吞尸者，止住亡魂复苏',0x283039,0x38505b,0x78f1cf,0x61707a),
  territory('天魔皇城',90,99,'不夜楼','天魔大帝',3,'灰烬','黑金城垣、魔像、熔河','冲破魔骑，斩断三道禁锁',0x462038,0x8c3136,0xff7529,0x903144),
  territory('太虚仙宫',48,57,'玉阶台','太虚仙尊',0,'金羽','金顶、玉阶、仙池','镇守玉坛，挡下天兵',0xb9d6df,0x6ebccc,0xffce67,0xb7dff7),
  territory('万剑天域',57,66,'铸云台','万剑道君',2,'剑雨','浮岛、断山、巨剑','顺风御剑，击破剑阵阵眼',0x626694,0x8595d9,0xa6eaff,0x97a6e9),
  territory('风雷天海',66,74,'引霆台','九天雷帝',4,'雷旋','雷云、风涡、悬塔','穿过风眼，追击御雷仙骑',0x203467,0x494b97,0x55deff,0x5356a4),
  territory('星辰神域',73,82,'星宿渡','吞星神鲲',4,'流星','星河、陨石、观星台','踏入旋转星盘，避开星坠',0x18285b,0x3b3988,0xffd589,0x332c79),
  territory('太古神墟',82,91,'残碑林','太古战神',1,'金沙','巨像、荒殿、神骨','破坏神甲和锁链，攻击核心',0x6c5048,0x957350,0xffdb78,0xc19a77),
  territory('混沌天境',91,99,'无相门','混沌天尊',4,'时隙','裂隙、悬陆、破碎星环','借时隙移位，夺回五界灯芯',0x24194e,0x521476,0xee93ff,0x562178),
]
export const earthEvents = [
  ['上元夜袭','暮灯','古镇、枫林、稻畦','守住镇门，护送一街的灯','灯市散了，桥头那盏灯还亮着。'],
  ['蛛网迷踪','竹雾','竹楼、峡谷、雾涧','割断三层蛛网，寻到洞口','有人用蛛丝织了一封没有字的信。'],
  ['薄冰引狼','暴雪','冰湖、雪松、冰窟','打裂冰湖，引狼踏冰','狼爪留下的不是足印，是青色的冰花。'],
  ['旧炉重燃','火山雨','废矿、火山、岩浆河','打开熔渠，引熔流冲散兽群','几百年过去，炉底还在响。'],
  ['孤舟渡魂','夜雾','芦荡、鬼船、荒庙','循灯护送夜航的渡船','最后一艘船，等一位不肯过河的人。'],
  ['樱中幻身','花雨','花海、红桥、庭院','在幻阵中认出真狐','花落在肩上的，才有血肉。'],
  ['残锋问心','剑岚','绝壁、残剑、栈道','唤醒三柄古剑，合阵破敌','残剑都朝着一个方向，像在等故人。'],
  ['扶摇渡劫','云涌','云海、道观、浮石','御剑借风，穿过三层劫云','渡劫者没有留下名字，只留一道剑痕。'],
  ['荒野引霆','雷暴','焦土、雷柱、闪电裂谷','用铜柱引天雷，击退雷兽潮','听雷驿的铃声，竟比闪电快了一息。'],
]
export const earthSite = (i:number) => gatherings[i]
export type Arena = 'bridge'|'court'|'ring'|'cross'|'hall'|'isle'|'spiral'|'aisle'|'octagon'
export type TrialRule = 'fox'|'tomb'|'rod'|'swords'|'wyrm'|'root'|'mirror'|'soul'|'blood'|'bone'|'tower'|'king'|'chase'|'storm'|'duel'|'orbit'|'armor'|'chaos'
function trial(name:string,realm:number,zone:number,lv:number,rule:TrialRule,shapes:Arena[],rooms:string[],lord:string,hint:string,story:string,powers:number[]){
  return {name,realm,zone,lv,rule,shapes,rooms,lord,hint,story,powers}
}
export const trials = [
  trial('赤狐秘窟',0,0,4,'fox',['aisle','cross','ring'],['萤尾小径','三面狐影','丹火深穴'],'赤瞳狐姥','追击狐火，辨真破影','镇上一百盏河灯，昨夜都被一条红尾带进了山。',[0]),
  trial('幽冥古墓',0,4,9,'tomb',['hall','cross','octagon'],['石俑夹道','轮转生门','长明墓室'],'幽都镇墓使','避开地刺，封棺止复生','墓门写着一句怪话，来客请替自己盖上棺盖。',[1,18]),
  trial('沉雷地宫',0,8,12,'rod',['bridge','court','octagon'],['万雷甬道','断魂雷阵','判官金殿'],'雷狱判官','普攻铜柱引雷，击穿雷盾','三年前，守驿修士替全镇接了一道天雷。昨夜井底又响起他的声音。',[2,19]),
  trial('万剑陵',0,6,19,'swords',['cross','bridge','ring'],['万剑栈道','断刃阵眼','葬锋台'],'断锋剑魂','穿越飞剑阵，击破残锋','每一柄剑，都记得主人最后说的一个字。',[3,20]),
  trial('龙渊禁地',0,7,25,'wyrm',['isle','hall','ring'],['逆鳞水道','潮生龙穴','溯源龙渊'],'镇渊苍龙','躲避龙息，碎卵斩龙','潜龙衔珠入渊，岸上的潮声从此没停。',[4]),
  trial('万灵树心',1,0,31,'root',['isle','spiral','ring'],['枯藤底层','千枝中庭','参天树冠'],'蚀心花母','斩除寄生根须，阻止回血','孩子在树心刻了自己的名字。那块树皮却开始喊疼。',[5]),
  trial('镜湖倒宫',1,1,38,'mirror',['court','aisle','isle'],['沉月宫门','左右倒影','镜底无月'],'镜月双生','破镜识真，击杀本体','照一照水面，你的倒影正在向你求援。',[6]),
  trial('灵魂禁谷',1,2,46,'soul',['bridge','isle','cross'],['磷光罅隙','聚灵阵','回魂幽谷'],'暴走灵猊','收集游魂，安抚暴走灵兽','百兽不愿归林，只因林中已经听不到唤它们的人。',[7]),
  trial('血魔窟',2,0,40,'blood',['ring','bridge','isle'],['滴血岩窟','争泉石廊','噬血王座'],'饮血亲王','争夺血池，反制吸血','洞壁上半颗未干的朱印，和天册上的一模一样。',[8,21]),
  trial('万骸渊',2,1,65,'bone',['cross','hall','isle'],['白骨渡','百鬼营','骨龙巢'],'九首骨龙','骨潮来袭，斩杀食尸者','每根骨头上都刻着一个被天册划掉的名字。',[9]),
  trial('深渊魔塔',2,1,72,'tower',['ring','spiral','bridge','hall','octagon'],['残层','逆阶','困兽层','守塔人','天渊之眼'],'无面塔主','随机层序与灾变，逐层结算','塔永远向下生长。上一层留下的脚印，这里已经落满灰。',[10,22]),
  trial('天魔禁宫',2,2,96,'king',['court','hall','cross','ring'],['炙骨宫门','魔骑前殿','十二禁卫','天魔内廷'],'帝座真魔','连斩魔将，毁禁锁战魔王','玉玺底下压着一份仙诏，要他永世不得回乡。',[11,23,24,25]),
  trial('悬天剑阁',3,1,58,'chase',['bridge','isle','cross'],['踏风阁','追剑坪','百剑天门'],'天阁剑主','御剑逐敌，穿越百剑','阁中有一柄小小的木剑，也被郑重地供在云端。',[12]),
  trial('九霄雷狱',3,2,68,'storm',['octagon','bridge','isle'],['雷池','连环劫道','神雷绝顶'],'行刑雷尊','躲避连环雷劫，夺取雷眼','一道劫雷，打在天册上。墨下藏着另一行字。',[13,26,27,28]),
  trial('封仙台',3,0,73,'duel',['hall','court','octagon'],['接引殿','四方仙将','问罪天台'],'封仙执笔官','连战仙将，破除仙印','升仙的最后一步，竟是交出自己的名字。',[14]),
  trial('陨星神庭',4,0,81,'orbit',['isle','ring','octagon'],['落星廊','观星仪','天枢星庭'],'负星巨灵','踏旋转星盘躲避陨星','群星像一张旧地图，每一点都是一间曾经亮过的窗。',[15]),
  trial('太古神墓',4,1,90,'armor',['aisle','court','cross'],['石甲甬道','困神锁','镇狱神陵'],'镇狱玄武','破坏神甲和锁链，显露弱点','守墓的神兽背着一座城。城里仍有人敲钟。',[16]),
  trial('混沌之门',4,2,99,'chaos',['bridge','spiral','ring','isle','octagon'],['重回上元','倒转灵泉','天书残页','星蚀','无始之门'],'无始古神','回溯五界，打破时空轮回','最后一扇门，和照水镇灯铺的门一样高。你伸手，里面也有人在敲。',[17,29,30,31]),
]
export const dungeonGate = (id:number) => {
  const t=trials[id]
  if(t.realm===0) return {x:villages[t.zone].x+(t.zone%2?-1:1)*8.4,z:villages[t.zone].z+8.6}
  const base=anchorOf(t.zone)
  return {x:base.x+(id===10?-21:21),z:14}
}
export function zoneName(realm:number, col:number) {
  return (realm ? domains[zoneId(realm,col)]:lands[col]).name
}
export const challengeLevel = (id:number,tier:number) => Math.min(99,trials[id].lv + [0,3,7,12][tier])
export const rating = (lv:number,tier=0) => Math.round((332+103*lv+lv*lv*.24)*[1,1.43,1.72,1.96][tier])
export const towerRule = (seed:number, room:number):TrialRule => (['blood','bone','swords','storm','mirror','root','orbit','duel'] as const)[Math.floor(hash(seed,room,79)*8)]
export const arenas:Arena[] = ['bridge','court','ring','cross','hall','isle','spiral','aisle','octagon']
export function shapeAt(id:number,room:number,seed:number) {
  const t=trials[id]
  return t.rule==='tower'?arenas[Math.floor(hash(seed,room,23)*arenas.length)] : t.shapes[room]
}

const vaultLight=[0xff9036,0x73f9ad,0x52ceff,0xa4e4ff,0x39ffca]
export const flareOf=(realm:number,zone:number,id:number)=>realm?domains[zone].light:vaultLight[id]
