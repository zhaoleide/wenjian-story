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
	var bounds = STORM_BOUNDS if z in Atlas.FIELDS or z == Atlas.TOWN else SEARCH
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
			if z != Atlas.TOWN and p.y >= 35. and p.y < 67. and absf(p.x) < 23.:
				for dir in [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]:
					var q = p + dir * .711
					if not Atlas.Country.grotto(z, q).is_equal_approx(q):
						grid.set_point_solid(id)
						break
	if z in Atlas.FIELDS or z == Atlas.TOWN:
		connect_to_camp(grid, Vector2i(0, 12) if z == Atlas.TOWN else Vector2i.ZERO)
	grids[z] = grid
	return grid


# A valid landing between trunks can be closest to a grid cell with no
# exit. Keep only the connected component containing the central camp.
# Diagonal moves already require both adjoining axial cells to be open.
# This flood fill runs when baking the map, never on a player's route.
static func connect_to_camp(grid: AStarGrid2D, origin := Vector2i.ZERO):
	var queue: Array[Vector2i] = [origin]
	var index = 0
	var sides = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
	grid.set_point_solid(origin)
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


static func mask(zone := Storm.ZONE) -> PackedInt32Array:
	var grid = build(zone)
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


static func cuts_wall(a: Vector2, b: Vector2, row: Array) -> bool:
	# Intersect the complete chord with each slab. Sampling the centre
	# line at intervals can miss a corner, particularly on a long street.
	var lo = .0
	var hi = 1.
	var delta = b - a
	var u = a - row[0]
	var v = b - row[0]
	var da = u.abs() - row[1]
	var db = v.abs() - row[1]
	var gap = -.0002 if minf(maxf(da.x, da.y), maxf(db.x, db.y)) < .062 else .06
	for axis in 2:
		var edge = row[1][axis] + gap
		if absf(delta[axis]) < .00001:
			if absf(u[axis]) > edge:
				return false
			continue
		var t0 = (-edge - u[axis]) / delta[axis]
		var t1 = (edge - u[axis]) / delta[axis]
		lo = maxf(lo, minf(t0, t1))
		hi = minf(hi, maxf(t0, t1))
		if hi < lo:
			return false
	return true


func is_open(z: int, start: Vector2, end: Vector2) -> bool:
	if z == Storm.ZONE:
		return free_passage(start, end)
	if z not in Atlas.P.AREAS or end.length() > Atlas.edge(z, end) + .001:
		return false
	if (
		z != Atlas.TOWN
		and Geometry2D.get_closest_point_to_segment(Vector2.ZERO, start, end).length_squared() < 68. * 68.
	):
		for row in Atlas.groves(z) + Atlas.Country.OUTER:
			if clips(start, end, row):
				return false
	var layout = Atlas.District.at(z)
	var parts = maxi(1, ceili(start.distance_to(end) / 6.))
	var prev = NONE
	for i in parts:
		var middle = start.lerp(end, (i + .5) / parts)
		var id = layout.key(middle)
		if id != prev:
			for row in layout.obstacles.get(id, []):
				if clips(start, end, row):
					return false
			for row in layout.boxes.get(id, []):
				if cuts_wall(start, end, row):
					return false
			prev = id
		if Atlas.P.shore(z, middle) < 18.:
			for j in range(1, 31):
				var p = start.lerp(end, (i + j / 30.) / parts)
				var gap = (
					0. if minf(start.distance_squared_to(p), end.distance_squared_to(p)) < .55 else .18
				)
				if p.distance_squared_to(Atlas.P.bank(z, p, gap)) > .000001:
					return false
		if z != Atlas.TOWN and absf(middle.x) < 25. and absf(middle.y - 51.) < 18.:
			for j in range(1, 78):
				var p = start.lerp(end, (i + j / 77.) / parts)
				if p.distance_squared_to(Atlas.Country.grotto(z, p)) > .000001:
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
	if (z not in Atlas.FIELDS and z != Atlas.TOWN) or not start.is_finite() or not end.is_finite():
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
