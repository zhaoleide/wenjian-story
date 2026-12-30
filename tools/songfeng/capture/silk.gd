extends SceneTree
## Render the wardrobe tiles from the actual rig and default dye palettes.
const Painting = preload("res://scripts/painting.gd")
const Fashion = preload("res://scripts/fashion.gd")
const SIDE = 192


func _initialize():
	call_deferred("run")


func run():
	var canvas = SubViewport.new()
	canvas.own_world_3d = true
	canvas.size = Vector2i(SIDE, SIDE) * 3
	canvas.msaa_3d = Viewport.MSAA_4X
	canvas.transparent_bg = true
	canvas.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(canvas)
	var camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 1.112
	camera.position = Vector3(.0, 1.973, 4.)
	canvas.add_child(camera)
	camera.make_current()
	var model = preload("res://art/jianxian.glb").instantiate()
	canvas.add_child(model)
	var rig = model.find_children("*", "Skeleton3D", true, false)[0]
	var player = model.find_child("AnimationPlayer", true, false)
	Painting.adorn(rig, player)
	Painting.paint(model)
	var wardrobe = preload("res://scripts/wardrobe.gd").new()
	wardrobe.dress(rig, player)
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	player.play("Idle")
	player.advance(.6)
	var fashion = Fashion.new()
	var sheet = Image.create_empty(SIDE * Fashion.NAMES.size(), SIDE, false, Image.FORMAT_RGBA8)
	for i in Fashion.NAMES.size():
		wardrobe.fit(0, [-1, -1, -1, -1])
		wardrobe.costume(fashion, i, Fashion.FRESH)
		wardrobe.tick(.782, Vector3.ZERO)
		model.rotation.y = [.197, -.169, .155, .255, -.176, .149, -.209, .057, .129, -.243, .184, -.055][i]
		await process_frame
		await RenderingServer.frame_post_draw
		var tile = canvas.get_texture().get_image()
		tile.convert(Image.FORMAT_RGBA8)
		tile.resize(SIDE, SIDE, Image.INTERPOLATE_LANCZOS)
		tile.fix_alpha_edges()
		sheet.blit_rect(tile, Rect2i(0, 0, SIDE, SIDE), Vector2i(i * SIDE, 0))
	var path = OS.get_environment("CAPTURE_DIR").path_join("Silk.png")
	var status = sheet.save_png(path)
	if status != OK:
		push_error("Cannot save portraits to %s (%s)" % [path, error_string(status)])
	canvas.queue_free()
	await process_frame
	quit(status)
