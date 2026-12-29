extends RefCounted
## A coarse terrain grid is built on the first detour per district.
## Only the waypoints are kept by the actor. The player still moves and
## collides in normal simulation time, independently of the rendering FPS.
const Atlas = preload("res://scripts/atlas.gd")
const CELL = 1.5
const SEARCH = Rect2i(-54, -54, 109, 109)
const NONE = Vector2i(500, 500)
var grids = {}


func build(z: int) -> AStarGrid2D:
	var grid = AStarGrid2D.new()
	grid.region = SEARCH
	grid.cell_size = Vector2.ONE * CELL
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	for j in range(SEARCH.position.y, SEARCH.end.y):
		for k in range(SEARCH.position.x, SEARCH.end.x):
			var id = Vector2i(k, j)
			var p = Vector2(id) * CELL
			if not Atlas.suitable(z, p):
				grid.set_point_solid(id)
				continue
			# Leave clearance along the inside and outside of the stone portal.
			if p.y >= 35. and absf(p.x) < 23.:
				for dir in [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]:
					var q = p + dir * .711
					if not Atlas.Country.grotto(z, q).is_equal_approx(q):
						grid.set_point_solid(id)
						break
	grids[z] = grid
	return grid


func is_open(z: int, start: Vector2, end: Vector2) -> bool:
	var narrow = maxf(start.y, end.y) > 35. and minf(start.x, end.x) < 21. and maxf(start.x, end.x) > -21.
	var steps = ceili(start.distance_to(end) / (.072 if narrow else .302))
	for j in range(1, steps + 1):
		var point = start.lerp(end, float(j) / steps)
		if point.distance_squared_to(Atlas.bound(z, point)) > .000006:
			return false
	return true


func nearby(z: int, grid: AStarGrid2D, p: Vector2) -> Vector2i:
	var nearest = NONE
	var d2 = INF
	var at = Vector2i((p / CELL).round())
	for j in range(-3, 4):
		for i in range(-3, 4):
			var id = at + Vector2i(i, j)
			var other = Vector2(id) * CELL
			var gap = p.distance_squared_to(other)
			if gap >= d2 or not grid.is_in_boundsv(id) or grid.is_point_solid(id):
				continue
			if is_open(z, p, other):
				d2 = gap
				nearest = id
	return nearest


func plan(z: int, start: Vector2, end: Vector2) -> PackedVector2Array:
	var line = PackedVector2Array()
	if z not in Atlas.FIELDS or not start.is_finite() or not end.is_finite():
		return line
	if is_open(z, start, end):
		line.append(end)
		return line
	var grid = grids[z] if grids.has(z) else build(z)
	var a = nearby(z, grid, start)
	var b = nearby(z, grid, end)
	if a == NONE or b == NONE:
		return line
	var route = grid.get_point_path(a, b)
	if route.is_empty():
		return line
	route.append(end)
	var last = start
	var next = 0
	while next < route.size():
		# Follow a straight section until it would clip a tree or the wall.
		var j = next
		while j + 1 < route.size() and is_open(z, last, route[j + 1]):
			j += 1
		if j == next and not is_open(z, last, route[j]):
			return PackedVector2Array()
		last = route[j]
		line.append(last)
		next = j + 1
	return line
