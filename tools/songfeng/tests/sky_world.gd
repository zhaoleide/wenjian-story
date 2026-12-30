extends "controls.gd"
const A = preload("res://scripts/atlas.gd")
const I = A.Isles


func run():
	if not ResourceLoader.exists("res://scripts/aerie.gd"):
		print("FAIL celestial scenery missing")
		quit(1)
		return
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	var g = app.game
	g.immortal.guest = true
	g.level = 98
	g.realm = 4
	var land = app.land
	var world = land.aerie
	var standard = land.env.sky.sky_material
	var skyline = app.camera.far
	var themes = {}
	for z in I.ZONES:
		print("test realm ", z)
		app.start(false, z)
		await process_frame
		app.simulate(.021)
		check(g.zone == z and world.zone == z and world.visible, "sky selected")
		var echoes = world.stage.find_child("Atmosphere", true, false)
		check(echoes != null, "high clouds carry a moving silhouette per province")
		if echoes:
			check(echoes.motif == ["crane", "sword", "bolt"][I.theme(z)], "animated province identity")
			var sample = echoes.beacons[0].transform
			world.wind(3.26)
			check(sample != echoes.beacons[0].transform, "wind animates sky details")
		var guards = 0
		var beds = 0
		for part in world.stage.find_children("*", "MultiMeshInstance3D", true, false):
			if part.name.begins_with("Parapets"):
				guards += part.multimesh.instance_count
			if part.name.begins_with("Garden"):
				beds += part.multimesh.instance_count
		check(guards >= (350 if z in I.FIELDS else 17), "instanced bridge rails")
		check(beds >= (44 if z in I.FIELDS else 3), "hanging gardens")
		check(
			not land.regions.visible and app.camera.far > 420 and land.env.sky.sky_material != standard,
			"lost in cloud"
		)
		check(
			world.position == A.origin(z) and world.surfaces.size() == (13 if z in I.FIELDS else 1),
			"terraces"
		)
		if z in I.FIELDS:
			check(world.bridges.size() == I.links(z).size(), "bridge count")
			for span in world.bridges:
				var points = span.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
				for p in points:
					var v = span.transform * p
					var flat = Vector2(v.x, v.z)
					check(
						absf(v.y - A.level(z, flat)) < .14 and I.ground(z, flat), "bridge follows navmesh"
					)
			themes[world.theme] = true
		else:
			check(world.bridges.is_empty(), "halls are isolated")
		for q in 3:
			land.quality(q)
			app.simulate(.095)
		g.cloud.toggle(g)
		app.simulate(1.3)
		var height = A.origin(z).y + g.cloud.lift
		check(world.sword.visible and g.cloud.lift > 4., "sword deployed")
		check(
			(
				absf(app.hero.position.y - height) < .02
				and absf(app.blades.position.y - height) < .02
				and absf(app.actors.position.y - height) < .02
			),
			"combat space follows flight"
		)
		g.set_auto(true)
		for i in 96:
			app.simulate(.086)
			if i % 16 == 0:
				await process_frame
		check(g.kills > 0, "flying combat with scene")
		check(
			(
				world.get_child_count() < 14
				and world.find_children("*", "GeometryInstance3D", true, false).size() < 920
			),
			"bounded scene"
		)
		if z in I.FIELDS:
			var target = I.winds(z)[0].y
			g.cloud.guide(g, target, true)
			for i in 140:
				app.simulate(.09)
			check(g.wild.camp == target and world.sword.visible, "flight through moving scenery")
		await process_frame
	check(themes.size() == 3, "three environments")
	app.start(false, 4)
	await process_frame
	check(
		not world.visible and world.surfaces.is_empty() and land.regions.visible, "restored human landscape"
	)
	check(
		app.camera.far == skyline and land.env.sky.sky_material == standard and not g.cloud.flying,
		"mortal optics"
	)
	app.home()
	await app.song.release_audio()
	app.queue_free()
	await process_frame
	print("SKY_WORLD ", failures.size(), " failures")
	quit(int(not failures.is_empty()))
