extends RefCounted
## One metre per unit. Each instance uses a local horizontal plane for combat.
## Flight, charts, surface sampling and discovery all share these coordinates.
const COURT = 0
const FOREST = 1
const LAKE = 2
const SUMMIT = 3
const TOWN = 4
const ORIGINS = [
	Vector3.ZERO,
	Vector3(138., .36, -83.),
	Vector3(-141., .26, -78.),
	Vector3(1., 24., -188.),
	Vector3(0., .21, 132.)
]
const ROUTES = ["松风台", "翠竹谷", "流霞泽", "凌霄阙", "照水镇", "问道碑", "汐月印", "朝露印", "铸剑坊"]
const DISTRICTS = [0, 1, 2, 3, 4, 4, 2, 2, 4]
const STOPS = [
	Vector2(0., 4.68),
	Vector2(-6., 14.),
	Vector2(7., 15.),
	Vector2(0., 8.),
	Vector2(0., 19.),
	Vector2(0., 2.72),
	Vector2(-20., -14.),
	Vector2(19., 9.),
	Vector2(5.68, .891)
]
const LANDMARKS = [Vector2.ZERO, Vector2(-20., -14.), Vector2(19., 9.)]
const GUIDES = [
	"枫林试剑，挑战逐层增强的五尾灵君",
	"循瀑声入谷，在林间追寻灵鹿踪迹",
	"暮色花海，收集两枚潮印并迎战鸾鸟",
	"九十秒内击败剑卫与守阙人，必掉仙品",
	"在市集中休整，访碑、铸造或赏景",
	"走近问道碑，参悟金丹心法",
	"踏入泽西的月色光柱，收集第一枚潮印",
	"踏入泽东的金色光柱，收集另一枚潮印",
	"向匠人定制指定款式的装备"
]
const OPPONENTS = [
	["赤尾狐", "青灯灵", "霜华 · 五尾灵君"],
	["苔角鹿", "竹露灵", "青崖 · 衔枝鹿君"],
	["绯羽鸾", "潮灯灵", "烬羽 · 丹霞鸾主"],
	["执剑卫", "归墟灯", "玄戈 · 守阙人"]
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
const LIMITS = [12.16, 36., 35., 15., 34.]
const GROVES = [
	Vector3(-23., -4., 2.81),
	Vector3(17.71, -17.41, 2.663),
	Vector3(23.42, 4., 2.741),
	Vector3(-12., -23.26, 2.33),
	Vector3(-15., 21.33, 2.42),
	Vector3(11., 24., 2.737),
	Vector3(-27., 11., 2.41)
]
const WALLS = [
	# position and half dimensions. The last value is the eaves height.
	[Vector2.ZERO, Vector2(1.49, 1.1), 5.],
	[Vector2(0., -23.), Vector2(5., 3.96), 9.],
	[Vector2(0., 27.), Vector2(4.85, 3.75), 9.],
	[Vector2(9.6, -1.), Vector2(2.01, 3.36), 6.],
	[Vector2(-10.8, -1.), Vector2(2.01, 3.36), 6.],
]
const FENCES = [
	[Vector2(17., -11.), Vector2(3., 4.31), 8.3],
	[Vector2(19., 0.), Vector2(3., 4.31), 8.3],
	[Vector2(17., 11.), Vector2(3., 4.31), 8.3],
	[Vector2(9.6, -21.), Vector2(4.31, 3.), 8.3],
	[Vector2(9.6, 22.), Vector2(4.31, 3.), 8.3],
	[Vector2(8., 10.), Vector2(1.22, 2.16), 3.],
	[Vector2(8., -11.), Vector2(1.22, 2.16), 3.],
	[Vector2(26., 0.), Vector2(4., 4.), 17.],
	[Vector2(5.83, 6.81), Vector2(.38, .45), 5.24],
	[Vector2(5.83, -6.1), Vector2(.38, .45), 5.24],
	[Vector2(4., 16.), Vector2(.83, .83), 8.],
	[Vector2(4., -16.), Vector2(.83, .83), 8.]
]


static func xz(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)


static func world(zone: int, local: Vector2, h = .0) -> Vector3:
	return ORIGINS[zone] + Vector3(local.x, level(zone, local) + h, local.y)


static func local_point(zone: int, p: Vector3) -> Vector2:
	return xz(p - ORIGINS[zone])


static func destination(id: int) -> Vector3:
	return world(DISTRICTS[id], STOPS[id])


static func edge(zone: int, dir: Vector2) -> float:
	if zone not in [FOREST, LAKE, TOWN]:
		return LIMITS[zone]
	var a = atan2(dir.x, dir.y)
	if zone == TOWN:
		return 33.4 + 1.67 * cos(4. * a)
	return LIMITS[zone] + 3.86 * sin(a * 3. + zone) + 2.779 * cos(a * 5.) + 1.26 * sin(a * 9.)


static func level(zone: int, local: Vector2) -> float:
	if zone == FOREST or zone == LAKE:
		return (
			.317 * sin(local.x * .166 + zone) * sin(.154 * local.y)
			+ .095 * cos(local.y * .269 + .142 * local.x)
		)
	return .0


static func bound(zone: int, p: Vector2) -> Vector2:
	var v = p.limit_length(edge(zone, p))
	if zone in [1, 2]:
		for clump in GROVES:
			var center = Vector2(clump.x, clump.y)
			var d = v - center
			if d.length_squared() < clump.z * clump.z:
				v = center + (d.normalized() if d.length_squared() > .0001 else Vector2.UP) * clump.z
	if zone == TOWN:
		for wall in WALLS:
			v = slide(v, wall)
		var k = signf(v.x)
		v.x = absf(v.x)
		for wall in FENCES:
			v = slide(v, wall)
		v.x *= k
	return v


static func slide(v: Vector2, wall: Array) -> Vector2:
	var d = v - wall[0]
	var diff = wall[1] + Vector2.ONE * .41 - d.abs()
	if diff.x > .0 and diff.y > .0:
		if diff.x < diff.y:
			v.x += diff.x * (1 if d.x >= .0 else -1)
		else:
			v.y += diff.y * (1 if d.y >= .0 else -1)
	return v


static func seek(point: Vector2) -> int:
	for j in ORIGINS.size():
		var d = point - xz(ORIGINS[j])
		if d.length() <= edge(j, d):
			return j
	return -1


static func suitable(zone: int, p: Vector2) -> bool:
	if zone < 0:
		return false
	if p.length() > edge(zone, p) - .19:
		return false
	if zone in [1, 2]:
		for clump in GROVES:
			if p.distance_to(Vector2(clump.x, clump.y)) < clump.z + 1.17:
				return false
	if zone == TOWN:
		if bound(zone, p).distance_to(p) > .02:
			return false
		for wall in WALLS:
			var delta = (p - wall[0]).abs() - wall[1]
			if maxf(delta.x, delta.y) < 1.13:
				return false
		for wall in FENCES:
			var delta = (Vector2(absf(p.x), p.y) - wall[0]).abs() - wall[1]
			if maxf(delta.x, delta.y) < 1.14:
				return false
	return true


static func next_stop(g) -> int:
	if g.realm == 1 and g.relics & 1 == 0:
		return 5
	if g.realm == 2:
		if g.relics & 2 == 0:
			return 6
		if g.relics & 4 == 0:
			return 7
	if g.realm == 3 and g.level < 16:
		return 2
	if g.realm >= 4:
		return 3
	return g.realm


static func open(id: int, g) -> bool:
	return id >= 0 and id < ROUTES.size() and (id != SUMMIT or g.level >= 16)
