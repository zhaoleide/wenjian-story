extends "controls.gd"
## Check the actual controller, clip, combat event and renderer as one path.
const Filament = preload("res://scripts/filament.gd")


func geometry():
	for cheap in [false, true]:
		var arc = Filament.new().bake(355, cheap)
		var mesh = arc.surface_get_arrays(0)
		var v = mesh[Mesh.ARRAY_VERTEX]
		var end = 32 if cheap else 64
		check(v.size() > (end + 1) * 2, "branching arc")
		check(
			v[0].is_equal_approx(Vector3.ZERO) and v[end * 2].is_equal_approx(Vector3.BACK), "pinned tips"
		)
		for u in v:
			if not u.is_finite() or not arc.custom_aabb.has_point(u):
				check(false, "valid arc bounds")
				break


func run():
	geometry()
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	var g = app.game
	g.realm = 4
	g.level = 93
	g.journal.wins.fill(2)
	var fx = app.blades.arts
	for quality in [0, 2]:
		app.profile.options.quality = quality
		for i in range(9, 14):
			var styles = {}
			for path in 3:
				app.start(false, 1)
				g.switch_art(i, path)
				g.selected = g.foes[0]
				for j in g.foes.size():
					var s = g.foes[j]
					s.pos = g.pos + Vector2(j * 2.1, -4.1)
					s.hp = 999999
					s.maximum = s.hp
					s.dazed = 10.
				key(KEY_4 + i - 9)
				app.simulate(.054)
				check(app.anim.current_animation == g.ACTS[i], "key to pose " + str(i))
				var arcs = 0
				var rings = 0
				var curve = ""
				var origin = false
				var wire = false
				for frame in 64:
					app.simulate(.033)
					for m in fx.active:
						if not m.node.visible:
							continue
						check(m.node.transform.is_finite(), "finite " + m.what)
						if m.what == "current":
							arcs += 1
							var end = m.node.transform * Vector3.BACK
							check(end.distance_to(m.end) < .002, "mesh reaches tip")
							if i == 10 and app.blades.history.size() > 0 and m.age < .05 and m.spin == 1.:
								origin = m.birth.distance_to(app.blades.history.back().b) < .005
							curve += str(m.ink)
						if m.what == "pulse_link" and m.age < .06 and app.blades.history.size():
							if m.birth.distance_to(app.blades.history.back().b) < .004:
								wire = true
							check(
								(m.node.transform * Vector3.BACK).distance_to(m.end) < .002,
								"coil is pinned"
							)
						if m.what == "circle":
							rings += 1
					check(fx.active.size() <= fx.MAX_ACTIVE, "shared actor limit")
				check(arcs > 0 and g.hit_count > 0, "lightning and damage " + str(i))
				if i == 10:
					check(origin, "relay originates at sword")
					check(wire, "coil tracks the tip on its first jump")
				if i == 12:
					check(rings > 18, "sustained ground seal")
				check(
					(
						"gather" in app.song.lockout
						and ("clap" in app.song.lockout or "arc" in app.song.lockout)
					),
					"windup and release"
				)
				styles[curve] = true
			check(styles.size() == 3, "distinct branches " + str(i))
		app.start(false, 4)
		check(
			not fx.active.any(func(m): return m.what in ["current", "circle"]), "no lightning after travel"
		)
	for i in range(9, 14):
		app.start(false, 0)
		await refresh()
		click(["bolt", "relay", "flash", "prison", "judgment"][i - 9])
		app.simulate(.05)
		check(g.mode == i, "click action " + str(i))
	app.start(false, 0)
	g.realm = 0
	await refresh()
	for id in ["flash", "prison", "judgment"]:
		click(id)
		app.simulate(.05)
		check(g.mode < 0 and app.hud.alert_age > .0, "locked hotkey")
	await app.song.release_audio()
	app.queue_free()
	await process_frame
	await process_frame
	print("STORMFX ", failures.size(), " failures")
	quit(int(not failures.is_empty()))
