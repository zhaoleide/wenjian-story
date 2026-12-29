extends "controls.gd"


func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	app.profile.options.shake = true
	app.start(false)
	var g = app.game
	var lens = app.camera
	var track = app.song
	check(
		(
			AudioServer.get_bus_effect_count(0) > 0
			and AudioServer.get_bus_effect(0, 0) is AudioEffectHardLimiter
		),
		"peak ceiling"
	)
	var voices = ["clash", "cut", "shatter", "cinder", "quake", "snap"]
	for name0 in voices:
		var clip = track.library.get(name0)
		check(
			clip != null and clip.get_length() > .128 and clip.get_length() < 1.62, "impact voice " + name0
		)
	var target = g.foes[0]
	target.hp = 999999
	g.hit(target, 1., 0)
	check(
		g.events.filter(func(e): return e.kind == "hit").back().get("rig", "") == target.rig(),
		"target material"
	)
	app.sync(.001)
	check(lens.has_method("cue"), "camera cue")
	if lens.has_method("cue"):
		app.start(false)
		g.power = 100.
		g.cast(3)
		var start = g.clock
		var peak = .0
		var dip = 1.
		var rebound = .0
		for i in 104:
			var was = g.clock
			app.simulate(1. / 60.)
			var delta = (g.clock - was) * 60.
			dip = minf(delta, dip)
			peak = maxf(peak, absf(lens.cinema.swing))
			rebound = maxf(rebound, lens.cinema.pull)
			if i == 19:
				app.tap("pause")
				var state = [g.clock, lens.cinema.swing, lens.cinema.remaining, lens.global_transform]
				app.simulate(.461)
				check(
					state == [g.clock, lens.cinema.swing, lens.cinema.remaining, lens.global_transform],
					"pause holds shot"
				)
				app.tap("back")
		check(peak > .082 and rebound > .22 and dip < .43 and dip > .01, "orbit and temporal accent")
		check(
			(
				lens.cinema.shot < 0
				and lens.cinema.remaining <= .0
				and absf(lens.cinema.swing) < .001
				and g.clock - start > 1.414
			),
			"recover"
		)
		g.cast(8)
		for i in 17:
			app.simulate(1. / 60.)
		check(lens.cinema.swing < -.05, "opposing arc for starfall")
		var y = lens.yaw
		lens.orbit(Vector2(24., 10.), false)
		app.simulate(.028)
		check(lens.cinema.shot < 0 and lens.yaw < y and is_zero_approx(lens.cinema.swing), "manual control")
		app.start(false)
		g.cast(3)
		app.simulate(.073)
		g.cast(4)
		check(g.face.is_normalized(), "dodge uses facing fallback")
		app.simulate(.071)
		check(lens.cinema.shot < 0, "interruptible")
		app.profile.options.shake = false
		app.apply_display()
		app.start(false)
		g.cast(8)
		start = g.clock
		for i in 70:
			app.simulate(1. / 60.)
		check(
			lens.cinema.shot < 0 and lens.shake == 0. and absf(g.clock - start - 70. / 60.) < .002,
			"reduced motion"
		)
		app.profile.options.shake = true
		app.apply_display()
		g.cast(8)
		app.simulate(.127)
		app.home()
		check(lens.cinema.remaining <= .0 and lens.cinema.shot < 0 and lens.shake == 0., "no home carry")
	if track.has_method("contact"):
		track.sounds = true
		track.tick(2., false, false)
		var e = {"slot": 0, "chain": 1, "rig": "knight", "critical": true, "beat": 0, "path": 0}
		for i in 20:
			track.contact(e)
		check(track.lockout.has("clash"), "metallic resonator")
		check(
			track.players.filter(func(n): return n.stream == track.library.get("clash")).size() <= 1,
			"mass event cap"
		)
		track.sounds = false
		track.lockout.clear()
		track.contact(e)
		check(track.lockout.is_empty(), "respects mute")
	else:
		check(false, "impact audio routing")
	print("CINEMA ", failures.size(), " failures")
	await app.song.release_audio()
	app.queue_free()
	await process_frame
	await process_frame
	quit(int(not failures.is_empty()))
