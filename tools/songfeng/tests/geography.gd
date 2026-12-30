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


func sandstone():
	# Coming to rest between two adjacent stone spires must leave an
	# immediate way back out, whichever side we approached from.
	var g = veteran()
	g.start(false, 9)
	var w = g.wild
	var layout = A.District.at(9)
	for s in [-1., 1.]:
		for j in 3:
			var rock = Vector2(s * (13. + j * 7.6), -70. + j * 5.121)
			var spacing = Vector2(s * 7.6, 5.121)
			for side in [-1., 1.]:
				var normal0 = spacing.orthogonal().normalized() * side
				var contact = rock + spacing * .5
				g.pos = g.border(contact + normal0 * .32)
				var label = str([s, j, side])
				check(layout.free_ground(g.pos, -.00015), "both spires clear " + label)
				check((g.pos - contact).dot(normal0) >= .32, "same side of spires " + label)
				var ok = w.guide(g, 14)
				check(ok, "leave the cleft " + label)
				if ok:
					for frame in 2150:
						w.move(g, .04)
						if not w.walking():
							break
					check(
						w.camp == 14 and not w.walking() and g.pos.distance_to(w.location(9, 14)) < .15,
						"reach the fort " + label
					)
					g.foes.clear()
					g.events.clear()


func crossings_in_townships():
	var g = veteran()
	for z in [2, 6]:
		var at = Vector2(.73, -39.806) if z == 2 else Vector2(0, -46)
		check(A.P.shore(z, at) < .1, "water beneath the original " + ("barge" if z == 2 else "arch"))
		check(not A.suitable(z, at + Vector2.DOWN * 6.), "no landing in pool " + str(z))
		g.start(false, z)
		var u = Vector2.from_angle(.147)
		var a = at - u * 22.
		var b = at + u * 22.
		var line = g.wild.path.plan(z, a, b)
		check(not line.is_empty() and line[-1].distance_to(b) < .01, "path around water " + str(z))
		if z == 2:
			check(line.size() > 1, "detour around barge")
			continue
		check(line.size() == 1, "uninterrupted path across moon bridge")
		var before = A.level(z, a)
		var pt = a
		for j in 221:
			pt = g.border(a.lerp(b, j / 220.))
			var h = A.level(z, pt)
			check(pt.distance_to(a.lerp(b, j / 220.)) < .015, "on moon bridge")
			check(absf(h - before) < .159, "smooth deck rise")
			before = h
		check(A.level(z, at) > A.level(z, a) + 4., "stand atop the arch")


func marked_roads():
	var g = veteran()
	for z in A.P.WILD:
		var roads = A.District.at(z).roads
		check(roads.size() >= 10, "connected district roads " + str(z))
		for road in roads:
			for i in range(1, road.size()):
				var a = road[i - 1]
				var b = road[i]
				check(
					g.wild.path.is_open(z, a, b),
					"walk the painted road in %s from %s to %s" % [A.name_of(z), a, b]
				)


func _initialize():
	marked_roads()
	crossings_in_townships()
	sandstone()
	bounds()
	crossings()
	print("GEOGRAPHY ", failures.size(), " failures")
	quit(int(not failures.is_empty()))
