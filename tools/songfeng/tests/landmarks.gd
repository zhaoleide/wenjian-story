extends "controls.gd"
const Atlas = preload("res://scripts/atlas.gd")
const EMBLEMS = [
	"MoonDrum",
	"MoonBridge",
	"CloudSpire",
	"FrostFir",
	"Crucible",
	"VixenArch",
	"GraveArch",
	"SkyClock",
	"SkyJian",
	"DragonGate"
]


func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	var g = app.game
	g.realm = 4
	g.level = 88
	g.journal.wins.fill(1)
	var regions = app.land.regions
	var found = 0
	for z in Atlas.FIELDS + Atlas.DUNGEONS:
		app.start(false, z)
		app.simulate(.01)
		var folder = regions.zones[z]
		check(folder.is_visible_in_tree(), "region in view " + str(z))
		var names = []
		var floor0 = false
		var pool = false
		var box
		for node in folder.get_children():
			if node is MeshInstance3D and node.mesh is ArrayMesh:
				# A two-triangle water surface sits above the baked basin.
				if node.name == "Pool" and z in Atlas.P.POOLS:
					var span = node.mesh.get_aabb().size
					pool = (
						node.material_override == regions.outlands.water[z]
						and span.x >= 2. * (Atlas.P.POOL_HALF[z] + Atlas.P.WIDTH)
						and span.z >= 2. * Atlas.P.WIDTH
					)
				else:
					check(node.mesh.get_faces().size() > 10000, "contiguous terrain %d/%s" % [z, node.name])
					floor0 = node.material_override in regions.lawns
			if not node.scene_file_path.ends_with(".glb"):
				continue
			var name0 = node.scene_file_path.get_file().get_basename()
			names.append(name0)
			if name0 == "Reliquary":
				box = node
		if z >= 5:
			check(EMBLEMS[z - 5] in names, "regional landmark " + str(z))
			check(names.size() >= 28, "surrounding land " + str(z))
		if z == 7:
			check("ThunderHall" in names and "StormWheel" not in names, "mountain temple above the field")
			check(names.count("CloudSpire") >= 4, "conductors on ridges")
		if z == 12:
			check("StormWheel" not in names and "StormMast" not in names, "unique architecture")
			check(names.count("DragonPier") >= 6 and names.count("Span") >= 6, "linked carved columns")
			var rings = folder.find_child("Armillary", true, false)
			check(rings != null, "animated armillary")
			if rings:
				var frozen = rings.transform
				app.land.wind(2.)
				check(rings.transform != frozen, "storm mechanism turns")
				var pause = rings.transform
				app.land.wind(2.)
				check(pause == rings.transform, "mechanism freezes when paused")
			for n in folder.get_children():
				if (
					n is Node3D
					and n.scene_file_path.ends_with(".glb")
					and n.scene_file_path.get_file() not in ["Dais.glb", "Peak.glb"]
				):
					check(Vector2(n.position.x, n.position.z).length() > Atlas.LIMITS[z], "clear arena")
		var destination = Atlas.destination(Atlas.port(z))
		check(
			regions.clearance(Atlas.xz(destination)) >= destination.y + .5, "flight clears ground " + str(z)
		)
		if z in Atlas.FIELDS:
			check(floor0, "walkable terrain " + str(z))
			check(pool == (z in Atlas.P.POOLS), "water covers the cove " + str(z))
			check(box != null, "treasure coffer " + str(z))
			if box:
				var p = Atlas.SECRETS[z]
				check(
					box.visible and Atlas.local_point(z, box.global_position).distance_to(p) < .1,
					"chest on site"
				)
				check(Atlas.suitable(z, p), "clear space for chest " + str(z))
				g.pos = p
				g.find_marks()
				app.sync(.001)
				check(not box.visible and g.journal.secrets & (1 << z), "collected coffer hidden " + str(z))
				found += 1
		else:
			check("Dais" in names or (z == 3 and "Court" in names), "arena at exact elevation " + str(z))
		await process_frame
	check(found == 7, "all seven map discoveries")
	print("LANDMARKS ", failures.size(), " failures, ", found, " caches")
	await app.song.release_audio()
	app.queue_free()
	for i in 4:
		await process_frame
	quit(0 if failures.is_empty() else 1)
