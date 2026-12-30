extends RefCounted
## Shared address book for the six new hunting regions and the capital.
## Positive y on a paper map is local +Z, i.e. south. A survey and an actor
## consult the same site positions even when the river runs east-west.
const AREAS = [1, 2, 4, 5, 6, 8, 9]
const WILD = [1, 2, 5, 6, 8, 9]
const CITY = 4
const HALF = Vector2(250, 200)
const WIDTH = 9.5
# Local backwaters below the painted barge and arched footbridge.
const POOLS = {2: Vector2(.73, -39.806), 6: Vector2(0, -46)}
const POOL_ANGLE = {2: .181, 6: .147}
const POOL_HALF = {2: 10.8, 6: 10.4}
const ARCH_SCALE = 1.674
const ARCH_HEIGHT = .60
const ARCH_LANE = 2.52
const WATERLINE = -1.34
const NAMES = {
	1: ["听雨亭", "竹海径", "萤石滩", "鸣泉坞", "观瀑台", "碧篁岭", "卧虎坡", "青竹渡", "白鹭洲", "栖霞观", "问松峰", "竹涛惊梦"],
	2: ["露华亭", "水镜湾", "沙鸥渚", "映星渡", "霞光岛", "飞花汀", "双月坡", "眠荷浦", "拾贝滩", "潮音阁", "望月崖", "蜃影浮光"],
	5: ["古哨营", "松烟谷", "碎月滩", "霜牙关", "摘星岗", "断魂坡", "雁回岭", "寒鸦渡", "乱石沟", "苍牙寨", "孤狼顶", "群狼逐月"],
	6: ["绣云桥", "山茶坞", "燕子矶", "桃源村", "落花坡", "簪春亭", "彩蝶谷", "红绡岸", "归帆浦", "百花楼", "飞樱台", "落英成阵"],
	8: ["落雪关", "玉髓涧", "苍松峡", "曙光台", "霜叶岭", "冷泉坡", "雪莲池", "松风驿", "雾凇林", "琉璃殿", "天池峰", "冰河破晓"],
	9: ["赤岩关", "鸣沙坡", "古商道", "焰心岭", "金乌台", "飞砂堡", "余烬谷", "琥珀泉", "赤练滩", "铸日炉", "焚天崖", "沙海奔焰"]
}
# Nine clearings, two ascent arenas and three possible event sites per landscape.
# These coordinates are in the watershed's frame, before orientation.
const SITES = {
	1:
	[
		Vector2(-186, -119),
		Vector2(-179, 10),
		Vector2(-182, 130),
		Vector2(-26, -137),
		Vector2(56, -145),
		Vector2(194, -52),
		Vector2(193, 119),
		Vector2(-16, 140),
		Vector2(104, 13),
		Vector2(97, 107),
		Vector2(172, -148),
		Vector2(-207, 69),
		Vector2(41, 119),
		Vector2(103, -73)
	],
	2:
	[
		Vector2(-179, -117),
		Vector2(-204, -15),
		Vector2(-182, 101),
		Vector2(-34, -127),
		Vector2(82, -137),
		Vector2(178, -32),
		Vector2(178, 144),
		Vector2(12, 149),
		Vector2(104, 31),
		Vector2(73, 102),
		Vector2(176, -129),
		Vector2(-165, 45),
		Vector2(-39, 110),
		Vector2(101, -57)
	],
	5:
	[
		Vector2(-187, -106),
		Vector2(-197, 13),
		Vector2(-159, 132),
		Vector2(-3, -158),
		Vector2(92, -121),
		Vector2(204, -25),
		Vector2(181, 141),
		Vector2(-31, 122),
		Vector2(102, 19),
		Vector2(96, 133),
		Vector2(184, -141),
		Vector2(-172, -49),
		Vector2(29, 152),
		Vector2(129, -57)
	],
	6:
	[
		Vector2(-173, -132),
		Vector2(-178, -15),
		Vector2(-194, 112),
		Vector2(-21, -138),
		Vector2(73, -109),
		Vector2(193, -4),
		Vector2(164, 137),
		Vector2(6, 148),
		Vector2(101, 28),
		Vector2(83, 104),
		Vector2(168, -126),
		Vector2(-177, 46),
		Vector2(-42, 97),
		Vector2(118, -43)
	],
	8:
	[
		Vector2(-181, -115),
		Vector2(-167, 16),
		Vector2(-187, 130),
		Vector2(-21, -152),
		Vector2(67, -118),
		Vector2(193, -48),
		Vector2(166, 140),
		Vector2(1, 132),
		Vector2(106, 31),
		Vector2(75, 120),
		Vector2(185, -142),
		Vector2(-209, -44),
		Vector2(-48, 100),
		Vector2(126, -58)
	],
	9:
	[
		Vector2(-162, -127),
		Vector2(-201, -5),
		Vector2(-178, 136),
		Vector2(-12, -130),
		Vector2(72, -150),
		Vector2(201, -18),
		Vector2(187, 126),
		Vector2(-12, 146),
		Vector2(119, 7),
		Vector2(97, 120),
		Vector2(163, -123),
		Vector2(-161, 62),
		Vector2(44, 91),
		Vector2(94, -77)
	]
}
const EVENTS = {
	1: ["萤谷", "兰溪", "雾台"],
	2: ["荷田", "旧渡", "月湾"],
	5: ["白崖", "野渡", "星坡"],
	6: ["花汀", "东桥", "桐坡"],
	8: ["雪林", "寒湾", "冰湖"],
	9: ["石林", "铜井", "赤岭"]
}
const GUARDIANS = {
	1: ["守泉青鹿", "千篁仙使", "逐萤山魈"],
	2: ["归潮鸾主", "沧浪灵君", "幻月海鳌"],
	5: ["玄松牙王", "吞星狼主", "断月铁鬃"],
	6: ["花间灵后", "千树玉使", "红袖蝶姬"],
	8: ["镇雪冰灵", "天池灵鹿", "裂冰白熊"],
	9: ["熔心火蟒", "逐日炎狮", "飞砂魔蝎"]
}
const SKILLS = {
	1: ["竹锁清泉", "千叶逐风", "灵萤落雨"],
	2: ["潮汐回环", "月落沧江", "蜃光裂地"],
	5: ["狼牙封路", "吞星坠月", "猎风追魂"],
	6: ["落花围城", "红雨断桥", "穿花逐影"],
	8: ["冰壁合围", "雪崩落石", "碎冰奔流"],
	9: ["赤焰焚城", "金乌坠日", "炽沙流火"]
}
# Asymmetrical orientation and grades. The first coordinate points away from
# the source bank. Dimensions of solid objects and bridges stay in metres.
const AXES = {
	1: Vector2(1, 1),
	2: Vector2(1, -1),
	5: Vector2(-1, 1),
	6: Vector2(-1, 1),
	8: Vector2(1, 1),
	9: Vector2(-1, -1)
}
const SWAP = [2, 6, 8]
const RISE = [0., 19., 10., 0., 0., 24., 14., 0., 36., 28.]
const DECK = [0., 1.89, 1.47, 0., 0., 2.53, 1.57, 0., 2.04, 2.7]
const BENDS = [0., 12., 6., 0., 0., -12., -8., 0., 11., 7.]
const THEMES = {
	1: ["竹雾", "听泉", "林海"],
	2: ["泽国", "月汐", "芦花"],
	5: ["松冈", "古寨", "狼烟"],
	6: ["春渡", "飞花", "绯云"],
	8: ["雪谷", "霜峰", "冰川"],
	9: ["古道", "赤岩", "炎沙"]
}


static func coast(z: int, p: Vector2) -> float:
	if p.is_zero_approx():
		return HALF.y
	var v = p.normalized() / HALF
	var b = v * v
	if z in [2, 5, 9]:
		return pow(b.x * b.x + b.y * b.y, -.25)
	if z == CITY:
		var c = b * b
		return pow(c.x * c.x + c.y * c.y, -.125)
	return pow(b.x * b.x * b.x + b.y * b.y * b.y, -1. / 6.)


static func orient(z: int, q: Vector2) -> Vector2:
	return (Vector2(q.y * 1.25, q.x * .8) if z in SWAP else q) * AXES[z]


static func site(z: int, i: int, spot := 0) -> Vector2:
	return orient(z, SITES[z][i - 9 + (spot if i == 20 else 0)])


static func spacing(z: int) -> float:
	return 140. if z in SWAP else 112.


static func end_of_water(z: int) -> float:
	return 220. if z in SWAP else 175.


static func bridge_delta(z: int, t: float) -> float:
	var step = spacing(z)
	return t - clampf(roundf(t / step), -1., 1.) * step


static func river(z: int, t: float, side: float = 1.) -> float:
	if z == CITY:
		return 96. * side
	var s = spacing(z)
	var bend = sin(t * PI / s) * BENDS[z] * smoothstep(12., 47., absf(bridge_delta(z, t)))
	return (
		(-(98. if z == 2 else 94. if z in SWAP else 105.) + bend) * (AXES[z].y if z in SWAP else AXES[z].x)
	)


static func channel(z: int, t: float, side: float = 1.) -> Vector2:
	var x = river(z, t, side)
	return Vector2(t, x) if z in SWAP else Vector2(x, t)


static func pool_local(z: int, p: Vector2) -> Vector2:
	return (p - POOLS[z]).rotated(-POOL_ANGLE[z])


static func pool_offset(z: int, q: Vector2) -> Vector2:
	return Vector2(q.x - clampf(q.x, -POOL_HALF[z], POOL_HALF[z]), q.y)


static func pool_distance(z: int, p: Vector2) -> float:
	return pool_offset(z, pool_local(z, p)).length()


# MoonBridge has 24 straight planks cut from an 18 m radius circle.
# Interpolate the plank ends just like the mesh in landscapes.py.
static func arch_rise(x: float) -> float:
	var u = minf(absf(x) / ARCH_SCALE, 12.)
	var a = floorf(u)
	var b = a + 1.
	var rise = lerpf(sqrt(324. - a * a), sqrt(324. - b * b), u - a) - sqrt(180.)
	return rise * ARCH_SCALE * ARCH_HEIGHT


static func shore(z: int, p: Vector2) -> float:
	var q = Vector2(p.y, p.x) if z in SWAP else p
	var delta = absf(absf(q.x) - 96.) if z == CITY else absf(q.x - river(z, q.y))
	var dist = maxf(delta, absf(q.y) - end_of_water(z) + WIDTH)
	if z in POOLS and absf(p.x) < 56. and p.y < -15.:
		dist = minf(dist, pool_distance(z, p))
	return dist


static func bank(z: int, p: Vector2, gap := .0) -> Vector2:
	if z in POOLS and absf(p.x) < 30. and p.y < -23.:
		var local = pool_local(z, p)
		var off = pool_offset(z, local)
		var distance0 = off.length()
		var out = WIDTH + gap - distance0
		if out <= .0:
			return p
		if z == 6:
			var rail = absf(local.y) - ARCH_LANE + gap
			if rail <= .0:
				return p
			if rail < out:
				local.y -= signf(local.y) * rail
				return POOLS[z] + local.rotated(POOL_ANGLE[z])
		var normal0 = off / distance0 if distance0 > .0001 else Vector2.DOWN
		return p + normal0.rotated(POOL_ANGLE[z]) * out
	var swapped = z in SWAP
	var q = Vector2(p.y, p.x) if swapped else p
	var end = end_of_water(z) + gap
	var cap = end - absf(q.y)
	if cap <= .0 or absf(q.x) < 60.:
		return p
	var dx = (absf(q.x) - 96.) * signf(q.x) if z == CITY else q.x - river(z, q.y)
	var push = WIDTH + gap - absf(dx)
	if push <= .0:
		return p
	var crossing = bridge_delta(z, q.y)
	var along = absf(crossing) - (3.2 - gap)
	if along <= .0:
		return p
	# The walkable boundary includes the two ends of each watercourse.
	# A step from dry ground should meet the closest edge, not a side bank.
	if cap < minf(push, along):
		q.y = signf(q.y) * end
	elif along < minf(4.2, push):
		q.y -= signf(crossing) * along
	else:
		q.x += push * (-1. if dx < .0 else 1.)
	return Vector2(q.y, q.x) if swapped else q


static func height(z: int, p: Vector2, base: float) -> float:
	if z == CITY:
		return .0
	var dist = p.length()
	if z in POOLS and p.y < -2. and absf(p.x) < 48.:
		var q0 = pool_local(z, p)
		var r = pool_offset(z, q0).length()
		if z == 6 and absf(q0.y) <= 3.25 and absf(q0.x) <= 12. * ARCH_SCALE:
			return DECK[z] + arch_rise(q0.x)
		if r <= 14.:
			return DECK[z]
		if dist < 50.:
			return lerpf(DECK[z], base, smoothstep(15., 34., r))
	if dist < 50.:
		return base
	var q = p * AXES[z]
	if z in SWAP:
		q = Vector2(q.y * 1.25, q.x * .8)
	var h = 3. + 1.24 * sin(q.x * .051 + q.y * .064 + z) + .76 * cos(q.y * .093 - q.x * .041)
	var ridges = sin(.068 * q.x + .02 * q.y) * cos(.039 * q.y - .02 * q.x)
	match z:
		1:
			h += 2. * ridges + 6. * smoothstep(26., 154., -q.y)
		2:
			h = h * .43 + 1. + 1.61 * smoothstep(27., 98., -q.y)
		5:
			h += 4.7 * absf(ridges) + 7.4 * smoothstep(27., 122., -q.y)
		6:
			h += 1.3 * ridges + 3. * smoothstep(48., 137., q.y)
		8:
			h += 5. * absf(ridges) + 14.5 * smoothstep(-19., 146., -q.y)
		9:
			h += 2.1 * sin(q.y * .101 + 1.4 * cos(q.x * .031)) + 6.2 * smoothstep(50., 156., q.x)
	# Flat-topped terraces for the two fixed guardians and a sunken western valley.
	var crest = p.distance_to(site(z, 19))
	var gate = p.distance_to(site(z, 18))
	h += RISE[z] * .37 * (1. - smoothstep(23., 106., Vector2(q.x + 191., q.y - 108.).length()))
	h = lerpf(RISE[z] * .64, h, smoothstep(19., 66., gate))
	h = lerpf(RISE[z] + 4., h, smoothstep(26., 98., crest))
	h = lerpf(base, maxf(.72, h), smoothstep(50., 81., dist))
	h = lerpf(DECK[z], h, smoothstep(15., 34., shore(z, p)))
	return lerpf(1.67, h, smoothstep(13., 21., p.distance_to(Vector2(float((z % 5) - 2) * 3., 51.))))
