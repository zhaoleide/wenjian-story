extends SceneTree


## The gameplay camera on arrival, an unobstructed sightseeing angle or a view from the air.
func _initialize():
	call_deferred("run")


func run():
	var app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	var dir = OS.get_environment("CAPTURE_DIR")
	var g = app.game
	g.level = 82
	g.realm = 4
	g.journal.wins.fill(1)
	app.profile.options.quality = 1
	var cam = app.camera
	for spec in OS.get_environment("REGIONS").split(" ", false):
		var k = spec.to_int()
		app.start(false, k)
		app.hidden = not spec.contains("hud")
		app.profile.options.night = spec.contains("n")
		app.lighting(1. if app.profile.options.night else .0)
		app.simulate(.71)
		if spec.contains("wide"):
			cam.pitch = .111
			cam.radius = 9.2
			cam.desired = 9.2
		app.simulate(.031)
		if spec.contains("air"):
			var p = app.actors.position
			cam.position = p + Vector3(19, 39, 43)
			cam.look_at(p + Vector3.UP * 3.21)
			cam.fov = 56.
			app.land.eye(cam.position, app.hero.position)
		await process_frame
		await RenderingServer.frame_post_draw
		var frame = root.get_texture().get_image()
		frame.save_png(dir.path_join("zone" + spec + ".png"))
		print("Region ", spec)
	await app.song.release_audio()
	app.queue_free()
	for j in 4:
		await process_frame
	quit()
