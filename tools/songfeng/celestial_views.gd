extends SceneTree
## Render the six destination cards with the same geometry, wind and
## lighting as the game. Run with a display after importing the project.
const FRAMES = [
	[Vector3(29., 18., -23.), Vector3(.0, 16., -96.), 45., .0, 8.31],
	[Vector3(-59., 35., -7.), Vector3(-15., 24., -74.), 52., .22, 9.8],
	[Vector3(52., 17., -20.), Vector3(8., 22., -95.), 48., .11, 7.941],
	[Vector3(-13., 9., 29.), Vector3(1., 6., -15.), 56., .42, 3.73],
	[Vector3(26., 17., 24.), Vector3(-7., 6., -10.), 56., .73, .106],
	[Vector3(-24., 13., 32.), Vector3(9., 7.5, -21.), 51., .97, 6.78]
]


func _initialize():
	call_deferred("render")


func render():
	var app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	var g = app.game
	g.immortal.guest = true
	g.level = 95
	g.realm = 4
	var folder = OS.get_environment("CELLS")
	if not folder:
		folder = "res://art/Courts"
	var errors = 0
	for i in FRAMES.size():
		var row = FRAMES[i]
		app.start(false, 15 + i)
		app.hidden = true
		for n in [app.hero, app.actors, app.blades, app.left_foot, app.right_foot, app.shadow]:
			n.hide()
		app.lighting(row[3])
		app.land.quality(2)
		app.land.wind(row[4])
		var origin = app.land.aerie.position
		var look = row[1] + origin
		app.camera.position = row[0] + origin
		app.camera.look_at(look)
		app.camera.fov = row[2]
		app.land.eye(app.camera.position, app.camera.position + Vector3.FORWARD)
		app.hud.queue_redraw()
		for j in 2:
			await process_frame
			await RenderingServer.frame_post_draw
		var view = root.get_texture().get_image()
		var a = mini(view.get_width() / 8, view.get_height() / 7)
		var rect = Rect2i(view.get_width() / 2 - 4 * a, (view.get_height() - 7 * a) / 2, 8 * a, 7 * a)
		var image = view.get_region(rect)
		image.resize(576, 504, Image.INTERPOLATE_LANCZOS)
		var dest = folder.path_join("Celestial%d.webp" % i)
		if image.save_webp(dest, true, .92) != OK:
			errors += 1
		print("COURT ", dest)
	await app.song.release_audio()
	app.queue_free()
	await process_frame
	quit(errors)
