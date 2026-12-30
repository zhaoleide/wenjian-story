extends "controls.gd"


func chart():
	var g = app.game
	check(g.zone == 7 and g.wild.walking() and g.wild.target == 10, "route from the bridge into the woods")
	check(g.wild.plain.total() == 3 and g.wild.available(g, 18), "temple immediately available to visitors")
	key(KEY_Y)
	await refresh()
	check(app.mode == "explore", "local survey")
	var h = app.hud
	var s = h.survey
	var pins = []
	for zone in h.zones:
		if zone.id.begins_with("local"):
			var c = zone.rect.get_center()
			check(h.action_at(c) == zone.id, "no collision selecting " + zone.id)
			check(absf(c.x - (h.cx - 232)) < 332 and absf(c.y - (h.cy - 11)) < 268, "pin on the drawing")
			pins.append(c)
	check(pins.size() == 21, "21 selectable sites including caches")
	click("local17")
	await refresh()
	check(s.pick == 17 and not s.route.is_empty(), "read double digit pin")
	click("site14")
	await refresh()
	check(s.pick == 14 and s.length0 > 240, "route to eastern canyon")
	click("radius0")
	check(g.wild.radius == 0, "farming radius")
	key(KEY_TAB)
	await refresh()
	click("site19")
	await refresh()
	check(s.pick == 19 and s.route.is_empty(), "summit remains locked")
	key(KEY_ENTER)
	check(app.mode == "explore", "locked pin does not depart")
	click("page3")
	await refresh()
	click("species9")
	await refresh()
	check(s.pick == 18, "choose encounter from the field guide")
	key(KEY_F)
	await refresh()
	check(app.mode == "soar" and app.sky.route >= 0, "auto flight to selected site")
	check(
		app.sky.goal.distance_to(g.Atlas.world(7, g.wild.location(7, 18))) < .015,
		"fly to the temple and not the main stop"
	)
	key(KEY_ESCAPE)
	await refresh()
	check(app.mode == "play", "flight cancellation")
	key(KEY_Y)
	await refresh()
	click("local11")
	await refresh()
	check(not h.zones.any(func(z): return z.id == "recall"), "locked fast travel")
	click("overland")
	await refresh()
	for j in 180:
		if app.mode != "soar":
			break
		app.sky.advance(.1, app, Vector2.ZERO, 0.)
	check(app.mode == "play" and g.wild.camp == 11 and g.auto_hunt, "land and start combat")
	check(g.pos.distance_to(g.wild.location(7, 11)) < .5, "complete arrival")
	key(KEY_Y)
	await refresh()
	click("site2")
	await refresh()
	key(KEY_R)
	await refresh()
	check(app.mode == "play" and g.wild.camp == 2 and g.auto_hunt, "recall to cleared grounds")
	check(app.hero.position.distance_to(g.Atlas.world(7, g.pos)) < .15, "hero and camera move together")
	await landings(g)
	for index in [0, 1, 2]:
		check(app.land.regions.plain.posts[index].visible, "waystone lit")
	key(KEY_Y)
	await refresh()
	click("local9")
	await refresh()
	key(KEY_ENTER)
	check(app.mode == "play" and g.wild.target == 9 and g.wild.walking(), "keyboard walk")
	key(KEY_U)
	check(not g.wild.walking(), "interrupt via U")
	g.wild.steps[7] = 3
	app.start(false, 7, g.wild.location(7, 4))
	key(KEY_Y)
	await refresh()
	click("local4")
	await refresh()
	click("answer1")
	check(g.wild.claimed(7, 4) and app.mode == "play", "still able to complete the letter")
	key(KEY_ESCAPE)
	await refresh()
	click("home")
	await refresh()


func landings(g):
	var w = g.wild
	w.plain.cleared = 4095
	w.plain.wins[0] = 1
	w.plain.timer = .0
	w.waits[7] = .0
	for i in [19, 18, 20, 5, 6, 7, 8, 4, 3]:
		var centre = w.location(7, i)
		key(KEY_Y)
		await refresh()
		click("local%d" % i)
		await refresh()
		key(KEY_F)
		check(app.mode == "soar", "can take off for site %d" % i)
		var point = g.Atlas.local_point(7, app.sky.goal)
		var delta = point.distance_to(centre)
		check(g.Atlas.suitable(7, point), "clear landing zone %d" % i)
		if i == 19:
			check(delta > 9. and delta < 11.5, "land next to the armillary, outside its orbit")
		elif i == 3:
			check(
				point.y < centre.y - 13.85 and absf(point.x - centre.x) < 3., "land outside the cave roof"
			)
		elif i in [4, 5, 6, 7, 8]:
			check(delta > 1.53 and delta < (4. if i == 5 else 2.38), "avoid floating tokens at site %d" % i)
		for j in 260:
			if app.mode != "soar":
				break
			app.sky.advance(.1, app, Vector2.ZERO, 0.)
		check(app.mode == "play", "flight completes %d" % i)
		if i == 3:
			check(w.walking() and w.target == i, "follow path through cave mouth")
			g.advance(2.42)
		if i in [3, 5, 18, 19, 20]:
			check(w.camp == i and g.auto_hunt and g.foes.size() > 0, "combat on arrival %d" % i)
		elif i == 4:
			check(w.steps[7] == 1, "find lantern on foot")
		else:
			check(not w.available(g, i), "open coffer %d" % i)


func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	var main = app.game
	var opts = app.profile
	var original = main.snapshot()
	await refresh()
	key(KEY_6)
	await refresh()
	check(
		app.mode == "play" and app.game != main and not app.profile.allow, "6 starts an independent visit"
	)
	if app.game != main:
		await chart()
		check(
			app.mode == "home" and app.game == main and opts == app.profile and main.snapshot() == original,
			"real game preserved"
		)
		click("plain")
		check(app.game != main and app.game.zone == 7, "clickable title entry")
	print("STORMCHART ", failures.size(), " failures ", buttons, " buttons")
	await app.song.release_audio()
	app.queue_free()
	await process_frame
	await process_frame
	quit(int(not failures.is_empty()))
