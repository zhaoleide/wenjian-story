extends "controls.gd"
const Atlas = preload("res://scripts/atlas.gd")


func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	var g = app.game
	g.realm = 4
	g.level = 93
	g.journal.wins.fill(1)
	app.start(true, 1)
	await refresh()
	click("visit")
	await refresh()
	if app.mode == "explore":
		var start = g.clock
		key(KEY_DOWN)
		await refresh()
		check(g.clock == start, "map pauses")
		click("radius0")
		check(g.wild.radius == 0, "select hunt radius")
		await refresh()
		click("local2")
		await refresh()
		check(app.hud.survey.pick == 2, "map pin")
		key(KEY_ENTER)
		await refresh()
		check(app.mode == "play" and g.wild.walking(), "key starts walk")
		click("auto")
		await refresh()
		check(not g.wild.walking(), "stop walking")
		key(KEY_Y)
		await refresh()
		click("page2")
		await refresh()
		click("site6")
		await refresh()
		click("go")
		for t in 150:
			app.simulate(.1)
			if not g.wild.walking():
				break
		check(g.pos.distance_to(g.wild.location(1, 6)) < 2.5, "reach first cache at " + str(g.pos))
		await refresh()
		check(g.wild.claimed(1, 6) and not app.land.regions.posts.chests[1][0].visible, "chest disappears")
		for j in 3:
			key(KEY_Y)
			await refresh()
			click("page2")
			await refresh()
			click("site4")
			await refresh()
			click("go")
			for t in 95:
				app.simulate(.1)
				if not g.wild.walking():
					break
			check(g.wild.steps[1] == j + 1, "lantern " + str(j))
		key(KEY_Y)
		await refresh()
		click("answer1")
		await refresh()
		check(g.wild.choices[1] == 2 and not app.land.regions.posts.lamps[1].visible, "light redeemed")
		check(app.ledger.silk == g.wild.silk and g.wild.silk == 7, "reward accounting")
		key(KEY_Y)
		await refresh()
		click("page1")
		await refresh()
		click("site5")
		await refresh()
		click("go")
		for i in 200:
			app.simulate(.1)
			if not g.wild.walking():
				break
		await refresh()
		check(g.boss != null and g.wild.camp == 5, "actual guardian")
		if g.boss:
			var body = app.living[g.boss.id]
			check(body.model_for(g.boss) == Atlas.models[g.boss.skin()][2][0], "correct model")
		key(KEY_Y)
		await refresh()
		key(KEY_M)
		await refresh()
		check(app.mode == "map", "map switches")
		key(KEY_ESCAPE)
		await refresh()
		check(app.mode == "play", "back to fight")
		for z in Atlas.FIELDS:
			app.start(false, z)
			key(KEY_Y)
			await refresh()
			for zone in app.hud.zones:
				if zone.id != "block":
					check(app.hud.action_at(zone.rect.get_center()) == zone.id, "no covering " + zone.id)
			key(KEY_Y)
			check(app.mode == "play", "toggle map")
	else:
		check(false, "no local map")
	print("SURVEY ", failures.size(), " failures, ", buttons, " clicks")
	await app.song.release_audio()
	app.queue_free()
	for i in 4:
		await process_frame
	quit(0 if failures.is_empty() else 1)
