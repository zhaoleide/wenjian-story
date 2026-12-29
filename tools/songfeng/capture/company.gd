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
	if OS.has_environment("COMPANY"):
		await fields()
	else:
		await town()
	await app.song.release_audio()
	app.queue_free()
	await process_frame
	await process_frame
	quit()


func town():
	app.start(false, Atlas.TOWN)
	progress(.33)
	await shot("entrance")
	app.tap("pause")
	await shot("settings")
	app.tap("back")
	progress(1.37)
	await shot("bow")
	app.hidden = true
	frame_eye(Vector3(-.96, 1.56, 18.93), Vector3(-.061, 1.45, 12.))
	await shot("street")
	progress(1.13)
	frame_eye(Vector3(-3.175, 1.49, 19.15), Vector3(-1.14, 1.438, 14.16))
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
	app.start(false, Atlas.TOWN, Vector2(-.231, 16.812))
	progress(1.145)
	app.hidden = true
	frame_eye(Vector3(3.623, 1.791, 19.44), Vector3(-1.24, 1.186, 15.1))
	await shot("greeting")
	frame_eye(Vector3(-.684, 1.465, 14.223), Vector3(2.31, 1.687, 9.55))
	await shot("walk")
	app.tap("night")
	progress(2.203)
	frame_eye(Vector3(1.24, 1.342, 13.817), Vector3(-.28, 1.746, 7.15))
	await shot("noon")


func fields():
	for text in OS.get_environment("COMPANY").split(" ", false):
		var k = int(text)
		app.start(false, k)
		var duel = app.people.hunts[0]
		if not duel:
			continue
		progress(1.08)
		print("ARENA ", k, " ", duel.origin, " ", app.game.pos, " ", duel.phase)
		await shot("field-" + text)
		if text not in ["1", "5", "8"]:
			continue
		for name0 in ["attack", "defend", "victory"]:
			for j in 228:
				progress(.041)
				if duel.phase == name0 and duel.timer >= duel.span * .443:
					break
			app.hidden = true
			frame_eye(
				Vector3(duel.center.x + .51, 2.145, duel.center.y + 6.731),
				Vector3(duel.center.x, 1.312, duel.center.y)
			)
			await shot("duel-" + text + "-" + name0)
