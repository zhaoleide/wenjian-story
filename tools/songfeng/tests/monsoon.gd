extends "controls.gd"


func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	var land = app.land
	# The common skyline encircles all islands. A far mountain can still lie
	# inside another district, even if it sits well outside the main court.
	var ring = land.regions.zones[0]
	for peak in ring.get_children():
		var p = app.Atlas.xz(peak.global_position)
		var spread = 8.5 * peak.scale.x
		for z in range(1, app.Atlas.ORIGINS.size()):
			var delta = p.distance_to(app.Atlas.xz(app.Atlas.ORIGINS[z]))
			check(delta > app.Atlas.LIMITS[z] + spread + 36., "clear skyline for district " + str(z))
	var rain = land.get("rain")
	check(rain != null, "local monsoon in the two thunder regions")
	if rain != null:
		var total = rain.get_child_count()
		var sample = 0
		for k in [7, 12]:
			var origin = app.Atlas.ORIGINS[k]
			var p = origin + Vector3(3.2, 0., -1.35)
			land.eye(p + Vector3(0, 3, 8), p)
			check(rain.zone == k and rain.visible, "enter the storm")
			check(land.env.adjustment_enabled and land.env.adjustment_contrast > 1., "regional grading")
			check(rain.get("halos") != null, "light pools follow architecture")
			if rain.get("halos") != null:
				check(rain.halos[k].multimesh.instance_count >= 8, "local lantern light and aether")
			check(rain.sheets.visible == (k == 7), "rain streaks outside, dry eye of storm below")
			check(rain.mirrors[k].is_visible_in_tree(), "wet ground on active island")
			var coat = rain.mirrors[k].material_override
			for q in [0, 1, 2]:
				land.quality(q)
				check(coat.get_shader_parameter("steps") == [0, 8, 14][q], "reflection quality")
				if k == 7:
					var n = rain.sheets.multimesh.visible_instance_count
					check(n > sample and n <= 9600, "bounded growing streak pool")
					sample = n
			check(rain.get("current") != null, "anchored environmental lightning")
			if rain.get("current") != null:
				land.wind(1.2)
				var active = rain.current.filter(func(n): return n.is_visible_in_tree())
				check(active.size() >= 2, "arc at peak")
				if active.size():
					var node = active[0]
					var end = node.to_global(Vector3.BACK)
					if k == 7:
						check(
							rain.terminals.any(func(p): return p.distance_to(end) < .01),
							"exact conductor tip"
						)
					else:
						check(
							end.distance_to(rain.instrument[2].global_position) < .02,
							"strike centre of moving pearl"
						)
				land.wind(4.)
				if k == 7:
					check(rain.current.all(func(n): return not n.visible), "no sky bolt between pulses")
			land.wind(6.78)
			land.eye(p, p)
			check(is_equal_approx(6.78, coat.get_shader_parameter("clock")), "wet stone follows game time")
			check(
				is_equal_approx(6.78, land.heavens.get_shader_parameter("clock")), "sky follows game time"
			)
			check(rain.sheets.global_position.distance_to(p) < .1, "near rain tracks the camera")
			var peak = .0
			for i in 801:
				land.wind(i * .025)
				peak = maxf(peak, rain.flash)
			check(peak > .3 and peak <= 1., "bounded storm pulses")
			land.wind(17.3)
			var final = rain.flash
			land.wind(17.3)
			check(is_equal_approx(final, rain.flash), "pause does not reroll weather")
			app.profile.options.shake = false
			app.apply_display()
			for i in 201:
				land.wind(i * .1)
				check(rain.flash == 0., "reduced motion suppresses storm pulses")
			if rain.get("current") != null:
				land.wind(1.2)
				check(
					rain.current.all(func(n): return not n.is_visible_in_tree()),
					"reduced motion disables arcs"
				)
			app.profile.options.shake = true
			app.apply_display()
			var edge = origin + Vector3(0., 0., app.Atlas.LIMITS[k] + 12.)
			land.eye(edge, edge)
			check(rain.density > 0. and rain.density < 1., "gradual flight transition")
			land.eye(Vector3(0, 2, 6), Vector3.ZERO)
			check(not rain.visible and rain.flash == 0. and rain.density == 0., "no storm in town")
			check(not land.env.adjustment_enabled, "other maps retain their original tone")
			check(not rain.mirrors[k].is_visible_in_tree(), "turn off wet surfaces from afar")
			check(land.heavens.get_shader_parameter("storm") == 0., "clear sky restored")
		check(total == rain.get_child_count(), "no allocations on reentry")
	print("MONSOON ", failures.size(), " failures")
	await app.song.release_audio()
	app.queue_free()
	await process_frame
	await process_frame
	quit(int(not failures.is_empty()))
