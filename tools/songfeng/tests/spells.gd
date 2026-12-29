extends SceneTree
var errors = []
var app


func expect(ok, what):
	if not ok and what not in errors:
		print("FAIL ", what)
		errors.append(what)


func _initialize():
	call_deferred("run")


func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	var art = app.blades.arts
	var peak = 0
	for low in [true, false]:
		app.profile.options.quality = 0 if low else 1
		for move in ["strike", "lance", "spin", "sky", "dodge"]:
			app.start(false)
			app.game.power = 100.
			app.tap(move)
			if move == "strike":
				# From the default spawn the first input includes a short approach.
				for step in 51:
					app.simulate(1. / 60.)
					if app.game.mode == 0:
						break
				expect(app.game.mode == 0, "strike starts within approach budget")
			for step in 13:
				app.simulate(1. / 60.)
			expect(art.active.size() > 0, move + " has effects")
			if move == "dodge":
				var actual = app.echo.echoes.filter(func(n): return n.visible)
				expect(actual.size() == (1 if low else 2), "one or two skinned echoes")
			else:
				expect(app.blades.history.size() >= 2, "history for " + move)
				for f in app.blades.history:
					expect(
						(
							f.a.distance_to(app.hero.position) < 3.
							and f.b.distance_to(app.hero.position) < 4.1
						),
						"blade is hero-relative"
					)
			if art.active.is_empty():
				continue
			var age = art.active[0].age
			app.tap("pause")
			app.simulate(.5)
			expect(art.active[0].age == age, "pause holds particles")
			app.tap("back")
			app.simulate(.014)
			expect(art.active.size() == 0 or art.active[0].age != age, "resume")
			app.home()
			expect(art.active.is_empty() and app.blades.history.is_empty(), "empty after home")
			await process_frame
		app.start(true)
		for frame in 1200:
			app.simulate(1. / 30.)
			peak = maxi(peak, art.active.size())
			expect(art.pool.size() + art.active.size() == art.get_child_count(), "shared pool")
			expect(art.get_child_count() <= art.MAX_ACTIVE, "transient bound")
			for f in art.active:
				expect(f.age < f.lifetime and f.node.transform.is_finite(), "finite lifespan and position")
			if frame % 26 == 0:
				await process_frame
		expect(app.game.kills > 8, "automatic play")
		art.advance(3., app.camera)
		expect(art.active.is_empty(), "dissipation")
		app.home()
	await app.song.release_audio()
	app.queue_free()
	await process_frame
	print("SPELLS ", errors.size(), " failures, peak ", peak)
	quit(1 if errors.size() else 0)
