extends "practice.gd"
const Atlas = preload("res://scripts/atlas.gd")
const Country = Atlas.Country


func walking():
	var pairs = 0
	for z in Atlas.FIELDS:
		var g = veteran()
		g.start(false, z)
		var points = [Atlas.stop(z), Atlas.SECRETS[z]]
		for i in 8:
			points.append(Country.site(z, i))
		for start in points:
			for end in points:
				if start == end:
					continue
				var p = start
				var route = g.wild.path.plan(z, p, end)
				check(
					route.size() > 0 and route[-1].distance_to(end) < .03,
					"find route " + str([z, start, end])
				)
				for goal in route:
					while p.distance_to(goal) > .001:
						var q = p.move_toward(goal, .177)
						check(g.border(q).distance_to(q) < .045, "inside corridor " + str(z))
						p = q
				pairs += 1
	print("Paths ", pairs)


func scenarios():
	var g = veteran()
	g.start(true, 1)
	check(g.wild.guide(g, 3), "set vault course")
	g.advance(1.1)
	check(g.wild.walking() and not g.auto_hunt, "guidance takes over")
	g.advance(.1, Vector2.RIGHT)
	check(not g.wild.walking(), "manual takeover")
	g.wild.guide(g, 6)
	g.press(9)
	check(not g.wild.walking(), "cast takes over")
	g.wild.guide(g, 7)
	g.set_auto(true)
	check(g.auto_hunt and g.wild.target == 0, "auto turns back toward the camp when outside radius")
	g.advance(5.)
	check(g.auto_hunt and not g.wild.walking(), "auto takes over")
	g.wild.guide(g, 7)
	g.set_auto(true)
	check(g.auto_hunt and not g.wild.walking(), "resume directly within radius")
	g.start(false, 4)
	check(not g.wild.guide(g, 1), "no side routes in town")
	g.start(false, 1)
	check(not g.wild.guide(g, -1) and not g.wild.guide(g, 18), "bounds")
	for row in [[2, 6], [1, 7], [7, 1], [8, 2], [9, 0], [5, 3]]:
		g.start(false, row[0])
		g.events.clear()
		var dest = Country.site(g.zone, row[1])
		check(g.wild.guide(g, row[1]), "depart for " + str(row))
		for i in 400:
			var old = g.pos
			g.advance(.061)
			check(old.distance_to(g.pos) < 1.26, "no blink")
			if not g.wild.walking():
				break
		check(
			not g.wild.walking() and g.pos.distance_to(dest) < 2.5,
			"arrives on foot " + str(row) + " at " + str(g.pos)
		)
		if row[1] in [0, 1, 2, 3]:
			check(g.wild.camp == row[1] and g.auto_hunt, "start appropriate encounter")
		else:
			check(g.wild.claimed(g.zone, row[1]) and not g.auto_hunt, "one-time treasure")
			var prior = g.wild.snapshot()
			g.advance(.21)
			check(not g.wild.guide(g, row[1]) and g.wild.snapshot().finds == prior.finds, "no double chest")


func _initialize():
	var g = veteran()
	if "wild" in g:
		walking()
		scenarios()
	else:
		check(false, "missing exploration")
	print("TRAILS ", failures.size(), " failures")
	quit(int(not failures.is_empty()))
