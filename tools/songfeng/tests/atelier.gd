extends "controls.gd"
const Fashion = preload("res://scripts/fashion.gd")


func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	var g = app.game
	var w = app.wardrobe
	g.realm = 4
	g.level = 89
	g.journal.wins.fill(1)
	for i in 4:
		g.equip({"id": -1, "family": 7, "slot": i, "rank": 4, "rating": 300})
	app.start(true, 7)
	await refresh()
	var saved = g.snapshot()
	var sword = w.weapon()
	var panel = app.hud.book
	key(KEY_9)
	await refresh()
	if app.mode == "gear" and panel.page == "fashion":
		var f = g.fashion
		check(w.fitted == 0 and f.current < 0, "starter preview")
		for i in f.NAMES.size():
			click("look" + str(i))
			await refresh()
			check(w.fitted == i and w.weapon() == sword and w.weapon().visible, "retains held sword")
			check(
				(
					not w.originals.Porcelain.visible
					and w.originals.Face.visible
					and w.originals.Locks.visible
				),
				"full outfit"
			)
			check(
				w.items.values().all(func(node): return not node.visible or node == sword),
				"no wardrobe overlap"
			)
			var showing = []
			for set0 in w.looks.values():
				for piece in set0:
					if piece.visible:
						showing.append(piece)
			check(showing.size() == 3, "one outfit visible")
			for piece in showing:
				check(
					piece.get_node(piece.skeleton) == app.rig and piece.skin.get_bind_count() == 57,
					"shared rest skeleton"
				)
				check(
					piece.material_override.get_shader_parameter("stitches") is Texture2D,
					"embroidery installed"
				)
			check(saved == g.snapshot(), "preview does not alter state")
		click("look3")
		await refresh()
		click("hue7")
		await refresh()
		click("fabric1")
		await refresh()
		click("hue8")
		await refresh()
		click("metal2")
		await refresh()
		click("comb")
		await refresh()
		check(not w.looks[3][2].visible, "headpiece toggle")
		key(KEY_LEFT)
		await refresh()
		key(KEY_RIGHT)
		await refresh()
		check(w.fitted == 3 and panel.atelier.drafts[3] == [7, 8, 2, 0], "draft after browsing")
		for j in 3:
			key([KEY_1, KEY_2, KEY_3][j])
			await refresh()
			check(app.anim.current_animation == panel.atelier.CLIPS[j], "pose " + str(j))
		click("tailor")
		check(saved == g.snapshot(), "cannot purchase early")
		key(KEY_ESCAPE)
		await refresh()
		check(w.fitted == -1 and w.originals.Porcelain.visible and w.items.Realm4.visible, "restore attire")
		var wild = g.wild
		wild.acquire(g, 5)
		wild.silk = 12
		key(KEY_9)
		await refresh()
		click("look3")
		await refresh()
		click("hue6")
		await refresh()
		click("metal3")
		await refresh()
		click("tailor")
		await refresh()
		check(f.current == 3 and wild.silk == 0 and f.dyes[3] == [6, 0, 3, 1], "paid once")
		for ghost in app.echo.echoes:
			for i in 3:
				check(ghost.get_node(app.echo.FABRIC[i]).mesh == w.looks[3][i].mesh, "outfit in dash echo")
			check(not ghost.get_node("Boots").visible, "no duplicated boots")
		click("look0")
		await refresh()
		click("origin")
		key(KEY_ESCAPE)
		await refresh()
		check(app.mode == "play" and w.fitted == 3 and w.weapon() == sword, "live equipped")
		key(KEY_I)
		await refresh()
		check(w.fitted == -1 and w.originals.Porcelain.visible, "equipment preview")
		key(KEY_ESCAPE)
		key(KEY_K)
		await refresh()
		check(w.fitted == -1, "realm preview")
		key(KEY_ESCAPE)
		check(w.fitted == 3, "revert to fashion")
		key(KEY_T)
		await refresh()
		check(w.fitted == 3, "photo")
		key(KEY_ESCAPE)
		for i in 140:
			app.simulate(.08)
		check(g.kills > 0 and g.auto_hunt and w.fitted == 3, "combat with costume")
		key(KEY_9)
		await refresh()
		click("undress")
		await refresh()
		check(w.fitted == -1 and g.fashion.current == -1, "remove")
		key(KEY_9)
		await refresh()
		check(w.fitted == -1 and w.originals.Porcelain.visible and app.mode == "play", "resume")
		check(w.looks.size() == f.NAMES.size(), "reuses garments")
		key(KEY_9)
		await refresh()
		click("look3")
		await refresh()
		click("comb")
		key(KEY_ENTER)
		await refresh()
		check(f.current == 3 and f.dyes[3][3] == 0 and wild.silk == 0, "free repeat via enter")
		for ghost in app.echo.echoes:
			check(not ghost.get_node(app.echo.FABRIC[2]).visible, "matching headdress")
		click("gather")
		await refresh()
		check(app.mode == "explore" and w.fitted == 3, "go gathering")
		key(KEY_ESCAPE)
		app.home()
		key(KEY_9)
		await refresh()
		click("gather")
		await refresh()
		check(app.mode == "map" and app.next_port == g.Atlas.port(1), "map from title")
	else:
		check(false, "no wardrobe")
	print("ATELIER ", failures.size(), " failures, ", buttons, " clicks")
	await app.song.release_audio()
	app.queue_free()
	for i in 4:
		await process_frame
	quit(0 if failures.is_empty() else 1)
