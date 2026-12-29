extends "controls.gd"
const Atlas = preload("res://scripts/atlas.gd")


func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	var g = app.game
	app.start(true)
	await refresh()
	key(KEY_M)
	await refresh()
	for route in Atlas.ROUTES.size():
		click("route" + str(route))
		check(app.next_port == route, "all chart destinations are selectable")
		if not Atlas.open(route, g):
			key(KEY_ENTER)
			check(app.mode == "map", "a locked route may be inspected but not entered")
	key(KEY_ESCAPE)
	g.realm = 4
	g.level = 99
	for zone in Atlas.CAMPAIGN:
		var port = Atlas.port(zone)
		key(KEY_M)
		await refresh()
		click("point" + str(port))
		await refresh()
		check(app.next_port == port and Atlas.open(port, g), "travel to " + Atlas.name_of(zone))
		click("engage")
		var prev = app.hero.position
		var longest = 0.
		for k in 610:
			app.simulate(.05)
			longest = maxf(longest, prev.distance_to(app.hero.position))
			prev = app.hero.position
			if app.mode != "soar":
				break
		check(longest < 2.3, "continuous motion")
		check(app.mode == "play" and g.zone == zone and g.auto_hunt, "arrive and hunt")
		check(app.hero.position.distance_to(Atlas.destination(port)) < .02, "precise landing " + str(zone))
		g.journal.victory(zone, 220 if g.dungeon() else 0)
		await refresh()
		if app.mode != "play":
			break
	if g.journal.cleared():
		key(KEY_M)
		await refresh()
		click("route" + str(Atlas.port(9)))
		click("ordeal")
		await refresh()
		click("engage")
		key(KEY_ESCAPE)
		check(g.zone == 14 and not g.journal.ordeal, "cancelling a flight preserves normal difficulty")
		key(KEY_M)
		await refresh()
		click("route" + str(Atlas.port(9)))
		click("ordeal")
		await refresh()
		click("warp")
		check(app.mode == "play" and g.zone == 9 and g.journal.ordeal, "warp into a fresh ordeal")
		check(g.pos.distance_to(Atlas.stop(9)) < .02, "warp to discovered landing")
		await refresh()
		key(KEY_M)
		await refresh()
		click("route" + str(Atlas.port(9)))
		click("ordeal")
		await refresh()
		click("warp")
		check(not g.journal.ordeal and g.zone == 9, "switch back to normal in the same area")
	print("EXPEDITION ", failures.size(), " failures, ", buttons, " clicks")
	await app.song.release_audio()
	app.queue_free()
	for j in 4:
		await process_frame
	quit(0 if failures.is_empty() else 1)
