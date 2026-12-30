extends "controls.gd"
## A visual discharge is allowed to miss. Only damage that reached a target
## should catch time or trigger the heavy low end of a thunderclap.
const Lens = preload("res://scripts/lens.gd")


func impulse(slot: int, beat: int, burst = false, auto = false, hz = 60, setting = 2, shake = true):
	var lens = Lens.new()
	lens.enabled = shake
	lens.cinema.hitstop = setting
	lens.cue(
		{
			"kind": "hit",
			"slot": slot,
			"beat": beat,
			"critical": false,
			"discharge": burst,
			"direction": Vector2.RIGHT
		},
		auto
	)
	var forward = lens.cinema.punch
	var shove = lens.cinema.recoil
	var elapsed = .0
	for i in hz:
		elapsed += lens.cinema.step(1. / hz)
	check(lens.cinema.recoil.is_zero_approx() and lens.cinema.punch == .0, "camera settles")
	lens.free()
	return [1. - elapsed, forward, shove]


func timing():
	var first = impulse(13, 0)
	var second = impulse(13, 1)
	var last = impulse(13, 2, true)
	var bolt = impulse(9, 0)
	var dash = impulse(11, 0, true)
	var jump = impulse(10, 4)
	var exploding = impulse(10, 4, true)
	check(first[0] > second[0] * 1.3 and second[0] > .005, "two distinct preparatory beats")
	check(last[0] > .108 and last[0] < .13 and last[1] > .33, "weighty third impact, bounded catch")
	check(dash[0] > bolt[0] and bolt[0] > .063, "discharge lands harder than a primer")
	check(jump[0] < .009 and exploding[0] > jump[0] * 2., "relay hops run freely until ignition")
	check(absf(bolt[2].y) > absf(bolt[2].z) * 1.65, "thunder drives down")
	check(absf(dash[2].x) > absf(dash[2].y) * 2., "dash pushes along its path")
	for rate in [24, 30, 60, 90, 144]:
		var hit = impulse(13, 2, true, false, rate)
		check(absf(hit[0] - last[0]) < .0001, "same weight at different refresh rates")
	var auto = impulse(13, 2, true, true)
	check(auto[0] < .034 and auto[1] < last[1] * .34, "reduced when farming")
	check(impulse(13, 2, true, false, 60, 0)[0] < .0001, "independent time toggle")
	var steady = impulse(13, 2, true, false, 60, 2, false)
	check(
		steady[1] == .0 and steady[2] == Vector3.ZERO and is_equal_approx(steady[0], last[0]),
		"independent motion toggle"
	)


func group(g, slot: int, beat: int, count: int):
	app.start(false, 1)
	g.events.clear()
	g.pos = Vector2.ZERO
	g.selected = null
	g.foes.resize(count)
	for i in count:
		var s = g.foes[i]
		s.hp = 999999
		s.maximum = s.hp
		s.pos = Vector2(float(i) * .251, -4.27)
		s.conductive = 6.
		s.dazed = 5.
	if count:
		g.selected = g.foes[0]
	g.cast(slot)
	if slot == 11:
		g.thunder.move(g, .511)
	g.thunder.strike(g, slot, beat)
	var effects = g.events.filter(func(e): return e.kind == "effect" and e.slot == slot)
	check(effects.size() == 1, "one thunder beat")
	if effects.is_empty():
		return
	var e = effects[0]
	var hits = g.events.filter(func(h): return h.kind == "hit" and h.slot == slot)
	var expected = mini(1, count) if slot == 10 else count
	check(
		hits.size() == expected and e.get("contacts", -1) == expected,
		"record actual hits %d / %d" % [slot, count]
	)
	check(
		e.get("bursts", -1) == (expected if slot in [10, 11] or slot == 13 and beat == 2 else 0),
		"record actual ignitions"
	)
	var principal = hits.filter(func(h): return h.get("principal", false))
	check(principal.size() == mini(1, count), "one response per pack")
	var camera = app.camera
	for h in hits:
		if not h.get("principal", false):
			camera.cue(h, false)
	check(camera.cinema.catch_left == .0, "pack members cannot multiply the impulse")
	app.sync(1. / 60.)
	check((camera.cinema.catch_left > .0) == (count > 0), "only contact can slow time")
	var fired = app.blades.arts.active.any(func(a): return a.what == "fulgurite")
	check(fired == (count > 0 and slot == 13 and beat == 2), "afterburn only for a landed final stroke")
	if not count:
		check(not g.hit_count, "whiff earns nothing")


func barrier(g):
	app.start(false, 1)
	g.events.clear()
	g.pos = Vector2.ZERO
	g.foes.resize(1)
	var s = g.foes[0]
	s.keeper = true
	s.pos = Vector2(0., -3.1)
	s.hp = g.rite.floor_hp(s)
	s.conductive = .0
	g.thunder.area(g, 9, s.pos, 0)
	check(s.conductive == .0, "protected threshold cannot receive a mark")
	s.conductive = 4.36
	g.thunder.begin(g, 10, s)
	g.thunder.jump(g)
	check(s.conductive == 4.36, "protected threshold cannot consume a mark")
	g.thunder.area(g, 13, s.pos, 2)
	check(s.conductive == 4.36, "protected threshold cannot trigger ignition")
	check(not g.events.any(func(e): return e.kind == "hit"), "protected threshold cannot be hit")


func run():
	timing()
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	var g = app.game
	g.level = 71
	g.realm = 4
	g.journal.wins.fill(1)
	for slot in range(9, 14):
		for n in [0, 1, 4]:
			group(g, slot, 2 if slot == 13 else 0, n)
	barrier(g)
	print("THUMP ", failures.size(), " failures")
	await app.song.release_audio()
	app.queue_free()
	await process_frame
	await process_frame
	quit(int(not failures.is_empty()))
