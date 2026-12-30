extends "controls.gd"
const Atlas = preload("res://scripts/atlas.gd")


# Hiding scenery by distance to the island centre makes a 500 m island
# disappear next to the player. Check actual meshes through the camera.
func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	var g = app.game
	g.realm = 4
	g.level = 88
	app.start(false, 7)
	var r = app.land.regions
	var root7 = r.zones[7]
	var Paths = preload("res://scripts/footpaths.gd")
	check(Paths.grids.has(7), "ready for the first route at load time")
	var saved = Paths.grids.get(7)
	if saved:
		var regenerated = Paths.build(7)
		var same = true
		for y in range(Paths.STORM_BOUNDS.position.y, Paths.STORM_BOUNDS.end.y):
			for x in range(Paths.STORM_BOUNDS.position.x, Paths.STORM_BOUNDS.end.x):
				var q = Vector2i(x, y)
				if saved.is_point_solid(q) != regenerated.is_point_solid(q):
					same = false
		check(same, "baked navigation and live collision agree")
		Paths.grids[7] = saved
	var terrain = []
	for model in root7.find_children("*", "MeshInstance3D", true, false):
		if model.material_override in r.lawns:
			terrain.append(model)
	check(terrain.size() >= 20, "terrain is spatially tiled")
	for quality in 3:
		app.land.quality(quality)
		for p in [
			Vector2(-241, 5),
			Vector2(230, -97),
			Vector2(1, -193),
			Vector2(-12, 191),
			Vector2(176, -152),
			Vector2(-169, 123),
			Vector2(225, 63)
		]:
			var at = Atlas.world(7, p)
			app.land.eye(at + Vector3(3, 9, 15), at)
			check(root7.is_visible_in_tree(), "horizon and terrain at all four edges")
			check(app.land.rain.zone == 7 and app.land.rain.density > .96, "storm at the edge")
			check(app.land.air.zone == 7, "local illumination at the west edge")
			check(r.clearance(Atlas.xz(at)) >= at.y + .86, "pilots clear outlying slopes")
			var found = false
			for tile in terrain:
				var local = tile.to_local(at)
				if tile.get_aabb().grow(.06).has_point(local):
					found = true
					var points = tile.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
					var gap = INF
					for v in points:
						gap = minf(gap, v.distance_squared_to(local))
					check(gap < .015, "collision matches visible hillside %s" % p)
					break
			check(found, "visible ground under player %s" % p)
	app.land.eye(Vector3.ZERO, Vector3.ZERO)
	check(not root7.visible and not app.land.rain.visible, "remote region sleeps in court")
	print("STORMTERRAIN ", failures.size(), " failures")
	await app.song.release_audio()
	app.queue_free()
	await process_frame
	await process_frame
	quit(int(not failures.is_empty()))
