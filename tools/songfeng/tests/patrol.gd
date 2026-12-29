extends "controls.gd"
## Compose real routes, settle before the jump and protect ordinary single-map AFK.
const Trial = preload("res://scripts/trial.gd")
const Atlas = preload("res://scripts/atlas.gd")


func pilot():
	var g = Trial.new(90)
	g.realm = 4
	g.level = 85
	g.journal.wins.fill(1)
	for i in 4:
		g.equip({"slot": i, "rank": 3, "id": -1, "family": 3, "rating": 292, "mark": 17})
	return g


func routes(g):
	var p = g.patrol
	for bad in [[], [1], [1, 1], [1, 0], [1, 4], [1, -2], [1, 15], [1, 3.5], [1, "x"]]:
		check(not p.launch(g, bad, 1), "invalid departure rejected " + str(bad))
	check(not p.launch(g, [2, 5], 2), "invalid quota")
	g.journal.wins[5] = 0
	check(not p.launch(g, [2, 5], 1), "only unlocked and cleared")
	g.journal.wins[5] = 1
	g.realm = 3
	check(not p.launch(g, [2, 5], 1), "requires last promotion")
	g.realm = 4
	var route = [1, 12, 5, 10]
	check(p.launch(g, route, 3) and p.active() and p.current() == 1, "validated route in user order")
	route.clear()
	var saved = JSON.parse_string(JSON.stringify(g.snapshot()))
	var r = Trial.new(11)
	check(r.restore(saved) and r.patrol.route == [1, 12, 5, 10] and r.patrol.quota == 3, "preset persists")
	check(not r.patrol.active(), "no automatic launch after restart")
	for broken in [
		{}, {"route": [2, 2], "quota": 1}, {"route": [4, 1], "quota": 1}, {"route": [1, 3], "quota": -1}, 0
	]:
		saved.patrol = broken
		check(not r.restore(saved) and r.patrol.route.size() == 4, "bad route is atomic")
	saved.erase("patrol")
	check(r.restore(saved) and r.patrol.route.is_empty(), "old save with no route")
	check(not g.start(true, 5, Vector2.INF, true), "prevent bypassing the first stop")
	check(g.start(true, 1, Vector2.INF, true) and g.tier() >= g.level, "low land at current level")
	for n in 3:
		g.spawn(-1)
		g.hit(g.boss, 2000., 0)
		check(g.pickups.back().rating > 255 and g.pickups.back().family == 1, "useful local loot")
		check(p.done == n + 1 and p.leaving() == (n == 2), "correct stop length")
		g.advance(2.4)
		check(
			g.pickups.is_empty() if p.leaving() else not g.pickups.any(func(item): return item.trophy),
			"reward before leaving"
		)
	check(p.ready() and p.advance() == 12 and p.done == 0, "proceed to dungeon")
	g.start(true, 12, Vector2.INF, true)
	var count0 = g.journal.wins[12]
	g.time_left = .001
	g.advance(2.5)
	check(
		p.ready() and p.advance() == 5 and g.journal.wins[12] == count0, "timeout moves on without credit"
	)
	g.start(true, 5, Vector2.INF, true)
	g.focus(g.foes[0], true)
	check(not p.active() and not g.auto_hunt, "manual chase interrupts patrol")
	# Taking control should not lower the rewards of an already-scaled wave.
	g.spawn(-1)
	g.hit(g.boss, 2000., 0)
	check(g.pickups.back().rating > 255, "manual finish still pays for a scaled fight")
	g.advance(2.5)
	check(g.tier() <= Atlas.CEILING[5], "next wave back at regional difficulty")
	g.start(true, 1)
	g.spawn(-1)
	g.hit(g.boss, 2000., 0)
	check(
		g.tier() <= Atlas.CEILING[1] and g.pickups.back().rating < 96 and not p.active(),
		"ordinary AFK unaffected"
	)


func exercise_buttons(g):
	app.start(false)
	key(KEY_M)
	await refresh()
	click("patrol")
	await refresh()
	key(KEY_ENTER)
	check(app.mode == "map" and not g.patrol.active(), "early preview cannot start")
	key(KEY_ESCAPE)
	key(KEY_ESCAPE)
	g.level = 85
	g.realm = 4
	g.journal.wins.fill(1)
	key(KEY_M)
	key(KEY_R)
	await refresh()
	click("fields")
	await refresh()
	check(app.hud.travel.editor.draft.size() == 7, "all seven hunting grounds")
	click("vaults")
	await refresh()
	check(app.hud.travel.editor.draft.size() == 6, "all six dungeons")
	click("empty")
	await refresh()
	for z in [5, 10, 1]:
		click("stop" + str(z))
		await refresh()
	click("stop1")
	await refresh()
	click("limit1")
	await refresh()
	click("depart")
	check(
		app.mode == "play" and g.auto_hunt and g.zone == 5 and g.patrol.route == [5, 10], "actual departure"
	)
	for z in [10, 5]:
		g.spawn(-1)
		g.hit(g.boss, 2000., 0)
		app.simulate(.071)
		key(KEY_C)
		var time0 = g.patrol.delay
		app.simulate(4.)
		check(g.patrol.delay == time0 and g.zone != z, "report cannot skip a stop")
		key(KEY_C)
		for frame in 25:
			app.simulate(.1)
			if frame % 10 == 0:
				await process_frame
		check(app.mode == "play" and g.zone == z and g.auto_hunt, "real transition to " + str(z))
		check(app.hero.position.distance_to(Atlas.destination(Atlas.port(z))) < 3.5, "physical arrival")
	var ids = {}
	for event in app.ledger.recent:
		ids[event.id] = true
	check(g.patrol.laps == 1 and app.ledger.bosses == 2 and app.ledger.drops >= 2, "cycle and both bosses")
	check(
		app.ledger.drops <= app.ledger.kills and ids.size() == app.ledger.recent.size(),
		"no duplicate including incidental kills"
	)
	key(KEY_M)
	key(KEY_R)
	await refresh()
	click("empty")
	key(KEY_ESCAPE)
	key(KEY_ESCAPE)
	check(g.patrol.active() and g.patrol.route == [5, 10], "cancel editing a live plan")
	key(KEY_U)
	check(not g.auto_hunt and not g.patrol.active(), "U ends patrol")
	key(KEY_U)
	check(g.auto_hunt and not g.patrol.active(), "ordinary U never changes maps")
	key(KEY_M)
	key(KEY_R)
	key(KEY_ENTER)
	check(g.patrol.active(), "resume chosen loop")
	app.simulate(.08, Vector2.RIGHT)
	check(not g.patrol.active() and not g.auto_hunt, "movement ends patrol")
	key(KEY_M)
	app.tap("ordeal")
	key(KEY_R)
	key(KEY_ENTER)
	check(g.patrol.active() and g.journal.ordeal, "active difficulty selected on departure")
	app.home()
	check(not g.patrol.active(), "no active route on title")


func circuit(hard: bool):
	var g = pilot()
	var p = g.patrol
	var places = Atlas.FIELDS + Atlas.DUNGEONS
	check(g.set_ordeal(hard) and p.launch(g, places, 1), "tour can start")
	var duration = 0
	for z in places:
		check(g.start(true, z, Vector2.INF, true), "arrive in correct order")
		var seconds = 0
		var found = 0
		var acquired = 0
		while not p.ready() and seconds < 200:
			g.advance(1.)
			for e in g.events:
				if e.kind == "drop":
					found += 1
				elif e.kind == "gear":
					acquired += 1
			g.events.clear()
			seconds += 1
		check(p.ready(), "patrol must not stick in " + Atlas.name_of(z))
		check(
			found == acquired and g.pickups.is_empty(), "no dropped items left behind " + Atlas.name_of(z)
		)
		check(p.done == 1, "victory within time " + Atlas.name_of(z))
		duration += seconds
		p.advance()
	check(p.laps == 1 and p.current() == places[0], "back to first stop")
	print("13 sites • ", duration, "s • hard=", hard, " • ", g.kills, " defeated • ", g.pieces(), " items")


func run():
	var g = pilot()
	if "patrol" in g:
		routes(g)
		circuit(false)
		circuit(true)
		app = load("res://scene/Songfeng.tscn").instantiate()
		app.rehearsal = true
		root.add_child(app)
		app.set_process(false)
		await exercise_buttons(app.game)
		await app.song.release_audio()
		app.queue_free()
		for i in 3:
			await process_frame
	else:
		check(false, "missing multi-area patrol and route editor")
	print("PATROL ", failures.size(), " failures, ", buttons, " clicks")
	quit(0 if failures.is_empty() else 1)
