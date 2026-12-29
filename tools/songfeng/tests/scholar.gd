extends "controls.gd"
const Atlas = preload("res://scripts/atlas.gd")


func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	var g = app.game
	var book = app.hud.book
	app.start(false)
	await refresh()
	key(KEY_N)
	await refresh()
	if book.page != "arts":
		check(false, "N opens cultivation during play")
	else:
		var initial = g.snapshot()
		click("art8")
		await refresh()
		click("path2")
		check(g.snapshot() == initial, "sealed branch reveals a hint without spending")
		g.realm = 4
		g.level = 87
		g.journal.wins.fill(1)
		g.arts.insight = 165
		g.arts.cores = 12
		g.arts.herbs = 28
		var hold = g.clock
		for i in 9:
			click("art" + str(i))
			await refresh()
			for j in [1, 2, 0, 2]:
				click("path" + str(j))
				check(g.arts.paths[i] == j, "assign " + str(i) + " / " + str(j))
			click("study")
			check(g.arts.training[i] == 1, "training")
		check(g.arts.insight == 138, "debit insight exactly once")
		click("cult3")
		await refresh()
		for i in range(9, 14):
			click("art" + str(i))
			await refresh()
			check(book.training.art == i, "select two-digit skill")
			for path in [1, 2, 0]:
				click("path" + str(path))
				check(g.arts.paths[i] == path, "storm branch " + str(i))
			click("study")
			check(g.arts.training[i] == 1, "train thunder")
		check(g.arts.insight == 123, "debit lightning training")
		for style in [1, 2, 0]:
			click("style")
			check(g.arts.style == style, "switch auto tactics")
		click("cult0")
		await refresh()
		check(book.training.art < 9, "sword and thunder selections independent")
		click("cult3")
		await refresh()
		check(book.training.art == 13, "return to last skill")
		click("cult1")
		await refresh()
		for j in range(1, 4):
			click("pet" + str(j))
			click("focus" + str(j))
			await refresh()
			click("enhance")
			check(
				g.arts.pet == j and g.arts.focus == j and g.arts.mastery[j - 1] == 1,
				"companions and artifacts"
			)
		click("cult2")
		await refresh()
		for j in range(3):
			click("brew" + str(j))
			await refresh()
			if j:
				click("drink" + str(j))
		check(
			g.arts.pills == [1, 0, 0] and g.arts.meals == [40, 60] and g.arts.herbs == 17, "pills and buffs"
		)
		check(hold == g.clock, "training pauses battle")
		key(KEY_O)
		await refresh()
		if book.page != "journal":
			check(false, "O opens field journal")
		else:
			check(not app.hero.visible, "dedicated bestiary view")
			var before = g.snapshot()
			for k in Atlas.CAMPAIGN:
				click("area" + str(k))
				await refresh()
				for j in [0, 1, 3, 4, 2]:
					click("species" + str(j))
					app.simulate(.19)
					var preview = book.journal.model
					check(
						(
							is_instance_valid(preview)
							and preview.model_for(book.journal.spirit) == Atlas.models[k][j][0]
						),
						"preview species"
					)
			check(g.snapshot() == before, "bestiary does not start an encounter")
			click("guide")
			check(app.mode == "map" and app.next_port == Atlas.port(14), "field journal to actual zone")
			key(KEY_ESCAPE)
			check(app.mode == "play" and app.hero.visible and not book.journal.model, "restore heroine")
			await refresh()
			click("arts")
			await refresh()
			check(book.page == "arts", "HUD shortcut")
			key(KEY_N)
			check(app.mode == "play", "toggle panel")
	print("SCHOLAR ", failures.size(), " failures, ", buttons, " clicks")
	await app.song.release_audio()
	app.queue_free()
	for i in 4:
		await process_frame
	quit(0 if failures.is_empty() else 1)
