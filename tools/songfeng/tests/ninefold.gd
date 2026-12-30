extends "controls.gd"


## Whole home demo, all four promotions, replays, and return to untouched campaign.
func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	var campaign = app.game
	var original = campaign.snapshot()
	var save = app.profile
	var report = app.ledger
	await refresh()
	check(app.hud.zones.any(func(z): return z.id == "mirrors"), "fifth trial on title")
	if failures:
		app.queue_free()
		quit(1)
		return
	key(KEY_5)
	await refresh()
	var g = app.game
	var book = app.hud.book
	check(
		g != campaign and not app.profile.allow and g.level == 99 and g.duel.index == 0 and g.auto_hunt,
		"99 guest"
	)
	for i in 4:
		var r = i + 5
		for step in 2600:
			app.simulate(.068)
			if g.result:
				break
		check(g.result == 1 and g.ready(), "earned trial victory " + str(i))
		await refresh()
		click("mission")
		await refresh()
		check(app.mode == "gear" and book.page == "realm", "shortcut")
		click("ascend")
		await refresh()
		check(g.realm == r and g.robe() == r and g.fashion.current == -1, "promoted")
		check(
			(
				app.wardrobe.fitted == app.wardrobe.BEYOND + r - 5
				and book.ritual != null
				and book.ritual.active.size() > 5
			),
			"new mesh and rite"
		)
		check(app.anim.current_animation == book.RITES[r], "new motion")
		var clock = g.clock
		var low = Vector2.INF
		var high = -Vector2.INF
		var prev = Vector3.INF
		var jump = .0
		for j in 168:
			app.simulate(1. / 60.)
			var t = app.rig.global_transform * app.rig.get_bone_global_pose(app.sword)
			var tip = t * (Vector3.UP * 1.74)
			var point = app.camera.unproject_position(tip) / root.get_visible_rect().size
			low = low.min(point)
			high = high.max(point)
			if prev != Vector3.INF:
				jump = maxf(jump, prev.distance_to(tip))
			prev = tip
		print("Rite ", r, " bounds ", low, " .. ", high, " step ", jump)
		check(
			low.x > .01 and low.y > .025 and high.x < .51 and high.y < .964 and jump < .19,
			"framed sword " + str(r)
		)
		check(
			g.clock == clock and not book.ritual and app.anim.current_animation == "Idle",
			"clock and clean-up"
		)
		await refresh()
		var snapshot = g.snapshot()
		click("replay")
		await refresh()
		check(book.ritual != null and g.snapshot() == snapshot, "replay safe")
		click("form0")
		await refresh()
		click("dress")
		await refresh()
		check(g.robe() == 0 and g.realm == r and not book.ritual, "earlier form")
		click("form" + str(r))
		await refresh()
		click("dress")
		await refresh()
		check(app.wardrobe.fitted == app.wardrobe.BEYOND + r - 5 and g.robe() == r, "restore high robe")
		if i < 3:
			if i == 1:
				key(KEY_U)
			else:
				click("duel_auto")
			await refresh()
			check(app.mode == "play" and g.duel.index == i + 1 and g.auto_hunt, "next challenge")
	click("form5")
	await refresh()
	click("repeat_duel")
	await refresh()
	check(g.duel.index == 0 and g.realm == 8 and app.mode == "play", "rematch earlier mirror")
	key(KEY_K)
	await refresh()
	click("leave_duel")
	await refresh()
	check(app.mode == "play" and not g.duel.active(), "return to countryside")
	key(KEY_ESCAPE)
	await refresh()
	click("home")
	await refresh()
	check(
		(
			app.mode == "home"
			and app.game == campaign
			and save == app.profile
			and app.ledger == report
			and app.game.snapshot() == original
		),
		"old save restored"
	)
	print("NINEFOLD ", failures.size(), " failures, ", buttons, " controls")
	await app.song.release_audio()
	app.queue_free()
	for i in 3:
		await process_frame
	quit(0 if failures.is_empty() else 1)
