extends SceneTree
## Orthographic turntable contact sheets. Uses the client meshes and lacquer.
var Atlas = preload("res://scripts/atlas.gd")
var catalogue = JSON.parse_string(FileAccess.get_file_as_string("res://art/Spirits.json"))


func _initialize():
	call_deferred("run")


func run():
	var scene = Node3D.new()
	root.add_child(scene)
	var studio = preload("res://scripts/land.gd").new()
	scene.add_child(studio)
	studio.visible = false
	studio.lacquer.set_shader_parameter("creature", true)
	var sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-31, -23, 0)
	sun.light_energy = 1.11
	scene.add_child(sun)
	var cam = Camera3D.new()
	cam.environment = studio.env.duplicate()
	cam.environment.background_mode = Environment.BG_COLOR
	cam.environment.background_color = Color("#24374b")
	cam.environment.glow_enabled = true
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 6.
	cam.position = Vector3(0, 0, 10)
	scene.add_child(cam)
	var directory = OS.get_environment("CAPTURE_DIR")
	var sets = OS.get_environment("SHEET").split(" ", false)
	for sheet in sets:
		var names = sheet.split(",")
		var group = Node3D.new()
		scene.add_child(group)
		var vis = false
		for i in names.size():
			var name0 = names[i]
			if name0.is_valid_int():
				name0 = catalogue[int(name0) / 5][int(name0) % 5][0]
			if name0.is_empty() or not ResourceLoader.exists("res://art/Stage/" + name0 + ".glb"):
				continue
			vis = true
			var model = studio.carving(name0, false, true)
			var base = Node3D.new()
			group.add_child(base)
			base.add_child(model)
			model.rotation = Vector3(.193, -.663 if i % 2 == 0 else .683, 0.)
			var bounds = AABB()
			for part in model.find_children("*", "MeshInstance3D", true, false):
				var box = part.global_transform * part.mesh.get_aabb()
				bounds = bounds.merge(box) if bounds.has_volume() else box
			var ratio = minf(3.27 / bounds.size.x, 2.711 / bounds.size.y)
			model.position = -bounds.get_center()
			base.position = Vector3((i % 3 - 1) * 3.537, 1.51 - 3. * floorf(i / 3.), 0.)
			base.scale = Vector3.ONE * ratio
			print(name0, " ", bounds.size)
		if vis:
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(directory.path_join("creatures-" + names[0] + ".png"))
		group.free()
	scene.queue_free()
	await process_frame
	await process_frame
	quit()
