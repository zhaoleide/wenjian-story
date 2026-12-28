import {type Arena,shapeAt,trials,towerRule} from './realms'
import type {Delve} from './pilgrimage'
import { hash } from './land'

type Task='advance'|'wisp'|'guard'|'unlock'|'siege'|'hunt'|'chief'
type Stop={name:string;task:Task;shape:Arena;hint:string}
function room(name:string,task:Task,shape:Arena,hint:string):Stop{return {name,task,shape,hint}}
function line(a:string,b:string,c:string,d:string,e:string,foe:string,verse:string,answer:string){
  return {a,b,c,d,e,foe,verse,answer}
}
// A clue found on the upper floor changes meaning after the inner guardian falls.
const tracks=[
  line('百灯窟','照尾潭','纸扎巷','灯骨台','借火林','白尾掌灯使','每一盏灯上，都写着照水镇一个小孩的名字。','狐狸把灯藏在干燥的洞里。洪水已经漫到它的尾巴。'),
  line('停灵室','生门井','千棺道','八字壁','黄泉渡','无字碑将','有一口棺材，盖子是从外面钉住的。','棺里只有一页天册。被勾去的人又写了一遍自己的名字。'),
  line('雷池六眼','铜铃廊','惊蛰狱','三棱阵','听雷井','镇井雷将','风里有人在念驿站的名册。念到最后一人，铜铃就停了。','井底那人把自己的名字划掉了。他要替整座驿站接下最后一道天雷。'),
  line('折剑龛','负剑桥','风鸣道','无锋殿','百铸炉','背剑石翁','剑锋上刻的都是人名，只有木剑上刻着「回来」。','一缕剑气钻进木剑，朝山下的村子弯了弯。'),
  line('回水穴','流鳞涧','断流滩','玄水坝','藏珠渊','司潮龙子','一百颗明珠围住了一枚空壳。','是龙把洪水锁进了明珠。壳里还留着孩子的一枚乳牙。'),
  line('须根牢','送种桥','虫蛹坡','断枝道','露华池','抱枝枯神','寄生藤不沾雨露，只攀着那些有刻字的枝干。','枝上全是孩子们的愿望。你用小刀刻下「明年见」。'),
  line('沉月阶','逆水回廊','无波亭','照骨壁','睡莲桥','镜心侍女','水下有人与你同行。你停住脚，他多走了一步。','那人抢先替你踩碎了最后一面凶镜。'),
  line('离魂隘','听灵峡','落羽台','安魂石','旧兽冢','归途守兽','骨笛上缺了最后一孔。','拾齐四散的魂魄，笛子里终于传来了主人的呼唤。'),
  line('千疮岩','残盏道','惊红洞','离火台','祭酒窟','朱衣典簿','朱印浸在血里。落过印的纸都不能再写一个字。','用水洗净，底下露出一个仙家的「赦」字。'),
  line('髓脉','断脊渡','复生井','骨笛隘','落牙渊','百骨先锋','龙肋间系着许多写了家乡的布条。','最长的一条指向上空。那里的天已经碎了。'),
  line('倒悬台','长夜梯','无明牢','悬心阶','九幽坪','失面守塔人','往下走时，塔顶的铃响了。','每一层都埋着一座不同的故乡。'),
  line('献俘门','逆臣巷','龙骑场','幽都印室','废诏阁','守玺大将','禁卫身上藏着十二道封印。','每破开一道，玉玺就轻一分。'),
  line('逐风境','归鞘坪','飞羽桥','截云关','听剑亭','悬空剑侍','木剑的剑鞘做得特别长。','里面还装着一把小伞。总有人在桥上等天晴。'),
  line('雷种盘','应劫桥','断云阁','金电台','执刑宫','代劫仙将','雷痕是倒着生的，笔锋朝天。','这是从人间向天上递的一份状纸。'),
  line('登仙坪','接引桥','焚香阶','仙箓殿','忘我池','司名金仙','玉牒正面刻着仙号。','背面一片空白。刚刚这里还有一行小名。'),
  line('七宿渊','问星津','月垣','天心仪','河汉桥','织宿星官','落星划过天幕，地下有一盏灯接住它。','每一盏都是照水镇放出的河灯。'),
  line('沉甲道','刻骨墙','伏神阙','太初锁','坐忘台','执锁神将','神兽背上有一座比指甲还小的房子。','小门开了。里面挤着成千上万的人。'),
  line('一灯街','桥下月','无籍者营','仙箓残卷','归舟渡','未归的行舟','门里传来叩击声。三短，一长。','是你离开灯铺前与师姐约好的暗号。')
]
const odd:Task[]=['wisp','guard','unlock','siege','hunt']
const trialsWithFive=[10,17]
// Keep checkpoint indices and the number of legs stable for v5 saves.
export function roomNames(id:number,seed?:number){
  const d=trials[id]
  if(d.rule!=='tower'||seed===undefined)return d.rooms
  const rooms=d.rooms.slice(0,-1)
  for(let i=rooms.length-1;i>0;i--){
    const j=Math.floor(hash(seed,i,91)*(i+1))
    ;[rooms[i],rooms[j]]=[rooms[j],rooms[i]]
  }
  return [...rooms,d.rooms.at(-1)!]
}
const calamities={
  blood:'血池 · 进入血池截断吸血',bone:'尸潮 · 先斩吞尸者',swords:'剑雨 · 击碎三处阵眼',
  storm:'雷旋 · 避开落雷',mirror:'镜身 · 追击真身',root:'寄生 · 先除藤蔓',
  orbit:'星坠 · 随金圈移动',duel:'仙阵 · 躲开十字剑雨',
}
export function routeFor(id:number,roomId:number,tier:number,seed:number):Stop[]{
  const d=trials[id],track=tracks[id]
  const hint=d.rule==='tower'&&roomId<d.rooms.length-1?'灾变 · '+calamities[towerRule(seed,roomId)]:d.hint
  const main=room(roomNames(id,seed)[roomId],'advance',shapeAt(id,roomId,seed),hint)
  if(roomId===d.rooms.length-1)return [main]
  const stops=[main]
  const x=(id+roomId*2)%5
  const special=trialsWithFive.includes(id)
  if(roomId===0){
    stops.push(room(track.a,id===2?'wisp':odd[x],x%2?'isle':'cross',track.verse))
    if(!special)stops.push(room(track.b,id===2?'guard':odd[(x+1)%5],x%2?'hall':'bridge',track.verse))
  }else if(roomId===1){
    stops.push(room(track.c,id===2?'hunt':odd[x],x%2?'spiral':'aisle',track.verse))
    if(!special)stops.push(room(track.d,id===2?'unlock':odd[(x+1)%5],x%2?'cross':'court',track.answer))
  }else{
    stops.push(room(roomId===2?track.d:track.e,odd[x],roomId===2?'bridge':'hall',track.answer))
  }
  if(tier>0&&roomId<2){
    const k=Math.floor(hash(seed,roomId,107)*5)
    stops.push(room(roomId?'绝阵 · '+track.e:'险道 · '+track.c,odd[k],(['hall','cross','isle','bridge','court'] as Arena[])[k],track.verse))
  }
  if(roomId===1)stops.push(room(track.foe,'chief','ring',track.answer))
  return stops
}
export const section=(r:Delve)=>routeFor(r.id,r.room,r.tier,r.seed)[r.leg]
export function tale(id:number,after:boolean){return after?tracks[id].answer:tracks[id].verse}
