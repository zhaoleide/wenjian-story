extends "controls.gd"


## Starting on either map is safe even with an active save and replacements.
func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	var origin = app.game
	var save = app.profile
	var archive = app.archives
	var base = "user://prelude-%s-%s-" % [OS.get_process_id(), Time.get_ticks_usec()]
	save.allow = true
	save.paths(base)
	archive.base = base
	archive.current = 2
	var score = app.ledger
	score.kills = 29
	origin.level = 5
	origin.funds = 603
	origin.fashion.wear(origin, 0, [1, 2, 0, 3])
	save.options.night = true
	save.options.hitstop = 0
	save.options.quality = 0
	save.options.shake = false
	save.write(origin)
	origin.funds += 12
	save.write(origin)
	var state = origin.snapshot()
	var opts = save.options.duplicate()
	var copy = FileAccess.get_file_as_string(save.file)
	var backup = FileAccess.get_file_as_string(save.previous)
	await refresh()
	click("stormfield")
	await refresh()
	check(app.mode == "play" and app.game.zone == 7, "title shortcut")
	if app.game != origin:
		var g = app.game
		check(
			app.Trial.new().restore(g.snapshot()), "trial character meets normal equipment and outfit rules"
		)
		check(
			app.profile != save and not app.profile.allow and app.profile.options == opts,
			"isolated preferences"
		)
		check(app.hud.g == g and app.ledger != score, "isolated stats")
		check(not g.auto_hunt and g.fashion.current == 3, "manual start with matching costume")
		for i in range(9, 14):
			check(g.unlocked(i), "skill " + str(i))
		key(KEY_4)
		key(KEY_5)
		for i in 105:
			app.simulate(1. / 60.)
		check(
			g.hit_count > 1 and g.cooldowns[9] > .0 and g.cooldowns[10] > .0, "use first combo immediately"
		)
		key(KEY_RIGHT)
		await refresh()
		check(g.zone == 12 and g.vault.stage == 0, "instant dungeon")
		key(KEY_U)
		for i in 241:
			app.simulate(.033)
		check(g.auto_hunt and g.hit_count > 5, "auto demo works")
		key(KEY_ESCAPE)
		await refresh()
		click("night")
		click("hitstop")
		check(save.options == opts and app.profile.options != opts, "demo preferences only")
		await refresh()
		click("back")
		await refresh()
		click("stormfield")
		await refresh()
		check(g.zone == 7 and g.auto_hunt, "keep auto when changing scene")
		key(KEY_ESCAPE)
		await refresh()
		click("home")
		await refresh()
		check(app.mode == "home" and app.game == origin and app.hud.g == origin, "back to original game")
		check(app.profile == save and app.ledger == score and score.kills == 29, "back to original report")
		check(origin.snapshot() == state and app.profile.options == opts, "no state or preference leak")
		key(KEY_2)
		await refresh()
		check(
			app.mode == "play" and app.game.zone == 12 and app.game != g, "direct dungeon with fresh preset"
		)
		key(KEY_LEFT)
		check(app.game.zone == 7, "keyboard field")
		app.home()
		await refresh()
		key(KEY_1)
		check(app.game.zone == 7 and app.game != origin, "keyboard demo")
		app.home()
		check(app.ledger == score and app.game == origin and app.profile == save, "repeated restore")
		check(not app.land.rain.dragon.visible, "no scenery leak")
	check(FileAccess.get_file_as_string(save.file) == copy, "main save unchanged")
	check(FileAccess.get_file_as_string(save.previous) == backup, "backup unchanged")
	check(
		(
			not FileAccess.file_exists(save.temporary)
			and not FileAccess.file_exists(archive.marker())
			and archive.current == 2
		),
		"no active slot marker changed"
	)
	save.allow = false
	for path in [save.file, save.previous, save.temporary, archive.marker()]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	key(KEY_ENTER)
	check(app.game == origin and app.game.zone == 0 and app.mode == "play", "original campaign")
	key(KEY_RIGHT)
	check(app.game == origin and app.game.zone == 0, "no shortcut in regular campaign")
	print("PRELUDE ", failures.size(), " failures")
	await app.song.release_audio()
	app.queue_free()
	await process_frame
	await process_frame
	quit(int(not failures.is_empty()))
