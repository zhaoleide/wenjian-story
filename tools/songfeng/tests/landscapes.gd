extends "controls.gd"
const Atlas = preload("res://scripts/atlas.gd")
const P = Atlas.P
const Paths = preload("res://scripts/footpaths.gd")


func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	var g = app.game
	g.realm = 4
	g.level = 92
	g.journal.wins.fill(1)
	var r = app.land.regions
	var totals = []
	for z in P.AREAS:
		app.start(false, z)
		app.simulate(.02)
		var region = r.zones[z]
		var tiles = region.find_children("Land_*", "MeshInstance3D", true, false)
		totals.append(tiles.size())
		check(tiles.size() >= 55, "missing outlying terrain in " + Atlas.name_of(z))
		check(Paths.grids.has(z), "baked paths " + str(z))
		if Paths.grids.has(z):
			var baked = Paths.grids[z]
			var recalculated = Paths.build(z)
			var matched = true
			for y in range(Paths.STORM_BOUNDS.position.y, Paths.STORM_BOUNDS.end.y):
				for x in range(Paths.STORM_BOUNDS.position.x, Paths.STORM_BOUNDS.end.x):
					var id = Vector2i(x, y)
					if baked.is_point_solid(id) != recalculated.is_point_solid(id):
						matched = false
			check(matched, "navigation matches all placed scenery " + str(z))
			Paths.grids[z] = baked
		var bridges = 0
		var arches = 0
		for node in region.find_children("*", "Node3D", true, false):
			if node.scene_file_path.ends_with("/MoonBridge.glb"):
				arches += 1
				var span = node.find_children("*", "MeshInstance3D", true, false)
				check(
					not span.is_empty() and span.all(func(n): return n.material_override == app.land.deck),
					"walkable MoonBridge"
				)
				for x in range(-12, 13):
					var from_model = node.to_global(Vector3(x, sqrt(324. - x * x) - 13.09, 0))
					var feet = Atlas.world(z, Atlas.local_point(z, from_model))
					check(feet.distance_to(from_model) < .02, "footing on arch " + str(x))
			if node.scene_file_path.ends_with("/RainSpan.glb"):
				bridges += 1
				var surface = node.find_child("Causeway", true, false)
				check(
					(
						surface.material_override == app.land.deck
						and app.land.deck.get_shader_parameter("walkable")
					),
					"unbroken deck"
				)
				check(not app.land.lacquer.get_shader_parameter("walkable"), "roofs can still fade")
		check(arches == (1 if z == 6 else 0), "arched crossing in the cherry valley")
		check(bridges == (6 if z == 4 else 3), "river crossings on " + str(z))
		for quality in 3:
			app.land.quality(quality)
			for p in [
				Vector2(-239, -11),
				Vector2(236, 22),
				Vector2(4, -192),
				Vector2(-8, 191),
				Vector2(172, -152),
				Vector2(-163, 135)
			]:
				var at = Atlas.world(z, p)
				app.land.eye(at + Vector3(-6, 11, 14), at)
				check(region.is_visible_in_tree(), "ground visible at %d %s" % [z, p])
				check(app.land.air.zone == z and app.land.air.density > .95, "regional light at the coast")
				check(r.clearance(Atlas.xz(at)) >= at.y + .85, "clearance above the ground")
				if quality == 1:
					var correct = false
					for tile in tiles:
						var local = tile.to_local(at)
						if (
							not tile.get_aabb().grow(.07).has_point(local)
							or tile.material_override not in r.lawns
						):
							continue
						for v in tile.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
							if v.distance_squared_to(local) < .01:
								correct = true
								break
					check(correct, "mesh agrees with footsteps at %d %s" % [z, p])
		if z in P.WILD:
			var plan = Atlas.District.at(z)
			check(plan.landmarks.size() == 11, "each outer camp and arena has a landmark in %d" % z)
			for i in plan.landmarks:
				var row = plan.landmarks[i]
				var pos = P.site(z, i)
				check(pos.distance_to(row[1]) > 22., "open hunting ground")
				check(pos.distance_to(row[1]) < 62., "identifiable local landmark")
				if row[0] in ["RiverInn", "Hall", "Tower", "PhoenixHall", "FrostAbbey"]:
					for j in 8:
						var q = row[1] + Vector2.from_angle(j * TAU / 8) * 4.1
						check(
							absf(Atlas.level(z, q) - Atlas.level(z, row[1])) < .16,
							"level plinth " + str(row)
						)
		var count = 0
		for row in Atlas.District.at(z).props:
			if row[0] in ["RiverInn", "RiverGate", "Tower", "PhoenixHall"]:
				var at = Atlas.world(z, row[1])
				check(r.clearance(Atlas.xz(at)) > at.y + 6., "flight above " + row[0])
				count += 1
		check(count > 0, "visible landmarks on " + str(z))
		app.land.eye(Vector3.ZERO, Vector3.ZERO)
		check(not region.visible, "sleeping distant zone")
	print("Tiles by zone ", totals)
	print("LANDSCAPES ", failures.size(), " failures")
	await app.song.release_audio()
	app.queue_free()
	await process_frame
	await process_frame
	quit(int(not failures.is_empty()))
