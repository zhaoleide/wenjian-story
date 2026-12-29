extends SceneTree
## Exercise attack variants, HUD layering and enemy telegraphs in the live renderer.
var app
var g


func _initialize():
	call_deferred("run")


func walk(n):
	for j in n:
		app.simulate(1. / 60.)


func take(tag):
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		OS.get_environment("CAPTURE_DIR").path_join("battle-" + tag + ".png")
	)
	print("Battle ", tag)


func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	g = app.game
	g.level = 86
	g.realm = 4
	g.journal.wins.fill(4)
	g.arts.meals = [40, 60]
	g.arts.pills[0] = 5
	for i in 4:
		g.equip({"rank": 3, "family": 7, "rating": 307, "mark": 16 + i, "slot": i, "id": -1})
	var segments = OS.get_environment("COMBAT").split(" ", false)
	for tag in segments:
		var m = tag.split("-")
		var z = int(m[0])
		g.arts.pet = (z % 3) + 1
		g.arts.focus = (z % 3) + 1
		g.journal.wins[z] = 0 if m[1] == "first" else 4
		app.start(false, z)
		app.hidden = m[-1] == "bare"
		app.camera.view("play", PI)
		walk(35)
		if m[1] == "cast":
			var i = int(m[2])
			g.switch_art(i, int(m[3]))
			g.power = 100.
			g.dodge_vector = Vector2.UP
			g.cast(i)
			walk(int(m[4]))
		elif m[1] in ["boss", "first"]:
			for foe in g.foes:
				g.events.append({"kind": "retire", "id": foe.id, "at": foe.pos})
			g.foes.clear()
			g.returns.clear()
			g.spawn(-1)
			g.boss.pos = g.pos + Vector2.UP * 5.9
			g.boss.delay = 1.37
			walk(int(m[2]))
			if m[1] == "first":
				g.hit(g.boss, 999., 0)
				walk(int(m[3]))
		elif m[1] == "hunt":
			g.set_auto(true)
			walk(int(m[2]))
		elif m[1] in ["gear", "report", "shelf", "wish", "track", "warp"]:
			g.journal.wish = g.Atlas.LOOT[z] * 4 + 3
			g.set_auto(true)
			for i in int(m[2]):
				app.simulate(.05)
				if i % 60 == 0:
					await process_frame
			if m[1] in ["report", "gear"]:
				app.tap(m[1])
			if m[1] in ["shelf", "wish"]:
				app.tap("shelf")
				app.tap("school" + str(g.Atlas.LOOT[z]))
				app.tap("relic19")
				if m[1] == "shelf":
					app.tap("outfit")
			if m[1] == "warp":
				app.chart(g.Atlas.port(z))
			app.simulate(.042)
		elif m[1] in ["planner", "plan", "patrol", "circuit", "loop"]:
			app.chart()
			app.tap("patrol")
			if m[1] == "plan":
				app.tap("empty")
				for i in [1, 5, 12, 6, 9]:
					app.tap("stop" + str(i))
			elif m[1] in ["patrol", "loop", "circuit"]:
				app.tap("limit1")
				app.tap("depart")
				if m[1] in ["loop", "circuit"]:
					g.spawn(-1)
					g.hit(g.boss, 1999., 0)
				walk(int(m[2]))
		elif m[1] == "pause":
			app.tap("pause")
			app.simulate(.03)
		elif m[1] == "idle":
			walk(85)
		await take(tag)
	await app.song.release_audio()
	app.queue_free()
	for i in 4:
		await process_frame
	quit()
