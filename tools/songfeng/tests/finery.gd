extends "controls.gd"
## The additional details must be deformed by the same rig as the approved face.
const PIECES = ["Frostlocks", "Kingfisher", "CloudYoke", "SilkVeil"]


func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	var w = app.wardrobe
	var saved = app.game.snapshot()
	var base = app.face.mesh
	var nodes = app.hero.find_children("*", "Skeleton3D", true, false)
	check(nodes.size() == 1 and app.rig.get_bone_count() == 57, "single 57 joint rig")
	var details = []
	for id in PIECES:
		var part = app.rig.get_node_or_null(id)
		check(part != null, "missing skinned layer " + id)
		if part == null:
			continue
		details.append(part)
		check(part.skin and part.skin.get_bind_count() == 57, "skin bones for " + id)
		check(part.get_node(part.skeleton) == app.rig and part.visible, "visible on hero")
		check(part.material_override in app.hero_dyes, "matches hero light")
	var pigments = []
	for rank in 5:
		w.fit(rank, [rank, rank, rank, rank], [rank + 1, rank + 1, rank + 1, rank + 1])
		app.lighting(.69)
		app.show_animation("Run", 1., true)
		app.anim.advance(.29)
		for part in details:
			var mat = part.material_override
			check(is_equal_approx(mat.get_shader_parameter("dusk"), .69), "night on " + part.name)
			if part.name == "Frostlocks":
				check(
					(
						part.visible
						and is_equal_approx(
							mat.get_shader_parameter("dye_ratio"),
							w.originals.Locks.material_override.get_shader_parameter("dye_ratio")
						)
					),
					"hair dyes"
				)
			if part.name == "SilkVeil":
				var c = mat.get_shader_parameter("accent")
				if c not in pigments:
					pigments.append(c)
		check(
			app.face.mesh == base and app.face.find_blend_shape_by_name("Blink") >= 0, "retain expressions"
		)
	check(
		not w.originals.get("SilkVeil") or not w.originals.SilkVeil.visible,
		"leave room for ascended mantles"
	)
	check(
		not w.originals.get("CloudYoke") or not w.originals.CloudYoke.visible,
		"leave room for ceremonial collars"
	)
	check(pigments.size() == 5, "dyes follow schools")
	app.update_attire()
	check(app.game.snapshot() == saved, "no gear changes in preview")
	print("FINERY ", failures.size(), " failures • ", details.size(), " skinned layers")
	await app.song.release_audio()
	app.queue_free()
	await process_frame
	await process_frame
	quit(int(not failures.is_empty()))
