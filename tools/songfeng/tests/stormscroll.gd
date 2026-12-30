extends "controls.gd"
const Atlas = preload("res://scripts/atlas.gd")
const Flight = preload("res://scripts/soar.gd")


func run():
	var travel = preload("res://scripts/travel_ui.gd").new()
	var p = travel.project(Atlas.ORIGINS[7])
	var bounds = Rect2(11., 11., 799., 639.)
	for x in range(-390, 968, 7):
		for z in range(-399, 316, 11):
			if not bounds.has_point(travel.project(Vector3(x, 0, z))):
				check(false, "flight path stays on world atlas")
				break
		if failures.size():
			break
	for i in 96:
		var axis = Vector2.from_angle(i * TAU / 96.)
		var shore = Atlas.world(7, axis * Atlas.edge(7, axis))
		var ink = travel.project(shore)
		if absf(p.x - ink.x) > 81. or absf(p.y - ink.y) > 86.:
			check(false, "coast over the illustrated island")
			break
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	key(KEY_6)
	key(KEY_M)
	await refresh()
	for j in Atlas.ORIGINS.size():
		click("point" + str(Atlas.port(j)))
		check(app.next_port == Atlas.port(j), "chart pin %d" % j)
		await refresh()
	check(app.mode == "map", "can select every island")
	print("STORMSCROLL ", failures.size(), " failures")
	await app.song.release_audio()
	app.queue_free()
	await process_frame
	await process_frame
	quit(int(not failures.is_empty()))
