extends "controls.gd"


func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	var player = app.game
	var ledger = app.ledger
	var normal = player.snapshot()
	await refresh()
	key(KEY_F5)
	await refresh()
	check(app.mode == "hunts", "home opens locked contracts")
	if app.mode == "hunts":
		key(KEY_U)
		check(app.mode == "hunts" and player.snapshot() == normal, "no accidental entry")
		key(KEY_ESCAPE)
		await refresh()
		click("disaster")
		await refresh()
		var guest = app.game
		var h = guest.hunts
		check(
			guest != player and not app.profile.allow and guest.incursion.index == 1 and guest.auto_hunt,
			"guest runs thunder"
		)
		check(guest.boss.guardian == 1 and app.living.has(guest.boss.id), "rendered")
		click("hunts")
		await refresh()
		var now = guest.clock
		var position = guest.pos
		for i in 6:
			click("hunt" + str(i))
			await refresh()
			var board = app.hud.starboard
			check(board.index == i and board.actor and board.actor.is_inside_tree(), "model " + str(i))
			check(board.display.guardian == mini(i, 3), "correct boss")
			check(guest.clock == now and guest.pos == position, "paused")
		click("portrait_next")
		await refresh()
		check(app.hud.starboard.display.guardian == 0, "cycle preview")
		key(KEY_1)
		key(KEY_ENTER)
		await refresh()
		check(
			app.mode == "play" and guest.incursion.index == 0 and not guest.auto_hunt, "manual from board"
		)
		check(not app.hud.starboard.stage, "released viewport")
		key(KEY_Y)
		check(app.mode == "play", "no field roaming during contract")
		var s = guest.boss
		guest.hit(s, 100000., 0)
		await refresh()
		check(s.veiled and app.living.size() == 3, "intermission")
		for enemy in guest.foes:
			if enemy != s:
				guest.hit(enemy, 100000., 1)
		await refresh()
		guest.hit(s, 100000., 3)
		await refresh()
		check(guest.result == 1 and h.rank(0) == 1, "results and drop")
		click("visit")
		await refresh()
		check(guest.attempt == 2 and guest.result == 0, "manual retry")
		key(KEY_F5)
		await refresh()
		click("jade0")
		check(h.equipped == -1, "unequip")
		click("jade0")
		check(h.equipped == 0, "equip")
		click("withdraw")
		await refresh()
		check(not guest.incursion.active() and not guest.dungeon() and app.mode == "play", "field returns")
		key(KEY_M)
		await refresh()
		click("hunts")
		await refresh()
		check(app.mode == "hunts", "map")
		key(KEY_6)
		key(KEY_U)
		await refresh()
		check(guest.incursion.index == 5 and guest.auto_hunt and guest.zone == 13, "final automatic")
		key(KEY_ESCAPE)
		await refresh()
		click("home")
		await refresh()
		check(app.game == player and normal == player.snapshot() and app.ledger == ledger, "no leakage")
		key(KEY_4)
		await refresh()
		check(app.game != guest and not app.game.hunts.copies(0), "guest has no persistence")
		app.home()
	print("STARBOARD ", failures.size(), " failures ", buttons, " clicks")
	await app.song.release_audio()
	app.queue_free()
	for i in 3:
		await process_frame
	quit(int(not failures.is_empty()))
