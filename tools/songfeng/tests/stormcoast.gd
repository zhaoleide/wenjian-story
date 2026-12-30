extends "practice.gd"
## Run against the actual player constraints and free-flight landing logic. Shrinking
## only the collider, or only the playable sky, must never pass for a large island.
const Atlas = Trial.Atlas
const Soar = preload("res://scripts/soar.gd")


func bounds():
	var g = veteran()
	g.start(false, 7)
	var span = Rect2()
	var area = .0
	for i in 1440:
		var dir = Vector2.UP.rotated(TAU * i / 1440.)
		var p = g.border(dir * 500.)
		span = span.expand(p)
		area += PI * p.length_squared() / 1440.
		check(Atlas.seek(Atlas.xz(Atlas.world(7, p * .9999))) == 7, "no other island cuts into the plain")
		check(g.border(p).distance_to(p) < .01, "stable coastal collisions")
	print("Storm coast ", span, "  ", roundi(area), " square metres")
	check(span.position.distance_to(Vector2(-250, -200)) < .01, "west and north are reachable")
	check(span.end.distance_to(Vector2(250, 200)) < .01, "east and south are reachable")
	check(area > 181000. and area <= 200000., "full province, including four broad corners")
	var flight = Soar.new()
	for p in [
		Vector2(-241, 5),
		Vector2(244, 11),
		Vector2(6, 191),
		Vector2(-10, -192),
		Vector2(211, 158),
		Vector2(-213, -151)
	]:
		var world = Atlas.world(7, p)
		check(g.border(p).is_equal_approx(p), "outer route on foot %s" % p)
		check(
			Atlas.xz(world).clamp(Soar.SOUTH, Soar.NORTH).is_equal_approx(Atlas.xz(world)),
			"inside free flight %s" % p
		)
		flight.at = world + Vector3.UP * 32.
		flight.descend(g)
		check(flight.landing == 7 and flight.goal.distance_to(world) < .02, "free landing %s" % p)
	for i in Atlas.ROUTES.size():
		check(
			Atlas.seek(Atlas.xz(Atlas.destination(i))) == Atlas.DISTRICTS[i],
			"every original route remains on its island"
		)
	check(
		Atlas.level(7, Vector2(176, -152)) > 28. + Atlas.level(7, Vector2.ZERO),
		"summit towers over the landing"
	)


func crossings():
	var g = veteran()
	g.start(false, 7)
	for z in [-112., 0., 112.]:
		for x in range(-114, -77):
			var q = Vector2(x, z)
			check(g.border(q).distance_to(q) < .02 and Atlas.suitable(7, q), "traversable deck %s" % z)
			check(absf(Atlas.level(7, q + Vector2.RIGHT) - Atlas.level(7, q)) < .39, "gradual approach")
	var p = Vector2(-85, 56)
	check(not Atlas.suitable(7, p) and g.border(p).distance_to(p) > 4., "river diverts walkers and pilots")
	var line = g.wild.path.plan(7, Vector2(-177, 56), Vector2(128, 56))
	check(
		line.size() >= 2 and line[-1] == Vector2(128, 56), "river detour remains routable all the way east"
	)


func clearances():
	for y in range(-198, 199, 2):
		for x in range(-250, 251, 2):
			var p = Vector2(x, y)
			var pos = Atlas.bound(7, p)
			if pos.distance_to(Atlas.bound(7, pos)) > .01:
				check(false, "single stable push away from cliffs, walls and riverbanks")
				return
	var paths = veteran().wild.path
	for trip in [
		[Vector2(0, 51), Vector2(121, 21)],
		[Vector2(-220, -47), Vector2(225, 63)],
		[Vector2(192, -26), Vector2(-48, -37)]
	]:
		var p = trip[0]
		var line = paths.plan(7, p, trip[1])
		check(not line.is_empty(), "path near old obstacles")
		for end in line:
			while p.distance_to(end) > .001:
				p = p.move_toward(end, .171)
				check(p.distance_to(Atlas.bound(7, p)) < .001, "route does not graze a trunk")


func _initialize():
	clearances()
	bounds()
	crossings()
	print("STORMCOAST ", failures.size(), " failures")
	quit(int(not failures.is_empty()))
