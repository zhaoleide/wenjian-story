extends "controls.gd"
const Atlas = preload("res://scripts/atlas.gd")


func follow(id: int):
	key(KEY_M)
	await refresh()
	click("route" + str(id))
	await refresh()
	click("engage")
	check(app.mode == "soar", "navigate " + str(id))
	var prev = app.hero.position
	var longest = .0
	for i in 445:
		app.simulate(.05)
		longest = maxf(longest, prev.distance_to(app.hero.position))
		prev = app.hero.position
		if app.mode != "soar":
			break
	check(longest < 2.3, "continuous motion")
	check(app.mode == "play" and app.game.zone == Atlas.DISTRICTS[id], "arrive " + str(id))
	check(app.hero.position.distance_to(Atlas.destination(id)) < .02, "precise landing " + str(id))
	await refresh()


func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	var g = app.game
	await refresh()
	click("map")
	await refresh()
	click("point3")
	key(KEY_ENTER)
	check(app.mode == "map" and app.next_port == 3, "locked destination")
	key(KEY_ESCAPE)
	await refresh()
	click("farm")
	for i in 375:
		app.simulate(.05)
		if g.ready():
			break
	key(KEY_K)
	await refresh()
	click("ascend")
	await refresh()
	click("map")
	await refresh()
	check(app.mode == "map" and app.next_port == 5, "auto-suggest stone")
	key(KEY_ESCAPE)
	var t = g.clock
	var origin = g.pos
	key(KEY_F)
	app.simulate(.37)
	check(app.mode == "soar" and app.ride.visible and not app.ride.cranes.visible, "manual sword")
	var before = app.hero.position
	for j in 17:
		app.simulate(.05, Vector2.RIGHT, false, 1.)
	check(app.hero.position.y > before.y + 5. and app.hero.position.x > before.x + 9., "move and climb")
	key(KEY_M)
	var held = app.hero.position
	app.simulate(.55)
	check(held == app.hero.position and t == g.clock, "chart pauses flight")
	key(KEY_M)
	key(KEY_ESCAPE)
	check(
		app.mode == "play" and g.pos == origin and g.auto_hunt and g.clock == t,
		"cancel restores original fight"
	)
	await follow(5)
	check(g.relics == 1 and not g.auto_hunt and g.foes.is_empty(), "land and discover")
	await follow(8)
	check(app.smith(), "near forge")
	click("visit")
	await refresh()
	click("relic1")
	await refresh()
	g.funds += 400
	var balance = g.funds
	click("make")
	check(g.funds == balance - g.price(1) and g.locker[1] == g.make_score(1), "craft at price")
	key(KEY_ESCAPE)
	await follow(1)
	key(KEY_U)
	for i in 30:
		app.simulate(.07)
	check(g.auto_hunt and g.sessions >= 1 and app.living.size() > 0, "auto hunt in valley")
	for k in app.living:
		var model = app.living[k]
		check(
			Atlas.local_point(1, model.global_position).distance_to(model.last) < .001, "enemy coordinates"
		)
	await follow(6)
	await follow(7)
	check(g.relics == 7 and g.auto_hunt, "all shrines")
	key(KEY_U)
	key(KEY_F)
	for i in 15:
		app.simulate(.047, Vector2.LEFT)
	var p0 = Atlas.xz(app.hero.position)
	key(KEY_F)
	for i in 52:
		app.simulate(.05)
		if app.mode == "play":
			break
	check(
		app.mode == "play" and Atlas.xz(app.hero.position).distance_to(p0) < .01, "land at a chosen point"
	)
	g.level = 18
	await follow(3)
	check(g.time_left > 80. and app.hero.position.y > 23., "floating arena")
	var remaining = g.time_left
	key(KEY_M)
	app.simulate(.5)
	key(KEY_ESCAPE)
	check(g.time_left == remaining, "dungeon freezes while reading chart")
	key(KEY_F)
	app.simulate(.71)
	key(KEY_ESCAPE)
	check(g.time_left == remaining, "flight cancellation cannot reset timer")
	await follow(0)
	key(KEY_ESCAPE)
	await refresh()
	click("home")
	check(app.hero.position.length() < .1, "home to court")
	print("NAVIGATION ", failures.size(), " failures, ", buttons, " clicks")
	await app.song.release_audio()
	app.queue_free()
	for j in 4:
		await process_frame
	quit(0 if failures.is_empty() else 1)
