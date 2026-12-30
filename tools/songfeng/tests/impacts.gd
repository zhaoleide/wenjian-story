extends "controls.gd"


func warning_surfaces(fx):
	for district in app.Atlas.FIELDS:
		var p = app.Atlas.stop(district)
		fx.district = district
		for radius in [1.871, 4.347]:
			fx.handle({"kind": "warning", "at": p, "radius": radius, "id": -1})
			var stamp = fx.warnings[-1]
			var tris = stamp.mesh.get_faces()
			var valid = tris.size() >= 6
			for i in range(0, tris.size(), 3):
				var mid = (tris[i] + tris[i + 1] + tris[i + 2]) / 3.
				for local in [tris[i], tris[i + 1], tris[i + 2], mid]:
					var point = stamp.transform * local
					var lift = point.y - app.Atlas.level(district, Vector2(point.x, point.z))
					valid = valid and lift > .017 and lift < .073
			check(valid, "visible warning on slope %d, radius %.3f" % [district, radius])
			fx.wipe()
	for district in [0, 14]:
		fx.district = district
		fx.handle({"kind": "warning", "at": Vector2.ZERO, "radius": 3., "id": 9})
		check(fx.warnings[9].mesh == fx.plane, "flat arenas keep shared plane")
		fx.wipe()


## Character scale is in metres. Measure the equipped mesh, including school blades.
func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	app.start(false, 0)
	var g = app.game
	var fx = app.blades
	var art = fx.arts
	var rest = app.rig.get_bone_global_rest(app.sword)
	var tracked = 0
	var charged = 0
	for school in range(-1, 10):
		for grade in 1 if school < 0 else 5:
			g.families[0] = maxi(0, school)
			g.gear[0] = 0 if school < 0 else 23
			g.rarity[0] = grade
			app.update_attire()
			var item = app.wardrobe.originals.Jian if school < 0 else app.wardrobe.garment(0)
			var extent = (rest.affine_inverse() * item.transform * item.mesh.get_aabb()).end.y
			fx.stream(.021, app.rig, app.sword, 0)
			var tip = (
				app.rig.global_transform * app.rig.get_bone_global_pose(app.sword) * (Vector3.UP * extent)
			)
			if fx.history.size() and fx.to_global(fx.history.back().b).distance_to(tip) < .003:
				tracked += 1
			fx.stream(.016, app.rig, app.sword, 9)
			var flare = fx.get("corona")
			if flare and flare.visible and flare.to_global(Vector3.BACK).distance_to(tip) < .003:
				charged += 1
	check(tracked == 51, "tip follows 51 swords")
	check(charged == 51, "lightning wraps all 51 blades")
	fx.stream(.016, app.rig, app.sword, 1)
	if fx.get("corona"):
		check(not fx.corona.visible, "ordinary strikes clear lightning")
	var ghost = app.echo.echoes[0]
	check(
		ghost.get_children().any(
			func(n): return n is MeshInstance3D and n.mesh == app.wardrobe.garment(0).mesh
		),
		"equipped sword in dash echo"
	)
	fx.wipe()
	g.cast(0)
	for i in 6:
		app.simulate(1. / 30.)
	check(fx.ribbon.get_surface_count() > 0, "ribbon draws")
	if fx.ribbon.get_surface_count():
		var coords = fx.ribbon.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		check(coords.size() > fx.history.size() * 2, "smooth arc resampled on low FPS")
		check(coords[-1].is_equal_approx(fx.history.back().b), "terminates at current tip")
	var feet = fx.history.back().b
	app.hero.position.x += 9.
	fx.stream(.025, app.rig, app.sword, 0)
	check(fx.history.size() == 1 or fx.history[0].b.distance_to(feet) > 6., "no cross-map streak")
	fx.wipe()
	var shapes = {}
	var at = Vector2(-2.275, -3.331)
	for i in 9:
		var e = {
			"kind": "hit",
			"at": at,
			"slot": i,
			"path": 2 if i == 4 else 0,
			"critical": true,
			"id": 42,
			"direction": Vector2.UP,
			"height": .834,
			"chain": 2,
			"beat": 0
		}
		fx.handle(e)
		for a in art.active:
			if a.what == "contact":
				shapes[a.node.mesh] = true
		art.advance(.086, app.camera)
		art.wipe()
	check(shapes.size() >= 6, "element-shaped contact meshes")
	var finisher = {
		"kind": "effect", "slot": 8, "path": 0, "tick": 2, "at": at, "face": Vector2.UP, "chain": 3
	}
	var ground = 0
	for area in [0, 1, 5, 9, 14]:
		fx.district = area
		fx.handle(finisher)
		art.advance(.126, app.camera)
		for a in art.active:
			if a.what == "fissure":
				ground += 1
				var coords = a.node.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
				var valid = true
				for pt in coords:
					var spot = a.node.transform * pt
					var elevation = spot.y - app.Atlas.level(area, Vector2(spot.x, spot.z))
					valid = valid and elevation > .0 and elevation < .089
				check(valid and coords.size() > 60, "fissure follows floor")
		check(art.active.any(func(a): return a.what == "debris"), "stone fragments")
		fx.wipe()
	check(ground == 5, "ground and air are separate")
	warning_surfaces(fx)
	for i in 48:
		fx.handle(finisher)
		art.advance(.036, app.camera)
	check(art.active.size() <= art.MAX_ACTIVE, "bounded overlap")
	art.advance(3., app.camera)
	check(art.active.is_empty() and art.pool.size() == art.get_child_count(), "dissipate")
	app.home()
	print(
		"IMPACTS ",
		failures.size(),
		" failures • ",
		tracked,
		" blades • ",
		shapes.size(),
		" contact forms • ",
		ground,
		" projected sites"
	)
	await app.song.release_audio()
	app.queue_free()
	await process_frame
	await process_frame
	quit(int(not failures.is_empty()))
