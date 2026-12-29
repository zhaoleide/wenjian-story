extends "controls.gd"
## Exercise actual zoom inputs, mode transitions and disk-backed preferences.
const Album = preload("res://scripts/save.gd")
const Trial = preload("res://scripts/trial.gd")


func gesture(scale0: float):
	var touch = InputEventMagnifyGesture.new()
	touch.factor = scale0
	app._input(touch)


func save_zoom():
	var original = Album.new()
	var base = "user://probe-vista-%d-" % Time.get_ticks_usec()
	original.paths(base)
	original.options = app.profile.options.duplicate()
	original.write(app.game)
	var restored = Album.new()
	restored.paths(base)
	restored.read(Trial.new(16))
	check(restored.options.get("distance") == 36., "restore saved wide view")
	for value in [false, "b", -2., 1., 500.]:
		original.options.distance = value
		original.write(app.game)
		restored.read(Trial.new(17))
		var d = restored.options.get("distance", -1.)
		check(typeof(d) == TYPE_FLOAT and (d == 0. or (d >= 2.72 and d <= 36.)), "sanitize zoom")
	for path in [original.file, original.previous, original.temporary]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


func sides():
	var g = app.game
	var cam = app.camera
	for i in [9, 10, 12, 13]:
		for v in [Vector2(-8., 1.), Vector2(8., -1.), Vector2(3., 6.)]:
			app.start(false)
			g.selected = g.foes[0]
			g.selected.pos = g.pos + v
			g.selected.hp = 999999
			g.selected.dazed = 2.
			g.cast(i)
			for j in ceili(g.span * g.MIDPOINT[i] * 60.):
				app.simulate(1. / 60.)
			var p = app.Atlas.world(g.zone, g.selected.pos, g.selected.chest_height())
			check(cam.is_position_in_frustum(p), "side target visible " + str(v) + " " + str(i))
			check(
				cam.is_position_in_frustum(app.hero.position), "hero feet visible " + str(v) + " " + str(i)
			)
			check(
				is_equal_approx(cam.yaw, .0) and is_equal_approx(cam.desired, 7.697),
				"all offsets temporary"
			)
	app.start(false)
	cam.orbit(Vector2(4., 9.), false)
	var distance = cam.radius
	g.cast(9)
	app.simulate(.273)
	check(is_equal_approx(distance, cam.radius) and cam.cinema.manual > 0., "preserve orbit")


func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	var g = app.game
	var cam = app.camera
	g.realm = 4
	g.level = 86
	g.journal.wins.fill(4)
	sides()
	app.start(false, 1)
	check(cam.vista > 1., "opening vista on first visit")
	for i in 32:
		mouse(Vector2.ZERO, MOUSE_BUTTON_WHEEL_DOWN)
	app.simulate(.86)
	check(absf(cam.radius - 36.) < .02 and cam.vista == 0., "wheel to panorama")
	save_zoom()
	for zone in 15:
		app.start(false, zone)
		var center = app.hero.position
		var above = cam.global_position.y - center.y
		check(
			g.zone == zone and cam.vista == 0. and absf(cam.radius - 36.) < .01,
			"remember zoom at " + str(zone)
		)
		check(above > 26. and above < 38., "overlook " + str(zone))
		for p in [Vector3.FORWARD, Vector3.BACK, Vector3.RIGHT, Vector3.LEFT]:
			check(cam.is_position_in_frustum(center + p * 12.), "see 24 metre clearing " + str(zone))
	key(KEY_N)
	gesture(.37)
	key(KEY_ESCAPE)
	check(cam.desired == 36. and app.profile.options.get("distance") == 36., "inventory independent")
	gesture(1.8)
	check(is_equal_approx(cam.desired, 20.), "pinch to zoom")
	key(KEY_MINUS)
	check(cam.desired > 20., "zoom out by keyboard")
	key(KEY_EQUAL)
	check(is_equal_approx(cam.desired, 20.), "zoom in by keyboard")
	key(KEY_0)
	app.simulate(.91)
	check(absf(cam.radius - 7.697) < .02 and is_equal_approx(cam.pitch, .317), "reset to chase")
	app.zoom(-10.)
	check(is_equal_approx(cam.desired, 2.72), "preserve close-up")
	app.zoom(10.)
	app.start(true, 0)
	app.simulate(.03)
	var facing = cam.yaw
	for i in 110:
		app.simulate(.05)
	check(is_equal_approx(cam.yaw, facing), "stable overhead view while hunting")
	app.home()
	app.tap("flight")
	app.zoom(10.)
	check(app.ride.wanted >= 36., "tour wide")
	key(KEY_0)
	check(app.ride.wanted < 9., "tour reset")
	key(KEY_ESCAPE)
	app.lift()
	app.zoom(10.)
	check(app.sky.target_zoom >= 36., "flight wide")
	key(KEY_0)
	check(app.sky.target_zoom < 9., "flight reset")
	check(app.profile.options.get("distance") == 36., "air zoom independent")
	print("VISTA ", failures.size(), " failures")
	await app.song.release_audio()
	app.queue_free()
	await process_frame
	await process_frame
	quit(int(not failures.is_empty()))
