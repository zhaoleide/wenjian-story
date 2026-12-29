extends "controls.gd"
## Each visit builds a cast and scene-local effects. Rehearse every
## page at each quality, including the river, then count retained nodes.


func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	await refresh()
	var g = app.game
	g.level = 88
	g.realm = 4
	g.journal.wins.fill(1)
	g.story.score(0, 335)
	for z in g.Atlas.FIELDS:
		g.wild.steps[z] = 3
		g.wild.choices[z] = 2
		g.wild.finds[z] |= 1 << 4
	for p in g.Story.PAGES:
		g.story.finish(g, p, 1 if p in g.Story.WISHES else 0)
	check(g.fashion.wear(g, 7, [12, 11, 3, 1]), "costume")
	app.start(true, 7)
	for i in 96:
		app.simulate(.016)
	var camera = app.camera.transform
	var clock = g.clock
	var state = g.snapshot()
	var active = app.actors.get_child_count()
	var pages = 0
	var counts = []
	var bases = []
	var peak = 0
	for q in [0, 1, 2, 1, 0]:
		app.profile.options.quality = q
		app.apply_display()
		await process_frame
		await process_frame
		bases.append(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		key(KEY_SLASH)
		var f = app.hud.folio
		var cast = app.stagecraft
		check(cast.bank == null, "bridge is lazy")
		check(cast.cast[0].wardrobe.fitted == 7, "wear the player's costume")
		for p in g.Story.PAGES:
			app.tap("book0" if p < 16 else "book2")
			app.tap("turn" + str(p))
			app.tap("recite")
			check(f.playing, "readable")
			var beats = f.scene.size()
			for j in beats:
				app.simulate(.05)
				check(app.camera.global_transform.is_finite(), "valid shot")
				check(not app.actors.visible, "combat effects remain hidden")
				if cast.river:
					check(cast.bank.visible and cast.bank.get_child_count() < 36, "batched water lamps")
					check(app.land.water.get_shader_parameter("steps") == [0, 14, 22][q], "reflection tier")
				key(KEY_ENTER)
			app.simulate(.05)
			check(not f.playing and f.coda == (p if p >= 16 else -1), "chapter ends")
			pages += 1
		await refresh()
		var sky = cast.lights.stream.multimesh
		check(sky.visible_instance_count == [88, 178, 288][q], "sky light budget")
		peak = maxi(peak, cast.find_children("*", "", true, false).size())
		key(KEY_SLASH)
		await process_frame
		await process_frame
		check(not is_instance_valid(cast) and app.stagecraft == null, "released")
		check(app.actors.visible and app.actors.get_child_count() == active, "combat unchanged")
		check(app.camera.transform == camera and g.clock == clock, "same live frame")
		check(g.snapshot() == state, "no duplicate awards")
		check(app.land.water.get_shader_parameter("steps") == 0, "surface restored")
		counts.append(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	check(peak < 240 and counts == bases, "bounded stage memory")
	print(
		"STAGECRAFT ",
		failures.size(),
		" failures, ",
		pages,
		" chapters, ",
		peak,
		" stage nodes, ",
		bases,
		" then ",
		counts
	)
	await app.song.release_audio()
	app.queue_free()
	for i in 4:
		await process_frame
	quit(int(not failures.is_empty()))
