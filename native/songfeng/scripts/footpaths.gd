extends RefCounted
## A coarse terrain grid is built on the first detour per district.
## Only the waypoints are kept by the actor. The player still moves and
## collides in normal simulation time, independently of the rendering FPS.
const Atlas = preload("res://scripts/atlas.gd")
const CELL = 1.5
const SEARCH = Rect2i(-54, -54, 109, 109)
const NONE = Vector2i(500, 500)
static var grids = {}
const Storm = Atlas.Storm
const Grove = Atlas.Groves
const STORM_BOUNDS = Rect2i(-167, -134, 335, 269)


static func build(z: int, baked := PackedInt32Array()) -> AStarGrid2D:
	var grid = AStarGrid2D.new()
	var bounds = STORM_BOUNDS if z == Storm.ZONE else SEARCH
	grid.region = bounds
	grid.cell_size = Vector2.ONE * CELL
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	if not baked.is_empty():
		for k in range(0, baked.size(), 3):
			grid.fill_solid_region(Rect2i(baked[k], baked[k + 1], baked[k + 2], 1))
		grids[z] = grid
		return grid
	for j in range(bounds.position.y, bounds.end.y):
		for k in range(bounds.position.x, bounds.end.x):
			var id = Vector2i(k, j)
			var p = Vector2(id) * CELL
			if not Atlas.suitable(z, p):
				grid.set_point_solid(id)
				continue
			# Leave clearance along the inside and outside of the stone portal.
			if p.y >= 35. and p.y < 67. and absf(p.x) < 23.:
				for dir in [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]:
					var q = p + dir * .711
					if not Atlas.Country.grotto(z, q).is_equal_approx(q):
						grid.set_point_solid(id)
						break
	if z == Storm.ZONE:
		connect_to_camp(grid)
	grids[z] = grid
	return grid


# A valid landing between trunks can be closest to a grid cell with no
# exit. Keep only the connected component containing the central camp.
# Diagonal moves already require both adjoining axial cells to be open.
# This flood fill runs when baking the map, never on a player's route.
static func connect_to_camp(grid: AStarGrid2D):
	var queue: Array[Vector2i] = [Vector2i.ZERO]
	var index = 0
	var sides = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
	grid.set_point_solid(Vector2i.ZERO)
	while index < queue.size():
		var cell = queue[index]
		index += 1
		for offset in sides:
			var other = cell + offset
			if grid.is_in_boundsv(other) and not grid.is_point_solid(other):
				grid.set_point_solid(other)
				queue.append(other)
	grid.fill_solid_region(grid.region, true)
	for cell in queue:
		grid.set_point_solid(cell, false)


static func mask() -> PackedInt32Array:
	var grid = build(Storm.ZONE)
	var rows = PackedInt32Array()
	for j in range(STORM_BOUNDS.position.y, STORM_BOUNDS.end.y):
		var begin = STORM_BOUNDS.position.x
		while begin < STORM_BOUNDS.end.x:
			if not grid.is_point_solid(Vector2i(begin, j)):
				begin += 1
				continue
			var to = begin + 1
			while to < STORM_BOUNDS.end.x and grid.is_point_solid(Vector2i(to, j)):
				to += 1
			rows.append(begin)
			rows.append(j)
			rows.append(to - begin)
			begin = to
	return rows


static func clips(a: Vector2, b: Vector2, row: Vector3) -> bool:
	var center = Vector2(row.x, row.y)
	var nearest = Geometry2D.get_closest_point_to_segment(center, a, b)
	var clearance = row.z - .0002 if nearest == a or nearest == b else row.z + .047
	return nearest.distance_squared_to(center) < clearance * clearance


static func free_passage(a: Vector2, b: Vector2) -> bool:
	# A chord cannot leave the convex shore. Test circular objects exactly,
	# and sample only short pieces near the winding bank and cave doorway.
	if b.length() > Storm.coast(b) + .001:
		return false
	if Geometry2D.get_closest_point_to_segment(Vector2.ZERO, a, b).length_squared() < 68. * 68.:
		for row in Atlas.groves(Storm.ZONE) + Atlas.Country.OUTER:
			if clips(a, b, row):
				return false
	Grove.grow()
	var steps = maxi(1, ceili(a.distance_to(b) / 6.))
	var last = NONE
	for i in steps:
		# All objects are indexed with 4.5m extra clearance, so any
		# obstruction in these 6m spans occurs in the midpoint's cell.
		var mid = a.lerp(b, (i + .5) / steps)
		var id = Grove.key(mid)
		if id != last:
			for row in Grove.obstacles.get(id, []):
				if clips(a, b, row):
					return false
			last = id
		if absf(mid.x - Storm.RIVER_X) < 27. and absf(mid.y) < 179.:
			for j in range(1, 25):
				var p = a.lerp(b, (i + j / 24.) / steps)
				var margin = .0 if minf(a.distance_squared_to(p), b.distance_squared_to(p)) < .55 else .17
				if p.distance_squared_to(Storm.bank(p, margin)) > .000001:
					return false
		if absf(mid.x) < 18. and absf(mid.y - 51.) < 18.:
			for j in range(1, 78):
				var p = a.lerp(b, (i + j / 77.) / steps)
				if p.distance_squared_to(Atlas.Country.grotto(7, p)) > .000001:
					return false
	return true


func is_open(z: int, start: Vector2, end: Vector2) -> bool:
	if z == Storm.ZONE:
		return free_passage(start, end)
	var narrow = (
		maxf(start.y, end.y) > 35.
		and minf(start.y, end.y) < 66.
		and minf(start.x, end.x) < 21.
		and maxf(start.x, end.x) > -21.
	)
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
		# Probe long sections first. The furthest verified visible waypoint
		# is safe even if intervening route points go behind a tree.
		var j = next - 1
		var upper = route.size()
		if is_open(z, last, route[-1]):
			j = upper - 1
		else:
			upper -= 1
			while j + 1 < upper:
				var probe = (upper + j) >> 1
				if is_open(z, last, route[probe]):
					j = probe
				else:
					upper = probe
		if j < next:
			return PackedVector2Array()
		last = route[j]
		line.append(last)
		next = j + 1
	return line
