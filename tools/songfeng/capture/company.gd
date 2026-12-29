extends SceneTree
## Rehearse the real local scenes with fixed timing for the release stills.
const Atlas = preload("res://scripts/atlas.gd")
var app
var directory = OS.get_environment("CAPTURE_DIR")


func _initialize():
	call_deferred("run")


func shot(tag: String):
	app.hud.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var cost = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var tris = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	print("COMPANY ", tag, " draws=", cost, " triangles=", tris)
	var image = root.get_texture().get_image()
	image.save_png(directory.path_join("company-" + tag + ".png"))


func progress(dt: float):
	while dt > .0001:
		var delta = minf(.046, dt)
		app.simulate(delta)
		dt -= delta


func frame_eye(point: Vector3, target: Vector3):
	var zone = Atlas.ORIGINS[app.game.zone]
	app.camera.position = point + zone
	app.camera.look_at(target + zone)
	app.camera.fov = 45.
	app.land.eye(app.camera.position, app.hero.position)


func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	app.game.level = 83
	app.game.realm = 4
	app.start(false, Atlas.TOWN)
	progress(.33)
	await shot("entrance")
	app.tap("pause")
	await shot("settings")
	app.tap("back")
	progress(1.37)
	await shot("bow")
	app.hidden = true
	frame_eye(Vector3(-.07, 1.41, 18.), Vector3(.31, 1.46, 12.))
	await shot("street")
	progress(1.13)
	frame_eye(Vector3(-2.7, 1.37, 15.84), Vector3(-1.54, 1.516, 12.4))
	await shot("visit")
	app.tap("night")
	progress(1.977)
	app.hidden = false
	await shot("lantern")
	app.start(false, Atlas.TOWN, Vector2(1.33, 7.71))
	progress(1.31)
	await shot("shop")
	app.hidden = true
	frame_eye(Vector3(-.81, 2., 10.821), Vector3(2.3, 2.251, 4.))
	await shot("night")
	await app.song.release_audio()
	app.queue_free()
	await process_frame
	await process_frame
	quit()
