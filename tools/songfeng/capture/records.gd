extends SceneTree
## Exercise each rendered panel at its logical resolution with disposable late-game data.
var app


func _initialize():
	call_deferred("run")


func shot(name0):
	var dir = OS.get_environment("CAPTURE_DIR")
	app.hud.book.hold = .0
	app.simulate(.1)
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(dir.path_join("book-" + name0 + ".png"))
	print("Panel ", name0)


func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	var g = app.game
	g.level = 89
	g.realm = 4
	g.stage = 150
	g.kills = 4528
	g.journal.wins.fill(1)
	g.seals.fill(81)
	g.funds = 1453281
	g.dust = 124
	g.arts.training.fill(2)
	g.arts.insight = 145
	g.arts.focus = 3
	g.arts.pet = 2
	g.arts.cores = 76
	g.arts.herbs = 116
	g.arts.pills.fill(15)
	g.journal.encounters.fill(1)
	g.arts.paths[5] = 1
	g.arts.paths[8] = 2
	for i in 4:
		g.temper[i] = 12
		g.equip({"id": i, "family": 9, "slot": i, "rank": 4, "rating": 408, "mark": 21 + i})
		g.socket(i, 3)
		g.socket(i, 3)
	app.start(false)
	app.tap("gear")
	await shot("gear")
	app.tap("inlay3")
	await shot("inlay")
	app.tap("done")
	app.tap("shelf")
	await shot("shelf")
	app.tap("school3")
	app.tap("relic13")
	app.tap("outfit")
	await shot("missing")
	app.tap("realm")
	await shot("realm")
	app.tap("arts")
	app.tap("art8")
	await shot("manual")
	app.tap("cult1")
	await shot("partners")
	app.tap("cult2")
	await shot("pills")
	app.tap("journal")
	for i in [0, 1, 2, 6, 8, 10, 12, 14]:
		app.tap("area" + str(i))
		await shot("beast" + str(i))
	app.tap("back")
	app.start(false, 4, app.game.Atlas.STOPS[8])
	app.tap("visit")
	app.tap("school9")
	app.tap("relic2")
	await shot("forge")
	await app.song.release_audio()
	app.queue_free()
	for i in 4:
		await process_frame
	quit()
