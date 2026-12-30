extends "controls.gd"


## Follow every late objective with the real map, story and hunt panels.
func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	var g = app.game
	g.realm = 4
	g.level = 42
	app.start(false, 7)
	await refresh()
	for i in [7, 12]:
		key(KEY_K)
		await refresh()
		click("lead")
		await refresh()
		check(app.mode == "map" and app.next_port == g.Atlas.port(i), "route to " + str(i))
		key(KEY_ESCAPE)
		g.journal.victory(i, 183)
	for i in 4:
		g.level = g.LEVELS[5 + i]
		if i == 2:
			key(KEY_K)
			await refresh()
			click("lead")
			await refresh()
			check(
				app.mode == "map" and not g.journal.wins[g.Atlas.DISTRICTS[app.next_port]],
				"route to missing seal"
			)
			key(KEY_ESCAPE)
			for z in g.Atlas.CAMPAIGN:
				g.journal.victory(z, 109)
		elif i == 3:
			key(KEY_K)
			await refresh()
			click("lead")
			await refresh()
			check(app.mode == "story" and app.hud.folio.tab == 1, "open final fight")
			key(KEY_ESCAPE)
			g.story.score(0, 324)
		var needed = [[], [0, 1, 2], [3], [4, 5]][i]
		for n in needed:
			key(KEY_K)
			await refresh()
			click("lead")
			await refresh()
			check(app.mode == "hunts" and app.hud.starboard.index == n, "next available contract")
			key(KEY_ESCAPE)
			g.hunts.score(g, n, 265)
		check(g.ascent.allowed(g, i) and g.ascent.score(g, i, 382), "duel data")
		check(g.promote(), "earned promotion")
		app.update_attire()
		await refresh()
		click("innate" + str(i))
		await refresh()
		check(
			app.mode == "gear" and app.hud.book.page == "realm" and app.hud.book.look == i + 5,
			"follow skill button"
		)
		key(KEY_ESCAPE)
		await refresh()
	app.ledger.sources.fill(361)
	app.ledger.damage = 25 * 361
	key(KEY_C)
	await refresh()
	click("tally")
	await refresh()
	check(app.ledger.detail, "all 25 sources")
	key(KEY_ESCAPE)
	check(not app.game.ready() and app.game.realm == 8, "nine ranks")
	print("DIRECTIONS ", failures.size(), " failures, ", buttons, " clicks")
	await app.song.release_audio()
	app.queue_free()
	for n in 3:
		await process_frame
	quit(0 if failures.is_empty() else 1)
