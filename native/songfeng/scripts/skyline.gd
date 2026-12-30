extends RefCounted
## The renderer and the air lanes share this survey. A monument has to fit
## outside every road and walkable court. As a rider nears one, an updraft
## lifts the blade over its roof, then eases down for the next fight.
const I = preload("res://scripts/firmament.gd")
const BATTLE = 5.8
const PITCH = 44.
static var plans = {}
var zone: int
var main: Vector3
var towers = []
var edges = {}
var anchors = {}
var tops = []
var cells = {}
var kind: int


static func survey(z: int):
	if not plans.has(z):
		var plan = new()
		plan.layout(z)
		plans[z] = plan
	return plans[z]


func clear_of_roads(p: Vector2, r: float) -> bool:
	for link in I.links(zone):
		if p.distance_to(I.deck(zone, link, p)) <= I.WIDTH + r + .77:
			return false
	for a in I.TERRACES[zone - 15]:
		if p.distance_to(Vector2(a.x, a.y)) < a.w + r + .19:
			return false
	return true


func cell(p: Vector2) -> Vector2i:
	return Vector2i((p / PITCH).floor())


func add(p: Vector2, y: float, r: float, span: float):
	var item = {"p": p, "y": y, "r": r, "extent": r + span}
	tops.append(item)
	var corner = Vector2.ONE * item.extent
	var low = cell(p - corner)
	var high = cell(p + corner)
	for x in range(low.x, high.x + 1):
		for v in range(low.y, high.y + 1):
			var k = Vector2i(x, v)
			if not cells.has(k):
				cells[k] = []
			cells[k].append(item)


func layout(z: int):
	zone = z
	kind = I.theme(z)
	main = [Vector3(0., 1.5, -98.), Vector3(-16., -3.7, -71.), Vector3(9., .17, -95.)][kind]
	add(Vector2(main.x, main.z), [55., 61., 54.][kind], 28., 47.)
	for d in [-1., 1.]:
		var center = Vector2(78. * d, -75.)
		for i in 64:
			var v = center + Vector2.from_angle(i * 2.397) * sqrt(i) * 5.7
			if not clear_of_roads(v, 10.):
				continue
			if v.distance_to(Vector2(main.x, main.z)) < 46.:
				continue
			var podium = Vector3(v.x, -4.1 if d < 0. else .18, v.y)
			var size = .924 if d < 0. else 1.246
			towers.append([podium, size, d * .19])
			add(v, podium.y + size * 28.8, 10., 34.)
			break
	for id in I.COURTS:
		var p = I.site(z, id)
		var y = I.height(z, p)
		var r = I.radius(z, id)
		var occupied = []
		if id == I.LORD:
			var v = p + Vector2.DOWN * (r + 24.) * (1. if kind == 2 else -1.)
			anchors[id] = [v, .0 if kind == 2 else PI]
			# Keep the guardian's backdrop entirely outside the play field.
			occupied.append(v)
		elif id != 0:
			for i in 36:
				var a = float((id * 3) % 8) * PI * .25 + i * .513
				var v = p + Vector2(sin(a), cos(a)) * (r + 11.16)
				if not clear_of_roads(v, 9.25):
					continue
				if tops.any(func(t): return v.distance_to(t.p) < t.r + 11.):
					continue
				anchors[id] = [v, a]
				occupied.append(v)
				add(v, y + [24.5, 27., 24.5][kind], 9.25, 26.)
				break
		edges[id] = []
		for j in 10:
			var a = j * TAU / 10. + .046 * sin(2.88 * id)
			var v = Vector2(sin(a), cos(a))
			var q = p + v * (r + 6.14)
			if not clear_of_roads(q, 5.428):
				continue
			if id == 0 and j == 5:
				continue
			if occupied.any(func(t): return t.distance_to(q) < 14.):
				continue
			if tops.any(func(t): return t.p.distance_to(q) < t.r + 6.92):
				continue
			var bush = (j * 2 + id + z) % 6 in [1, 2, 5]
			var size = 1.015 + .121 * sin(3. * id + j * 17.5)
			edges[id].append([a, size, bush])
			add(q, y + ([14., 17.2, 16.4][kind] if not bush else 13.), 5.428, 20.)


func lift(p: Vector2, level = INF) -> float:
	# Maintain a stable plane across the central area of a fight. The
	# natural rise between islands is independent of enemy engagement.
	var dist = INF
	for a in I.TERRACES[zone - 15]:
		dist = minf(dist, p.distance_squared_to(Vector2(a.x, a.y)))
	dist = sqrt(dist)
	if dist <= 9.:
		return BATTLE
	var height = lerpf(BATTLE, 18.6, smoothstep(14., 44., dist))
	var group = cells.get(cell(p), [])
	if group.is_empty():
		return height
	if level == INF:
		level = I.height(zone, p)
	for t in group:
		var d = p.distance_to(t.p)
		if d < t.extent:
			var top = t.y + 3.37 - level
			height = maxf(
				height, lerpf(BATTLE, top, smoothstep(9., 37., dist) * (1. - smoothstep(t.r, t.extent, d)))
			)
	return height
