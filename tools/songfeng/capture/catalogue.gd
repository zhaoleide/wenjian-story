extends SceneTree
## Generate a matching set of stills from the player rig, with identical camera,
## animation, equipment visibility and illumination on each page. No save is read.
const Book = preload("res://scripts/collection.gd")


func _initialize():
	call_deferred("shoot")


func shoot():
	var dir = OS.get_environment("CAPTURE_DIR")
	if dir.is_empty():
		push_error("Set CAPTURE_DIR")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(dir)
	var app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	app.tap("photo")
	app.hidden = true
	app.profile.options.quality = 2
	app.apply_display()
	var g = app.game
	var camera = app.camera
	camera.radius = 6.045
	camera.desired = camera.radius
	camera.pitch = .047
	var data = {
		"realm": g.REALMS,
		"level": g.LEVELS,
		"robe": g.ROBES,
		"detail": Book.NAMES,
		"skill": g.SKILLS.slice(4, 9),
		"grade": g.RANKS,
		"sets": g.SETS,
		"type": g.EQUIPMENT,
		"palette": app.wardrobe.DYES
	}
	var index = FileAccess.open(dir.path_join("index.json"), FileAccess.WRITE)
	index.store_string(JSON.stringify(data))
	index.close()
	app.simulate(.228)
	for side in ["front", "rear"]:
		camera.yaw = .129 if side == "front" else PI - .123
		for realm in 5:
			for tier in range(-1, 5):
				app.wardrobe.fit(realm, [tier, tier, tier, tier])
				app.simulate(.0)
				await process_frame
				await RenderingServer.frame_post_draw
				var frame = root.get_texture().get_image()
				var name = "%s-%d-%d.webp" % [side, realm, tier + 1]
				var error = frame.save_webp(dir.path_join(name), true, .923)
				if error != OK:
					push_error(name + " " + error_string(error))
					quit(1)
					return
			print("Recorded ", side, " / ", realm)
	await app.song.release_audio()
	app.queue_free()
	for i in 4:
		await process_frame
	quit()
