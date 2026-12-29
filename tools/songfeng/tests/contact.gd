extends "controls.gd"
## Measure perceived weight in real time, independently of the display rate.
const Lens = preload("res://scripts/lens.gd")


func lost(hz: int, chain: int, auto: bool, count = 1, beat = 0, enabled = true):
	var cam = Lens.new()
	cam.enabled = enabled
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
	check(absf(lost(60, 1, false, 1, 0, false)) < .0001, "no time change when disabled")
	for hz in [24, 30, 60, 90, 120, 144]:
		check(
			absf(lost(hz, 3, false, 8) - heavy) < .0001, "same impulse across refresh rates and pack sizes"
		)
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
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
