extends SceneTree
## From the actual 6 shortcut, record the opening crossing, the survey
## and first fight. Then use a dedicated camera for the landmarks.
var dst = OS.get_environment("CAPTURE_DIR")
var app
var g


func _initialize():
	if not OS.get_cmdline_user_args().has("--probe") or dst.is_empty():
		printerr("Set CAPTURE_DIR and run with -- --probe.")
		quit(1)
		return
	if DirAccess.make_dir_recursive_absolute(dst) != OK:
		quit(1)
		return
	call_deferred("run")


func frame(tag: String):
	app.hud.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var pic = root.get_texture().get_image()
	var filename = dst.path_join("storm-" + tag + ".webp")
	if pic.save_webp(filename, true, .94) != OK:
		push_error("Unable to write " + filename)
	print("Saved ", filename, " ", pic.get_size())


func step(ticks: int):
	for i in ticks:
		app.simulate(1. / 30.)


func landmark(tag: String, location: Vector2, offset: Vector3, view: Vector3):
	app.start(false, 7, location)
	app.hidden = true
	if tag == "guard":
		# Stage a clear view of the leader before the first strike.
		for spirit in g.foes.duplicate():
			spirit.hp = 0
			g.fell(spirit)
		step(38)
	step(17)
	var cam = app.camera
	cam.position = app.hero.position + offset
	cam.look_at(app.actors.position + view)
	cam.fov = 55.
	app.land.eye(cam.position, app.hero.position)
	app.land.wind(2.7)
	await frame(tag)


func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	app.profile.options.quality = 2
	app.profile.options.music = false
	app.profile.options.sound = false
	app.apply_display()
	app.tap("plain")
	g = app.game
	g.random.seed = 1805
	step(41)
	await frame("crossing")
	app.tap("visit")
	app.tap("local16")
	step(1)
	await frame("survey")
	app.tap("back")
	step(332)
	await frame("approach")
	step(67)
	await frame("forest")
	step(28)
	await frame("hunt")
	# Use the same outfit for the three landscape views.
	g.wild.plain.cleared = 4095
	g.wild.plain.wins[0] = 1
	await landmark("plain", Vector2(-84, 0), Vector3(12., 5.4, 5.), Vector3(-103., 4., 0.))
	await landmark("village", Vector2(-161, -100), Vector3(3., 6., 14.), Vector3(-174., 7., -128.))
	await landmark("summit", Vector2(176., -149.), Vector3(13., 11., 29.), Vector3(176., 43., -152.))
	await landmark("guard", Vector2(112., 92.), Vector3(3., 2.7, 6.), Vector3(112., 6.32, 87.))
	await app.song.release_audio()
	app.queue_free()
	for i in 4:
		await process_frame
	quit()
