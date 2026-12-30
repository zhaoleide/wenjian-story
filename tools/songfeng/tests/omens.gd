extends "controls.gd"


func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	var controller = app.blades.get("constellation")
	check(controller != null, "stage effects")
	for clip in ["conch", "drum", "sunbird", "orbit"]:
		check(app.song.library.has(clip) and app.song.library[clip].get_length() > .5, "sound " + clip)
	if controller:
		var g = app.game
		g.level = 96
		g.realm = 4
		g.hunts.exhibition = true
		var nodes = []
		for i in [0, 1, 2, 3, 4, 5]:
			app.profile.options.distance = 18. if i == 3 else .0
			app.start(false, g.hunts.site(i), Vector2.INF, false, -1, i)
			check(app.camera.desired == 18. if i == 3 else app.camera.desired >= 12., "camera")
			var b = g.boss
			for j in 17:
				app.simulate(.1)
			check(controller.ward.visible and app.blades.warnings.size() > 2, "windup")
			g.hit(b, 100000., 9)
			app.simulate(.06)
			check(controller.ward.visible and controller.linked >= 2, "active seals")
			for s in g.foes:
				if s != b:
					g.hit(s, 100000., 0)
			for j in 8:
				app.simulate(.086)
			check(not controller.ward.visible and not controller.linked, "released")
			var k = mini(i, 3)
			g.hunts.score(g, i, 240)
			g.hunts.equip(k)
			app.simulate(.03)
			check(controller.charm.visible and controller.charm.is_visible_in_tree(), "worn")
			g.hunts.equip(-1)
			app.simulate(.03)
			check(not controller.charm.visible, "removed")
			app.blades.wipe()
			await process_frame
			await process_frame
			nodes.append(controller.get_child_count())
		check(nodes.max() == nodes.min() and not controller.ward.visible, "bounded")
	print("OMENS ", failures.size(), " failures")
	await app.song.release_audio()
	app.queue_free()
	for i in 3:
		await process_frame
	quit(int(not failures.is_empty()))
