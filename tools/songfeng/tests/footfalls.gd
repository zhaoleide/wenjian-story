extends "controls.gd"


func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	var g = app.game
	g.level = 88
	g.realm = 4
	g.realm_mask = 32767
	g.journal.wins.fill(1)
	var tracks = app.land.get("tracks")
	check(tracks != null, "traces")
	var tests = 0
	if tracks:
		for zone in [1, 2, 5, 6, 7, 8, 9]:
			app.start(false, zone)
			check(tracks.count == 0, "clean entry")
			for i in 24:
				app.simulate(.031, Vector2.DOWN)
			check(
				tracks.count >= 4 and tracks.count <= 7 and tracks.visible and tracks.zone == zone,
				"steps " + str(zone)
			)
			check(tracks.side != tracks.last_side, "opposite feet")
			check(tracks.multimesh.visible_instance_count == tracks.count, "active pool")
			var n = tracks.count
			g.pos += Vector2(8., 0.)
			app.simulate(.01)
			check(tracks.count == n, "teleport skipped")
			for i in 202:
				tracks.advance(
					zone, Vector2(15. * cos(i * .047), 15. * sin(i * .047)), true, app.age + i * .103
				)
			check(
				tracks.count == tracks.LIMIT and tracks.multimesh.visible_instance_count == tracks.LIMIT,
				"fixed capacity"
			)
			tracks.advance(zone, Vector2.ZERO, false, app.age + 60.)
			check(not tracks.visible, "dissolve")
			tests += 1
		for site in [0, 4, 10, 12]:
			app.start(false, site)
			for i in 8:
				app.simulate(.055, Vector2.LEFT)
			check(tracks.count == 0 and not tracks.visible, "clear stone")
	print("FOOTFALLS ", failures.size(), " failures ", tests, " environments")
	await app.song.release_audio()
	app.queue_free()
	for j in 3:
		await process_frame
	quit(int(not failures.is_empty()))
