extends "controls.gd"


func transitions(g, lens, track):
	# A dragon's final floor markers outlive its windup. At the end of a
	# simultaneous finisher the camera normally moves back toward the hero.
	g.realm = 4
	g.level = 85
	g.journal.wins.fill(1)
	app.start(false, 14)
	g.spawn(-1)
	g.boss.phase_two = true
	g.invocation(g.boss)
	g.resolve_hazards(1.14)
	check(g.boss.warning <= .0 and not g.hazards.is_empty(), "delayed dragon marks")
	var cue = {"kind": "cast", "slot": 3, "span": 1., "at": g.pos, "to": g.pos + Vector2.UP * 4.}
	lens.cue(cue, false)
	lens.aim(1., "play", app.hero, g)
	check(lens.cinema.pull >= .0, "keep the floor visible until the last marker")
	g.hazards.clear()
	lens.cue(cue, false)
	lens.aim(1., "play", app.hero, g)
	check(lens.cinema.pull < -.04, "allow a close finish on clear ground")

	var event = {"slot": 0, "rig": "knight", "critical": true}
	track.sounds = true
	track.tick(3., false, false)
	track.contact(event)
	track.play("quake")
	check("clash" in track.lockout and "quake" in track.lockout, "contact before warp")
	app.start(false, 4)
	check(
		not track.lockout.has("quake") and track.collision_until <= track.phase,
		"arrival resets sound gates"
	)
	var playing = track.players.filter(func(p): return p.playing)
	check(
		(
			playing.all(func(p): return p.stream in [track.library.gust, track.library.jade])
			and playing.filter(func(p): return p.stream == track.library.jade).size() == 1
		),
		"first arrival silences combat and rings one lantern"
	)
	app.start(false, 4)
	check(
		track.players.all(func(p): return not p.playing or p.stream == track.library.gust),
		"lit streets silence the last encounter without ringing again"
	)
	check(
		track.day.playing and track.air.playing and "gust" in track.lockout, "keep music, wind and arrival"
	)
	app.simulate(.1, Vector2.UP)
	check(track.bed == .0, "town walks keep exploration music")
	track.contact(event)
	app.home()
	check(
		track.lockout.is_empty() and not track.players.any(func(p): return p.playing), "home clears impacts"
	)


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
		app.profile.options.hitstop = 0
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
		app.profile.options.hitstop = 2
		app.apply_display()
		g.cast(8)
		app.simulate(.127)
		app.home()
		check(lens.cinema.remaining <= .0 and lens.cinema.shot < 0 and lens.shake == 0., "no home carry")
	transitions(g, lens, track)
	if track.has_method("contact"):
		track.sounds = true
		track.tick(2., false, false)
		var e = {"slot": 0, "chain": 1, "rig": "knight", "critical": true, "beat": 0, "path": 0}
		for i in 20:
			track.contact(e)
		check(track.lockout.has("clash"), "metallic resonator")
		var clashes = track.players.filter(func(n): return n.playing and n.stream == track.library.clash)
		check(clashes.size() == 1, "mass event cap")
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
