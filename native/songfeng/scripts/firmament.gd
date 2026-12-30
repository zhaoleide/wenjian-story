extends RefCounted
## Metres. A terrace is a level disc. Outside it only the stone deck supports
## walking. The navigator, render meshes, chart and combat use this same graph.
const ZONES = [15, 16, 17, 18, 19, 20]
const FIELDS = [15, 16, 17]
const HALLS = [18, 19, 20]
const NAMES = ["太虚仙宫", "万剑天域", "风雷天海", "悬天剑阁", "九霄雷狱", "封仙台"]
const LORDS = ["太虚仙尊", "万剑道君", "九天雷帝"]
const LORD = 18
const RIGS = [
	["knight", "bird", "knight", "beast", "knight"],
	["knight", "wisp", "knight", "titan", "knight"],
	["knight", "bird", "knight", "beast", "titan"],
	["knight", "wisp", "knight", "beast", "knight"],
	["knight", "wisp", "titan", "wyrm", "titan"],
	["knight", "wisp", "knight", "beast", "knight"]
]
const CAMPS = [0, 1, 2, 9, 10, 11, 12, 13, 14, 15, 16, 17]
const COURTS = [0, 1, 2, 9, 10, 11, 12, 13, 14, 15, 16, 17, LORD]
const TITLES = [
	["玉阶台", "丹霞渡", "步月廊", "春晖苑", "照影池", "松鹤涧", "洗心台", "天禄阁", "灵芝圃", "碧桃源", "栖凤坡", "金霞苑", "太虚金殿"],
	["铸云台", "霜刃崖", "藏锋谷", "试剑亭", "寒铁峰", "听雪坞", "青锋台", "落剑塬", "洗剑池", "观星斋", "千锤坳", "剑鸣峡", "万剑归宗"],
	["引霆台", "奔雷屿", "观澜崖", "玄水渊", "云霄港", "雷鼓岩", "电光峰", "伏蛟台", "飞瀑洲", "风伯渡", "龙吟川", "鸣潮湾", "九天雷庭"]
]
const HALF = Vector2(250., 200.)
const WIDTH = 4.1
const WIND_WIDTH = 14.
# x,z, elevation and radius. The altar sits in a different corner in each realm.
const TERRACES = [
	[
		Vector4(0, 0, 0, 41),
		Vector4(-108, 0, 5, 35),
		Vector4(108, 0, 5, 35),
		Vector4(-210, 0, 1, 38),
		Vector4(210, 0, 1, 38),
		Vector4(-210, -157, 10, 38),
		Vector4(-70, -143, 13, 38),
		Vector4(70, -143, 13, 38),
		Vector4(-210, 156, -7, 38),
		Vector4(-70, 140, -3, 36),
		Vector4(70, 140, -3, 36),
		Vector4(210, 156, -7, 38),
		Vector4(208, -157, 22, 41)
	],
	[
		Vector4(0, 0, 0, 41),
		Vector4(-105, -22, -6, 35),
		Vector4(105, 32, 6, 35),
		Vector4(-210, 19, 3, 38),
		Vector4(210, -23, 9, 37),
		Vector4(-78, -150, 10, 35),
		Vector4(49, -119, 8, 34),
		Vector4(208, -159, 2, 37),
		Vector4(-206, 158, -9, 40),
		Vector4(-59, 129, 12, 36),
		Vector4(72, 160, 3, 38),
		Vector4(210, 123, 18, 37),
		Vector4(-209, -155, 26, 41)
	],
	[
		Vector4(0, 0, 0, 42),
		Vector4(-105, 32, 7, 34),
		Vector4(98, -23, 5, 34),
		Vector4(-211, -16, 14, 37),
		Vector4(209, 16, 5, 38),
		Vector4(-207, -154, 2, 40),
		Vector4(-62, -129, -11, 34),
		Vector4(55, -159, 4, 38),
		Vector4(212, -128, 10, 36),
		Vector4(-205, 160, 1, 38),
		Vector4(-85, 157, 16, 37),
		Vector4(50, 126, 20, 38),
		Vector4(209, 159, 25, 41)
	]
]
const BRIDGES = [
	[
		Vector2i(0, 1),
		Vector2i(0, 2),
		Vector2i(1, 9),
		Vector2i(2, 10),
		Vector2i(9, 11),
		Vector2i(11, 12),
		Vector2i(12, 13),
		Vector2i(13, 18),
		Vector2i(18, 10),
		Vector2i(12, 0),
		Vector2i(13, 0),
		Vector2i(9, 14),
		Vector2i(14, 15),
		Vector2i(15, 16),
		Vector2i(16, 17),
		Vector2i(17, 10),
		Vector2i(15, 1),
		Vector2i(16, 2)
	],
	[
		Vector2i(0, 1),
		Vector2i(0, 2),
		Vector2i(1, 9),
		Vector2i(2, 10),
		Vector2i(9, 18),
		Vector2i(18, 11),
		Vector2i(11, 12),
		Vector2i(1, 11),
		Vector2i(12, 0),
		Vector2i(12, 13),
		Vector2i(13, 10),
		Vector2i(10, 17),
		Vector2i(16, 17),
		Vector2i(15, 16),
		Vector2i(15, 14),
		Vector2i(14, 9),
		Vector2i(15, 0),
		Vector2i(2, 16)
	],
	[
		Vector2i(0, 1),
		Vector2i(0, 2),
		Vector2i(1, 9),
		Vector2i(2, 10),
		Vector2i(9, 11),
		Vector2i(11, 12),
		Vector2i(12, 13),
		Vector2i(13, 14),
		Vector2i(14, 10),
		Vector2i(13, 2),
		Vector2i(12, 0),
		Vector2i(9, 15),
		Vector2i(1, 16),
		Vector2i(15, 16),
		Vector2i(16, 17),
		Vector2i(17, 0),
		Vector2i(17, 18),
		Vector2i(18, 10)
	]
]
const CURRENTS = [
	[
		Vector2i(0, 18),
		Vector2i(18, 16),
		Vector2i(16, 9),
		Vector2i(9, 12),
		Vector2i(12, 10),
		Vector2i(14, 0)
	],
	[
		Vector2i(0, 18),
		Vector2i(18, 15),
		Vector2i(15, 10),
		Vector2i(10, 11),
		Vector2i(11, 14),
		Vector2i(13, 0)
	],
	[Vector2i(0, 18), Vector2i(18, 13), Vector2i(13, 9), Vector2i(9, 17), Vector2i(17, 14), Vector2i(11, 0)]
]


static func theme(z: int) -> int:
	return [0, 1, 2, 1, 2, 0][z - 15]


static func origin(z: int) -> Vector3:
	return Vector3(2400 + 700 * ((z - 15) % 3), 128., 0. if z in FIELDS else 620.)


static func site(z: int, camp: int) -> Vector2:
	var t: Vector4 = TERRACES[z - 15][COURTS.find(camp)]
	return Vector2(t.x, t.y)


static func radius(z: int, camp: int) -> float:
	return TERRACES[z - 15][COURTS.find(camp)].w


static func title(z: int, camp: int) -> String:
	return TITLES[z - 15][COURTS.find(camp)]


static func links(z: int) -> Array:
	return BRIDGES[z - 15]


static func winds(z: int) -> Array:
	return CURRENTS[z - 15]


static func tailwind(z: int, p: Vector2, dir: Vector2) -> bool:
	for flow in winds(z):
		var a = site(z, flow.x)
		var b = site(z, flow.y)
		if (
			dir.dot((b - a).normalized()) > .84
			and (
				p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p, a, b))
				< WIND_WIDTH * WIND_WIDTH
			)
		):
			return true
	return false


static func air(p: Vector2) -> Vector2:
	return p.clamp(-HALF, HALF)


static func island(z: int, p: Vector2) -> int:
	var data = TERRACES[z - 15]
	for i in data.size():
		var t: Vector4 = data[i]
		if p.distance_squared_to(Vector2(t.x, t.y)) <= t.w * t.w + .001:
			return COURTS[i]
	return -1


static func deck(z: int, link: Vector2i, p: Vector2) -> Vector2:
	return Geometry2D.get_closest_point_to_segment(p, site(z, link.x), site(z, link.y))


static func ground(z: int, p: Vector2) -> bool:
	if island(z, p) >= 0:
		return true
	for link in links(z):
		if deck(z, link, p).distance_squared_to(p) <= WIDTH * WIDTH + .001:
			return true
	return false


static func bound(z: int, p: Vector2) -> Vector2:
	var best = Vector2.ZERO
	var dist = INF
	for t in TERRACES[z - 15]:
		var c = Vector2(t.x, t.y)
		var d = p - c
		if d.length_squared() <= t.w * t.w:
			return p
		var v = c + d.limit_length(t.w)
		var gap = p.distance_squared_to(v)
		if gap < dist:
			dist = gap
			best = v
	for link in links(z):
		var c = deck(z, link, p)
		var d = p - c
		if d.length_squared() <= WIDTH * WIDTH:
			return p
		var v = c + d.limit_length(WIDTH)
		var gap = p.distance_squared_to(v)
		if gap < dist:
			dist = gap
			best = v
	return best


# Smoothly blend altitude in free air between the all terraces.
# Inside a bridge lane match the actual camber, fading out past its parapets.
static func height(z: int, p: Vector2) -> float:
	var h = 0.
	var weight = 0.
	for t in TERRACES[z - 15]:
		var d = p.distance_to(Vector2(t.x, t.y)) - t.w
		if d <= 0.:
			return t.z
		var k = 1. / (d * d + .001)
		h += k * t.z
		weight += k
	h /= weight
	for link in links(z):
		var c = deck(z, link, p)
		var d = p.distance_to(c)
		if d > WIDTH + 9.:
			continue
		var a: Vector4 = TERRACES[z - 15][COURTS.find(link.x)]
		var b: Vector4 = TERRACES[z - 15][COURTS.find(link.y)]
		var start = Vector2(a.x, a.y)
		var run = start.distance_to(Vector2(b.x, b.y))
		var t = smoothstep(a.w, run - b.w, start.distance_to(c))
		return lerpf(lerpf(a.z, b.z, t), h, smoothstep(WIDTH, WIDTH + 9., d))
	return h


# Seed both ends when starting halfway across a bridge. Then use Dijkstra
# on the very small graph. Every returned segment stays inside a disc or deck.
static func route(z: int, p: Vector2, goal: int) -> Array:
	if goal not in COURTS or not ground(z, p):
		return []
	var costs = {}
	var prev = {}
	var result = []
	var anchor = island(z, p)
	if anchor >= 0:
		costs[anchor] = p.distance_to(site(z, anchor))
	else:
		for link in links(z):
			if deck(z, link, p).distance_squared_to(p) <= WIDTH * WIDTH + .001:
				for c in [link.x, link.y]:
					costs[c] = p.distance_to(site(z, c))
	var pending = COURTS.duplicate()
	while not pending.is_empty():
		var best = -1
		var distance = INF
		for id in pending:
			if costs.get(id, INF) < distance:
				best = id
				distance = costs[id]
		if best < 0:
			return []
		if best == goal:
			while best >= 0:
				result.push_front(site(z, best))
				best = prev.get(best, -1)
			return result
		pending.erase(best)
		for link in links(z):
			if link.x != best and link.y != best:
				continue
			var other: int = link.x if link.y == best else link.y
			var d = distance + site(z, best).distance_to(site(z, other))
			if d < costs.get(other, INF):
				costs[other] = d
				prev[other] = best
	return []
