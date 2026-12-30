extends "controls.gd"
const A = preload("res://scripts/atlas.gd")
const I = A.Isles


func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	key(KEY_8)
	var g = app.game
	check(
		g.families == [12, 12, 12, 12] and g.fashion.current == 11,
		"preview wears court dress and thunder set"
	)
	check(app.wardrobe.BEYOND == g.fashion.NAMES.size(), "outfit and ascension materials disjoint")
	key(KEY_9)
	await refresh()
	for i in range(8, 12):
		click("look" + str(i))
		await refresh()
		click("tailor")
		check(g.fashion.current == i and app.wardrobe.fitted == i, "can claim and wear in preview")
	click("gather")
	await refresh()
	check(app.mode == "heaven" and app.hud.voyage.site == 20, "locate the final robe")
	key(KEY_1)
	key(KEY_9)
	await refresh()
	check(app.mode == "gear" and app.hud.book.atelier.index == 8, "map opens correct garment")
	key(KEY_ESCAPE)
	key(KEY_O)
	await refresh()
	var page = app.hud.book.journal
	var seen = {}
	for z in I.ZONES:
		click("area" + str(z))
		await refresh()
		for k in I.hosts[z - 15].size():
			click("species" + str(k))
			await refresh()
			var model = page.model
			if is_instance_valid(model):
				var name0 = model.model_for(page.spirit)
				check(name0 == I.hosts[z - 15][k][0] and model.visible, "real inspection model")
				seen[name0] = true
	check(seen.size() == 33, "full immortal roster")
	click("guide")
	await refresh()
	check(app.mode == "heaven" and app.hud.voyage.site == 20, "show correct zone")
	key(KEY_ESCAPE)
	key(KEY_O)
	await refresh()
	click("mortalPage")
	await refresh()
	click("area14")
	await refresh()
	check(page.area == 14 and page.species == 2, "mortal bestiary")
	click("celestialPage")
	await refresh()
	check(page.area in I.ZONES, "change bestiary page")
	key(KEY_ESCAPE)
	key(KEY_I)
	await refresh()
	for set0 in range(10, 13):
		click("school" + str(set0))
		await refresh()
		check(app.hud.book.family == set0, "inventory page")
	click("source")
	await refresh()
	check(app.mode == "heaven" and A.LOOT[app.hud.voyage.site] == 12, "equipment source")
	key(KEY_ESCAPE)
	key(KEY_I)
	await refresh()
	click("workshop")
	await refresh()
	check(app.mode == "map" and app.next_port == 8, "sky to smithy")
	key(KEY_ENTER)
	await refresh()
	check(g.zone == 4 and app.mode == "play" and app.smith(), "avoid cross-realm autopath")
	key(KEY_Y)
	await refresh()
	check(app.hud.book.family == 12 and app.mode == "gear", "smith order preserved")
	key(KEY_ESCAPE)
	app.home()
	await app.song.release_audio()
	app.queue_free()
	await process_frame
	print("SKY_CODEX ", failures.size(), " failures")
	quit(int(not failures.is_empty()))
