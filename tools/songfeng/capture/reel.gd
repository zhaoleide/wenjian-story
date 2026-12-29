extends SceneTree
## Record a repeatable playthrough with the real actors, spells, rewards and audio.
## Godot Movie Maker writes one 1/24 s simulation step per frame on slow hardware.
const FPS = 24
const DT = 1. / FPS
var app
var frame = 0
var dry = false


func _initialize():
	call_deferred("show")


func advance(count: int, direction = Vector2.ZERO):
	for j in count:
		app.simulate(DT, direction)
		if not dry or frame % 24 == 0:
			await process_frame
		frame += 1
		if frame % 24 == 0:
			print(
				"Frame ",
				frame,
				" ",
				app.mode,
				" ",
				app.game.kills,
				" kills, ",
				app.game.level,
				" lvl, floor ",
				app.game.stage,
				" boss ",
				app.game.boss != null,
				" ",
				Time.get_ticks_msec(),
				" ms"
			)


func show():
	dry = DisplayServer.get_name() == "headless"
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	app.song.rng.seed = 1307
	await advance(49)
	app.tap("photo")
	app.tap("closeup")
	for i in 72:
		app.camera.yaw = lerpf(.306, -.231, smoothstep(.0, 1., i / 71.))
		if i == 16:
			app.tap("night")
		if i == 27:
			app.hidden = true
		await advance(1)
	app.tap("back")
	app.tap("flight")
	app.ride.travelled = app.ride.SPEED * 3.254
	app.ride.t = 3.254
	await advance(47)
	app.hidden = true
	await advance(12)
	app.tap("night")
	await advance(111)
	app.tap("back")
	app.tap("enter")
	await advance(19)
	app.tap("lance")
	await advance(6)
	await advance(22, Vector2.UP)
	app.tap("spin")
	await advance(17)
	app.tap("auto")
	var start = frame
	var g = app.game
	while frame - start < 538 and not (g.stage > 1 and g.next_gate < .79):
		await advance(1)
	if g.stage < 2:
		print("Missed the boss in this run")
	await advance(5)
	app.tap("gear")
	await advance(42)
	print("Finish ", frame, " at stage ", g.stage, "  ", g.gear)
	await app.song.release_audio()
	app.queue_free()
	for i in 4:
		await process_frame
	quit()
