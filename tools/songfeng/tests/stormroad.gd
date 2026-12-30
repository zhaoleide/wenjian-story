extends "practice.gd"
const Atlas = Trial.Atlas
const C = Atlas.Country
const CAMPS = [0, 1, 2, 9, 10, 11, 12, 13, 14, 15, 16, 17]


func routes():
	var g = veteran()
	g.start(false, 7)
	var w = g.wild
	var seen = []
	var size = Rect2()
	var span = 0.
	for site in [9, 10, 11, 12, 13, 14, 15, 16, 17, 2, 1, 0]:
		if not w.guide(g, site):
			check(false, "can depart for terrain camp %d" % site)
			return
		var at = w.route[-1]
		check(Atlas.suitable(7, at), "legal arrival %d" % site)
		size = size.expand(at)
		span += g.pos.distance_to(at)
		for prev in seen:
			check(prev.distance_to(at) > 38., "room for an encounter")
		seen.append(at)
		var west = g.pos.x < -96.
		var crossed = false
		for j in 900:
			var origin = g.pos
			g.advance(.084)
			g.events.clear()
			check(origin.distance_to(g.pos) < 1.2, "continuous travel")
			if west != (g.pos.x < -96.):
				crossed = true
			if absf(g.pos.x + 96.) < .36 and absf(g.pos.y) <= 174.:
				# Only a centreline crossing can be tested at constant x on a meandering river.
				if minf(absf(g.pos.y), absf(absf(g.pos.y) - 112.)) < 8.:
					check(minf(absf(g.pos.y), absf(absf(g.pos.y) - 112.)) < 3.3, "on the bridge deck")
			if not w.walking():
				break
		check(crossed or west == (at.x < -96.), "crosses the river")
		check(g.auto_hunt and w.camp == site and g.pos.distance_to(at) < .93, "auto arrival %d" % site)
		check(g.foes.size() >= 4 and g.nearest().pos.distance_to(at) < 20., "populated on arrival")
		check(g.tier() >= g.field_tier, "no negative levels")
		g.set_auto(false)
		g.advance(.05)
		check(w.camp == site, "walking into the clearing also works")
	print("Circuit ", roundi(span), " m in ", g.clock, " seconds")
	check(size.size.x > 351 and size.size.y > 264, "hunts use the full width and depth")
	check(not w.guide(g, 21), "invalid site rejected")
	g.start(false, 6)
	check(w.guide(g, 9) and w.route[-1] == Atlas.P.site(6, 9), "a local blossom hunt")
	check(w.route[-1] != C.site(7, 9) and not w.guide(g, 21), "no phantom storm site in the blossom valley")


func hunting():
	var g = veteran()
	g.start(false, 7)
	if not g.wild.guide(g, 9):
		check(false, "new hunts exist")
		return
	for site in CAMPS:
		var p = g.wild.location(7, site)
		g.start(false, 7, p + Vector2(2., 3.))
		check(g.wild.camp == site, "pilot lands at camp %d" % site)
		g.set_auto(true)
		var before = g.journal.wins[7]
		for j in 280:
			g.advance(.25)
			g.events.clear()
			check(g.pos.distance_to(p) < 20.6 and not g.wild.walking(), "hold selected ground %d" % site)
			if g.journal.wins[7] >= before + 2:
				break
		check(g.journal.wins[7] >= before + 2 and g.auto_hunt, "sustained respawns at %d" % site)
	var raw = g.snapshot()
	var copy = veteran()
	check(copy.restore(raw), "persist progression")
	if not g.wild.has_method("warp"):
		check(false, "local return points")
		return
	copy.start(false, 7)
	check(
		copy.wild.warp(copy, 11) and copy.pos.distance_to(copy.wild.location(7, 11)) < .1,
		"revisit a cleared camp"
	)
	check(not copy.wild.warp(copy, 3), "no warping to a cavern")
	raw.wild.erase("plain")
	var old = veteran()
	check(old.restore(raw), "1.5 import")
	old.start(false, 7)
	check(not old.wild.warp(old, 11), "walking required on first visit")
	old.start(false, 2)
	check(not old.wild.warp(old, 0), "no cross-world recall")


func detours():
	var g = veteran()
	g.start(false, 7)
	var w = g.wild
	# These roots have a small pocket of walkable ground among the trees.
	# The nearest cell might not have an exit to the main trail network.
	for p in [Vector2(-137.6255, -39.255), Vector2(160.8867, 178.2363), Vector2(162.6351, 181.6361)]:
		var start = Atlas.bound(7, p)
		var route = w.path.plan(7, start, Vector2.ZERO)
		check(not route.is_empty() and route[-1] == Vector2.ZERO, "leave an isolated grove %s" % p)
	var t = Time.get_ticks_usec()
	for a in [3, 6, 9, 11, 14, 16]:
		for b in [0, 3, 6, 7, 9, 11, 14, 17]:
			var start = w.location(7, a)
			var end = w.location(7, b)
			var line = w.path.plan(7, start, end)
			check(not line.is_empty() and line[-1] == end, "valid detour %d>%d" % [a, b])
			for point in line:
				while point.distance_to(start) > .001:
					start = start.move_toward(point, .19)
					check(
						start.distance_to(g.border(start)) < .01,
						"detour never cuts through a solid %d>%d" % [a, b]
					)
	print("48 routes with collision replay in ", (Time.get_ticks_usec() - t) / 1000., " ms")


func approach():
	# On the long opening trek, wolves must be visible from the road.
	# Crossing into the clearing should not replace the visible pack.
	var g = veteran()
	g.start(false, 7, Vector2(-82, 0))
	var w = g.wild
	var p = w.location(7, 10)
	check(w.guide(g, 10), "walk into the forest")
	for i in 170:
		g.advance(.08)
		if g.pos.distance_to(p) < 24.:
			break
	check(not g.auto_hunt and w.walking(), "complete approach on foot")
	if w.camp != 10 or g.foes.size() < 4:
		check(false, "residents visible before reaching their clearing")
		return
	var first = g.foes[0]
	var hp = g.hp
	for i in 65:
		g.advance(.08)
		if not w.walking():
			break
	check(g.auto_hunt and g.pos.distance_to(p) < .94, "begin fighting at the destination")
	check(g.foes.has(first) and hp == g.hp, "same pack with no free hits during navigation")
	check(g.events.filter(func(e): return e.kind == "arrival").size() == 1, "one arrival")


func _initialize():
	approach()
	detours()
	routes()
	hunting()
	print("STORMROAD ", failures.size(), " failures")
	quit(int(not failures.is_empty()))
