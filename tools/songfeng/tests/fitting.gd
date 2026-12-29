extends "controls.gd"
const Atlas = preload("res://scripts/atlas.gd")
const Treasures = preload("res://scripts/treasures.gd")


func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	var g = app.game
	var clothes = app.wardrobe
	var book = app.hud.book
	app.start(true)
	key(KEY_I)
	await refresh()
	var original = g.snapshot()
	if not app.hud.zones.any(func(z): return z.id == "school9"):
		check(false, "catalogue includes all ten schools")
	else:
		for f in 10:
			click("school" + str(f))
			await refresh()
			click("relic14")
			click("outfit")
			await refresh()
			check(clothes.styles == [f, f, f, f] and clothes.worn == [4, 4, 4, 4], "accurate full preview")
			check(original == g.snapshot(), "trying an unowned style has no side effects")
			check(not app.hud.zones.any(func(z): return z.id == "wear"), "unowned not wearable")
		click("source")
		check(app.mode == "map" and app.next_port == Atlas.port(14), "navigate to selected source")
		check(clothes.worn == [-1, -1, -1, -1], "chart cancels preview")
		key(KEY_ESCAPE)
		g.level = 90
		g.realm = 4
		g.funds = 12000
		g.dust = 32
		g.seals[6] = 20
		app.start(false, 4, Atlas.STOPS[8])
		key(KEY_Y)
		await refresh()
		click("school6")
		await refresh()
		click("relic4")
		await refresh()
		click("make")
		await refresh()
		check(g.families[0] == 6 and g.seals[6] == 8 and g.rarity[0] == 4, "forge regional weapon")
		click("wear")
		check(g.pins[0], "wear regional weapon")
		key(KEY_B)
		await refresh()
		click("inlay0")
		await refresh()
		click("gem3")
		await refresh()
		click("gem3")
		await refresh()
		click("mark4")
		await refresh()
		check(g.dust == 25 and g.gem_levels[0] == 2 and g.gems[0] == 3, "socket and upgrade")
		check(Treasures.kind(g.worn_mark(0)) == 4 and g.seals[6] == 6, "inscribe and debit")
		click("done")
		await refresh()
		click("inspect0")
		await refresh()
		check(book.family == 6 and book.grade == 4, "inspect current variant")
		g.equip({"slot": 0, "rating": 476, "rank": 3, "family": 9, "mark": 16, "id": 83})
		click("best")
		await refresh()
		check(
			g.families[0] == 9 and book.family == 9 and clothes.styles[0] == 9,
			"return to highest score across schools"
		)
		check(g.gem_levels[0] == 2, "stones follow slot")
		key(KEY_K)
		await refresh()
		click("form3")
		check(clothes.styles[0] == 9, "realm preview retains regional gear")
		key(KEY_ESCAPE)
	print("FITTING ", failures.size(), " failures, ", buttons, " clicks")
	await app.song.release_audio()
	app.queue_free()
	for i in 4:
		await process_frame
	quit(0 if failures.is_empty() else 1)
