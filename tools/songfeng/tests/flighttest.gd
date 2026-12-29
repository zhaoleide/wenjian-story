extends SceneTree
var app
var mistakes = []


func _initialize():
	call_deferred("run")


func check(condition: bool, why: String):
	if not condition and why not in mistakes:
		print("FAIL ", why)
		mistakes.append(why)


func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	app.tap("farm")
	for i in 187:
		app.simulate(.016)
	var before = app.game.snapshot()
	var pos = app.hero.position
	var time = app.game.clock
	app.tap("flight")
	if app.mode != "flight":
		print("FAIL no flight tour")
		quit(1)
		return
	var ride = app.ride
	var prev = app.hero.position
	var highest = 0.
	for i in range(2001):
		app.simulate(.033333)
		highest = maxf(highest, app.hero.position.y)
		check(app.hero.position.distance_to(prev) < .6, "smooth movement")
		check(app.hero.position.y > .27, "stays above stone")
		check(app.game.clock == time, "freezes combat")
		check(app.anim.current_animation == "Fly", "sword riding animation")
		check(not app.camera.is_position_behind(app.hero.position), "camera sees traveller")
		if i % 41 == 0:
			await process_frame
		prev = app.hero.position
	check(highest > 10. and ride.laps >= 1, "circuit over towers")
	app.tap("hold")
	var distance = ride.travelled
	app.simulate(.3)
	check(distance == ride.travelled, "pause flight")
	app.tap("night")
	app.simulate(1.77)
	check(app.land.dusk > .95, "moonlit courtyard")
	app.tap("back")
	app.simulate(.0)
	check(
		app.mode == "play" and not app.ride.visible and app.game.auto_hunt and app.actors.visible,
		"return to auto hunt"
	)
	check(
		app.hero.position.distance_to(pos) < .001 and app.game.snapshot() == before,
		"unchanged origin and rewards"
	)
	app.simulate(.06)
	check(app.game.clock > time, "resume")
	app.home()
	app.tap("flight")
	app.tap("back")
	check(app.mode == "home" and app.hero.position.length() < .026, "home tour restores title")
	print("FLIGHT ", mistakes.size(), " failures. Path ", ride.length, " m, height ", highest)
	await app.song.release_audio()
	app.queue_free()
	for i in 4:
		await process_frame
	quit(0 if mistakes.is_empty() else 1)
