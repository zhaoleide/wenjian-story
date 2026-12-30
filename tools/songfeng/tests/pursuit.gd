extends "controls.gd"
## A guaranteed slot on every third victory does not override the quality roll.
## Auto gear, reservations and session accounting use real combat receipts.
const Atlas = preload("res://scripts/atlas.gd")
const Trial = preload("res://scripts/trial.gd")


func suit(g):
	for i in 4:
		g.equip({"id": -1, "slot": i, "family": 5, "rank": 4, "rating": 370})
		if i != 3:
			g.equip({"id": -1, "slot": i, "family": 7, "rank": i, "rating": 266})
	g.hp = 536
	var snapshot0 = g.snapshot()
	check(not g.wear_set(7, 4) and snapshot0 == g.snapshot(), "no partial change for incomplete set")
	g.equip({"id": -1, "slot": 3, "family": 7, "rank": 4, "rating": 334})
	g.equip({"id": -1, "slot": 1, "family": 7, "rank": 3, "rating": 306})
	var health = float(g.hp) / g.max_health()
	check(g.wear_set(7, 4) and g.complete(7), "lock highest-scored full regional set")
	check(g.rarity == [0, 3, 2, 4] and g.pins.count(true) == 4, "mixed quality")
	check(g.hp == floori(health * g.max_health()), "adjust HP fraction once")
	for i in 4:
		g.equip({"id": -1, "slot": i, "family": 0, "rank": 1, "rating": 143})
	check(not g.wear_set(0, 2) and g.complete(7), "base school must match selected grade")
	check(g.wear_set(0, 1) and g.complete(0), "classic set")
	check(g.wear_set(-1, 0) and g.pins.count(true) == 0 and g.complete(5), "restore all auto")
	check(not g.wear_set(16, 1) and not g.wear_set(5, -2), "reject invalid set")


func focused(g):
	check(g.journal.track(6, 2), "select one item type")
	check(not g.journal.track(6, 4) and not g.journal.track(-1, 3), "invalid pursuit")
	var copy0 = g.snapshot()
	var h = Trial.new(101)
	check(
		h.restore(JSON.parse_string(JSON.stringify(copy0))) and h.journal.target(11) == 2,
		"persistent choice"
	)
	copy0.journal.wish = g.Treasures.SCHOOLS.size() * 4
	check(not h.restore(copy0) and h.journal.target(11) == 2, "invalid choice rejected atomically")
	for hard in [false, true]:
		g.journal.wins.fill(1)
		check(g.set_ordeal(hard), "difficulty")
		for z in Atlas.CAMPAIGN:
			var family = Atlas.LOOT[z]
			var book = g.journal.ordeals if hard else g.journal.wins
			for i in 4:
				g.journal.track(family, i)
				check(g.journal.target(z) == i and g.journal.target(4) == -1, "regional target")
				book[z] = 2
				if not g.start(false, z):
					check(false, "enter area")
					continue
				g.spawn(-1)
				g.hit(g.boss, 999., 0)
				check(
					g.pickups.back().slot == i and g.pickups.back().family == family,
					"pursued slot on third boss"
				)
				if z == 3:
					check(g.pickups.back().rank == 4, "same guaranteed quality")
	g.journal.track(3, 0)
	check(
		g.journal.target(14) == -1 and g.journal.target(9) == 0 and g.journal.target(8) == 0,
		"only shared regions"
	)
	g.journal.track(3, 0)
	check(g.journal.target(9) == -1, "toggle off")


func run():
	var pilot = Trial.new(411)
	pilot.level = 90
	pilot.realm = 4
	if pilot.has_method("wear_set") and pilot.journal.has_method("track"):
		suit(pilot)
		focused(pilot)
	else:
		check(false, "missing full set equipment or pursuit")
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	var g = app.game
	g.level = 92
	g.realm = 4
	app.start(true, 10)
	for i in 410:
		app.simulate(.05)
		if i % 50 == 0:
			await process_frame
	key(KEY_C)
	await refresh()
	if app.mode == "report" and "ledger" in app:
		var sheet = app.ledger
		check(sheet.kills == g.kills and sheet.kills > 8 and sheet.bosses > 0, "actual kill count")
		check(
			sheet.drops >= g.pieces() and sheet.drops > 0 and sheet.recent.size() <= 5,
			"drop book and bounded history"
		)
		check(sheet.drops == sheet.grades.reduce(func(a, b): return a + b, 0), "all grades accounted")
		check(
			sheet.seals >= 4 and sheet.dust >= 5 and sheet.xp > 0 and sheet.jade == g.funds, "combat gains"
		)
		var time = g.clock
		var elapsed = sheet.seconds
		app.simulate(1.23)
		check(g.clock == time and sheet.seconds == elapsed, "report suspends action and report clock")
		var src = g.snapshot()
		click("recount")
		check(
			app.ledger.kills == 0 and app.ledger.drops == 0 and g.snapshot() == src,
			"reset only session counters"
		)
		await refresh()
		click("library")
		await refresh()
		click("school7")
		await refresh()
		click("relic16")
		await refresh()
		click("track")
		check(g.journal.target(12) == 3, "target jade via catalogue")
		await refresh()
		click("outfit")
		await refresh()
		click("suit")
		check(g.snapshot().gear == src.gear, "preview refuses missing parts")
		for i in 4:
			g.equip({"id": -1, "slot": i, "family": 7, "rank": i, "rating": 239})
		await refresh()
		click("suit")
		check(g.complete(7) and app.wardrobe.styles == g.families, "one-click equip")
		await refresh()
		click("outfit")
		await refresh()
		click("unpin")
		check(g.pins.count(true) == 0, "all automatic")
		key(KEY_ESCAPE)
		check(app.mode == "play", "resume after report")
		await refresh()
		click("report")
		check(app.mode == "report", "on-screen entry")
		key(KEY_C)
		check(app.mode == "play", "C returns")
	else:
		check(false, "C opens a report in combat")
	await app.song.release_audio()
	app.queue_free()
	for i in 4:
		await process_frame
	print("PURSUIT ", failures.size(), " failures, ", buttons, " clicks")
	quit(0 if failures.is_empty() else 1)
