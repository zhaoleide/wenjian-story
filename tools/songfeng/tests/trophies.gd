extends "controls.gd"
## Every inventory medallion is rendered from the actual worn mesh. A fast
## dungeon settlement must not erase the boss drop before its first frame.
const Atlas = preload("res://scripts/atlas.gd")


func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	var g = app.game
	var b = app.blades
	var h = app.hud
	if h.has_method("portrait_rect"):
		var regions = {}
		var tex = h.LOOT.get_image()
		for f in g.Treasures.SCHOOLS.size():
			for slot in 4:
				for rank in 5:
					var box = h.portrait_rect(slot, rank, f)
					check(box.size.x >= 96 and box.size.x == box.size.y, "square, high definition portrait")
					check(Rect2i(Vector2i.ZERO, tex.get_size()).encloses(box), "inside atlas")
					if not Rect2i(Vector2i.ZERO, tex.get_size()).encloses(box):
						continue
					var img = tex.get_region(box)
					check(img.get_used_rect().size.length() > .48 * box.size.x, "nonempty icon")
					regions[hash(img.get_data())] = true
		check(regions.size() == 260, "260 distinct rendered thumbnails")
	else:
		check(false, "unique item portrait lookup")
	g.realm = 4
	g.level = 91
	app.start(true, 12)
	g.spawn(-1)
	var boss_id = g.boss.id
	g.hit(g.boss, 999., 0)
	app.simulate(.036)
	check(g.result == 1 and g.pickups.is_empty() and g.pieces() == 1, "immediate settlement")
	check(b.drops.has(boss_id), "trophy still rising despite immediate settlement")
	if b.drops.has(boss_id):
		var shape = b.drops[boss_id]
		check(
			shape.rank == 4 and shape.family == 7 and shape.trophy and shape.node.is_visible_in_tree(),
			"legendary prize"
		)
		var p = shape.node.position
		app.simulate(.279)
		check(b.drops.has(boss_id) and p.distance_to(shape.node.position) > .19, "rise")
		key(KEY_C)
		var age = shape.elapsed
		app.simulate(.138)
		check(shape.elapsed == age, "freeze during report")
		key(KEY_C)
		for j in 26:
			app.simulate(.1)
		check(not b.drops.has(boss_id) and g.pieces() == 1, "no duplicate and no leak")
	app.start(true)
	for i in 220:
		app.simulate(.1)
		check(b.drops.size() < 8, "bounded trophies")
		if i % 40 == 0:
			await process_frame
	app.home()
	check(b.drops.is_empty(), "no pickups in title")
	await app.song.release_audio()
	app.queue_free()
	for i in 3:
		await process_frame
	print("TROPHIES ", failures.size(), " failures")
	quit(0 if failures.is_empty() else 1)
