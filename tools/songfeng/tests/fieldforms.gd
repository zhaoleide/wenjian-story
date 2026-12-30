extends "controls.gd"
const A = preload("res://scripts/atlas.gd")


# Exercise all regional rigs in the live scene, including joint attachment and
# release, then beat each guardian with the simulator's real skill rotation.
func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	var g = app.game
	g.level = 98
	g.realm = 4
	g.journal.wins.fill(1)
	g.random.seed = 1531
	var models = {}
	var kills = 0
	for z in A.P.WILD:
		var w = g.wild
		var book = w.book(z)
		book.cleared = 4095
		book.timer = 0.
		for site in range(9, 21):
			var target = w.location(z, site)
			app.start(site >= 18, z, target)
			app.simulate(.019)
			check(w.camp == site, "walk-in encounter " + str([z, site, w.camp]))
			if site < 18:
				for s in g.foes:
					var row = A.models[s.skin()][s.appearance()]
					check(
						app.living.has(s.id) and app.living[s.id].model_for(s) == row[0], "resident model"
					)
					check(g.title(s.species) == A.OPPONENTS[s.skin()][s.appearance()], "resident title")
				await process_frame
				continue
			var first = true
			var trophy = 0
			var at = g.journal.wins[z]
			for t in 775:
				g.advance(.126)
				if g.boss and first:
					app.sync(.01)
					var s = g.boss
					var body = app.living[s.id]
					check(s.area_boss and body.mantle != null, "visible area boss")
					models[body.model_for(s)] = true
					s.warning = .815
					s.duration = 1.
					g.invocation(s)
					app.sync(.1)
					first = false
				for e in g.events:
					if e.kind == "drop" and e.trophy:
						trophy += 1
						check(e.rank == 4 and e.family == A.LOOT[z], "first local equipment")
				g.events.clear()
				if w.cleared:
					break
			check(
				w.cleared and trophy == 1 and not g.auto_hunt,
				"real encounter " + str([z, site, g.downs, trophy])
			)
			check(g.journal.wins[z] == at and book.wins[site - 18] == 1, "separate victory")
			kills += trophy
			g.settle()
			await process_frame
	check(models.size() == 18 and kills == 18, "18 guardian forms and first drops")
	check(g.wild.plain.seen == 0, "thunder codex not touched")
	print("Trophies ", kills, " and models ", models.size())
	print("FIELDFORMS ", failures.size(), " failures")
	await app.song.release_audio()
	app.queue_free()
	await process_frame
	await process_frame
	quit(int(not failures.is_empty()))
