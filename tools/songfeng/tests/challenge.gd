extends "controls.gd"


## A first encounter gives a close view of the next robe before the timer starts.
func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	var prior = app.game.snapshot()
	await refresh()
	click("mirrors")
	await refresh()
	var gate = app.get("introduction")
	check(gate and gate.active(), "debut")
	if not gate:
		app.queue_free()
		quit(1)
		return
	var g = app.game
	check(not app.people.visible, "private duel")
	var start = g.time_left
	var elapsed = app.ledger.seconds
	var c = app.camera.global_transform
	for i in 17:
		app.simulate(.061)
	check(
		g.clock == 0 and g.time_left == start and elapsed == app.ledger.seconds,
		"inspection leaves timers alone"
	)
	check(not c.is_equal_approx(app.camera.global_transform), "tracking shot")
	click("skip")
	await refresh()
	check(app.blades.visible and not gate.active() and g.clock > 0., "click skip")
	check(app.camera.desired > 9., "camera reset")
	var b = g.boss
	g.hit(b, 100000., 0)
	app.simulate(.04)
	for i in 28:
		app.simulate(.057)
	g.hit(b, 100000., 0)
	await refresh()
	click("claim")
	await refresh()
	check(app.mode == "gear" and app.hud.book.page == "realm" and g.ready(), "victory points to promotion")
	key(KEY_ENTER)
	await refresh()
	for i in 50:
		app.simulate(.062)
	await refresh()
	key(KEY_ENTER)
	await refresh()
	check(g.duel.index == 1 and not g.auto_hunt and gate.active(), "manual challenge")
	key(KEY_SPACE)
	await refresh()
	check(not gate.active() and g.mode != 4 and g.cooldowns[4] <= .0, "skip never consumes a dodge")
	app.challenge(1, false)
	for i in 65:
		app.simulate(.057)
	check(not gate.active() and g.clock > .0 and g.clock < 2., "return to play")
	app.challenge(1, true)
	key(KEY_K)
	await refresh()
	check(app.mode == "gear" and not gate.active(), "menu interrupts preview")
	key(KEY_ESCAPE)
	app.home()
	await refresh()
	check(not gate.active() and app.game.snapshot() == prior, "clean return")
	print("CHALLENGE ", failures.size(), " failures")
	await app.song.release_audio()
	app.queue_free()
	for i in 3:
		await process_frame
	quit(0 if failures.is_empty() else 1)
