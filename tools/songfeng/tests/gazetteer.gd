extends "controls.gd"
const A = preload("res://scripts/atlas.gd")


func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	var g = app.game
	g.realm = 4
	g.level = 93
	g.journal.wins.fill(1)
	var h = app.hud
	var s = h.survey
	var distance0 = .0
	for z in A.FIELDS:
		var w = g.wild
		w.book(z).cleared = 4095
		w.book(z).wins[0] = 1
		w.book(z).timer = 0.
		w.waits[z] = 0.
		app.start(false, z, Vector2(0, -12) if z == 6 else Vector2.INF)
		key(KEY_Y)
		await refresh()
		check(app.mode == "explore", "open map " + str(z))
		var pins = h.zones.filter(func(b): return b.id.begins_with("local"))
		check(pins.size() == 21, "all camps and hidden sites " + str(z))
		var spans = s.chart.spans(z)
		check(spans.size() == (4 if z == 6 else 3), "include every bridge " + str(z))
		for span in spans:
			check(w.path.is_open(z, span[0], span[1]), "crossing aligned with bridge " + str(z))
		if z == 6 and not spans.is_empty():
			var red = spans.back()
			var mid = red[0].lerp(red[1], .5)
			check(mid.distance_to(Vector2(0, -46)) < .1, "arch in the cove")
			check(A.level(z, mid) > A.level(z, red[0]) + 4., "marked the raised walk")
		var titles = {}
		for id in A.Storm.CAMPS + A.Storm.CHALLENGES:
			var title = A.Country.name_of(z, id)
			check(not titles.has(title), "distinct destinations in %s · %s" % [A.name_of(z), title])
			titles[title] = true
		var boxes = s.chart.get("captions")
		check(boxes != null and boxes.size() >= 15, "all permanent captions on the atlas")
		if boxes:
			var used = []
			for rect in boxes.values():
				check(not used.any(func(d): return d.intersects(rect)), "legible place name " + str(z))
				used.append(rect)
				for span in spans:
					var origin = Vector2(h.cx - 232, h.cy - 11)
					var road = Rect2(origin + span[0] * s.chart.SCALE, (span[1] - span[0]) * s.chart.SCALE)
					check(not road.abs().grow(5.).intersects(rect), "keep bridges visible " + str(z))
				for pin in pins:
					check(not rect.intersects(pin.rect.grow(-3.)), "pin and label separate " + str(z))
		if pins.size() != 21:
			break
		for pin in pins:
			var i = int(pin.id.trim_prefix("local"))
			var center = pin.rect.get_center()
			check(h.action_at(center) == pin.id, "no overlap " + str([z, i]))
			var point = center - Vector2(h.cx - 232, h.cy - 11)
			check(point.distance_to(w.location(z, i) * s.chart.SCALE) < .15, "measured map pin")
			s.select(g, i)
			if w.available(g, i):
				var at = s.chart.approach(g, i)
				check(A.suitable(z, at), "clear approach " + str([z, i, at]))
				check(not s.route.is_empty(), "active route " + str([z, i]))
		key(KEY_Y)
		key(KEY_Y)
		await refresh()
		click("local14")
		await refresh()
		check(s.pick == 14 and s.length0 > 90., "distant destination")
		distance0 += s.length0
		key(KEY_F)
		check(app.mode == "soar" and app.sky.route == A.port(z), "flight stays in region")
		for i in 460:
			app.simulate(.06)
			if app.mode != "soar":
				break
		check(app.mode == "play" and w.camp == 14 and g.auto_hunt, "farm after flight " + str(z))
		key(KEY_Y)
		await refresh()
		click("site9")
		await refresh()
		key(KEY_R)
		check(w.camp == 9 and app.mode == "play" and g.auto_hunt, "stone after flight")
		check(g.pos.distance_to(A.Country.site(z, 9)) < .21, "correct recall point")
		key(KEY_Y)
		await refresh()
		click("page3")
		await refresh()
		click("species10")
		await refresh()
		check(s.pick == 19 and s.chart.page == 3, "select guardian from guide")
		key(KEY_Y)
	print("Total surveyed distance ", distance0)
	print("GAZETTEER ", failures.size(), " failures")
	await app.song.release_audio()
	app.queue_free()
	await process_frame
	await process_frame
	quit(int(not failures.is_empty()))
