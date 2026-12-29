extends "controls.gd"
## Check actual event ordering: a first clear and a verdict may be emitted
## in the same frame, and the farm resumes five seconds later.
const Atlas = preload("res://scripts/atlas.gd")


func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	var g = app.game
	var h = app.hud
	g.level = 90
	g.realm = 4
	g.journal.wins.fill(1)
	for z in [1, 10, 14]:
		g.journal.wins[z] = 0
		app.start(true, z)
		g.spawn(-1)
		g.hit(g.boss, 1999., 0)
		app.simulate(.04)
		check(g.journal.wins[z] == 1, "real first " + str(z))
		if z == 14:
			check("人间" in h.announcement and "天劫" in h.subheading, "human realm ending and next steps")
		else:
			check("首" in h.announcement and "灵" in h.subheading, "first clear preserves visible pet unlock")
		check("awards" in h and h.awards.any(func(row): return "印记" in row.label), "seals receipt")
		if z == 10:
			check(h.loot_lines.size() >= 1 and h.loot_lines[0].rank == 4, "guaranteed collectible visible")
		await refresh()
		await process_frame
	check(g.set_ordeal(true), "ordeal")
	g.journal.ordeals.fill(1)
	g.journal.ordeals[6] = 0
	app.start(true, 6)
	g.spawn(-1)
	g.hit(g.boss, 1999., 0)
	app.simulate(.04)
	check("天劫" in h.announcement and "十四" in h.subheading, "ending for any last calamity seal")
	g.set_ordeal(false)
	app.start(false, 5, Atlas.SECRETS[5])
	check("宝匣" in h.announcement, "treasure confirmation")
	app.start(false, 5, Atlas.SECRETS[5])
	check(h.banner_age <= .0 and ("awards" not in h or h.awards.is_empty()), "reward only once")
	h.handle({"kind": "spawn", "species": 4, "id": 213, "at": Vector2.ZERO})
	check("稀有" in h.alert, "rare sighting")
	h.handle({"kind": "remedy", "restored": 193, "at": Vector2.ZERO})
	check(h.glyphs.any(func(row): return "193" in row.label), "auto pill")
	h.handle({"kind": "partner", "restored": 90, "pet": 1, "at": Vector2.ZERO})
	check(h.glyphs.any(func(row): return "90" in row.label), "pet healing")
	if "awards" in h:
		for i in 28:
			h.handle({"kind": "resource", "family": 1, "dust": 2, "seals": 1})
		check(h.awards.size() <= 3, "awards capped in long runs")
		h.tick(5.1)
		check(h.awards.is_empty(), "clear expired feedback")
	h.handle({"kind": "cache", "zone": 1, "jade": 432, "seals": 6, "dust": 8})
	check(
		"+432" in h.subheading and "+6" in h.subheading and "+8" in h.subheading, "show actual cache grants"
	)
	h.handle({"kind": "first", "zone": 2, "ordeal": false, "seals": 9, "dust": 7, "jade": 668})
	check(
		h.awards.any(func(row): return "+9" in row.label and "+7" in row.label and "+668" in row.label),
		"show actual first grants"
	)
	for i in 5:
		check(g.Treasures.QUALITIES[i] == g.RANKS[i] + "品", "consistent grades across catalogue and field")
	await app.song.release_audio()
	app.queue_free()
	for i in 3:
		await process_frame
	print("RECITAL ", failures.size(), " failures")
	quit(0 if failures.is_empty() else 1)
