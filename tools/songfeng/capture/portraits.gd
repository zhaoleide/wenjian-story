extends SceneTree
## Render a transparent 20-column atlas directly from the 260 skinned meshes
## in their rest poses. Each tile contains one accessory, no spare hero rig.
const Couture = preload("res://scripts/wardrobe.gd")
const Items = preload("res://scripts/treasures.gd")
const SIDE = 144
const SCALE = 2
var ring_shader = Shader.new()
var wardrobe = Couture.new()


func _initialize():
	call_deferred("run")


func place(parent, mesh, slot, grade):
	var view = MeshInstance3D.new()
	view.mesh = mesh
	view.skeleton = NodePath()
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat = ShaderMaterial.new()
	mat.shader = ring_shader if slot == 1 else Couture.INK
	mat.set_shader_parameter("textured", false)
	mat.set_shader_parameter("family", 6)
	mat.set_shader_parameter("accent", wardrobe.vec(Couture.GLEAM[grade]))
	mat.set_shader_parameter("luminosity", .19 + grade * .039)
	mat.set_shader_parameter("steel", slot == 0)
	view.material_override = mat
	var pose = [
		Basis(Vector3.BACK, -.711) * Basis(Vector3.RIGHT, -1.469) * Basis.from_scale(Vector3(1.36, 1., 1.)),
		Basis(Vector3.BACK, -.671) * Basis(Vector3.RIGHT, .624) * Basis(Vector3.UP, -.537),
		Basis(Vector3.UP, -.166),
		Basis(Vector3.BACK, -.218) * Basis(Vector3.RIGHT, -.441) * Basis(Vector3.UP, -.42)
	][slot]
	var points = PackedVector2Array()
	var minimum = Vector2.INF
	var maximum = -Vector2.INF
	for p in mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		if slot == 1 and p.x < 0.:
			continue
		var v = pose * p
		var q = Vector2(v.x, v.y)
		points.append(q)
		maximum = maximum.max(q)
		minimum = minimum.min(q)
	var center = (maximum + minimum) * .5
	var radius = .0
	for pt in points:
		radius = maxf(radius, pt.distance_to(center))
	assert(radius > .02)
	var zoom = .47 / radius
	view.basis = pose.scaled(Vector3.ONE * zoom)
	view.position = Vector3(grade - 2., 1.5 - slot, 0.) - Vector3(center.x, center.y, 0.) * zoom
	parent.add_child(view)


func run():
	# Render just one of the two matching wristpieces for a legible small icon.
	ring_shader.code = Couture.INK.code.replace(
		"void fragment(){", "void fragment(){ if(local.x < 0.) discard;"
	)
	var canvas = SubViewport.new()
	canvas.own_world_3d = true
	canvas.size = Vector2i(SIDE * 5, SIDE * 4) * SCALE
	canvas.msaa_3d = Viewport.MSAA_2X
	canvas.transparent_bg = true
	canvas.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(canvas)
	var cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 4.
	cam.position.z = 10.
	canvas.add_child(cam)
	cam.make_current()
	var tex = Image.create_empty(SIDE * 20, SIDE * Items.SCHOOLS.size(), false, Image.FORMAT_RGBA8)
	var base = OS.get_environment("CAPTURE_DIR")
	for family in Items.SCHOOLS.size():
		var model = (
			load("res://art/Robes/Set%d.glb" % family if family else "res://art/Regalia.glb").instantiate()
		)
		var group = Node3D.new()
		canvas.add_child(group)
		for slot in 4:
			for grade in 5:
				var title = ("Set%d" % family if family else "") + Couture.PART[slot] + str(grade)
				var piece = model.find_child(title, true, false)
				assert(piece != null)
				place(group, piece.mesh, slot, grade)
		await process_frame
		await RenderingServer.frame_post_draw
		var sheet = canvas.get_texture().get_image()
		sheet.convert(Image.FORMAT_RGBA8)
		sheet.resize(SIDE * 5, SIDE * 4, Image.INTERPOLATE_LANCZOS)
		sheet.fix_alpha_edges()
		for slot in 4:
			tex.blit_rect(
				sheet, Rect2i(0, slot * SIDE, SIDE * 5, SIDE), Vector2i(slot * SIDE * 5, family * SIDE)
			)
		model.free()
		group.hide()
		group.queue_free()
		print("Sheet ", family)
	var path = base.path_join("Portraits.webp")
	var status = tex.save_webp(path, true, .963)
	if status != OK:
		push_error("Cannot save portraits to %s (%s)" % [path, error_string(status)])
	canvas.queue_free()
	await process_frame
	quit(status)
