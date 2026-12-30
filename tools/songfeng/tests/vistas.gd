extends "controls.gd"
const Atlas = preload("res://scripts/atlas.gd")


func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	var g = app.game
	g.level = 93
	g.realm = 4
	g.journal.wins.fill(1)
	g.realm_mask = 32767
	var r = app.land.regions
	var v = r.get("vistas")
	check(v != null, "landmark set")
	var frames = 0
	if v:
		var size = v.pieces.size()
		var labels = []
		var floor_patterns = []
		for k in 15:
			app.start(false, k)
			check(g.zone == k, "visit " + str(k))
			if k in Atlas.DUNGEONS:
				var pattern = (
					load("res://art/Courts/Inlay%d.png" % k)
					if ResourceLoader.exists("res://art/Courts/Inlay%d.png" % k)
					else null
				)
				var installed = false
				for material in r.lawns:
					if (
						material.shader == r.frontier.INLAY
						and material.get_shader_parameter("inlay") == pattern
					):
						installed = true
				check(installed, "mounted " + str(k))
				check(
					pattern and pattern.get_width() >= 1024 and pattern not in floor_patterns,
					"exclusive inlay " + str(k)
				)
				floor_patterns.append(pattern)
			var n = v.pieces[k]
			var row = v.PLANS[k]
			var key = row[0]
			labels.append(key)
			check(n.is_visible_in_tree() and n.get_parent() == r.zones[k], "visible " + key)
			var meshes = n.find_children("*", "MeshInstance3D", true, false)
			for mesh in meshes:
				var extent = mesh.global_transform * mesh.mesh.get_aabb()
				var xz = Atlas.xz(extent.get_center())
				check(r.clearance(xz) >= extent.end.y - .012, "route clears " + key)
				check(
					mesh.material_override and mesh.visible and mesh.mesh.get_faces().size() >= 48,
					"geometry " + key
				)
				check(mesh.visibility_range_end >= 95., "readable from flight")
			for quality in 3:
				app.land.quality(quality)
				for zoom in [2.72, 36.]:
					app.camera.desired = zoom
					app.camera.radius = zoom
					app.simulate(.025)
					check(app.camera.transform.is_finite(), "camera")
					frames += 1
			if k in Atlas.FIELDS and k != 6:
				# On the enlarged fields the old skyline now sits inside the
				# coast. No footpath or landing can pass through its footprint.
				var p = Atlas.xz(n.position)
				if k == Atlas.Storm.ZONE:
					check(p.length() >= Atlas.edge(k, p.normalized()) - .36, "off the play surface " + key)
				else:
					check(not Atlas.suitable(k, p), "no landing inside " + key)
					check(Atlas.bound(k, p).distance_to(p) > 2., "no walking inside " + key)
					check(
						not g.wild.path.is_open(k, p + Vector2.UP * 19., p + Vector2.DOWN * 19.),
						"detour " + key
					)
					if k == 2:
						check(r.zones[k].has_node("Pool"), "pond beneath " + key)
			if k == 6:
				check(r.zones[k].has_node("Pool"), "water under arched bridge")
				check(Atlas.level(k, Vector2(0, -46)) > 5., "walk to bridge crown")
			if k in [0, 7, 12]:
				var second = v.echoes[k].find_child(row[8], true, false)
				var still = second.transform
				app.land.wind(app.age + .463)
				check(
					second.transform != still and second.transform != v.moving[k].transform,
					"counter-motion " + key
				)
			if k in [0, 1, 2, 3, 6, 7, 12, 13]:
				var motion = v.moving[k]
				var before = motion.transform
				app.land.wind(app.age + 1.197)
				check(motion.transform != before and motion.transform.is_finite(), "moving " + key)
		check(v.pieces.size() == size and size == 15, "reuse on return")
		for label in labels:
			check(labels.count(label) == 1, "unique " + label)
	print("VISTAS ", failures.size(), " failures ", frames, " viewpoints")
	await app.song.release_audio()
	app.queue_free()
	for i in 3:
		await process_frame
	quit(int(not failures.is_empty()))
