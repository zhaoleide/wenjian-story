extends SceneTree
var app


func _initialize():
	call_deferred("run")


func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	if OS.has_environment("DETAIL"):
		app.profile.options.quality = clampi(int(OS.get_environment("DETAIL")), 0, 2)
		app.apply_display()
	app.hud.metrics = OS.has_environment("SHOW_FPS")
	app.set_process(false)
	app.tap("flight")
	var a = app.ride
	if OS.has_environment("MOON"):
		app.tap("night")
		app.lighting(1.)
	var count = int(OS.get_environment("SHOTS")) if OS.has_environment("SHOTS") else 14
	for i in range(count):
		if OS.has_environment("PICKS") and str(i) not in OS.get_environment("PICKS").split(" "):
			continue
		a.travelled = a.length * float(i) / count
		a.t = a.travelled / a.SPEED - .924
		a.halted = true
		if i == 1:
			a.orbit(Vector2(-270., 20.))
			a.zoom(-.192)
		elif i == 2:
			a.reset_view()
		for j in range(21):
			app.simulate(.044)
		if i == 1:
			app.hidden = true
		elif i == 2:
			app.hidden = false
		app.hud.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		var tag = "view%02d" % i
		var path = capture_path(OS.get_environment("TOUR_PREFIX") + tag + ".png")
		var rc = root.get_texture().get_image().save_png(path)
		print(tag, " ", rc, " at ", a.mount.position.snapped(Vector3.ONE * .1), " ms ", Time.get_ticks_msec())
	await app.song.release_audio()
	app.queue_free()
	for i in 4:
		await process_frame
	quit()


func capture_path(file_name: String) -> String:
	var target_dir = OS.get_environment("CAPTURE_DIR")
	if target_dir.is_empty():
		target_dir = ProjectSettings.globalize_path("res://../")
	return target_dir.path_join(file_name)
