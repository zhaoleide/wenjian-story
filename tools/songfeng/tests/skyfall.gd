extends "controls.gd"
const TELL = ["nimbus", "pulse_link", "slipstream", "cage", "vortex"]


func setup(slot: int):
	var g = app.game
	app.start(false, 7)
	app.camera.vista = 0.
	g.events.clear()
	g.pos = Vector2.ZERO
	for i in g.foes.size():
		var s = g.foes[i]
		s.pos = Vector2(i * .83, -5.23)
		s.dazed = 8.
		s.maximum = 999999
		s.hp = s.maximum
		if slot in [10, 11]:
			s.conductive = 4.
	g.selected = g.foes[0]
	g.cast(slot)


func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	var g = app.game
	g.realm = 4
	g.level = 90
	g.journal.wins.fill(3)
	var camera = app.camera
	var fx = app.blades.arts
	var maximum = 0
	for q in [0, 2]:
		app.profile.options.quality = q
		for slot in range(9, 14):
			setup(slot)
			var seen = {}
			var pressure = false
			var reflected = false
			var hit = false
			var pulses = 0
			var was = false
			for frame in 139:
				app.simulate(.01667)
				var contacts = g.hit_count > 0
				for a in fx.active:
					if a.node.visible:
						seen[a.what] = true
						check(a.node.global_transform.is_finite(), "finite " + a.what)
				if camera.get("shock") != null:
					var present = camera.shock.visible and camera.shock.force > .015
					if present and not was:
						pulses += 1
					was = present
					pressure = pressure or present
					if not contacts:
						check(not pressure, "no impact before a hit")
				var wet = app.land.rain.mirrors[7].material_override
				var glow = wet.get_shader_parameter("echo")
				if glow != null:
					if not contacts:
						check(glow.w == 0., "no ground flash before hit")
					reflected = reflected or glow.w > .1
				hit = hit or contacts
				maximum = maxi(maximum, fx.active.size())
			check(hit, "damaging slot " + str(slot))
			check(seen.has(TELL[slot - 9]), "signature of " + str(slot))
			check(seen.has("surge"), "outgoing front at impact")
			check(reflected and pressure, "reflected light and pressure " + str(slot))
			if slot == 13:
				check(pulses >= 2 and seen.has("downpour"), "sky wakes again on the third beat")
			check(not was and fx.active.size() < 20, "bounded afterglow")
	check(maximum < fx.MAX_ACTIVE, "reserve capacity for drops")
	app.profile.options.shake = false
	setup(13)
	for i in 117:
		app.simulate(1. / 60.)
		if camera.get("shock") != null:
			check(not camera.shock.visible, "steady mode skips edge flash")
	app.start(false, 4)
	if camera.get("shock") != null:
		check(not camera.shock.visible, "pressure clears on travel")
	check(not fx.active.any(func(a): return a.what in TELL), "no travelling thunder")
	print("SKYFALL ", failures.size(), " failures • peak ", maximum, " / ", fx.MAX_ACTIVE)
	await app.song.release_audio()
	app.queue_free()
	await process_frame
	await process_frame
	quit(int(not failures.is_empty()))
