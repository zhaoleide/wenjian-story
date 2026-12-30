extends "practice.gd"
## Verify the playable outline, the airspace and the shared coordinate system.
const A = Trial.Atlas
const Pilot = preload("res://scripts/soar.gd")
const Chart = preload("res://scripts/travel_ui.gd")
const SITES = [1, 2, 4, 5, 6, 7, 8, 9]


func bounds():
	var g = veteran()
	var atlas = Chart.new()
	for z in SITES:
		g.start(false, z)
		var span = Rect2()
		var area = .0
		for j in 720:
			var dir = Vector2.from_angle(TAU * j / 720.)
			var p = g.border(dir * 900.)
			span = span.expand(p)
			area += PI * p.length_squared() / 720.
			var world = A.world(z, p * .99995)
			check(A.seek(A.xz(world)) == z, "island cut by neighbouring region " + str(z))
			check(
				A.xz(world).clamp(Pilot.SOUTH, Pilot.NORTH).distance_to(A.xz(world)) < .01,
				"inside sky " + str(z)
			)
			check(g.border(p).distance_to(p) < .01, "stable edge " + str(z))
			check(Rect2(11, 11, 798, 639).has_point(atlas.project(world)), "world chart " + str(z))
		check(span.size.distance_to(Vector2(500, 400)) < .02, "playable dimensions " + str(z))
		check(area > 181000 and area < 200001, "broad corners " + str(z))
		print("Span ", A.name_of(z), " ", span.size, " area ", roundi(area))
	for port in A.ROUTES.size():
		check(A.seek(A.xz(A.destination(port))) == A.DISTRICTS[port], "isolated landing " + str(port))
	for i in A.ORIGINS.size():
		var here = atlas.project(A.ORIGINS[i])
		for j in i:
			var distance0 = (atlas.project(A.ORIGINS[j]) - here).abs()
			check(distance0.x > 129. or distance0.y > 81., "pins do not overlap %d %d" % [i, j])


func crossings():
	var g = veteran()
	for z in SITES:
		if z == 7:
			continue
		g.start(false, z)
		for p in [Vector2(238, 0), Vector2(0, -188), Vector2(-237, 0), Vector2(1, 188)]:
			var q = A.bound(z, p)
			check(q.distance_to(p) < 8., "walk out to shore " + str(z))
			if q.distance_to(p) > 8.:
				continue
			var line = g.wild.path.plan(z, A.stop(z), q)
			check(not line.is_empty() and line[-1].distance_to(q) < .01, "route to edge " + str([z, p]))
			var at = A.stop(z)
			for next in line:
				for j in ceili(at.distance_to(next) / .21):
					at = at.move_toward(next, .21)
					check(A.bound(z, at).distance_to(at) < .015, "continuous walk " + str([z, p]))
		var pilot = Pilot.new()
		for p in [Vector2(224, 101), Vector2(-221, -104), Vector2(56, 171)]:
			var n = 0
			while not A.suitable(z, p) and n < 21:
				n += 1
				p = p.move_toward(Vector2.ZERO, 1.3)
			pilot.at = A.world(z, p, 40.)
			pilot.descend(g)
			check(pilot.landing == z, "far landing " + str(z))


func _initialize():
	bounds()
	crossings()
	print("GEOGRAPHY ", failures.size(), " failures")
	quit(int(not failures.is_empty()))
