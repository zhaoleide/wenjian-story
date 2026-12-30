extends RefCounted
## Authoritative placement for the expanded districts. A row is used by
## navigation, ground avoidance, landing, the 3-D view and the paper map.
const P = preload("res://scripts/provinces.gd")
const Wards = preload("res://scripts/wards.gd")
const CELL = 12.
# Horizontal half extents of spans in watertown.py. The space underneath
# stays walkable, so these must stay out of the navigation mask.
const CANOPIES = {
	"RiverGate": Vector2(10., 4.9),
	"LanternArch": Vector2(7.35, 1.9),
	"LightRope": Vector2(17.1, .42),
}
const FLORA = {
	1: ["Bamboo", "Bamboo", "Bamboo", "Pine", "Maple"],
	2: ["Wisteria", "Wisteria", "Maple", "Blossom", "MistCedar"],
	5: ["MistCedar", "Pine", "Pine", "MistCedar", "Maple"],
	6: ["Blossom", "Blossom", "Wisteria", "Blossom", "Maple"],
	8: ["FrostFir", "FrostFir", "GlassIce", "FrostFir", "Pine"],
	9: ["CinderCrag", "CinderCrag", "OchreStack", "CinderCrag", "Pine"]
}
const SIGNS = {
	1: ["FallsMill", "MoonShrine", "Pine", "Gate", "RiverInn", "Ridge", "Hall", "Tower", "LionPlinth"],
	2:
	[
		"RiverInn",
		"MoonShrine",
		"ShellPavilion",
		"Tower",
		"Gate",
		"ShellPavilion",
		"Wisteria",
		"Hall",
		"Quay"
	],
	5:
	[
		"WolfStockade",
		"Pine",
		"MoonDrum",
		"WolfStockade",
		"Tower",
		"MoonShrine",
		"MoonDrum",
		"RiverInn",
		"Ridge"
	],
	6:
	[
		"LanternArch",
		"RiverInn",
		"Tower",
		"Hall",
		"Blossom",
		"ShellPavilion",
		"LanternArch",
		"Tower",
		"MoonShrine"
	],
	8:
	[
		"FrostAbbey",
		"GlassIce",
		"Peak",
		"Tower",
		"SkyJian",
		"ShellPavilion",
		"FrostFir",
		"RiverInn",
		"Tower"
	],
	9:
	["Tower", "Crucible", "Gate", "Tower", "Crucible", "RiverInn", "CinderCrag", "ShellPavilion", "Ridge"]
}
const TEMPLES = {
	1: "PhoenixHall", 2: "MoonShrine", 5: "MoonDrum", 6: "PhoenixHall", 8: "FrostAbbey", 9: "Crucible"
}
const PEAKS = {1: "Tower", 2: "ShellPavilion", 5: "Tower", 6: "MoonShrine", 8: "SkyJian", 9: "Crucible"}
# Authored bends leave the old villages, cave mouths and their scenery
# in place. Each trail continues from the middle span to the outer clearing.
const CENTRE_PATH = {
	1: [Vector2(-78, 0), Vector2(-52, -2), Vector2.ZERO, Vector2(48, 2)],
	2:
	[
		Vector2(0, 84),
		Vector2(22, 82),
		Vector2(32, 54),
		Vector2(21, 31),
		Vector2.ZERO,
		Vector2(24, -13),
		Vector2(26, -39)
	],
	5: [Vector2(78, 0), Vector2(49, -3), Vector2.ZERO, Vector2(-52, -3), Vector2(-68, 2)],
	# Approach the red arch from the east and cross it along the planks.
	6:
	[
		Vector2(0, -78),
		Vector2(20, -67),
		Vector2(23, -50),
		Vector2(22, -42.742),
		Vector2(-22, -49.258),
		Vector2(-22, -35),
		Vector2.ZERO,
		Vector2(-7, 29),
		Vector2(-28, 47)
	],
	8:
	[
		Vector2(0, -78),
		Vector2(-23, -74),
		Vector2(-30, -42),
		Vector2(-1, -37),
		Vector2.ZERO,
		Vector2(6, 30),
		Vector2(28, 38)
	],
	9: [Vector2(78, 0), Vector2(49, -5), Vector2(31, 0), Vector2.ZERO, Vector2(-48, -2)]
}
const CROSS_PATH = {
	1: [Vector2(-39, -84), Vector2(-43, -23), Vector2(-40, 34), Vector2(-34, 80)],
	2: [Vector2(-55, 13), Vector2.ZERO, Vector2(44, -2), Vector2(69, -7)],
	5: [Vector2(43, -81), Vector2(46, -19), Vector2(40, 41), Vector2(36, 83)],
	6: [Vector2(63, -15), Vector2(26, -16), Vector2.ZERO, Vector2(-57, -4)],
	8: [Vector2(-19, -4)],
	9: [Vector2(34, 94), Vector2(41, 34), Vector2(46, 0), Vector2(48, -48), Vector2(38, -86)]
}
static var layouts = {}
var z: int
var roads = []
var paths = {}
var obstacles = {}
var boxes = {}
var overhead = []
var reserve_cells = {}
var props = []
var landmarks = {}
var terraces = {}
var trees = []
var rng = RandomNumberGenerator.new()


static func at(zone: int):
	if not layouts.has(zone):
		var scene = new()
		scene.generate(zone)
		layouts[zone] = scene
	return layouts[zone]


static func key(p: Vector2) -> Vector2i:
	return Vector2i((p / CELL).floor())


func index(store: Dictionary, a: Vector2, b: Vector2, row):
	var lo = key(a)
	var hi = key(b)
	for i in range(lo.x, hi.x + 1):
		for j in range(lo.y, hi.y + 1):
			var id = Vector2i(i, j)
			if not store.has(id):
				store[id] = []
			store[id].append(row)


func lane(points: Array):
	roads.append(points)
	for i in range(1, points.size()):
		var a = points[i - 1]
		var b = points[i]
		index(paths, a.min(b) - Vector2(9, 9), a.max(b) + Vector2(9, 9), [a, b])


func path_distance(p: Vector2) -> float:
	var result = 10.
	for row in paths.get(key(p), []):
		var q = Geometry2D.get_closest_point_to_segment(p, row[0], row[1])
		result = minf(result, p.distance_to(q))
	return result


func reserve(p: Vector2, r: float):
	var span = Vector2.ONE * (r + 18.)
	index(reserve_cells, p - span, p + span, Vector3(p.x, p.y, r))


func block(p: Vector2, r: float):
	var span = Vector2.ONE * (r + 18.) if r > 3. else Vector2.ONE * (r + 4.5)
	index(obstacles, p - span, p + span, Vector3(p.x, p.y, r))


func box(p: Vector2, half: Vector2):
	var span = half + Vector2(9., 9.)
	index(boxes, p - span, p + span, [p, half])


func room(p: Vector2, gap: float) -> bool:
	var id = key(p)
	for row in reserve_cells.get(id, []):
		if p.distance_squared_to(Vector2(row.x, row.y)) < (row.z + gap) * (row.z + gap):
			return false
	return free_ground(p, gap)


func open_sky(p: Vector2) -> bool:
	for row in overhead:
		var local = (p - row[1]).rotated(row[3]).abs()
		var delta = local - CANOPIES[row[0]] * row[2]
		if maxf(delta.x, delta.y) < .85:
			return false
	return true


func free_ground(p: Vector2, gap: float) -> bool:
	var id = key(p)
	for row in obstacles.get(id, []):
		if p.distance_squared_to(Vector2(row.x, row.y)) < (row.z + gap) * (row.z + gap):
			return false
	for row in boxes.get(id, []):
		var delta = (p - row[0]).abs() - row[1]
		if maxf(delta.x, delta.y) < gap:
			return false
	return true


# A radial push from one crag can end inside its neighbour. Resolve the two
# contacts at their nearer intersection so the next path can start at once.
static func slide_circle(p: Vector2, center: Vector2, radius: float, nearby: Array) -> Vector2:
	var delta = p - center
	var result = center + (Vector2.DOWN if delta.is_zero_approx() else delta.normalized()) * radius
	for other in nearby:
		var point = Vector2(other.x, other.y)
		if point == center or result.distance_squared_to(point) >= other.z * other.z:
			continue
		var span = point.distance_to(center)
		if span <= absf(radius - other.z) or span >= radius + other.z:
			continue
		var axis = (point - center) / span
		var depth = (radius * radius - other.z * other.z + span * span) / (2. * span)
		var side = axis.orthogonal()
		if delta.dot(side) < 0.:
			side = -side
		return center + axis * depth + side * sqrt(maxf(.0, radius * radius - depth * depth))
	return result


func slide(p: Vector2) -> Vector2:
	var id = key(p)
	var nearby = obstacles.get(id, [])
	for row in nearby:
		var center = Vector2(row.x, row.y)
		if p.distance_squared_to(center) < row.z * row.z:
			p = slide_circle(p, center, row.z, nearby)
	for row in boxes.get(id, []):
		var delta = p - row[0]
		var depth = row[1] - delta.abs()
		if depth.x > 0. and depth.y > 0.:
			if depth.x < depth.y:
				p.x += depth.x * (-1. if delta.x < .0 else 1.)
			else:
				p.y += depth.y * (-1. if delta.y < .0 else 1.)
	return p


func piece(model: String, p: Vector2, size := 1., yaw := .0, r := .0, drop := .0, tall := 1.):
	# A level foundation keeps timber walls together even on steep slopes.
	if (
		z in P.WILD
		and (
			model
			in [
				"Tower",
				"RiverInn",
				"House",
				"Hall",
				"MoonDrum",
				"MoonShrine",
				"PhoenixHall",
				"ShellPavilion",
				"FrostAbbey",
				"Crucible",
				"Gate",
				"LanternArch",
				"FallsMill",
				"WolfStockade",
				"Quay"
			]
		)
	):
		var base = P.height(z, p, 1.71)
		var pad = maxf(5., r)
		var span = Vector2.ONE * (pad + 9.)
		index(terraces, p - span, p + span, Vector4(p.x, p.y, pad, base))
		drop = -.13 if model != "Quay" else -.24
	props.append([model, p, size, yaw, drop, tall])
	if model in CANOPIES:
		overhead.append(props.back())
	if r > 0.:
		block(p, r)


func terrace(p: Vector2, h: float) -> float:
	for row in terraces.get(key(p), []):
		var falloff = smoothstep(row.z, row.z + 9., p.distance_to(Vector2(row.x, row.y)))
		h = lerpf(row.w, h, falloff)
	return h


func generate(zone: int):
	z = zone
	rng.seed = 1901 + z * 4103
	if z == P.CITY:
		Wards.build(self)
		return
	var points = []
	for j in 14:
		var p = P.orient(z, P.SITES[z][j])
		reserve(p, 22.)
		points.append(p)
	# Three routes across the river meet two winding trails on each bank.
	for j in 3:
		var b = (j - 1) * 112.
		var north = P.orient(z, Vector2(-131, b))
		var south = P.orient(z, Vector2(-78, b))
		var entry = P.orient(z, Vector2(-223, b + rng.randf_range(-22, 22)))
		var exit0 = P.orient(z, Vector2(223, b + rng.randf_range(-14, 14)))
		# Keep the snow pass inside the rounded north-west edge.
		if z == 8 and j == 0:
			entry = Vector2(-143, -167)
		var line = [entry, points[j], north]
		match j:
			0:
				line.append_array([south, points[3], points[4], points[10]])
			1:
				line.append_array(CENTRE_PATH[z])
				line.append_array([points[8], points[5]])
			2:
				line.append_array([south, points[7], points[9], points[6]])
		line.append(exit0)
		lane(line)
	lane([points[3]] + CROSS_PATH[z] + [points[7]])
	for chain in [[0, 1, 2], [4, 8, 9], [10, 5, 6]]:
		var line = []
		for i in chain:
			if line:
				var side = Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(4., 17.)
				line.append(line[-1].lerp(points[i], .49) + side)
				# The southern lane passes behind the cavern.
				if i == 8 and z in [6, 8]:
					line.append(Vector2(0, 87))
			line.append(points[i])
		lane(line)
	for i in 3:
		var a = points[i + 11]
		var best = Vector2.ZERO
		for j in 11:
			if a.distance_to(points[j]) < a.distance_to(best):
				best = points[j]
		lane([a, best])
	for j in range(-2, 3):
		var rock = Vector2(float((z % 5) - 2) * 3. + j * 9.171, 74. - absf(j) * 1.39)
		block(rock, 4.4)
	# Tall skyline immediately behind the original central encampment.
	match z:
		1:
			# The waterfall, wheel and cliff share one plinth.
			box(Vector2(0, -57.2), Vector2(26.2, 24.8))
		2:
			block(Vector2(-23, -37), 2.5)
		5:
			box(Vector2(0, -43.8), Vector2(34.7, 10.92))
		6:
			for s in [-1., 1.]:
				block(Vector2(s * 30., -46. + s * 4.42), 5.4)
				block(Vector2(s * 41., -41. + s * 4.42), 5.35)
		8:
			box(Vector2(.32, -56.49), Vector2(15.05, 9.46))
		9:
			box(Vector2(0, -42.), Vector2(31.25, 9.45))
			for s in [-1., 1.]:
				for j in 4:
					block(Vector2(s * (13. + j * 7.6), -70. + j * 5.121), 4.6)
	for i in 11:
		var model = SIGNS[z][i] if i < 9 else TEMPLES[z] if i == 9 else PEAKS[z]
		var radius = footprint(model)
		var site = points[i]
		var scale0 = 1.34 if i >= 9 else .98
		# The 22 m exclusion disc is deliberately larger than the spawn
		# radius. Spiral out past *both* the disc and the building's apron.
		for j in 150:
			var distance0 = 24.61 + radius * scale0 + (j / 25) * 3.92
			var p = site + Vector2.from_angle(site.angle() + j * 2.39996) * distance0
			if p.length() > P.coast(z, p) - radius * scale0 - 5. or p.length() < 77.:
				continue
			if path_distance(p) < minf(9., radius * scale0 + 2.1) or P.shore(z, p) < 16. + radius * scale0:
				continue
			if not room(p, radius * scale0 + 1.5):
				continue
			var yaw = atan2(site.x - p.x, site.y - p.y)
			piece(model, p, scale0, yaw, radius * scale0, -.46 if radius < 7. else -1.13)
			landmarks[9 + i] = props.back()
			break
	# A handful of large features frame each basin. Leave a shoreline and a
	# generous fight radius clear. The same random stream is used by the baker.
	for i in 233:
		var p = Vector2(rng.randf_range(-231., 231.), rng.randf_range(-181., 181.))
		if p.length() < 88. or p.length() > P.coast(z, p) - 20.:
			continue
		if P.shore(z, p) < 29. or path_distance(p) < 9. or not room(p, 11.1):
			continue
		var model = "Ridge" if i % 2 else "Peak"
		var size = rng.randf_range(1.13, 1.62)
		var tall = 1.46 if z in [1, 5, 8] else .75
		if z == 9:
			model = "CinderCrag"
			size *= 2.36
			tall = 1.74
		if z in [2, 6] and i % 3 != 1:
			model = "House" if i % 3 == 0 else "Tower"
			size = .97
			tall = 1.
		var solid = 7.95 if model in ["Peak", "Ridge"] else 4.9
		var drop = -4.51 if model in ["Peak", "Ridge"] else -.71
		piece(model, p, size, rng.randf() * TAU, solid, drop, tall)
	for i in 2630:
		var p = Vector2(rng.randf_range(-238., 238.), rng.randf_range(-188., 188.))
		if p.length() < 77. or p.length() > P.coast(z, p) - 12.:
			continue
		if P.shore(z, p) < 15.3 or path_distance(p) < 4.68 or not room(p, 4.3):
			continue
		var density = sin(p.x * .079 + z) * .88 - cos(p.y * .124) + sin((p.x + p.y) * .169) * .4
		if density < (-.33 if z in [1, 6] else .13 if z != 9 else .57):
			continue
		var model = FLORA[z][i % 5]
		var scale0 = rng.randf_range(.88, 1.73)
		if model == "Bamboo":
			scale0 *= 1.2
		if model in ["CinderCrag", "OchreStack"]:
			scale0 *= 1.34
		var solid = scale0 * (1.16 if model in ["CinderCrag", "OchreStack", "GlassIce"] else .73)
		trees.append([model, p, scale0, rng.randf_range(-PI, PI), -.27, 1.])
		block(p, solid)


func footprint(model: String) -> float:
	match model:
		"PhoenixHall", "FrostAbbey":
			return 11.
		"RiverInn", "MoonShrine", "FallsMill":
			return 9.1
		"Gate", "Ridge", "Peak", "LanternArch":
			return 7.3
		"SkyJian", "Blossom", "Wisteria", "Pine", "LionPlinth":
			return 2.9
	return 5.
