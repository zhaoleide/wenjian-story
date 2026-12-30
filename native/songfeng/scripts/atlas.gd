extends RefCounted
## One metre per unit. Each instance uses a local horizontal plane for combat.
## Flight, charts, surface sampling and discovery all share these coordinates.
const Isles = preload("res://scripts/firmament.gd")
const Country = preload("res://scripts/country.gd")
const Storm = preload("res://scripts/stormland.gd")
const Groves = preload("res://scripts/stormgroves.gd")
const P = preload("res://scripts/provinces.gd")
const District = preload("res://scripts/district.gd")
const TAKEOFF_HINT = "请走到空地再御剑"
const COURT = 0
const FOREST = 1
const LAKE = 2
const SUMMIT = 3
const TOWN = 4
const JOURNEY = [TOWN, 1, 5, 2, 6, 7, 8, 9]
const SCENIC = [6, 2, 1, 5, 7, 8, 9, 4, 0, 10, 3, 11, 12, 13, 14]
const CAMPAIGN = [0, 1, 5, 2, 10, 3, 6, 11, 7, 12, 8, 13, 9, 14]
const ITINERARY = [0, 1, 9, 2, 14, 3, 10, 15, 11, 16, 12, 17, 13, 18, 4, 5, 6, 7, 8]
const FIELDS = [1, 2, 5, 6, 7, 8, 9]
const DUNGEONS = [10, 3, 11, 12, 13, 14]
const REQUIRED = [1, 1, 1, 16, 1, 6, 20, 32, 47, 65, 10, 28, 40, 56, 78, 48, 57, 66, 58, 68, 73]
const RANK = [0, 0, 0, 0, 0, 1, 3, 4, 4, 4, 2, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4]
const LEVEL = [1, 3, 8, 16, 1, 6, 20, 32, 47, 65, 10, 28, 40, 56, 78, 48, 57, 66, 58, 68, 73]
const CEILING = [72, 11, 21, 31, 1, 15, 35, 51, 68, 99, 19, 43, 58, 79, 99, 88, 94, 99, 97, 99, 99]
const LOOT = [0, 1, 2, 5, -1, 1, 2, 3, 3, 3, 4, 6, 7, 8, 9, 10, 11, 12, 11, 12, 10]
const QUOTA = [6, 8, 10, 9, 0, 9, 10, 11, 12, 13, 8, 10, 11, 12, 13, 10, 11, 12, 8, 10, 12]
const TRIAL_SECONDS = [0, 0, 0, 90, 0, 0, 0, 0, 0, 0, 80, 90, 95, 105, 120, 0, 0, 0, 105, 120, 135]
const ORIGINS = [
	Vector3.ZERO,
	Vector3(-605., .36, .0),
	Vector3(-595., .26, -505.),
	Vector3(-38., 24., -250.),
	Vector3(-379., .62, 474.),
	Vector3(.0, .9, -520.),
	Vector3(609., .63, -501.),
	Vector3(668., 1.5, 42.),
	Vector3(711., 3.7, 544.),
	Vector3(161., 1.1, 522.),
	Vector3(-544., 4.5, -245.),
	Vector3(535., 6., -240.),
	Vector3(562., 13., 286.),
	Vector3(54., 21., 244.),
	Vector3(-437., 18., 234.)
]
# Keep the first nine port IDs stable for bookmarked sites and guided objectives.
const ROUTES = [
	"松风台",
	"翠竹谷",
	"流霞泽",
	"凌霄阙",
	"照水城",
	"问道碑",
	"汐月印",
	"朝露印",
	"铸剑坊",
	"啸月岭",
	"绯樱渡",
	"惊雷原",
	"白鹿雪岭",
	"赤砂谷",
	"赤狐秘窟",
	"幽冥古墓",
	"沉雷地宫",
	"万剑陵",
	"龙渊禁地"
]
const DISTRICTS = [0, 1, 2, 3, 4, 4, 2, 2, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14]
const STOPS = [
	Vector2(0., 4.68),
	Vector2(-6., 14.),
	Vector2(7., 15.),
	Vector2(0., 8.),
	Vector2(0., 19.),
	Vector2(0., 2.72),
	Vector2(-20., -14.),
	Vector2(19., 9.),
	Vector2(5.68, .891),
	Vector2(-4., 16.),
	Vector2(4., 14.),
	Vector2(0., 17.),
	Vector2(-6., 14.),
	Vector2(4., 16.),
	Vector2(0., 9.),
	Vector2(0., 10.),
	Vector2(0., 10.),
	Vector2(0., 12.),
	Vector2(0., 13.)
]
const LANDMARKS = [Vector2.ZERO, Vector2(-20., -14.), Vector2(19., 9.)]
const GUIDES = [
	"枫林试剑，挑战逐层增强的五尾灵君",
	"循瀑声入谷，在林间追寻灵鹿踪迹",
	"暮色花海，收集两枚潮印并迎战鸾鸟",
	"破开十字剑阵，守阙人必掉仙品",
	"在市集中休整，访碑、铸造或赏景",
	"走近问道碑，参悟金丹心法",
	"踏入泽西的月色光柱，收集第一枚潮印",
	"踏入泽东的金色光柱，收集另一枚潮印",
	"向匠人定制指定款式的装备",
	"穿过狼群，趁苍牙合围前脱身",
	"渡口花雨纷落，躲开蝶后的花阵",
	"踏入残阵，避开雷兽的连环落雷",
	"循雪中蹄印，战胜守山的冰角巨灵",
	"深入熔炉，迎战吞日火蟒的焰浪",
	"斩断狐火，避开三道追魂焰",
	"绕行古墓灯阵，迎战千灯冥使",
	"穿过电网，镇伏铜甲雷将",
	"在交错剑雨之间，寻百刃剑鬼",
	"集齐十三印，渡劫唤回照水城的灯火"
]
# Five distinct roles. They are indexed directly by the simulation and bestiary.
const OPPONENTS = [
	["赤尾狐", "青灯灵", "霜华 · 五尾灵君", "金爪山魈", "碧瞳雪狐"],
	["苔角鹿", "竹露灵", "青崖 · 衔枝鹿君", "青竹毒蛛", "白羽鹿使"],
	["绯羽鸾", "潮灯灵", "烬羽 · 丹霞鸾主", "赤钳泽蟹", "流金蝶"],
	["执剑卫", "归墟灯", "玄戈 · 守阙人", "巡天剑傀", "云海飞将"],
	[],
	["林狼", "夜翼蝠", "苍牙 · 啸月狼王", "铁鬃豕", "吞星银狼"],
	["桃花蛛", "绯翅蝶", "春尽 · 落樱蝶后", "花面灵狐", "绛雪神鸾"],
	["逐电狰", "引雷鸢", "震岳 · 独角雷兽", "玄甲石傀", "雷纹妖蛛"],
	["雪原狼", "寒晶灵", "朔天 · 冰角巨灵", "铁甲雪熊", "玉角白鹿"],
	["赤砂蝎", "火翼蝠", "吞日 · 焚山火蟒", "熔岩巨像", "赤金焰狮"],
	["烛尾狐", "鬼火灯", "绯焰 · 九尾狐尊", "狐面刀卫", "赤玉火蝶"],
	["荒冢尸卫", "引魂幡", "渡川 · 千灯冥使", "墓门石狮", "金甲尸王"],
	["雷甲兵", "悬雷鼓", "天钧 · 铜甲雷将", "地宫雷蝎", "紫电犀"],
	["断刃傀", "剑匣灵", "无悔 · 百刃剑鬼", "镇陵剑将", "霜锋剑灵"],
	["覆海蟹", "潮鸣鲛", "玄沧 · 金鳞云蛟", "青鳞蛟卫", "月白龙子"],
	["玉阶仙卫", "丹顶鹤灵", "金羽 · 司辰仙官", "照影金猊", "月华仙姬"],
	["逐锋剑侍", "鸣剑灵", "霜华 · 问剑使", "断山铁卫", "青锋剑傀"],
	["巡海雷兵", "唤雨鸢", "云霆 · 驭电真君", "玄水龙獒", "雷鼓力士"],
	["踏风斥候", "追光飞剑", "天阁剑主", "剑阁镇兽", "天门剑侍"],
	["持锁刑卫", "劫雷灵", "行刑雷尊", "啸海雷蛟", "雷狱夜叉"],
	["接引天将", "玉册灵", "封仙执笔官", "天禄兽", "御印金将"]
]
const INVOCATIONS = [
	"霜华奔袭",
	"千枝破土",
	"赤羽焚波",
	"归墟断剑",
	"",
	"狼牙合围",
	"飞花逐梦",
	"五雷贯顶",
	"冰川崩裂",
	"焚山火浪",
	"三生狐火",
	"冥灯引渡",
	"紫电织网",
	"剑冢齐鸣",
	"九天龙劫",
	"金乌照夜",
	"万刃归心",
	"风眼逐雷",
	"千峰剑雨",
	"三重天劫",
	"天册除名"
]
const HERBS = [
	"松脂",
	"竹露",
	"泽兰",
	"",
	"",
	"月见草",
	"落英",
	"雷公藤",
	"雪莲",
	"火绒草",
	"",
	"",
	"",
	"",
	"",
	"琼露",
	"剑心莲",
	"风雷果",
	"",
	"",
	""
]
const SECRETS = [
	Vector2.ZERO,
	Vector2(22, -9),
	Vector2(-14, 13),
	Vector2.ZERO,
	Vector2.ZERO,
	Vector2(15, -21),
	Vector2(-24, 8),
	Vector2(40, -71),
	Vector2(12, -23),
	Vector2(-22, -6)
]
const WILD_ORIGINS = [
	Vector2(-9., 5.),
	Vector2(6., 3.),
	Vector2(-2., -8.),
	Vector2(15., -9.),
	Vector2(-18., -8.),
	Vector2(6., -19.),
	Vector2(-17., 15.),
	Vector2(18., 16.),
	Vector2(1., 21.)
]
const LIMITS = [
	12.16,
	68.,
	68.,
	15.,
	34.,
	68.,
	69.,
	200.,
	71.,
	72.,
	16.,
	17.,
	17.5,
	18.,
	19.,
	200.,
	200.,
	200.,
	18.,
	19.,
	20.
]
const GROVES = [
	Vector3(-23., -4., 2.81),
	Vector3(17.71, -17.41, 2.663),
	Vector3(23.42, 4., 2.741),
	Vector3(-12., -23.26, 2.33),
	Vector3(-15., 21.33, 2.42),
	Vector3(11., 24., 2.737),
	Vector3(-27., 11., 2.41)
]
static var storm_models = JSON.parse_string(FileAccess.get_file_as_string("res://art/StormSpirits.json"))
static var models = JSON.parse_string(FileAccess.get_file_as_string("res://art/Spirits.json"))


static func xz(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)


static func celestial(zone: int) -> bool:
	return zone in Isles.ZONES


static func roaming(zone: int) -> bool:
	return zone in FIELDS or zone in Isles.FIELDS


static func origin(zone: int) -> Vector3:
	return Isles.origin(zone) if celestial(zone) else ORIGINS[zone]


static func world(zone: int, local: Vector2, h = .0) -> Vector3:
	return origin(zone) + Vector3(local.x, level(zone, local) + h, local.y)


static func local_point(zone: int, p: Vector3) -> Vector2:
	return xz(p - origin(zone))


static func destination(id: int) -> Vector3:
	return world(DISTRICTS[id], STOPS[id])


static func expanded(zone: int) -> bool:
	return zone == TOWN or roaming(zone)


static func edge(zone: int, dir: Vector2) -> float:
	if zone in Isles.FIELDS:
		var d = dir.normalized().abs() / Isles.HALF
		return 1.0 / maxf(d.x, d.y) if not d.is_zero_approx() else Isles.HALF.y
	if zone == Storm.ZONE:
		return Storm.coast(dir)
	return P.coast(zone, dir) if zone in P.AREAS else LIMITS[zone]


static func level(zone: int, local: Vector2) -> float:
	if zone in Isles.FIELDS:
		return Isles.height(zone, local)
	if zone in FIELDS:
		var base = Country.overland(zone, local, relief(zone, local))
		if zone == Storm.ZONE:
			return Storm.highlands(local, base)
		var h = P.height(zone, local, base)
		return h if local.length_squared() < 2809. else District.at(zone).terrace(local, h)
	return .0


static func relief(zone: int, local: Vector2) -> float:
	if zone >= 5 and zone <= 9:
		var facing = local.rotated(zone * 1.61)
		var arc = .59 * sin(facing.x * .137 + zone) * sin(.152 * facing.y)
		return (
			arc
			+ (.25 if zone in [6, 7] else .82) * smoothstep(9., 39., local.length())
			+ .119 * cos(local.y * .256)
		)
	if zone == FOREST or zone == LAKE:
		return (
			.317 * sin(local.x * .166 + zone) * sin(.154 * local.y)
			+ .095 * cos(local.y * .269 + .142 * local.x)
		)
	return .0


static func bound(zone: int, p: Vector2) -> Vector2:
	if zone in Isles.FIELDS:
		return Isles.bound(zone, p)
	var v = p.limit_length(edge(zone, p))
	if zone in FIELDS and v.length_squared() < 68. * 68.:
		for clump in groves(zone):
			var center = Vector2(clump.x, clump.y)
			var d = v - center
			if d.length_squared() < clump.z * clump.z:
				v = center + (d.normalized() if d.length_squared() > .0001 else Vector2.UP) * clump.z
		if v.length_squared() > 700.:
			for clump in Country.OUTER:
				var center = Vector2(clump.x, clump.y)
				var offset = v - center
				if offset.length_squared() < clump.z * clump.z:
					v = (
						center
						+ (offset.normalized() if not offset.is_zero_approx() else Vector2.UP) * clump.z
					)
			v = Country.grotto(zone, v)
	if zone == Storm.ZONE:
		Groves.grow()
		v = Groves.slide(Storm.bank(v))
	elif zone in P.AREAS:
		var d = District.at(zone)
		if zone == TOWN or v.length_squared() > 618.:
			v = d.slide(P.bank(zone, v))
	return v


static func seek(point: Vector2) -> int:
	for j in ORIGINS.size():
		var d = point - xz(ORIGINS[j])
		if d.length() <= edge(j, d):
			return j
	return -1


static func market_lights(p: Vector2) -> bool:
	return absf(p.x) < 7.22 and absf(absf(p.y) - 6.45) < 1.72


static func open_sky(zone: int, p: Vector2) -> bool:
	if zone == TOWN and market_lights(p):
		return false
	if zone in FIELDS and p.distance_squared_to(Country.site(zone, Country.VAULT)) < 13.85 * 13.85:
		return false
	return zone not in P.AREAS or District.at(zone).open_sky(p)


static func can_land(zone: int, p: Vector2) -> bool:
	return suitable(zone, p) and open_sky(zone, p)


# Ground clearance is also used when baking the walking grid.
static func suitable(zone: int, p: Vector2) -> bool:
	if zone < 0:
		return false
	if zone in Isles.FIELDS:
		return Isles.ground(zone, p)
	if p.length() > edge(zone, p) - .19:
		return false
	if zone in P.AREAS:
		if (
			P.bank(zone, p, .85).distance_squared_to(p) > .000001
			or not District.at(zone).free_ground(p, .85)
		):
			return false
	if zone == Storm.ZONE:
		Groves.grow()
		if Storm.bank(p, .84).distance_squared_to(p) > .000001 or not Groves.free_ground(p, .81):
			return false
	if zone in FIELDS and p.length_squared() < 68. * 68.:
		if Country.grotto(zone, p).distance_to(p) > .01:
			return false
		for clump in groves(zone) + Country.OUTER:
			if p.distance_to(Vector2(clump.x, clump.y)) < clump.z + 1.17:
				return false
	return true


const STANDS = [
	[
		Vector3(-14, 3, 2.4),
		Vector3(14, 11, 2.3),
		Vector3(-11, -19, 3.1),
		Vector3(24, -9, 2.6),
		Vector3(-23, 16, 2.4)
	],
	[
		Vector3(-18, -10, 3.1),
		Vector3(16, 2, 2.4),
		Vector3(-12, 18, 2.6),
		Vector3(16, -19, 2.8),
		Vector3(22, 19, 2.6)
	],
	[Vector3(-22, -11, 2.9), Vector3(14, -17, 2.5), Vector3(-18, 20, 2.5), Vector3(21, 1, 2.9)],
	[
		Vector3(-21, 2, 3.3),
		Vector3(-9, -24, 3.1),
		Vector3(16, 12, 2.8),
		Vector3(22, -14, 2.9),
		Vector3(-25, 17, 2.7)
	],
	[Vector3(-15, -19, 3.4), Vector3(22, -10, 3.6), Vector3(-18, 13, 3.1), Vector3(15, 21, 3.4)]
]


static func groves(zone: int) -> Array:
	return STANDS[zone - 5] if zone >= 5 and zone <= 9 else GROVES


static func dungeon(zone: int) -> bool:
	return zone in DUNGEONS or zone in Isles.HALLS


static func port(zone: int) -> int:
	return zone if zone < 5 else zone + 4


static func stop(zone: int) -> Vector2:
	return Vector2(0, 9) if celestial(zone) else STOPS[port(zone)]


static func name_of(zone: int) -> String:
	return Isles.NAMES[zone - 15] if celestial(zone) else ROUTES[port(zone)]


static func next_stop(g) -> int:
	if g.realm == 1 and g.relics & 1 == 0:
		return 5
	if g.realm == 2:
		if g.relics & 2 == 0:
			return 6
		if g.relics & 4 == 0:
			return 7
	if g.realm < 4:
		if g.realm == 3 and g.level < 16:
			return 2
		if not g.quest_boss or g.level >= g.LEVELS[g.realm + 1]:
			return g.realm
		if g.realm == 1 and g.level >= 6:
			return port(5)
		if g.realm == 2 and g.level >= 10:
			return port(10)
		if g.realm == 3 and g.level >= 20:
			return port(6)
		return g.realm
	var choice = 0
	for zone in CAMPAIGN:
		if not can_enter(zone, g):
			break
		if not g.journal.wins[zone] or (g.journal.ordeal and not g.journal.ordeals[zone]):
			return port(zone)
		if zone in FIELDS or zone == 14:
			choice = zone
	return port(choice)


static func can_enter(zone: int, g) -> bool:
	if celestial(zone):
		return gate(zone, g).is_empty()
	if zone < 0 or zone >= ORIGINS.size() or g.level < REQUIRED[zone] or g.realm < RANK[zone]:
		return false
	return zone != 14 or g.journal.has_keys()


static func gate(zone: int, g) -> String:
	if zone < 0 or zone >= REQUIRED.size():
		return "未开放"
	if celestial(zone) and g.immortal.guest:
		return ""
	if zone == 14 and not g.journal.has_keys():
		return "集齐十三印  %d/13" % g.journal.total(false)
	if g.realm < RANK[zone]:
		return "%d 级 · %s境" % [REQUIRED[zone], g.REALMS[RANK[zone]]]
	if g.level < REQUIRED[zone]:
		return "%d 级开放" % REQUIRED[zone]
	return g.immortal.gate(zone, g.journal) if celestial(zone) else ""


static func open(id: int, g) -> bool:
	return id >= 0 and id < ROUTES.size() and can_enter(DISTRICTS[id], g)
