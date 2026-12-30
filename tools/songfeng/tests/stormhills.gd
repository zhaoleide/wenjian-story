extends "controls.gd"
const Atlas = preload("res://scripts/atlas.gd")


func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	var r = app.land.regions
	var p = r.zones[7]
	app.land.eye(Atlas.ORIGINS[7], Atlas.ORIGINS[7])
	var spans = 0
	var homes = 0
	var ring
	var tokens = []
	for node in p.find_children("*", "Node3D", true, false):
		var type = node.scene_file_path.get_file().get_basename()
		var here = Atlas.local_point(7, node.global_position)
		if type == "RainSpan":
			spans += 1
			var v = node.find_child("Causeway", true, false)
			check(v != null, "stone and timber deck")
			if v:
				check(
					v.material_override.get_shader_parameter("walkable") == true,
					"bridge deck stays visible behind hero"
				)
				var dims = v.global_transform * v.mesh.get_aabb()
				check(dims.size.x > 19. and dims.size.z > 6.5, "deck spans the riverbed")
				check(absf(dims.end.y - Atlas.world(7, here).y) < .09, "player and hooves rest on deck")
		elif type == "DrownedHouse":
			homes += 1
			check(
				not Atlas.suitable(7, here) and Atlas.bound(7, here).distance_to(here) > 3.,
				"ruins obstruct landing and walking"
			)
			check(
				r.clearance(Atlas.xz(node.global_position)) > node.global_position.y + 5.,
				"clear occupied rooftops"
			)
		elif type == "SummitDial":
			ring = node.find_child("Meridian", true, false)
			var base = node.find_child("Altar", true, false)
			check(
				base and base.material_override.get_shader_parameter("walkable") == true,
				"continuous altar floor"
			)
		elif type == "StormPost":
			tokens.append(here)
	check(spans == 3, "three physical bridges")
	check(homes >= 5, "derelict village to explore")
	check(p.find_child("River", true, false) != null, "visible water")
	check(p.find_child("Waterfall", true, false) != null, "river source")
	check(ring != null, "celestial mechanism at the summit")
	if ring != null:
		check(
			Atlas.local_point(7, ring.global_position).distance_to(Vector2(176, -152)) < 4.,
			"dial above altar"
		)
		var old = ring.transform
		app.land.wind(2.)
		check(old != ring.transform, "moving bronze rings")
		old = ring.transform
		app.land.wind(2.)
		check(old == ring.transform, "freeze with game clock")
	for i in [0, 1, 2, 9, 10, 11, 12, 13, 14, 15, 16, 17]:
		var point = Atlas.Country.site(7, i)
		check(tokens.any(func(pt): return pt.distance_to(point) < 12.), "waystone at camp %d" % i)
		check(Atlas.suitable(7, point), "camp %d clear of trees and walls" % i)
	var tufts = 0
	var cedars = 0
	for node in p.get_children():
		if node is MultiMeshInstance3D:
			var batch = node.multimesh
			if node.material_override in r.stalks:
				tufts += batch.instance_count
			elif node.name.begins_with("Cedar"):
				cedars += batch.instance_count
	check(tufts >= 28000 and tufts < 90000, "wind-blown undergrowth on the outer slopes")
	check(cedars >= 30, "high canopy in the lightning forest")
	print("Meadow patches ", tufts, " cedars ", cedars)
	var aim = Atlas.world(7, Atlas.Storm.SUMMIT) + Vector3(6, 8, 10)
	app.land.eye(aim, Atlas.world(7, Atlas.Storm.SUMMIT))
	app.land.wind(1.2)
	var bolt = app.land.rain.current[0]
	check(
		bolt.is_visible_in_tree() and bolt.to_global(Vector3.BACK).distance_to(aim) < 25.,
		"summit storm lands on the nearby dial"
	)
	for thread in app.land.rain.current:
		if thread.visible:
			check(thread.global_basis.z.length() < 64., "no bolt stretched across distant camps")
	var river = p.get_node("Watercourse/River")
	check(river.mesh.get_faces().size() == 354 * 6, "continuous river from fall to southern shore")
	for q in 3:
		app.land.quality(q)
		check(
			river.material_override.get_shader_parameter("steps") == [0, 8, 14][q],
			"river respects reflection quality"
		)
	print("STORMHILLS ", failures.size(), " failures")
	await app.song.release_audio()
	app.queue_free()
	await process_frame
	await process_frame
	quit(int(not failures.is_empty()))
