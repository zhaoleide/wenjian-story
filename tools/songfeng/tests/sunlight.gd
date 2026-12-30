extends "controls.gd"


func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	var land = app.land
	var atlas = app.Atlas
	var g = app.game
	g.level = 90
	g.realm = 4
	g.journal.wins.fill(3)
	app.start(false, 1)
	var coast = land.regions.zones[7].find_child("Land_180_-186", true, false)
	var distant = atlas.world(6, atlas.P.site(6, 19), 6.)
	land.eye(distant, distant)
	var pink = land.water.get_shader_parameter("horizon")
	check(
		pink is Vector3 and coast.material_override.get_shader_parameter("horizon") == pink,
		"near sea and adjoining coast share weather"
	)
	for surface in [land.lacquer, land.deck, land.regions.outlands.water[4], land.regions.plain.water]:
		check(surface.get_shader_parameter("horizon") == pink, "rivers and distant roofs fade together")
	var rain = atlas.world(7, atlas.Storm.SUMMIT, 5.)
	land.eye(rain, rain)
	check(land.water.get_shader_parameter("horizon") != pink, "horizon follows the observer on crossing")
	var stalk = land.regions.stalks[0]
	land.wind(3.717)
	var moment = stalk.get_shader_parameter("breeze")
	check(moment != null and is_equal_approx(moment, 3.717), "shared wind time")
	land.wind(4.872)
	check(stalk.get_shader_parameter("breeze") != moment, "stalk motion")
	check(land.key.directional_shadow_blend_splits, "soft cascade")
	check(land.get("air") != null, "sun shafts and lamps")
	var shades = 0
	for row in land.regions.layers:
		if row[0].is_in_group("blossom"):
			shades += 1
	check(shades >= 5, "flower geometry away from trails")
	var visited = {}
	if land.get("air") != null:
		var air = land.air
		var baseline = air.get_child_count()
		for district in atlas.ORIGINS.size():
			var p = atlas.ORIGINS[district]
			land.eye(p + Vector3(0., 3., 8.), p)
			check(air.zone == district, "select local lighting")
			check(air.bank.global_position.distance_to(p) < .09, "fog bound to region")
			visited[air.hue] = true
		check(visited.size() >= 10, "atmospheric palettes")
		land.hour(1.)
		var town = atlas.ORIGINS[4] + Vector3(5.83, .0, 13.)
		land.eye(town + Vector3(0., 3., 5.), town)
		var lamps = air.lamps.filter(func(n): return n.visible)
		check(lamps.size() > 0 and lamps.size() <= 6, "nearby local light pool")
		check(
			lamps.any(func(n): return n.global_position.distance_to(town) < 2.37 and n.light_energy > .13),
			"lantern on the high street"
		)
		check(air.has_method("nearby"), "night dye sampling")
		if air.has_method("nearby"):
			var lum = air.nearby(town)
			check(lum.w > .13, "warmth near lantern")
			check(air.nearby(Vector3.ZERO) == Vector4.ZERO, "no light across islands")
		land.quality(0)
		land.eye(town, town)
		check(not air.shafts.visible and air.lamps.all(func(n): return not n.visible), "low settings")
		land.quality(2)
		land.hour(.0)
		land.eye(Vector3(.0, 2., 6.), Vector3.ZERO)
		check(air.shafts.visible and air.lamps.all(func(n): return not n.visible), "return to daytime")
		check(air.get_child_count() == baseline, "reuse between regions")
		land.wind(17.)
		check(air.shafts.material_override.get_shader_parameter("breeze") == 17., "shared beam time")
	print("SUNLIGHT ", failures.size(), " failures • ", visited.size(), " colours")
	await app.song.release_audio()
	app.queue_free()
	await process_frame
	await process_frame
	quit(int(not failures.is_empty()))
