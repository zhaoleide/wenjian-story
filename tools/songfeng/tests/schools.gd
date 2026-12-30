extends "controls.gd"


func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	var origin = app.game
	var born = origin.snapshot()
	await refresh()
	key(KEY_F4)
	await refresh()
	check(app.mode == "schools", "manual from title")
	if app.mode == "schools":
		click("learn1")
		check(origin.awakening.style == 0, "locked style remains off")
		key(KEY_ESCAPE)
		await refresh()
		key(KEY_1)
		await refresh()
		var g = app.game
		var a = g.awakening
		check(
			a.style == 1 and a.red(g) > 0 and a.builds.all(func(b): return not b.is_empty()),
			"visitor has alternatives"
		)
		click("schools")
		var t = g.clock
		await refresh()
		for i in [2, 3, 4, 1]:
			click("learn" + str(i))
			await refresh()
			check(a.style == i, "choose form " + str(i))
		click("tab1")
		await refresh()
		click("forge1")
		await refresh()
		check(a.red(g) == 2, "awaken ring")
		click("tab2")
		await refresh()
		click("clearorder")
		await refresh()
		for slot in [9, 10, 12, 13]:
			click("cast" + str(slot))
			await refresh()
		check(a.order == [9, 10, 12, 13], "skill priority")
		click("tab3")
		await refresh()
		click("store0")
		await refresh()
		click("store0")
		await refresh()
		click("wear2")
		await refresh()
		check(a.style == 3 and a.builds[0].order == [9, 10, 12, 13], "replace set and wear")
		click("field0")
		await refresh()
		click("boss1")
		await refresh()
		click("switching")
		await refresh()
		check(a.pair == [0, 1], "designate roles")
		check(g.clock == t, "pause while editing")
		key(KEY_F4)
		key(KEY_U)
		for j in 121:
			app.simulate(.05)
		await refresh()
		check(g.auto_hunt and a.style == 1, "field plan active")
		key(KEY_C)
		await refresh()
		click("tally")
		await refresh()
		check(app.ledger.damage > 0 and app.ledger.detail, "show DPS")
		click("prizes")
		await refresh()
		check(app.ledger.history, "show drops")
		click("summary")
		await refresh()
		key(KEY_C)
		key(KEY_ESCAPE)
		await refresh()
		click("home")
		await refresh()
		check(
			app.mode == "home" and app.game == origin and app.game.snapshot() == born,
			"no changes to archive"
		)
	print("SCHOOLS ", failures.size(), " failures ", buttons, " controls")
	await app.song.release_audio()
	app.queue_free()
	await process_frame
	await process_frame
	quit(int(not failures.is_empty()))
