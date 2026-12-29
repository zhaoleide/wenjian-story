extends SceneTree
## Exercise the real key and pointer paths, including HUD panels and click targets.
var app
var failures = []
var buttons = 0


func check(ok, why: String):
	if not ok:
		print("FAIL ", why)
		failures.append(why)


func _initialize():
	call_deferred("run")


func key(code):
	var k = InputEventKey.new()
	k.pressed = true
	k.physical_keycode = code
	app._input(k)


func mouse(point: Vector2, kind = MOUSE_BUTTON_LEFT):
	var m = InputEventMouseButton.new()
	m.position = point
	m.button_index = kind
	m.pressed = true
	app._input(m)
	m.pressed = false
	app._input(m)


func click(id: String):
	for zone in app.hud.zones:
		if zone.id != id or zone.mode != app.mode:
			continue
		var center = zone.rect.get_center()
		check(app.hud.action_at(center) == id, "no overlapping control at " + id)
		mouse(center)
		buttons += 1
		return
	check(false, "missing control " + id + " on " + app.mode)


func refresh():
	app.simulate(.04)
	app.hud.queue_redraw()
	await process_frame
	await process_frame
	for zone in app.hud.zones:
		check(
			(
				zone.rect.position.x >= 0.
				and zone.rect.position.y >= 0.
				and zone.rect.end.x <= app.hud.width
				and zone.rect.end.y <= app.hud.height
			),
			zone.id + " inside viewport"
		)


func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	var game = app.game
	await refresh()
	if app.hud.zones.is_empty():
		print("FAIL HUD not drawn")
		quit(1)
		return
	click("night")
	check(app.profile.options.night, "home time of day")
	click("photo")
	await refresh()
	click("closeup")
	app.simulate(.82)
	check(app.camera.radius < 1.85, "portrait")
	click("next")
	key(KEY_LEFT)
	check(app.art_pick == 0, "pose cycle")
	click("fullshot")
	key(KEY_H)
	await refresh()
	check(app.hidden and app.hud.zones.is_empty(), "hidden HUD cannot be clicked")
	key(KEY_ESCAPE)
	check(app.mode == "photo" and not app.hidden, "show HUD before leaving")
	key(KEY_ESCAPE)
	await refresh()
	click("flight")
	await refresh()
	check(app.mode == "flight" and app.ride.visible, "flight menu")
	click("hold")
	var at = app.ride.travelled
	var drag = InputEventMouseButton.new()
	drag.pressed = true
	drag.button_index = MOUSE_BUTTON_RIGHT
	app._input(drag)
	var motion = InputEventMouseMotion.new()
	motion.relative = Vector2(-109., 51.)
	app._input(motion)
	drag.pressed = false
	app._input(drag)
	mouse(Vector2.ZERO, MOUSE_BUTTON_WHEEL_UP)
	app.simulate(.41)
	check(
		at == app.ride.travelled and app.ride.look.length() > .5 and app.ride.wanted < 7.,
		"hover, orbit and zoom"
	)
	key(KEY_C)
	check(not app.ride.controls and app.ride.pan == Vector2.ZERO, "restore chase view")
	key(KEY_SPACE)
	check(not app.ride.halted, "resume flight")
	key(KEY_F)
	await refresh()
	click("enter")
	await refresh()
	check(app.mode == "play" and not game.auto_hunt, "manual play")
	var foe = game.foes[0]
	var p = app.camera.unproject_position(Vector3(foe.pos.x, .93 * foe.size(), foe.pos.y))
	mouse(p)
	check(game.selected == foe and game.pursuing, "click world enemy")
	key(KEY_TAB)
	check(game.selected != foe, "Tab changes lock")
	click("lance")
	app.simulate(.091)
	check(game.cooldowns[1] > 2.1, "cast from skill bar")
	click("auto")
	check(game.auto_hunt, "click auto hunt")
	for i in 390:
		app.simulate(1. / 30.)
	var start = game.clock
	click("flight")
	app.simulate(.15)
	key(KEY_ESCAPE)
	check(game.clock == start and game.auto_hunt, "return to hunt from flight")
	key(KEY_B)
	await refresh()
	check(app.mode == "gear" and game.gear[0] > 0, "gear after kills")
	var prior = game.gear[0]
	var cost = game.forge_cost(0)
	game.funds = cost
	click("forge0")
	check(game.gear[0] == prior + 1 and game.funds == 0, "forge debits once")
	click("forge0")
	check(game.gear[0] == prior + 1 and game.funds == 0, "insufficient jade")
	click("back")
	check(game.clock == start and game.auto_hunt, "inventory freezes hunt")
	key(KEY_ESCAPE)
	await refresh()
	check(app.mode == "pause", "settings")
	var original = app.profile.options.duplicate()
	for option in ["music", "sound", "numbers", "hints", "shake", "night"]:
		click(option)
		check(app.profile.options[option] != original[option], option + " toggle")
	for i in 3:
		click("quality")
		check(app.profile.options.quality == (original.quality + i + 1) % 3, "quality steps")
	for i in 3:
		click("hitstop")
		var strength = (2 + i + 1) % 3
		check(
			(
				app.profile.options.get("hitstop", -1) == strength
				and app.camera.cinema.get("hitstop") == strength
			),
			"hitstop without camera motion"
		)
	click("stats")
	check(app.hud.metrics, "stats panel")
	key(KEY_F3)
	check(not app.hud.metrics, "stats key")
	click("home")
	await refresh()
	check(app.mode == "home" and app.living.is_empty(), "home clears enemies")
	click("farm")
	app.simulate(.11)
	check(app.mode == "play" and game.auto_hunt, "home farm")
	app.simulate(.05, Vector2.LEFT)
	check(not game.auto_hunt, "movement overrides hunt")
	print(
		"INPUT ", failures.size(), " failures, ", buttons, " clicks, ", app.hud.width, " x ", app.hud.height
	)
	await app.song.release_audio()
	app.queue_free()
	for i in 4:
		await process_frame
	quit(0 if failures.is_empty() else 1)
