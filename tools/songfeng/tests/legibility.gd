extends "controls.gd"


## Four simultaneous marked hits viewed from 8 and 36 metres.
func exercise(distance: float):
	var h = app.hud
	var g = app.game
	h.reset()
	app.camera.vista = 0.
	app.camera.pitch = .38
	app.camera.radius = distance
	app.camera.desired = distance
	app.camera.lockout = 5.
	for j in 29:
		app.simulate(.016)
	h.banner_age = 0.
	h.glyphs.clear()
	for i in 4:
		h.handle(
			{
				"kind": "hit",
				"at": g.pos + Vector2(i * .587 - 1., -3.3 + .313 * i),
				"slot": 13,
				"beat": 2,
				"height": 1.4,
				"principal": i == 1,
				"critical": i % 2,
				"value": 1487 + i,
				"id": i,
				"discharge": true
			}
		)
	check(h.glyphs.size() == 4, "individual damage retained")
	check(h.glyphs.count(null) == 0, "confirmed only")
	check(h.glyphs.filter(func(n): return "雷爆" in n.label).size() == 1, "one leading burst")
	if not h.has_method("resolve_glyphs"):
		check(false, "screen space lanes")
		return
	var c = app.camera.unproject_position(h.glyphs[1].world)
	var fixed = Rect2(c - Vector2(48, 34), Vector2(96, 62))
	var obstacles = [fixed]
	var previous = {}
	var jumps = 0
	for i in 24:
		var used = []
		var layout = h.resolve_glyphs(obstacles)
		check(obstacles.size() == 1, "read only nameplates")
		check(layout.size() >= 2, "preserve impact and secondary hits")
		check(layout.any(func(row): return "1488" in row.label), "lead remains visible")
		for row in layout:
			check(not fixed.intersects(row.rect), "clear of the seal")
			for box in used:
				check(not box.intersects(row.rect), "separate neighbouring strikes")
			used.append(row.rect)
			var p = row.rect.get_center()
			if previous.has(row.label) and p.distance_to(previous[row.label]) > 17.:
				jumps += 1
			previous[row.label] = p
		h.tick(.016)
	check(not jumps, "no jumping between lanes " + str(jumps))
	h.tick(.65)
	check(h.resolve_glyphs(obstacles).is_empty(), "retire")


func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	app.game.realm = 4
	app.game.level = 62
	app.start(false, 7)
	app.game.auto_hunt = false
	await process_frame
	exercise(8.)
	exercise(36.)
	print("LEGIBILITY ", failures.size(), " failures")
	await app.song.release_audio()
	app.queue_free()
	await process_frame
	await process_frame
	quit(int(not failures.is_empty()))
