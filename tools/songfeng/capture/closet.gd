extends SceneTree


## Capture genuine idle and action poses on the client skeleton.
func _initialize():
	call_deferred("run")


func run():
	var app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	app.tap("photo")
	app.hidden = true
	app.profile.options.quality = 1
	app.apply_display()
	var camera = app.camera
	camera.radius = 5.91
	camera.desired = camera.radius
	camera.pitch = .079
	app.simulate(.218)
	var dir = OS.get_environment("CAPTURE_DIR")
	for spec in OS.get_environment("CLOSET").split(" ", false):
		var args = spec.split("-")
		var f = int(args[0])
		var t = int(args[1])
		var r = int(args[2])
		camera.yaw = .211 if args[3] == "a" else PI - .21 if args[3] == "b" else .93
		app.wardrobe.temper.fill(10 if args.size() > 4 else 0)
		app.wardrobe.fit(r, [t, t, t, t], [f, f, f, f])
		app.simulate(.0)
		await process_frame
		await RenderingServer.frame_post_draw
		var frame = root.get_texture().get_image()
		frame.save_png(dir.path_join("closet-" + spec + ".png"))
		print("Recorded ", spec)
	await app.song.release_audio()
	app.queue_free()
	for i in 4:
		await process_frame
	quit()
