import { TAU, type Pos } from './common'

export type Shape = 'fox' | 'wisp' | 'guard' | 'spider' | 'bat' | 'golem' | 'snake' | 'mage' | 'dragon'
export type Tactic = 'pounce' | 'shoot' | 'cleave' | 'toxin' | 'swoop' | 'slam' | 'nova' | 'summon' | 'beam'
export type Crest = 'antlers'|'blossom'|'wings'|'tusk'|'fan'|'fungus'|'ribbon'|'shard'|'hammer'|'blades'|'skull'|'wheel'|'horn'|'shell'|'eye'|'rider'|'bone'|'lotus'|'mirror'|'whale'|'pagoda'|'idol'|'veil'|'mantis'|'cage'
export interface Species {
  crest?: Crest
  device?:'rod'|'ice'|'web'|'sluice'|'sword'|'egg'|'briar'|'lock'|'armor'|'seal'
  second?: Tactic
  name: string
  shape: Shape
  tactic: Tactic
  color: number
  rune: number
  life: number
  speed: number
  size: number
}
const mob = (
  name: string,
  shape: Shape,
  tactic: Tactic,
  color: number,
  rune: number,
  life = 1,
  speed = 2.1,
  size = 1
): Species => ({ name, shape, tactic, color, rune, life, speed, size })
export const mobs = [
  mob('赤尾灵狐', 'fox', 'pounce', 0x9b3229, 0xffb652, 0.95, 2.85),
  mob('青灯怨灵', 'wisp', 'shoot', 0x173756, 0x70ffed, 0.72, 1.55),
  mob('失魂刀卫', 'guard', 'cleave', 0x384467, 0xf54938, 1.5, 1.85),
  mob('翠竹妖蛛', 'spider', 'toxin', 0x234933, 0xccf65d, 0.84, 2.35),
  mob('夜巡翼蝠', 'bat', 'swoop', 0x38245d, 0xff6bdc, 0.78, 3.1),
  mob('花冠青蟒', 'snake', 'shoot', 0x237573, 0xaaff46, 1.25, 1.75),
  mob('雪原霜狼', 'fox', 'swoop', 0xccedfc, 0x1196ff, 1.08, 2.65, 1.08),
  mob('寒魄妖师', 'mage', 'nova', 0x326199, 0x92fcff, 0.9, 1.72),
  mob('冰川巨灵', 'golem', 'slam', 0x477ca5, 0x67ffff, 2.3, 1.18),
  mob('火鳞魔蝠', 'bat', 'shoot', 0x9c221b, 0xffad24, 0.85, 2.55),
  mob('熔甲战傀', 'golem', 'pounce', 0x58332d, 0xff4b0e, 1.83, 1.68, 0.91),
  mob('焚心蛇妖', 'snake', 'toxin', 0xb32c21, 0xffb345, 1.14, 2.04),
  mob('浮灯水鬼', 'wisp', 'nova', 0x422f65, 0xe29aff, 0.87, 2.3, 1.12),
  mob('渡魂使', 'mage', 'summon', 0x29243b, 0x4fffd7, 1.37, 1.67),
  mob('忘川禁卫', 'guard', 'pounce', 0x325259, 0x48ffee, 1.68, 2.12),
  mob('花影妖狐', 'fox', 'nova', 0xed9eae, 0xf41661, 0.98, 3.1),
  mob('织梦灵蛛', 'spider', 'swoop', 0x713953, 0xe895ff, 1.04, 2.85),
  mob('流霞术士', 'mage', 'beam', 0xb95473, 0xffcc46, 1.43, 1.55),
  mob('剑冢残魂', 'guard', 'beam', 0x382750, 0xbc87ff, 1.4, 2.2),
  mob('噬灵血蛛', 'spider', 'summon', 0x71211e, 0xff5452, 1.42, 2.08),
  mob('裂地石魁', 'golem', 'slam', 0x463652, 0xda52ff, 2.42, 1.48, 1.12),
  mob('摘星天将', 'guard', 'cleave', 0x87673b, 0xffdd68, 1.7, 2.47, 1.1),
  mob('流金飞羽', 'bat', 'nova', 0xe9b744, 0xff613c, 1.18, 2.87),
  mob('玉鳞螭蛟', 'snake', 'beam', 0x278582, 0xa2ffdd, 1.58, 1.94, 1.22),
]
export const heralds = [
  mob('噬墨玄狐', 'fox', 'swoop', 0x26355a, 0x75eeff, 1.68, 3.14, 1.21),
  mob('青箬引蛛', 'spider', 'summon', 0x534874, 0xbaff5c, 1.61, 2.13, 1.18),
  mob('吞雪鬼灯', 'wisp', 'beam', 0x357696, 0x44faff, 1.75, 2.43, 1.38),
  mob('火眼狱卒', 'guard', 'pounce', 0x6b2b1e, 0xffb839, 2.14, 2.4, 1.23),
  mob('青鳞水君', 'snake', 'nova', 0x1e4c54, 0x3aff95, 2.1, 2.32, 1.41),
  mob('魇花蝶使', 'bat', 'toxin', 0xecc3f3, 0xf7258a, 1.91, 3.1, 1.44),
  mob('执律星官', 'mage', 'cleave', 0x373154, 0xf7c462, 2.38, 2.44, 1.34),
  mob('云渊夔兽', 'golem', 'beam', 0x2d3d82, 0x98f6ff, 2.58, 2.31, 1.17),
]
export const bosses = [
  mob('丹枫狐君', 'fox', 'pounce', 0xffdfb0, 0xff511b, 1, 2.25, 2.12),
  mob('万毒蛛母', 'spider', 'toxin', 0x382457, 0x9eff39, 1, 2, 2),
  mob('玄冰山魄', 'golem', 'slam', 0x4c91b2, 0x8eeaff, 1, 1.72, 1.8),
  mob('焚天烛蟒', 'snake', 'beam', 0xaf3317, 0xffad36, 1, 1.86, 2.25),
  mob('忘川冥主', 'mage', 'summon', 0x201c3e, 0x48fada, 1, 1.94, 1.72),
  mob('赤霞翼王', 'bat', 'swoop', 0xb42c4b, 0xffda56, 1, 2.51, 2.02),
  mob('堕仙剑尊', 'guard', 'cleave', 0x343358, 0xd677ff, 1, 2.32, 1.8),
  mob('应劫苍龙', 'dragon', 'nova', 0x136b71, 0xffce59, 1, 2.45, 1.5),
]
export interface Obstacle extends Pos {
  r: number
  kind:
    | 'tree'
    | 'lamp'
    | 'crystal'
    | 'sword'
    | 'rock'
    | 'bamboo'
    | 'column'
    | 'house'
    | 'booth'
    | 'waystone'
    | 'chime'
    | 'totem'
    | 'shrine'
    | 'flag'
    | 'relic'
}
export type Region = {
  name: string
  chapter: string
  theme: string
  story: string
  need: number
  level: number
  relic: number
  rx: number
  rz: number
  power: number
  base: number
  fog: number
  sun: number
  sky: number
  ground: number
  glow: number
  leaf: number
  pool: number
  objs: Obstacle[]
}
const ring = (n: number, rx: number, rz: number, types: Obstacle['kind'][], offset = 0, r = 0.81): Obstacle[] =>
  Array.from({ length: n }, (_, i) => {
    const a = (i / n) * TAU + offset
    return { x: Math.sin(a) * rx, z: Math.cos(a) * rz, kind: types[i % types.length], r }
  })
export const regions: Region[] = [
  {
    name: '鹤鸣台',
    relic: 0,
    chapter: '壹',
    theme: '丹枫',
    story: '山门已闭，唯有赤狐衔着断剑归来。',
    need: 18,
    level: 1,
    rx: 14,
    rz: 13,
    power: 2,
    base: 0,
    fog: 0x7db0b4,
    sun: 0xffebbd,
    sky: 0xbde7ff,
    ground: 0x9c7069,
    glow: 0xffb248,
    leaf: 0xe63e15,
    pool: 0x2b9293,
    objs: ring(8, 10.55, 9.82, ['tree', 'lamp', 'lamp', 'tree'], Math.PI / 8, 0.66),
  },
  {
    name: '碧竹涧',
    relic: 2,
    chapter: '贰',
    theme: '幽篁',
    story: '青丝封住了深涧，笛声从竹林深处传来。',
    need: 25,
    level: 3,
    rx: 12,
    rz: 20,
    power: 3.3,
    base: 0,
    fog: 0x5ba994,
    sun: 0xffefcc,
    sky: 0xa3e4ed,
    ground: 0x62916d,
    glow: 0x91ffb5,
    leaf: 0xafdf45,
    pool: 0x0d7471,
    objs: [
      ...ring(8, 8.9, 13, ['bamboo', 'rock', 'bamboo', 'bamboo'], 0.42),
      ...ring(3, 4, 6, ['lamp', 'bamboo', 'rock'], 0.51, 0.65),
    ],
  },
  {
    name: '寒镜湖',
    relic: 1,
    chapter: '叁',
    theme: '霜雪',
    story: '千年寒镜破裂，冰川下传来闷雷。',
    need: 31,
    level: 5,
    rx: 18,
    rz: 12,
    power: 2,
    base: 1,
    fog: 0x96c0e1,
    sun: 0xe5fcff,
    sky: 0xafd6ff,
    ground: 0x997b9d,
    glow: 0x73faff,
    leaf: 0xffffff,
    pool: 0x24639a,
    objs: [...ring(6, 13, 8, ['crystal', 'rock'], 0.36, 1.06), ...ring(2, 6, 3, ['crystal'], 1.57, 0.98)],
  },
  {
    name: '烬火谷',
    relic: 3,
    chapter: '肆',
    theme: '熔岩',
    story: '赤焰吞没古道，烛蟒守着最后一缕真火。',
    need: 36,
    level: 8,
    rx: 12,
    rz: 18,
    power: 5,
    base: 2,
    fog: 0x9b4435,
    sun: 0xffbb88,
    sky: 0xb9afff,
    ground: 0xc33910,
    glow: 0xff7024,
    leaf: 0xff982d,
    pool: 0xf34b14,
    objs: [
      ...ring(8, 8, 12, ['column', 'crystal', 'rock', 'rock'], 0.2, 1),
      ...ring(2, 4.5, 6, ['rock'], 0.62, 1.35),
    ],
  },
  {
    name: '幽灯渡',
    relic: 1,
    chapter: '伍',
    theme: '忘川',
    story: '河上灯火明灭，旧日的引路人已成冥主。',
    need: 42,
    level: 11,
    rx: 22,
    rz: 10,
    power: 5,
    base: 3,
    fog: 0x315169,
    sun: 0xa1cbff,
    sky: 0xadbcff,
    ground: 0x643971,
    glow: 0x36faff,
    leaf: 0x7cf8f2,
    pool: 0x0b5361,
    objs: [
      ...[-15, -7, 7, 15].flatMap(x => [-5.3, 5.3].map(z => ({ x, z, r: 0.73, kind: 'lamp' as const }))),
      ...ring(2, 12, 7, ['column'], Math.PI / 2, 1),
    ],
  },
  {
    name: '落樱原',
    relic: 3,
    chapter: '陆',
    theme: '花雨',
    story: '风里落满绯色灵羽，山花一夜盛开。',
    need: 46,
    level: 14,
    rx: 17,
    rz: 17,
    power: 2,
    base: 0,
    fog: 0xdcb1c1,
    sun: 0xffe7ca,
    sky: 0xfbd8ff,
    ground: 0x996270,
    glow: 0xffb8cc,
    leaf: 0xff96bc,
    pool: 0x65a3a2,
    objs: [
      ...ring(7, 12.2, 12.2, ['tree', 'tree', 'rock'], 0.28, 0.82),
      ...ring(4, 6.5, 6.5, ['lamp', 'tree'], 0.62, 0.66),
    ],
  },
  {
    name: '沉剑墟',
    relic: 2,
    chapter: '柒',
    theme: '雷劫',
    story: '每柄残剑里，都寄着一道不肯散去的执念。',
    need: 52,
    level: 17,
    rx: 16,
    rz: 19,
    power: 2.65,
    base: 3,
    fog: 0x644779,
    sun: 0xd1bbff,
    sky: 0xc4bdff,
    ground: 0x88499e,
    glow: 0xc05bff,
    leaf: 0xec8aff,
    pool: 0x512980,
    objs: [
      ...ring(10, 12.8, 14, ['sword', 'crystal', 'sword'], 0.45, 0.9),
      ...ring(3, 6.2, 7.2, ['sword'], 0.33, 0.77),
    ],
  },
  {
    name: '九霄天阙',
    relic: 0,
    chapter: '捌',
    theme: '云海',
    story: '八方灵脉汇于天门，苍龙在云涛间睁开双眼。',
    need: 60,
    level: 20,
    rx: 17,
    rz: 17,
    power: 4,
    base: 3,
    fog: 0xe3caa1,
    sun: 0xffe3a7,
    sky: 0xafdeff,
    ground: 0xe58c61,
    glow: 0xffd55a,
    leaf: 0xffcd5c,
    pool: 0x72bdcc,
    objs: [...ring(8, 14, 14, ['column', 'lamp'], 0.39, 1), ...ring(4, 8, 8, ['sword'], Math.PI / 4, 0.68)],
  },
]
export const skills = [
  {
    name: '青锋诀',
    lv: 1,
    cost: 0,
    cd: 0.39,
    color: 0x61dfff,
    desc: '自动索敌，连斩三式。远处放出剑气，第三式伤害提升并穿透敌阵。',
  },
  {
    name: '流光剑雨',
    lv: 2,
    cost: 15,
    cd: 3,
    color: 0x35ffe4,
    desc: '唤出七柄飞剑，逐一追击附近妖兽。目标越少，剑雨越集中。',
  },
  {
    name: '紫霄神雷',
    lv: 3,
    cost: 18,
    cd: 4.8,
    color: 0xc185ff,
    desc: '天雷连击至多八敌并短暂眩晕。野外群妖合围时，雷电向整群扩散。',
  },
  {
    name: '凤火燎原',
    lv: 10,
    cost: 23,
    cd: 6.2,
    color: 0xff6c18,
    desc: '放出火凤贯穿敌阵，沿途点燃妖兽，留下持续燃烧的火径。',
  },
  {
    name: '冰莲绽华',
    lv: 5,
    cost: 22,
    cd: 7,
    color: 0x6cdfff,
    desc: '脚下绽开寒冰莲阵，冻结并击退四周妖兽。对首领控制时间缩短。',
  },
  {
    name: '天剑裁决',
    lv: 20,
    cost: 35,
    cd: 12,
    color: 0xffcd42,
    desc: '在目标上空凝聚擎天巨剑，轰击大范围敌人，剑心造成额外重创。',
  },
  {
    name: '踏云步',
    lv: 1,
    cost: 0,
    cd: 1.7,
    color: 0x81fffa,
    desc: '朝移动方向疾行闪避，短暂无敌。静止时向瞄准处突进。',
  },
  {
    name: '还灵丹',
    lv: 1,
    cost: 0,
    cd: 9,
    color: 0xff9372,
    desc: '恢复 45% 气血与 30 点灵力。最多三枚，斩妖可补充。',
  },
  {
    name: '风卷残云',
    lv: 4,
    cost: 22,
    cd: 7,
    color: 0x88ff9f,
    desc: '剑风环绕自身，持续 4 秒切割近身敌人，随人移动。',
  },
  {
    name: '金光护体',
    lv: 6,
    cost: 18,
    cd: 10,
    color: 0xffd952,
    desc: '凝聚护盾持续 5 秒，抵挡相当于气血上限 45% 的伤害，结束时震退敌人。',
  },
  {
    name: '太虚归墟',
    lv: 12,
    cost: 24,
    cd: 8.5,
    color: 0xc064ff,
    desc: '在目标处开启虚空，持续牵引周围妖兽。收束时爆发一次重击。',
  },
  {
    name: '陨星劫火',
    lv: 16,
    cost: 29,
    cd: 9,
    color: 0xff8445,
    desc: '召下五团陨火，连续轰炸目标及四周，命中可叠加伤害。',
  },
  {
    name: '游龙惊鸿',
    lv: 18,
    cost: 32,
    cd: 11,
    color: 0x36ffbc,
    desc: '召来一条青龙，在身边盘旋两周，横扫龙身触及的敌人。',
  },
  {
    name: '饮血断月',
    lv: 14,
    cost: 14,
    cd: 4,
    color: 0xff3547,
    desc: '斩出血色月弧。每命中一名妖兽汲取气血，至多回复 25%。',
  },
  {
    name: '霜华破军',
    lv: 8,
    cost: 18,
    cd: 5.5,
    color: 0x49cbff,
    desc: '射出扇形五支冰枪，穿透并减速，命中冰冻的妖兽时威力翻倍。',
  },
  {
    name: '万剑归宗',
    lv: 22,
    cost: 42,
    cd: 15,
    color: 0xffdb73,
    desc: '张开八方剑阵，从天降下二十四道剑光，追斩阵中妖兽。',
  },
  {
    name: '回天雷环',
    lv: 4,
    cost: 16,
    cd: 5.6,
    color: 0x1bedff,
    desc: '放出两重青雷。外环扫开近敌，内环回卷，把沿途群妖拉回施法处。',
  },
  {
    name: '五雷囚阵',
    lv: 7,
    cost: 25,
    cd: 8.6,
    color: 0xb065ff,
    desc: '立下五根紫电雷柱，封锁目标周围。阵中妖兽减速，接连承受五轮电击。',
  },
  {
    name: '惊雷裂空',
    lv: 9,
    cost: 20,
    cd: 5.2,
    color: 0x437aff,
    desc: '向前劈出三道贯穿雷刃，撕开扇形裂隙。稍后地脉从远端向你回爆。',
  },
  {
    name: '双曜巡雷',
    lv: 11,
    cost: 23,
    cd: 9.2,
    color: 0x24ffd7,
    desc: '两颗雷珠随身护行五秒，交替追击周围妖兽，电弧会跳向第二个目标。',
  },
  {
    name: '赤霆战鼓',
    lv: 15,
    cost: 26,
    cd: 10,
    color: 0xff5030,
    desc: '四声战鼓震击身边群妖。鼓声未歇时，每次普攻还会唤出赤雷，最多连击三敌。',
  },
  {
    name: '雷麟踏阵',
    lv: 19,
    cost: 32,
    cd: 10.5,
    color: 0x6896ff,
    desc: '召来三头雷麟并肩奔袭，踏开正面敌阵。每头都能击退沿途群妖，蹄印随后炸裂。',
  },
  {
    name: '九天雷劫',
    lv: 23,
    cost: 44,
    cd: 16,
    color: 0xffab32,
    desc: '旋开劫云，八道紫电追逐阵内妖兽，最后一道金雷轰击全阵。越密集的敌群越难逃生。',
  },
]
export const isThunder = (id: number) => id === 2 || (id >= 16 && id <= 22)
export const thunderNote = '雷印持续四秒，叠满三道炸伤近敌。野外八只以上群妖近身，雷法向整群扩散。'
export const weaponHue = (set?: number) =>
  [0x19ffcc, 0x3b99ff, 0xb85fff, 0xff6824, 0x778aff][set ?? -1] ?? skills[0].color
export const spellIds = [1, 2, 8, 16, 4, 9, 17, 14, 18, 3, 19, 10, 13, 20, 11, 12, 21, 5, 15, 22]
export const castKeys = ['1', '2', '3', '4', 'R']
export const ranks = ['炼气', '筑基', '金丹', '元婴', '化神', '炼虚', '合道', '渡劫', '真仙']
export const rank = (level: number) => ranks[Math.min(ranks.length - 1, Math.floor((level - 1) / 3))]
export const threshold = (level: number) => Math.round(96 + 18 * level + 1.25 * level * level)
export const eraLevels = 22
export const learned = (lv: number) => spellIds.filter(id => skills[id].lv <= lv)
export const nextArt = (lv: number) => spellIds.find(id => skills[id].lv > lv)
export const slotCount = (lv: number) => Math.min(5, learned(lv).length)
export const rarity = ['凡品', '灵品', '玄品', '地品', '天品']
export const rarityColor = ['#d2e2e5', '#77efa3', '#67caff', '#d396ff', '#ffb44e']
export const slotNames = ['仙剑', '法衣', '灵戒', '玉佩']
export const sets = [
  { name: '流云', gear: ['听风', '鹤氅', '拂柳', '碧落'], two: '灵力每秒额外恢复 5 点', four: '法术冷却缩短 25%' },
  { name: '寒渊', gear: ['照雪', '凝霜', '冰魄', '龙吟'], two: '气血上限提升 18%', four: '每 6 秒冰封身边的妖兽' },
  {
    name: '夜阑',
    gear: ['斩月', '星罗', '紫微', '望舒'],
    two: '暴击率提高 12%',
    four: '暴击伤害从 175% 提高到 250%',
  },
  { name: '朱雀', gear: ['焚天', '流火', '赤阳', '离凰'], two: '攻击力提升 15%', four: '击杀时触发小范围爆炸' },
  { name: '震泽', gear: ['掣电', '惊云', '紫枢', '鸣龙'], two: '雷印爆发伤害提高 50%', four: '两层雷印即可引爆' },
]
