extends SceneTree
## Walk the title's seventh rehearsal. The charts and hunt use the normal
## game camera. The stills of each district use a location-specific shot.
const A = preload("res://scripts/atlas.gd")
var dst = OS.get_environment("CAPTURE_DIR")
var app


func _initialize():
	if not OS.get_cmdline_user_args().has("--probe") or dst.is_empty():
		printerr("Set CAPTURE_DIR and run with -- --probe.")
		quit(1)
		return
	if DirAccess.make_dir_recursive_absolute(dst) != OK:
		quit(1)
		return
	call_deferred("run")


func step(n: int):
	for j in n:
		app.simulate(1. / 30.)


func capture(tag):
	app.hud.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var image = root.get_texture().get_image()
	var file = dst.path_join("realm-" + tag + ".webp")
	if image.save_webp(file, true, .94) != OK:
		push_error("Unable to write " + file)
	print("Saved ", file, " ", image.get_size())


func view(tag, offset, aim, angle = 52.):
	var cam = app.camera
	var at = app.hero.position
	app.hidden = true
	cam.position = at + offset
	cam.look_at(at + aim)
	cam.fov = angle
	app.land.eye(cam.position, at)
	app.people.compose(cam, at, app.game)
	app.land.wind(7.5)
	await capture(tag)
	app.hidden = false


func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	app.profile.options.quality = 2
	app.profile.options.music = false
	app.profile.options.sound = false
	app.profile.options.night = false
	app.apply_display()
	app.lighting(.0)
	app.tap("journey")
	var g = app.game
	g.random.seed = 1092
	step(48)
	await view("bridge", Vector3(9.88, 4.42, 5.43), Vector3(-18., 2.56, 0.), 51.)
	step(90)
	await capture("arrival")
	app.tap("street")
	app.tap("address6")
	await capture("streets")
	app.tap("overland")
	for i in 720:
		if app.mode != "soar":
			break
		step(1)
		if i == 77:
			await capture("flight")
	step(65)
	app.tap("service")
	step(73)
	app.tap("bolt")
	step(14)
	await capture("wood")
	step(48)
	app.tap("judgment")
	step(23)
	await capture("trial")
	app.tap("service")
	app.tap("nextview")
	step(75)
	await capture("hunt")
	app.tap("visit")
	app.tap("site13")
	await capture("trails")
	app.tap("page1")
	await capture("challenges")
	app.tap("back")
	app.chart()
	await capture("map")
	app.tap("back")
	app.start(false, 4, Vector2(-157, 0))
	app.profile.options.night = true
	app.lighting(1.)
	step(41)
	await view("market", Vector3(-11, 4.3, 9), Vector3(-1, 2.3, -10))
	app.profile.options.night = false
	app.lighting(.0)
	for z in A.P.WILD:
		var p = A.P.site(z, 19)
		var b = A.District.at(z).landmarks[19][1] - p
		var dir = Vector3(b.x, 0, b.y).normalized()
		app.start(false, z, p)
		step(18)
		await view(
			"peak%d" % z,
			dir * -12. + dir.cross(Vector3.UP) * 5.1 + Vector3.UP * 4.72,
			dir * 24. + Vector3.UP * 4.7,
			58.
		)
	# Additional views show the expanded riverbanks in the context of
	# each area's original centre.
	for z in A.P.WILD:
		var p = A.P.channel(z, A.P.spacing(z) * (-1 if z % 2 == 0 else 1))
		var across = Vector2.DOWN if z in A.P.SWAP else Vector2.RIGHT
		var axis = Vector3(across.x, 0., across.y)
		app.start(false, z, p - across * 11.2)
		step(18)
		await view(
			"river%d" % z,
			axis * (-8.) + axis.cross(Vector3.UP) * 5. + Vector3.UP * 6.2,
			axis * 23. + Vector3.UP * 2.9,
			61.
		)
		if z in [1, 5, 6]:
			app.start(false, z, Vector2(0., -21.))
			step(17)
			await view("front%d" % z, Vector3(9., 6., 10.), Vector3(0., 4., -20.), 56.)
	app.start(false, 6, Vector2(0., -46.))
	step(6)
	await view("crown", Vector3(-8.5, 4.85, -3.1), Vector3(9., -.7, 1.4), 63.)
	app.start(false, 2, Vector2(4., -29.))
	step(5)
	await view("hull", Vector3(11., 3.9, 4.1), Vector3(-4., 1.7, -10.), 61.)
	await app.song.release_audio()
	app.queue_free()
	for i in 3:
		await process_frame
	quit()
