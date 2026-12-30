extends "controls.gd"


## Preview the actual gear mesh and the way it is tailored into a late robe.
func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	var g = app.game
	var w = app.wardrobe
	var accents = ["thread", "lining", "jewel"]
	for rank in range(5, 9):
		var tiers = [4, 0, 0, 0]
		w.fit(rank, tiers)
		var m = w.tailoring[w.fitted]
		for i in 3:
			var name0 = accents[i]
			var before = m.get_shader_parameter(name0)
			tiers[i + 1] = 4
			w.fit(rank, tiers)
			var red = m.get_shader_parameter(name0)
			check(red.distance_to(before) > .18, "wear different rarity " + name0)
			w.fit(rank, tiers, [1, 7, 7, 7])
			check(m.get_shader_parameter(name0).distance_to(red) > .026, "regional detail " + name0)
			tiers[i + 1] = 0
			w.fit(rank, tiers)
			check(m.get_shader_parameter(name0) == before, "no stale dyes")
	g.realm = 8
	g.level = 99
	for i in 4:
		g.equip({"id": i + 4, "slot": i, "rank": 3, "family": 3, "rating": 239})
	app.start(false, 7)
	var snap = g.snapshot()
	key(KEY_I)
	await refresh()
	click("school7")
	await refresh()
	click("relic14")
	await refresh()
	check(w.fitted == -1 and w.garment(2).visible, "preview separate shawl")
	click("outfit")
	await refresh()
	for i in 4:
		check(w.garment(i).visible and w.styles[i] == 7 and w.worn[i] == 4, "show the full original suit")
	click("layer")
	await refresh()
	check(
		w.fitted == w.BEYOND + 3 and w.weapon().visible and w.styles == [7, 7, 7, 7],
		"preview woven into robe"
	)
	click("layer")
	await refresh()
	check(w.fitted == -1 and w.garment(1).visible, "restore original shapes")
	key(KEY_ESCAPE)
	# Don't step the outdoor timer after closing the fitting room.
	await process_frame
	check(
		w.fitted == w.BEYOND + 3 and w.styles == [3, 3, 3, 3] and w.worn == [3, 3, 3, 3],
		"return to worn gear"
	)
	for k in snap:
		check(g.snapshot()[k] == snap[k], "preview doesn't change " + k)
	print("ADORNMENTS ", failures.size(), " failures, ", buttons, " controls")
	await app.song.release_audio()
	app.queue_free()
	for i in 3:
		await process_frame
	quit(0 if failures.is_empty() else 1)
