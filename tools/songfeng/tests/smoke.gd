extends SceneTree

var errors = []
var app


func _initialize():
	call_deferred("run")


func check(yes, msg):
	if not yes:
		errors.append(msg)
		print("FAIL ", msg)


func key(code):
	var k = InputEventKey.new()
	k.physical_keycode = code
	k.pressed = true
	app._input(k)


func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	if not app or app.get("game") == null:
		quit(1)
		return
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	check(app.hero and app.anim and app.rig and app.sword >= 0, "hero imported")
	check(app.mode == "home", "home menu")
	key(KEY_SPACE)
	app.simulate(.0166)
	check(app.mode == "play" and not app.game.auto_hunt and app.living.size() >= 4, "manual play")
	app.simulate(.17, Vector2.UP)
	key(KEY_Q)
	app.simulate(.213)
	check(app.game.cooldowns[1] > .5 and app.anim.current_animation == "Thrust", "Thrust and cooldown")
	key(KEY_ESCAPE)
	var stamp = app.game.clock
	app.simulate(.591)
	check(app.game.clock == stamp and app.mode == "pause", "paused simulation")
	app.tap("quality")
	app.tap("music")
	app.tap("sound")
	key(KEY_ESCAPE)
	key(KEY_T)
	app.tap("closeup")
	app.simulate(.391)
	check(app.mode == "photo" and app.camera.radius < 1.92 and app.game.clock == stamp, "photo freezes time")
	key(KEY_RIGHT)
	app.simulate(.129)
	check(app.anim.current_animation == "Run", "pose choice")
	key(KEY_T)
	check(app.mode == "play", "exit portrait")
	key(KEY_B)
	app.simulate(.1)
	key(KEY_B)
	app.simulate(.2)
	key(KEY_U)
	var maximum = 0
	var peaks = 0
	for i in range(1360):
		app.simulate(.033333)
		maximum = max(maximum, app.blades.flakes.size())
		peaks = max(peaks, app.actors.get_child_count())
		if i % 21 == 0:
			await process_frame
	print(
		"tour ",
		app.game.kills,
		" kills, floor ",
		app.game.stage,
		" lvl ",
		app.game.level,
		" peak effects ",
		maximum,
		" actors ",
		peaks
	)
	check(app.game.stage >= 2 and app.game.kills >= 7, "Live automatic play")
	check(
		app.dead.size() < 8 and app.blades.drops.size() < 8 and app.blades.warnings.size() < 9,
		"Effects retire"
	)
	key(KEY_ESCAPE)
	app.tap("home")
	app.simulate(.45)
	check(app.mode == "home" and app.living.is_empty(), "Home cleanup")
	app.tap("farm")
	app.simulate(.13)
	check(app.game.auto_hunt, "Start in auto")
	app.simulate(.082, Vector2.RIGHT)
	check(not app.game.auto_hunt, "Manual takeover")
	app.home()
	await process_frame
	await app.song.release_audio()
	app.queue_free()
	await process_frame
	print("SMOKE ", errors.size(), " problems")
	quit(0 if errors.is_empty() else 1)
