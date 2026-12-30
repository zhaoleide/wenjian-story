extends "controls.gd"
const I = preload("res://scripts/firmament.gd")
const Notes = preload("res://scripts/cloud_letters.gd")


func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	var original = app.game.snapshot()
	key(KEY_8)
	var g = app.game
	await refresh()
	key(KEY_SLASH)
	await refresh()
	check(app.mode == "heaven" and app.hud.voyage.get("reading") == true, "open letters from sky HUD")
	if failures.is_empty():
		key(KEY_ESCAPE)
		key(KEY_Y)
		await refresh()
		click("isle0")
		await refresh()
		click("trace")
		check(app.mode == "play" and g.cloud.tracing == 0, "map targets crane")
		for i in 9:
			if i > 0:
				key(KEY_SLASH)
				await refresh()
				click("letter" + str(i))
				await refresh()
				key(KEY_ENTER)
			var post = app.land.aerie.post
			check(post.birds.size() == 3, "three birds on each field")
			var seen = false
			for j in 294:
				app.simulate(.086)
				if g.pos.distance_to(Notes.at(i)) < 25. and post.birds[i % 3].visible:
					seen = true
				if g.immortal.found(i):
					break
			await refresh()
			check(g.zone == Notes.district(i) and g.immortal.found(i), "flight finds letter " + str(i))
			check(seen, "visible before collection")
			check(not post.birds[i % 3].visible, "collected bird leaves")
			key(KEY_SLASH)
			await refresh()
			check(app.hud.voyage.postcard.index == i, "read letter on arrival")
			key(KEY_ESCAPE)
		app.navigate_sky(20, true)
		var time = 0.
		while not g.result and time < 73.:
			time += .09
			app.simulate(.09)
		await refresh()
		var finale = app.land.aerie.post
		check(g.immortal.afterword(g) and finale.lamps.visible, "real finale lights")
		var light_mesh = finale.lamps.multimesh
		var halo_mesh = finale.halos.multimesh
		check(light_mesh.visible_instance_count == finale.COUNT, "near lights after victory")
		finale.advance(g, finale.lamp_clock + 2.9)
		var lifted = 0
		for j in range(finale.HORIZON, finale.COUNT):
			var pose = finale.placement(j, finale.lamp_clock + 2.9, g.pos)
			check(
				light_mesh.get_instance_transform(j).is_equal_approx(halo_mesh.get_instance_transform(j)),
				"glow tracks lamp"
			)
			if pose.basis.x.length() > .2 and pose.origin.y > 1.:
				lifted += 1
		check(lifted > 12, "nearby lamps clear the stage")
		key(KEY_SLASH)
		await refresh()
		check(app.hud.voyage.postcard.index == 9, "afterword visible")
		click("letter0")
		await refresh()
		click("letter9")
		await refresh()
		click("back")
		check(app.mode == "play", "resume from book")
	app.home()
	check(original == app.game.snapshot(), "trial does not save letters")
	await app.song.release_audio()
	app.queue_free()
	await process_frame
	print("SKY_POST ", failures.size(), " failures")
	quit(int(not failures.is_empty()))
