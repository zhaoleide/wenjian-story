extends "controls.gd"
## Measure perceived weight in real time, independently of the display rate.
const Lens = preload("res://scripts/lens.gd")


func lost(hz: int, chain: int, auto: bool, count = 1, beat = 0, enabled = true, strength = 2):
	var cam = Lens.new()
	cam.enabled = enabled
	cam.cinema.set("hitstop", strength)
	cam.cue({"kind": "cast", "slot": 0}, auto)
	cam.cue({"kind": "effect", "slot": 0, "chain": chain, "tick": 0}, auto)
	for i in count:
		cam.cue(
			{
				"kind": "hit",
				"slot": 0,
				"critical": false,
				"direction": Vector2.UP,
				"beat": beat,
				"chain": chain
			},
			auto
		)
	var delta = 1. / hz
	var passed = 0.
	for f in hz:
		passed += cam.cinema.step(delta)
	cam.free()
	return 1. - passed


func approach():
	var g = app.game
	app.start(false)
	var s = g.foes[0]
	g.foes.assign([s])
	s.pos = g.pos + Vector2.UP * 6.73
	s.hp = 99999
	s.maximum = s.hp
	s.dazed = 10.
	g.press(0)
	app.simulate(.09, Vector2.ZERO, true)
	check(g.running and g.mode < 0 and not g.auto_hunt, "approach before swinging")
	for i in 40:
		app.simulate(.01667, Vector2.ZERO, true)
	check(g.chain == 1 and g.hit_count == 1, "first slash connects")
	for i in 61:
		app.simulate(.01667, Vector2.ZERO, true)
	check(g.hit_count >= 3 and app.hud.get("streak") >= 3, "hold to combo")
	app.simulate(2.8)
	check(app.hud.get("streak") == 0, "combo expires")
	app.start(false)
	g.press(0)
	g.advance(.06)
	g.advance(.37, Vector2.RIGHT, true)
	check(g.mode < 0 and g.pos.x > 2., "manual run interrupts auto approach")
	g.advance(.02, Vector2.ZERO, true)
	check(g.closing_in or g.mode == 0, "release movement to resume held attack")
	app.start(false)
	g.press(0)
	g.advance(.05)
	g.press(4, Vector2.DOWN)
	g.advance(.1)
	check(g.mode == 4 and g.pos.y > g.BEGIN.y, "dodge interrupts approach")
	app.start(false)
	g.foes.clear()
	g.press(0)
	app.simulate(.28, Vector2.ZERO, true)
	check(
		g.mode == 0 and app.hud.get("streak") == 0 and not app.song.lockout.has("body"),
		"whiff without rewards"
	)


func run():
	var light = lost(60, 1, false)
	var heavy = lost(60, 3, false)
	var auto = lost(60, 1, true)
	check(
		light > .025 and light < .065 and heavy > light * 1.5 and heavy < .115,
		"distinct normal, heavy beats"
	)
	check(auto < light * .5 and auto > .002, "lighter while farming")
	check(absf(lost(60, 3, false, 0)) < .0001, "swinging at air is free")
	check(absf(lost(60, 1, false, 1, -1)) < .0001, "no emphasis on damage over time")
	check(absf(lost(60, 1, false, 1, 0, false) - light) < .0001, "hitstop without moving the camera")
	check(absf(lost(60, 1, false, 1, 0, true, 0)) < .0001, "no time change with stop off")
	var brisk = lost(60, 3, false, 1, 0, false, 1)
	check(brisk > .024 and brisk < heavy * .65, "brisk timing sits between off and full")
	for hz in [24, 30, 60, 90, 120, 144]:
		check(
			absf(lost(hz, 3, false, 8) - heavy) < .0001, "same impulse across refresh rates and pack sizes"
		)
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	approach()
	app.start(false)
	var g = app.game
	var cam = app.camera
	var s = g.foes[0]
	s.hp = 99999
	s.maximum = s.hp
	s.pos = g.pos + Vector2.UP * 1.91
	s.dazed = 10.
	app.simulate(.51)
	g.cast(0)
	for f in 9:
		app.simulate(1. / 60.)
	var puppet = app.living[s.id]
	check(s.hurt > 0. and puppet.recoil.weight > .29, "recoil begins on contact frame")
	check(app.song.lockout.has("body"), "body of sound on contact")
	var was = g.clock
	app.simulate(1. / 60.)
	check(g.clock - was < .004, "blade catches briefly on hit")
	var target = cam.focus
	check((cam.position - target).length() < cam.radius - .02, "short hit push in")
	g.press(4)
	app.simulate(1. / 60.)
	check(g.mode == 4, "dodge still responsive")
	app.simulate(.02)
	was = g.clock
	app.simulate(.05)
	check(absf(g.clock - was - .05) < .0001, "dodge releases contact")
	print(
		"CONTACT ",
		failures.size(),
		" failures. Lost ms ",
		roundi(light * 1000.),
		" / ",
		roundi(heavy * 1000.),
		" / ",
		roundi(auto * 1000.)
	)
	await app.song.release_audio()
	app.queue_free()
	await process_frame
	await process_frame
	quit(int(not failures.is_empty()))
