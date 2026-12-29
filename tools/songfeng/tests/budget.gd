extends "controls.gd"
const Atlas = preload("res://scripts/atlas.gd")


func coverage(land) -> float:
	var meadow = preload("res://scripts/meadow.gd").new()
	# Lower settings select a prefix of each batch. Sampling only its
	# left-hand strip would leave broad, rectangular gaps every 15 m.
	var total = 0
	var covered = 0
	for layer in land.regions.layers:
		var node = layer[0]
		var batch = node.multimesh
		if node.material_override not in land.regions.stalks or batch.instance_count < 57:
			continue
		var lo = INF
		var hi = -INF
		var a = INF
		var b = -INF
		# The headless backend discards GPU transforms. Verify the actual
		# permutation there and sample the submitted positions on Vulkan.
		var order = meadow.spread(batch.instance_count)
		check(order.size() == batch.instance_count, "patch retains every transform")
		var sorted0 = order.duplicate()
		sorted0.sort()
		for i in batch.instance_count:
			check(sorted0[i] == i, "permutation")
			var x = (
				float(order[i])
				if DisplayServer.get_name() == "headless"
				else batch.get_instance_transform(i).origin.x
			)
			lo = minf(lo, x)
			hi = maxf(hi, x)
			if i < batch.visible_instance_count:
				a = minf(a, x)
				b = maxf(b, x)
		if hi - lo > 4.:
			total += 1
			if b - a > (hi - lo) * .78:
				covered += 1
	return float(covered) / maxi(1, total)


func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	var g = app.game
	g.level = 92
	g.realm = 4
	g.journal.wins.fill(1)
	var view = app.get_viewport()
	check(app.has_method("render_scale"), "budget by physical pixels")
	var sizes = [Vector2i(1512, 982), Vector2i(3024, 1964), Vector2i(3456, 2234), Vector2i(3840, 2160)]
	if app.has_method("render_scale"):
		for screen in sizes:
			var last = .0
			for tier in 3:
				var ratio = app.render_scale(screen, tier, false)
				var closeup = app.render_scale(screen, tier, true)
				var pixels = screen.x * screen.y * ratio * ratio
				check(
					ratio >= last and ratio <= 1.0001 and closeup >= ratio, "play vs photo " + str(screen)
				)
				check(pixels <= [1330010., 2304010., 6000010.][tier], "pixel budget at " + str(screen))
				last = ratio
		check(app.render_scale(sizes[0], 1, false) == 1., "native detail on smaller display")
		check(app.render_scale(sizes[1], 2, false) == 1., "native 14-inch detail on high")
	var history = []
	for q in 3:
		app.profile.options.quality = q
		app.start(false, 4)
		app.simulate(.057)
		var n = app.people.guests.size()
		history.append(n)
		check(n == [5, 7, 8][q], "town crowd")
		var ratio = coverage(app.land)
		print("Coverage ", q, " ", ratio)
		check(ratio > .88, "even distribution on sparse settings " + str(q))
		if q <= 1:
			app.apply_display()
			check(not app.land.distant.visible, "still culled on resize")
			app.land.eye(Vector3(8., 39., 123.), Vector3(8., 34., 117.))
			if q == 1:
				check(app.land.habitat.visible, "landmark from the air")
			app.simulate(.017)
		check(
			(
				app.land.key.light_angular_distance == .0
				if q < 2
				else app.land.key.light_angular_distance > 0.
			),
			"shadow cost " + str(q)
		)
		if q <= 1:
			check(not app.land.habitat.visible, "hidden court at town")
			check(not app.land.distant.visible, "hidden far props")
			check(view.mesh_lod_threshold >= 4., "mesh level for standard")
		app.start(false, 1)
		app.simulate(.051)
		check(app.people.hunts.size() == (1 if q == 0 else 2), "field population")
		var guest = app.people.guests[0]
		check(guest.body.lod_bias < 1. or q == 2, "travelling model bias")
		app.start(false)
		app.simulate(.041)
		check(app.land.habitat.visible and app.land.distant.visible == (q > 0), "restore terrace")
		check(
			(
				app.hero.find_child("Ornaments", true, false).cast_shadow
				== GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			),
			"no duplicate fine shadow"
		)
		app.tap("photo")
		app.simulate(.018)
		check(view.msaa_3d == Viewport.MSAA_DISABLED and not app.people.visible, "retained portrait")
		app.tap("back")
		check(view.msaa_3d != Viewport.MSAA_DISABLED or q == 0, "resume game AA")
	app.profile.options.quality = 1
	var counts = []
	for cycle in 3:
		for site in [4, 6, 9, 2, 10, 14, 0]:
			app.start(true, site)
			app.simulate(.09)
		app.home()
		await process_frame
		await process_frame
		counts.append(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		check(app.people.get_child_count() == 0 and app.land.habitat.visible, "empty on return")
	check(counts.max() - counts.min() < 4, "no growth after revisiting")
	print("BUDGET ", failures.size(), " failures • crowds ", history, " • nodes ", counts)
	await app.song.release_audio()
	app.queue_free()
	await process_frame
	await process_frame
	quit(int(not failures.is_empty()))
