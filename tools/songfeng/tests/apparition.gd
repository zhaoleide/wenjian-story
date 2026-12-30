extends "controls.gd"


func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	var g = app.game
	g.level = 75
	g.realm = 4
	g.journal.wins.fill(2)
	app.start(false, 12)
	check(app.hud.subheading.contains("雷印"), "teaches seal goal")
	var dragon = app.land.rain.get("dragon")
	check(dragon != null, "summoned dragon")
	if dragon != null:
		check(not dragon.visible, "hidden in first hall")
		for s in g.foes:
			s.hp = 1
			g.hit(s, 1., 0)
		app.simulate(.06)
		check(dragon.is_visible_in_tree(), "wakes during second wave")
		check(app.hud.announcement.contains("龙"), "summon title")
		check(
			(
				dragon.spine.get_bone_count() >= 22
				and dragon.body.skin.get_bind_count() == dragon.spine.get_bone_count()
			),
			"continuous spine"
		)
		var data = dragon.body.mesh.surface_get_arrays(0)
		var mass = data[Mesh.ARRAY_WEIGHTS]
		var blended = 0
		for i in range(0, mass.size(), 4):
			check(absf(mass[i] + mass[i + 1] - 1.) < .002, "normalized weights")
			if mass[i] > .11 and mass[i + 1] > .11:
				blended += 1
		check(blended > 500, "blended joints")
		var start = dragon.spine.get_bone_pose(9)
		for frame in 92:
			app.simulate(.01667)
		check(not start.is_equal_approx(dragon.spine.get_bone_pose(9)), "coiling body")
		start = dragon.spine.get_bone_pose(9)
		app.open_panel("pause")
		app.simulate(.3)
		check(start.is_equal_approx(dragon.spine.get_bone_pose(9)), "world freezes in pause")
		app.resume_game()
		for mode in ["gear", "photo", "story"]:
			app.open_panel(mode)
			app.simulate(.02)
			check(not dragon.is_visible_in_tree(), "stage is clear for " + mode)
			app.resume_game()
			check(dragon.is_visible_in_tree(), "restore coiling dragon")
			check(start.is_equal_approx(dragon.spine.get_bone_pose(9)), "resume frame")
		g.spawn(-1)
		g.boss.delay = 30.
		for frame in 38:
			app.simulate(.02)
		check(g.hazards.size() >= 3 and dragon.jaw.rotation.x > .09, "mouth opens before breath")
		check(app.hud.alert.contains("红圈"), "sweep hint")
		var connected = false
		for frame in 98:
			app.simulate(.02)
			for a in app.blades.arts.active:
				if a.what == "current" and a.age < .061 and a.birth.distance_to(dragon.mouth()) < 1.02:
					connected = true
			for i in range(1, dragon.spine.get_bone_count()):
				var bone = dragon.spine.get_bone_pose(i)
				var gap = bone.origin.distance_to(dragon.spine.get_bone_pose(i - 1).origin)
				check(bone.is_finite() and gap > .42 and gap < 1.85, "contiguous curve")
		check(connected, "red arc from mouth reaches telegraph")
		g.vault.charge = 3
		app.simulate(.02)
		check(app.hud.announcement.contains("反击") and g.vault.reversed, "turn the dragon")
		var nearest = INF
		var longest = 0.
		var bend = 0.
		for j in 568:
			# Dash below the chin, then circle behind it. No joint can flip
			# or shorten a painted section to make room for a turn.
			g.pos = Vector2(cos(j * .119), sin(j * .127)) * 16. if j % 50 < 41 else Vector2(5.47, -9.55)
			dragon.pose(g, .097)
			for k in range(1, dragon.BONES):
				var a = dragon.spine.get_bone_pose(k - 1)
				var b = dragon.spine.get_bone_pose(k)
				var gap = a.origin.distance_to(b.origin)
				nearest = minf(nearest, gap)
				longest = maxf(longest, gap)
				bend = maxf(bend, a.basis.z.angle_to(b.basis.z))
		check(longest - nearest < .061, "no stretch when turning")
		check(bend < 1.129, "continuous neck tangents")
		g.conclude(false)
		app.simulate(.02)
		check(not dragon.visible, "settle dragon")
		g.retry()
		app.simulate(.1)
		check(not dragon.visible, "no old attack after retry")
		app.start(false, 7)
		check(not dragon.is_visible_in_tree(), "outdoors")
	print("APPARITION ", failures.size(), " failures")
	await app.song.release_audio()
	app.queue_free()
	await process_frame
	await process_frame
	quit(int(not failures.is_empty()))
