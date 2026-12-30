extends "controls.gd"


func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	var player = app.game
	var original = player.snapshot()
	var record = app.ledger
	await refresh()
	click("scenic")
	await refresh()
	check(app.mode == "play" and app.game != player, "independent guided visit")
	var seen = {}
	if app.game != player:
		var g = app.game
		check(app.Trial.new().restore(g.snapshot()) and not app.profile.allow, "valid but temporary")
		check(g.zone == 6, "spring")
		for i in 15:
			seen[g.zone] = 1
			check(app.mode == "play" and app.Atlas.can_enter(g.zone, g), "enter every location")
			check(g.zone == 4 or g.foes.size() > 0, "combat available")
			if i % 2 == 0:
				click("nextview")
			else:
				key(KEY_RIGHT)
			await refresh()
		check(seen.size() == 15 and g.zone == 6, "complete tour wraps")
		key(KEY_LEFT)
		check(g.zone == 14, "reverse to the gate")
		key(KEY_U)
		for j in 31:
			app.simulate(.047)
		await refresh()
		click("prevview")
		check(g.zone == 13 and g.auto_hunt, "return without cancelling auto")
		key(KEY_ESCAPE)
		await refresh()
		click("home")
		await refresh()
		check(
			(
				app.game == player
				and app.ledger == record
				and original == player.snapshot()
				and not app.campaign
			),
			"restore character"
		)
		key(KEY_3)
		await refresh()
		check(app.game != player and app.game != g and app.game.zone == 6, "fresh tour")
		app.home()
		key(KEY_1)
		key(KEY_RIGHT)
		check(app.game.zone == 12 and app.game.level == 48, "early trial unchanged")
		app.home()
	print("SCENIC ", failures.size(), " failures ", seen.size(), " visits ", buttons, " buttons")
	await app.song.release_audio()
	app.queue_free()
	for i in 3:
		await process_frame
	quit(int(not failures.is_empty()))
