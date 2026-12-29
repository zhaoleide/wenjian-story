extends "controls.gd"


func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	var g = app.game
	g.realm = 4
	g.level = 81
	app.start(false, 1)
	key(KEY_B)
	await refresh()
	click("runes")
	await refresh()
	if not failures.is_empty():
		quit(1)
		return
	check(app.hud.book.inscribing, "rune screen")
	click("unseal0")
	check(g.runes.lit == 0, "locked stays locked")
	for i in 4:
		g.equip({"id": -1, "family": 7, "slot": i, "rank": 4, "rating": 299})
		g.runes.ranks[i] = 3
	await refresh()
	for i in 4:
		click("unseal" + str(i))
		await refresh()
	check(g.runes.full(g), "four toggles")
	click("done")
	await refresh()
	check(not app.hud.book.inscribing, "return to gear")
	key(KEY_ESCAPE)
	await refresh()
	var b = app.blades
	check(b.extras.orbit[0].visible, "halo on")
	g.spawn(-1)
	g.boss.hp = int(.45 * g.boss.maximum)
	g.boss.age = 2.
	g.boss.delay = .0
	g.boss.pos = g.pos + Vector2.UP * 3.
	app.simulate(.14)
	var foe = app.living[g.boss.id]
	check(foe.mantle.visible and g.boss.phase_two, "boss has a fiery second form")
	check(not g.hazards.is_empty(), "pattern")
	g.boss.guard = 1.
	g.hit(g.boss, 1., 0)
	await refresh()
	check(not foe.mantle.visible and g.hazards.is_empty(), "shell falls")
	check(not b.warnings.keys().any(func(k): return k < 0), "no retired warnings")
	g.runes.toggle(2)
	await refresh()
	check(not b.extras.orbit[0].visible, "disabled")
	for n in 5:
		if n != 1:
			b.handle(
				{"kind": "proc", "at": g.pos, "from": g.pos + Vector2.UP * 1.72, "radius": 4., "rune": n}
			)
	app.home()
	check(not b.extras.orbit[0].visible and b.flakes.is_empty(), "clean appearance on exit")
	await app.song.release_audio()
	app.queue_free()
	await process_frame
	await process_frame
	print("REGALIA ", failures.size(), " failures • ", buttons, " clicks")
	quit(int(not failures.is_empty()))
