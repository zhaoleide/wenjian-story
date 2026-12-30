extends RefCounted
## One deterministic field layout for the player, grid, flight and scenery.
## Occupied cells contain just nearby trunks and structures. The clearings
## remain open for 360-degree melees even at the smallest farming radius.
const Plain = preload("res://scripts/stormland.gd")
const HOUSES = [
	Vector3(-201, -120, .48),
	Vector3(-184, -132, .19),
	Vector3(-166, -130, .12),
	Vector3(-142, -126, -.47),
	Vector3(-192, -93, 2.48),
	Vector3(-176, -80, 2.93),
	Vector3(-141, -83, -2.4),
	Vector3(-134, -66, -.64),
	Vector3(76, 73, -2.92)
]
# model / x / z / heading / size / height factor / sinking / solid radius
const OUTCROPS = [
	["ThunderHall", 112., 65., .0, 1.1, 1.0, -.97, 13.6],
	["Tower", 88., 72., .27, .98, 1., -.63, 5.],
	["Tower", 139., 76., -.29, 1.21, 1., -.75, 6.],
	["MoonDrum", -192., 149., 1.19, 1.71, 1., -.7, 5.2],
	["MoonDrum", -139., 99., -.24, 1.17, 1., -.78, 4.],
	["SkyJian", 164., 159., .12, 1.22, 1., -.7, 3.7],
	["SkyJian", 206., 124., -.44, .83, 1., -.88, 3.4],
	["SkyJian", 158., 104., .72, .9, 1., -1., 3.4],
	["Tower", -28., -166., -.13, .936, 1., -.67, 4.5],
	["MoonDrum", 13., -157., -.68, 1.21, 1., -.72, 4.7],
	["Pillar", 198., -150., .0, 1.16, 1., -.62, 2.7],
	["Pillar", 154., -150., .0, 1.16, 1., -.62, 2.7],
	["Pillar", 176., -174., .0, 1.41, 1., -.62, 2.7],
	["CloudSpire", 86., -141., .35, 1.78, 1., -.84, 3.4],
	["CloudSpire", 112., -106., .13, 1.54, 1., -.76, 3.1],
	["CloudSpire", 199., -57., .28, 1.42, 1., -.58, 3.1],
	["CloudSpire", 156., -17., -.63, 1.697, 1., -.6, 3.3],
	["CloudSpire", 29., 148., .1, 1.64, 1., -.87, 3.7],
	["CloudSpire", 66., 144., .42, 1.44, 1., -.58, 3.3],
	["Tower", -201., -19., .36, 1.126, 1., -.54, 5.4],
	["Tower", -203., -142., -.72, 1.14, 1., -.63, 5.4],
	["Peak", -116., -184., -.87, 1.686, 1.61, -3.1, 9.4],
	["Peak", -82., -185., .17, 1.81, 1.24, -4.06, 8.4],
	["Ridge", -99., -191., .12, 1.36, 1.44, -1.47, 8.4],
	["Peak", -98., 184., .0, 1.51, .8, -4.6, 8.1],
	["Ridge", 87., -28., 1.4, 1.91, 1.26, -4.33, 10.93],
	["Peak", 94., -49., .54, 1.38, 1.88, -4.88, 8.21],
	["Ridge", 74., -85., 1.41, 1.07, 1.74, -4.2, 6.7],
	["Peak", 214., -70., -.35, 1.741, 1.34, -5.5, 10.4],
	["Ridge", 214., -5., .41, 1.742, 1.53, -6.1, 10.2],
	["Peak", 170., -42., .611, 1.318, 1.66, -4.77, 8.3],
	["Peak", -137., 135., .6, 1.41, 1.7, -5.3, 8.8],
	["Ridge", -148., 159., .214, 2.163, 1.337, -6.27, 12.4],
	["Ridge", -196., 106., .78, 1.52, 1.43, -4.5, 8.8],
	["Ridge", -13., 85., .46, 1.05, 1.43, -6., 6.1],
	["Peak", 19., 84., -.13, 1.17, 1.43, -5., 6.69],
	["Peak", -39., -123., -.19, 1.43, 1.53, -5.7, 9.21],
]
const CELL = 12.
static var obstacles = {}
static var trees = []
static var roads = {}


static func key(p: Vector2) -> Vector2i:
	return Vector2i((p / CELL).floor())


static func index(rows: Dictionary, a: Vector2, b: Vector2, row):
	var lo = key(a)
	var hi = key(b)
	for x in range(lo.x, hi.x + 1):
		for y in range(lo.y, hi.y + 1):
			var id = Vector2i(x, y)
			if not rows.has(id):
				rows[id] = []
			rows[id].append(row)


static func block(p: Vector2, r: float):
	var width = Vector2.ONE * (r + 4.5)
	index(obstacles, p - width, p + width, Vector3(p.x, p.y, r))


static func path_distance(p: Vector2) -> float:
	var d = 10.
	for row in roads.get(key(p), []):
		d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, row[0], row[1])))
	return d


static func free_ground(p: Vector2, margin: float) -> bool:
	for row in obstacles.get(key(p), []):
		if p.distance_squared_to(Vector2(row.x, row.y)) < (row.z + margin) * (row.z + margin):
			return false
	return true


static func slide(p: Vector2) -> Vector2:
	for row in obstacles.get(key(p), []):
		var c = Vector2(row.x, row.y)
		var o = p - c
		if o.length_squared() < row.z * row.z:
			p = c + (o.normalized() if not o.is_zero_approx() else Vector2.DOWN) * row.z
	return p


static func grow():
	if not obstacles.is_empty():
		return
	for line in Plain.ROADS:
		for i in range(1, line.size()):
			var a = line[i - 1]
			var b = line[i]
			index(roads, a.min(b) - Vector2(9, 9), a.max(b) + Vector2(9, 9), [a, b])
	for row in HOUSES:
		block(Vector2(row.x, row.y), 5.05)
	for row in OUTCROPS:
		block(Vector2(row[1], row[2]), row[7])
	# Existing gate, paired bell towers, tall pines and the grotto's backwall.
	block(Vector2(-1.6, -54.2), 13.7)
	for s in [-1., 1.]:
		block(Vector2(s * 30.6, -47.68), 5.8)
		block(Vector2(s * 17.8, -39.86), 2.6)
		block(Vector2(s * 23.6, -38.7), 2.9)
		block(Vector2(s * 33.6, -61.17), 6.1)
		block(Vector2(112. + s * 6., 112.), 1.83)
	for j in range(-2, 3):
		block(Vector2(9.171 * j, 74. - absf(j) * 1.39), 4.56)
	var reserved = (
		Plain.PLACES
		+ Plain.BELLS
		+ Plain.CENTRES
		+ [Vector2(-220, -47), Vector2(225, 63), Vector2(72, 56), Vector2(86, 60)]
	)
	var rng = RandomNumberGenerator.new()
	rng.seed = 73591
	# Distinct silhouettes west of the gorge, along the burnt slopes and up on the ridge.
	for i in 2050:
		var p = Vector2(rng.randf_range(-242., 242.), rng.randf_range(-192., 192.))
		if p.length_squared() < 70. * 70. or p.length() > Plain.coast(p) - 6.1:
			continue
		if absf(p.x - Plain.river(p.y)) < 16.:
			continue
		if path_distance(p) < 4.8 or not free_ground(p, 3.5):
			continue
		if reserved.any(func(q): return q.distance_squared_to(p) < 21. * 21.):
			continue
		var pinewood = p.x < -126. and p.y > -58. and p.y < 78.
		var density = .66 * sin(p.x * .082) - .79 * cos(p.y * .117) + .54 * cos((p.x + p.y) * .161)
		if not pinewood and density < .09:
			continue
		var model = "Pine"
		var weight = rng.randf_range(.94, 2.08)
		if p.x < -123. and p.y < -59.:
			model = "Maple" if i % 3 else "Blossom"
		elif p.y < -103. and p.x > 44.:
			model = "FrostFir" if i % 3 else "GlassIce"
			weight *= .93
		elif p.x > 85.:
			model = "CinderCrag" if i % 4 else "Pine"
		elif p.y > 80.:
			model = "Maple" if i % 2 else "Pine"
		elif pinewood:
			weight *= 1.21
		elif i % 4 == 0:
			model = "Maple"
		var yaw = rng.randf_range(-PI, PI)
		# Leave an open shoreline and a landing apron behind the broken village tower.
		if Plain.coast(p) - p.length() < 14. or p.distance_to(Vector2(-203, -142)) < 19.:
			continue
		trees.append([model, p, yaw, weight])
		block(p, weight * (1.25 if model in ["GlassIce", "CinderCrag"] else .68))
