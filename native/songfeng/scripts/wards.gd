extends RefCounted
## Addresses line up with streets and doorways, not with the centres of houses.
## The first three keep the original flight landings of the old town.
const WALLS = [
	# position and half dimensions. The last value is the eaves height.
	[Vector2.ZERO, Vector2(1.49, 1.1), 5.],
	[Vector2(9.6, -1.), Vector2(2.01, 3.36), 6.],
	[Vector2(-10.8, -1.), Vector2(2.01, 3.36), 6.],
]
const FENCES = [
	[Vector2(17., -11.), Vector2(3., 4.31), 8.3],
	[Vector2(17., 11.), Vector2(3., 4.31), 8.3],
	[Vector2(9.6, -21.), Vector2(4.31, 3.), 8.3],
	[Vector2(9.6, 22.), Vector2(4.31, 3.), 8.3],
	[Vector2(8., 10.), Vector2(1.22, 2.16), 3.],
	[Vector2(8., -11.), Vector2(1.22, 2.16), 3.],
	[Vector2(27., -11.), Vector2(4., 4.), 17.],
	[Vector2(5.83, 6.81), Vector2(.38, .45), 5.24],
	[Vector2(5.83, -6.1), Vector2(.38, .45), 5.24],
	[Vector2(4., 16.), Vector2(.83, .83), 8.],
	[Vector2(4., -16.), Vector2(.83, .83), 8.]
]

const NAMES = [
	"玉灯广场",
	"问道碑",
	"铸剑坊",
	"百货西市",
	"霓裳阁",
	"回春堂",
	"演武场",
	"问剑山门",
	"神工街",
	"西河埠",
	"照水灯桥",
	"听雨茶楼",
	"桃花里",
	"南城楼",
	"藏经院",
	"唐记灯铺"
]
const STOPS = [
	Vector2(0, 19),
	Vector2(0, 2.72),
	Vector2(5.68, .891),
	Vector2(-157, 0),
	Vector2(-159, -112),
	Vector2(-42, -112),
	Vector2(156, -112),
	Vector2(0, -151),
	Vector2(156, 0),
	Vector2(-119, 112),
	Vector2(119, 112),
	Vector2(178, 77),
	Vector2(-178, 134),
	Vector2(0, 154),
	Vector2(46, -112),
	Vector2(-42, 56)
]
const ROADS = [-154., -112., -56., 0., 56., 112., 154.]
const AVENUES = [-211., -178., -156., -119., -74., -42., 42., 74., 119., 156., 178., 211.]
const SIDES = [-1., 1.]


static func build(d):
	for wall in WALLS:
		d.box(wall[0], wall[1] + Vector2(.41, .41))
	for wall in FENCES:
		for side in SIDES:
			d.box(Vector2(wall[0].x * side, wall[0].y), wall[1] + Vector2(.41, .41))
	for z in [-25., 27.]:
		d.piece("LanternArch", Vector2(0, z))
		for side in SIDES:
			d.box(Vector2(side * 5.55, z), Vector2(.7, .7))
	for x in AVENUES:
		d.lane([Vector2(x, -151), Vector2(x, 151)])
	for y in ROADS:
		var limit = 222. if absf(y) < 130 else 188.
		if absf(y) in [56., 154.]:
			for m in SIDES:
				d.lane([Vector2(m * limit, y), Vector2(m * 119., y)])
			limit = 74.
		d.lane([Vector2(-limit, y), Vector2(limit, y)])
	d.lane([Vector2(0, -164), Vector2(0, 166)])
	for s in SIDES:
		d.lane([Vector2(-42, 35 * s), Vector2(42, 35 * s)])
	for i in STOPS.size():
		d.reserve(STOPS[i], 5.5)
	# City gates leave the centre line clear. Walls share their footprint with
	# the navigation bake, interrupted at the watch towers and ferry stairs.
	for s in SIDES:
		d.piece("RiverGate", Vector2(0, s * 170), 1.24, .0 if s < 0 else PI)
		for side in SIDES:
			d.box(Vector2(side * 7.1, s * 170), Vector2(2.56, 3.8))
			for j in range(4):
				var p = Vector2((19. + 17.6 * j) * side, s * 170.)
				d.piece("WardWall", p, 1.)
				d.box(p, Vector2(8.8, 1.57))
			d.piece("Tower", Vector2(side * 80., s * 170.), .97, .0, 4.42)
			d.piece("Tower", Vector2(side * 207., s * 132.), 1.08, s * .22, 4.9)
		var x = s * 226.
		d.piece("RiverGate", Vector2(x, 0), 1., -s * PI * .5)
		for side in SIDES:
			d.box(Vector2(x, side * 5.74), Vector2(3.2, 2.1))
			for j in 5:
				var p = Vector2(x, side * (16.6 + j * 17.6))
				d.piece("WardWall", p, 1., PI * .5)
				d.box(p, Vector2(1.62, 8.8))
			d.piece("Tower", Vector2(x, 98. * side), .846, .1, 4.)
	# Individual landmarks. The centre remains the original market square.
	d.piece("PhoenixHall", Vector2(0, -132), 1.32, PI)
	d.box(Vector2(0, -132), Vector2(15.3, 7.7))
	d.piece("PhoenixHall", Vector2(-159, -133), 1.1, .0)
	d.box(Vector2(-159, -133), Vector2(12.7, 6.6))
	d.piece("RiverInn", Vector2(179, 92), 1.06, PI)
	d.box(Vector2(179, 92), Vector2(8.7, 5.4))
	d.piece("RiverInn", Vector2(-42, 73), 1.04, PI)
	d.box(Vector2(-42, 73), Vector2(8.6, 5.3))
	d.piece("RiverInn", Vector2(-42, -128), .94, .0)
	d.box(Vector2(-42, -128), Vector2(7.8, 4.9))
	d.piece("Hall", Vector2(46, -128), 1.85, .0, 8.)
	d.piece("Hall", Vector2(156, -134), 1.49, .0, 6.76)
	d.piece("Forge", Vector2(156, -8), 1.62, .0, 3.66)
	d.piece("House", Vector2(-178, 145), 1.18, PI, 5.62)
	d.piece("TeaBooth", Vector2(-158, -8), 1.21, .0, 3.41)
	for s in SIDES:
		d.piece("LionPlinth", Vector2(8 * s, -155), 1.33, PI, 1.5)
		d.piece("LionPlinth", Vector2(7 * s, 159), 1.17, PI, 1.4)
		d.piece("Tower", Vector2(24 * s, -127), 1.38, .0, 5.8)
		d.piece("Tower", Vector2(29 * s, 127), 1.32, PI, 5.8)
		d.piece("Hall", Vector2(20 * s, 148), 1.14, PI, 5.54)
		# Both canal promenades have a continuous path on either bank.
		for u in SIDES:
			for j in range(-5, 6):
				var t = j * 28. + 9.
				var p = Vector2(96. * s + u * 13.8, t)
				d.piece("Lamp", p, 1.46, PI * .5, .52)
				if abs(j) % 2 == 0:
					d.piece("Blossom" if s < 0 else "Wisteria", p + Vector2(u * 1.3, 6.), 1.13, t, 1.34)
		for x in [-188., -125., 126., 193.]:
			d.piece("TeaBooth" if x < 0 else "Pottery", Vector2(x, 8 * s), 1.11, PI if s > 0 else .0, 3.1)
		for z in [-112., 0., 112.]:
			d.piece("LanternArch", Vector2(96 * s + 34. * s, z), 1., PI * .5)
			for m in SIDES:
				d.box(Vector2(96 * s + 34. * s, z + m * 5.55), Vector2(.7, .68))
	# Continuous quays with rows of adjoining shopfronts. The gaps between
	# buildings are aligned with the three transverse roads and the bridges.
	for s in SIDES:
		for bank in SIDES:
			var center = s * 96.
			for sign0 in SIDES:
				for j in 9:
					var along = sign0 * (14.0 + 17.45 * j + (7.8 if j >= 6 else .0))
					d.piece(
						"QuayRail",
						Vector2(center + bank * 9.13, along),
						1.,
						PI * .5 if bank > 0. else -PI * .5
					)
			var x0 = center + bank * (30.2 if s * bank < .0 else 30.4)
			for y in [-139., -90., -69., -39., -18., 19., 40., 71., 92., 138.]:
				var plot = Vector2(x0, y)
				if not d.room(plot, 9.32):
					continue
				d.piece("WaterRow", plot, 1., -PI * .5 * bank)
				d.box(plot, Vector2(5.11, 8.94))
	# The festival lights hang from poles, leaving the centre of each lane open.
	for x in [-159., 156.]:
		for side in SIDES:
			var center = Vector2(x, side * 4.86)
			d.piece("LightRope", center)
			for post in SIDES:
				d.block(center + Vector2(post * 16.8, 0), .56)
	for side in SIDES:
		for u in SIDES:
			var p = Vector2(156. + 14. * side, -108. + 9.4 * u)
			d.piece("JianStand", p, 1.36, -side * PI * .5)
			d.box(p, Vector2(1.23, 3.46))
	# Courtyard gardens and pairs of workshops enclose the public squares.
	for pair in [
		[-42., 39.],
		[-42., -40.],
		[42., 39.],
		[42., -39.],
		[-159., -59.],
		[159., 55.],
		[-157., 112.],
		[163., 124.]
	]:
		var p = Vector2(pair[0], pair[1])
		for side in SIDES:
			var q = p + Vector2(10.6 * side, 0.)
			if not d.room(q, 4.13) or d.path_distance(q) < 4.25:
				continue
			d.piece("Stall" if q.x < 0 else "Pottery", q, 1.24, PI * .5 * -side, 2.78)
			d.piece("Garden", q + Vector2(0, 4.21), 1.67)
	for side in SIDES:
		for j in range(-1, 2):
			var y = j * 56.
			if j == 0:
				continue
			for x in [7.8, 30., 48.]:
				var p = Vector2(x * side, y + signf(y) * 9.)
				if d.room(p, 5.4) and d.path_distance(p) >= 4.:
					d.piece("Blossom" if x < 19. else "Maple", p, 1.46, side * x, 1.36, -.08)
					d.piece("Garden", p, 2.16, side * y)
	# The stage, stall courtyards and training yard have no randomly placed homes.
	d.reserve(Vector2(156, -108), 21.)
	d.reserve(Vector2(-157, 0), 15.)
	d.reserve(Vector2(0, 0), 35.)
	for s in SIDES:
		for x in [21., 51., 141., 192., 202.]:
			for y in [-143., -97., -73., -39., -19., 19., 39., 73., 97., 143.]:
				var p = Vector2(s * x, y)
				if x < 30 and absf(y) < 46:
					continue
				if not d.room(p, 8.1):
					continue
				var rng = d.rng
				var style = "House"
				var scale0 = rng.randf_range(.92, 1.29)
				if rng.randf() < .28:
					style = "Hall"
				if abs(y) > 66. and rng.randf() < .22:
					style = "RiverInn"
					scale0 = .81
				var turn = PI if fposmod(y + 28., 56.) < 28. else .0
				d.piece(style, p, scale0, turn)
				d.box(p, Vector2(8.3, 5.1) * scale0 if style == "RiverInn" else Vector2(4.5, 3.37) * scale0)
				var direction = Vector2.UP if turn != .0 else Vector2.DOWN
				d.piece("Garden", p + direction * 5.56, 1.82, rng.randf() * PI)
				if rng.randf() < .54:
					d.piece("Lamp", p + direction * 5.81 + Vector2(3.13, 0), 1.134, turn, .47)
			for i in 22:
				var p = Vector2(s * (x + d.rng.randf_range(-11., 11.)), d.rng.randf_range(-156, 156))
				if p.length() < 35. or d.path_distance(p) < 4.8 or not d.room(p, 3.45):
					continue
				d.piece(
					["Wisteria", "Blossom", "Maple", "Bamboo"][i % 4],
					p,
					d.rng.randf_range(.85, 1.49),
					i * 2.03,
					1.21,
					-.17
				)
	for p in [Vector2(-14, -65), Vector2(23, -69), Vector2(19, 68), Vector2(-18, 85)]:
		if d.room(p, 3.1):
			d.piece("Garden", p, 3.9)
