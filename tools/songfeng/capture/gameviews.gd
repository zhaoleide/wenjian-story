extends SceneTree
var app
var target = ""


func _initialize():
	call_deferred("run")


func progress(t, move = Vector2.ZERO, pressed = false):
	while t > .0001:
		var s = minf(t, 1. / 60.)
		app.simulate(s, move, pressed)
		t -= s


func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	if OS.has_environment("DETAIL"):
		app.profile.options.quality = clampi(int(OS.get_environment("DETAIL")), 0, 2)
		app.apply_display()
	app.hud.metrics = OS.has_environment("SHOW_FPS")
	if app.get("game") == null:
		print("Missing game scene")
		quit(1)
		return
	app.set_process(false)
	var g = app.game
	if OS.has_environment("TOUR_PREFIX"):
		target = OS.get_environment("TOUR_PREFIX")
	if OS.has_environment("MOON"):
		app.tap("night")
		app.lighting(1.)
	progress(.721)
	await shot("home")
	app.tap("photo")
	app.tap("closeup")
	progress(.814)
	await shot("portrait")
	app.tap("back")
	app.tap("enter")
	progress(.752)
	await shot("play")
	app.tap("lance")
	progress(.239)
	await shot("swords")
	progress(.95, Vector2.UP)
	app.tap("spin")
	progress(.356)
	await shot("sweep")
	progress(.374)
	app.tap("auto")
	var queen = false
	var signs = false
	var sky = false
	var cleared = false
	for i in range(2691):
		progress(1. / 60.)
		if not signs and not app.blades.warnings.is_empty() and i > 74:
			signs = true
			await shot("warning")
		if not queen and g.boss and g.boss.age > .622 and g.boss.pos.distance_to(g.pos) < 5.4:
			queen = true
			await shot("queenplay")
		if not sky and g.mode == 3 and g.elapsed > .661 and g.boss:
			sky = true
			await shot("heaven")
		if g.stage >= 2 and g.next_gate > 0 and g.next_gate < 1.09:
			cleared = true
			await shot("clear")
			break
	print("Trial ", g.kills, " fields ", g.stage, " drops ", g.last_items.size(), " cleared ", cleared)
	app.tap("gear")
	progress(.926)
	await shot("gear")
	app.tap("back")
	app.tap("pause")
	progress(.12)
	await shot("pause")
	await app.song.release_audio()
	app.queue_free()
	for i in 4:
		await process_frame
	quit(0)


func shot(tag):
	if OS.has_environment("VIEWS") and tag not in OS.get_environment("VIEWS").split(" "):
		return
	app.hud.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var image = root.get_texture().get_image()
	var rc = image.save_png(capture_path(target + "game-" + tag + ".png"))
	print(
		"SAVED ",
		tag,
		" ",
		image.get_size(),
		" rc=",
		rc,
		" draws=",
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		" triangles=",
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
		" shadow=",
		root.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),
		" 3D=",
		Vector2i(Vector2(image.get_size()) * root.scaling_3d_scale),
		" ms ",
		Time.get_ticks_msec()
	)


func capture_path(file_name: String) -> String:
	var target_dir = OS.get_environment("CAPTURE_DIR")
	if target_dir.is_empty():
		target_dir = ProjectSettings.globalize_path("res://../")
	return target_dir.path_join(file_name)
