extends SceneTree
var failures = []


func check(valid, why):
	if not valid and why not in failures:
		print("FAIL ", why)
		failures.append(why)


func _initialize():
	call_deferred("run")


func run():
	var app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	var w = app.wardrobe
	if not w.has_method("garment"):
		print("FAIL region-specific wearable meshes missing")
		await app.song.release_audio()
		app.queue_free()
		await process_frame
		quit(1)
		return
	var g = app.game
	var original = g.snapshot()
	var meshes = {}
	for family in g.Treasures.SCHOOLS.size():
		if family and not ResourceLoader.exists("res://art/Robes/Set%d.glb" % family):
			check(false, "missing model family %d" % family)
			continue
		for grade in 5:
			w.fit(grade, [grade, grade, grade, grade], [family, family, family, family])
			var worn = w.items.values().filter(func(m): return m.visible)
			check(worn.size() == (5 if grade > 0 else 4), "one piece per slot and a robe")
			for i in 4:
				var item = w.garment(i)
				check(item and item.visible and item.get_node(item.skeleton) == app.rig, "shared skeleton")
				check(not meshes.has(item.mesh.get_rid()), "separate meshes")
				meshes[item.mesh.get_rid()] = true
				check(item.skin and item.skin.get_bind_count() == 57, "57-bone skin for " + item.name)
			app.simulate(.016)
		await process_frame
	check(g.snapshot() == original and meshes.size() == 260, "every preview is cosmetic")
	for i in 4:
		g.equip({"slot": i, "rank": i, "rating": 84, "family": 9 - i, "id": i + 12})
	app.update_attire()
	var weapon = w.garment(0)
	var low = weapon.material_override.get_shader_parameter("luminosity")
	g.funds = 32811
	for j in 10:
		g.refine(0)
	app.update_attire()
	check(
		w.garment(0) == weapon and weapon.material_override.get_shader_parameter("luminosity") > low,
		"refinement lights up the current blade"
	)
	var styles = w.styles.duplicate()
	var saved = g.snapshot()
	w.fit(4, [4, 2, 3, 1], [1, 2, 3, 4])
	check(w.garment(0) != weapon and not weapon.visible, "preview hides actual item")
	app.update_attire()
	check(
		g.snapshot() == saved and styles == [9, 8, 7, 6] and w.styles == styles and weapon.visible,
		"revert a mixed set"
	)
	print("RAIMENTS ", failures.size(), " failures • ", meshes.size(), " skinned items")
	await app.song.release_audio()
	app.queue_free()
	for i in 3:
		await process_frame
	quit(int(not failures.is_empty()))
