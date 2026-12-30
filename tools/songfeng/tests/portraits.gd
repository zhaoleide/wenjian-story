extends "controls.gd"
## The same animation frame can be previewed in any draft. Leaving a
## portrait never unlocks, dyes, or equips a trial outfit.


func checks():
	var g = app.game
	var w = app.wardrobe
	var studio = app.studio
	app.start(true)
	for i in 30:
		app.simulate(.02)
	var elapsed = g.clock
	var pose = app.hero.transform
	var cam = app.camera.hold
	key(KEY_9)
	await refresh()
	var lens = app.camera.hold.duplicate()
	var before = g.snapshot()
	var a = app.hud.book.atelier
	click("look7")
	click("hue4")
	click("comb")
	click("pose2")
	await refresh()
	click("portrait")
	await refresh()
	check(app.mode == "photo" and studio.fitting and app.art_pick == 3, "draft reaches the gallery")
	check(w.fitted == 7 and not w.looks[7][2].visible and a.drafts[7][0] == 4, "draft preserved")
	check(app.camera.full_length, "starts full length")
	key(KEY_SPACE)
	var t = app.anim.current_animation_position
	for i in 15:
		app.simulate(.05)
	check(studio.frozen and is_equal_approx(t, app.anim.current_animation_position), "hold exactly")
	key(KEY_UP)
	check(app.anim.current_animation_position > t, "scrub forward")
	key(KEY_DOWN)
	check(is_equal_approx(t, app.anim.current_animation_position), "scrub back")
	key(KEY_Q)
	check(not w.weapon().visible, "hide blade")
	for i in g.fashion.NAMES.size():
		key(KEY_X)
		app.simulate(.1)
		check(w.fitted == (i + 8) % g.fashion.NAMES.size() and not w.weapon().visible, "cycle dresses")
	check(not w.looks[7][2].visible and a.drafts[7][0] == 4, "uncommitted redesign survives comparison")
	check(is_equal_approx(t, app.anim.current_animation_position), "unmoved while changing dresses")
	key(KEY_H)
	await refresh()
	check(app.hidden and app.hud.zones.is_empty(), "no overlays")
	key(KEY_ESCAPE)
	for i in app.photo_clips.size():
		key(KEY_RIGHT)
		await refresh()
		check(app.anim.current_animation == app.photo_clips[app.art_pick], "all poses available")
	key(KEY_1)
	check(app.camera.desired < 2., "close portrait")
	key(KEY_2)
	check(app.camera.full_length, "whole costume")
	key(KEY_E)
	check(studio.expression == 1, "expression")
	key(KEY_ESCAPE)
	await refresh()
	check(app.mode == "gear" and a.index == 7 and w.fitted == 7 and a.drafts[7][0] == 4, "back to fitting")
	check(w.weapon().visible and app.camera.hold == lens, "restore weapon and original lens")
	key(KEY_T)
	key(KEY_Z)
	key(KEY_T)
	check(app.mode == "gear" and w.fitted == 6 and a.index == 6, "return to compared look")
	check(g.clock == elapsed and g.snapshot() == before, "comparison does not advance or spend")
	key(KEY_ESCAPE)
	check(
		app.mode == "play" and g.auto_hunt and w.fitted == -1 and app.hero.transform == pose,
		"return to hunt"
	)
	check(w.weapon().visible and app.camera.hold == cam, "weapon and lens restored")
	key(KEY_T)
	key(KEY_SPACE)
	key(KEY_Q)
	key(KEY_X)
	await refresh()
	check(not studio.fitting and w.fitted == -1, "regular gallery never previews other items")
	key(KEY_T)
	check(app.mode == "play" and w.weapon().visible, "no changes in combat")
	var directory = "user://qa-portraits-" + str(Time.get_ticks_usec())
	studio.folder = directory
	var sample = Image.create(13, 15, false, Image.FORMAT_RGBA8)
	sample.fill(Color.CORAL)
	var one = studio.store_image(sample, "a")
	var two = studio.store_image(sample, "a")
	check(one != "" and two != "" and one != two, "no overwrite within one second")
	for path in [one, two]:
		if not path.is_empty():
			var image = Image.load_from_file(path)
			check(image != null and image.get_size() == Vector2i(13, 15), "PNG on disk")
			DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(directory)


func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	await refresh()
	if "studio" in app:
		await checks()
	else:
		check(false, "full screen fitting")
	await app.song.release_audio()
	app.queue_free()
	for i in 5:
		await process_frame
	print("PORTRAITS ", failures.size(), " failures, ", buttons, " clicks")
	quit(int(not failures.is_empty()))
