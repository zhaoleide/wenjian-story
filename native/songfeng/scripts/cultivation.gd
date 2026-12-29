extends RefCounted
## The two later volumes change the behaviour of an existing hotkey. Skill
## training follows the hotkey so experimenting costs neither XP nor items.
const Treasures = preload("res://scripts/treasures.gd")
const NAMES = [
	["流云", "穿林", "回雪", "剑落天门", "踏风", "莲华护体", "丹凤燎原", "霜月凝", "万剑归宗", "引雷诀", "奔雷链", "掣电闪", "八方雷狱", "九霄天罚"],
	["听潮", "雁回", "寒花", "落星河", "踏雪", "青莲长生", "燎羽", "镜中月", "剑雨洗尘", "鸣雷震", "六脉连珠", "飞电逐影", "风雷引", "紫霄劫"],
	["断浪", "惊虹", "焚轮", "天外飞仙", "逐雷", "金刚怒", "凤鸣九天", "碎玉", "一剑无涯", "苍雷破", "双龙贯日", "雷切", "镇岳雷牢", "神霄一剑"]
]
const DESCRIPTIONS = [
	[
		"三段剑斩，收势时横扫身后",
		"五剑齐发，贯穿前方十米扇面",
		"冰莲绽开，反向横扫周围两次",
		"消耗全部剑意，三次落剑镇压目标",
		"向移动方向闪避，可中断出招",
		"回复一成气血，护体三秒并击退近敌",
		"双翼连斩，灼烧前方九米内的妖灵",
		"凝结寒月，冻结目标周围的妖灵",
		"剑阵合围三次，重创残血目标",
		"引雷劈落，震慑近敌并留下雷印",
		"电弧追击四敌，击中雷印额外爆发",
		"化电突进，斩过沿途敌人并引爆雷印",
		"雷阵三震，聚拢敌人并留下雷印",
		"连降三道天雷，最后一击引爆雷印"
	],
	[
		"三段横扫，剑势扩大并汲取气血",
		"剑扇张开，多击飞身侧的妖灵",
		"双环冰花，扩大范围并令敌人减速",
		"群星降下三次，镇压更广阔的范围",
		"轻踏雪痕，缩短调息并延长无敌",
		"回复两成气血，护盾更厚更久",
		"火羽成环，向四周施加五次灼烧",
		"长久冰封，寒潮笼罩更大范围",
		"剑幕扩至九米，聚拢四周敌人",
		"扩大落雷范围，震慑小妖更久",
		"电弧跳得更远，最多追击六敌",
		"突进更远，扩大剑路并延长无敌",
		"雷阵扩大，三次强力聚拢敌人",
		"漫天紫雷，扩大劫雷范围并震慑"
	],
	[
		"剑锋破阵，重创首领，减少回复",
		"一束贯虹，集中刺穿狭长直线",
		"环斩引燃近敌，连续灼烧三次",
		"三道重剑叠落，集中重创小范围",
		"冲出雷光，在起步处留下雷击",
		"护盾化作掌劲，重创并震退近敌",
		"双翼聚火，前方窄扇高伤爆发",
		"破冰重击，返还额外剑意",
		"剑锋归一，对首领造成额外伤害",
		"雷力凝于一点，对首领更致命",
		"雷链只追两敌，强化雷印爆发",
		"窄剑路强袭，引爆雷印返还剑意",
		"凝成小阵，强化每次震击的伤害",
		"神剑落雷，对首领与雷印伤害更高"
	]
]
const VOLUMES = ["本式", "演化", "真传"]
const DEGREES = [3, 5, 8, 11, 6, 9, 16, 24, 32, 4, 7, 11, 19, 35]
const TUTORS = [5, 10, 6, 3, 7, 11, 12, 8, 13, 1, 7, 10, 12, 14]
const GATES = [0, 0, 0, 0, 0, 1, 2, 3, 4, 0, 0, 1, 2, 4]
const STYLES = ["雷诀优先", "剑雷合参", "只用剑诀"]
const SWORD_COUNT = 9
const PETS = ["收回", "衔枝幼鹿", "赤尾灵狐", "踏雪灵鹿"]
const KEYS = [0, 1, 10, 8]
const TALENTS = ["", "每五秒回复气血", "每五秒扑击并引燃目标", "每五秒掀起冰霜冻住近敌"]
const RELICS = ["收起", "玄武镜", "雷公印", "镇海珠"]
const SANCTUMS = [0, 5, 12, 14]
const EFFECTS = ["", "常驻减伤，随炼器提升", "每六击追加一道落雷", "对首领造成额外伤害"]
const RECIPES = ["回春丹", "破军丹", "凝神丹"]
const RECIPE_TEXT = ["气血降至四成自动服用，回复三成", "服下后攻击提高 25%，持续 40 斩", "服下后修为提高 35%，持续 60 斩"]
const COSTS = [2, 4, 5]
var insight = 0
var herbs = 0
var cores = 0
var pet = 0
var focus = 0
var style = 0
var paths = Treasures.blanks(GATES.size())
var training = Treasures.blanks(GATES.size())
var mastery = Treasures.blanks(3)
var pills = Treasures.blanks(3)
var meals = [0, 0]


func unlocked(slot: int, path: int, g) -> bool:
	if slot < 0 or slot >= GATES.size() or path < 0 or path > 2 or GATES[slot] > g.realm:
		return false
	if path == 1:
		return g.level >= DEGREES[slot]
	if path == 2:
		return g.journal.wins[TUTORS[slot]] > 0
	return true


func study_cost(slot: int) -> int:
	return [3, 7, 15, 27, 46, 0][training[slot]]


func focus_cost() -> int:
	return [3, 6, 12, 24, 48, 0][mastery[focus - 1]] if focus else 0


func snapshot() -> Dictionary:
	return {
		"paths": paths.duplicate(),
		"style": style,
		"training": training.duplicate(),
		"pet": pet,
		"focus": focus,
		"mastery": mastery.duplicate(),
		"insight": insight,
		"herbs": herbs,
		"cores": cores,
		"pills": pills.duplicate(),
		"meals": meals.duplicate()
	}


func read(data: Dictionary, profile, chapter) -> bool:
	if data.get("format") != 3:
		return true
	var raw = data.get("arts")
	if not raw is Dictionary:
		return false
	for k in ["insight", "herbs", "cores", "pet", "focus"]:
		if (
			not profile.number(raw.get(k))
			or raw[k] < 0
			or raw[k] > (3 if k in ["pet", "focus"] else 999999999)
		):
			return false
		set(k, int(raw[k]))
	# Legacy albums have exactly nine paired entries. Refuse partial upgrades.
	var old = profile.table(raw, "paths", SWORD_COUNT, 2) and not raw.has("style")
	var count = SWORD_COUNT if old else GATES.size()
	if not old:
		if not profile.number(raw.get("style")) or raw.style < 0 or raw.style >= STYLES.size():
			return false
		style = int(raw.style)
	for row in [
		["paths", count, 2],
		["training", count, 5],
		["mastery", 3, 5],
		["pills", 3, 999999999],
		["meals", 2, 60]
	]:
		if not profile.table(raw, row[0], row[1], row[2]):
			return false
		set(row[0], profile.unpack(raw[row[0]]))
	if old:
		paths.append_array(Treasures.blanks(GATES.size() - count))
		training.append_array(Treasures.blanks(GATES.size() - count))
	for i in GATES.size():
		if (paths[i] > 0 or training[i] > 0) and GATES[i] > data.realm:
			return false
		if paths[i] == 1 and data.level < DEGREES[i]:
			return false
		if paths[i] == 2 and not chapter.wins[TUTORS[i]]:
			return false
	if pet > 0 and not chapter.wins[KEYS[pet]]:
		return false
	for i in range(1, 4):
		if (focus == i or mastery[i - 1] > 0) and not chapter.wins[SANCTUMS[i]]:
			return false
	return true
