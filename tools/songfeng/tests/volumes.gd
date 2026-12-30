extends "controls.gd"
## Run the real title picker against private files. Never touch an actual
## player slot in an unpacked test project or in the downloadable package.
var base: String
var files = []


func spoil(at, txt):
	var fd = FileAccess.open(at, FileAccess.WRITE)
	fd.store_string(txt)
	fd.close()


# Before the first landing, the pilot can already see every region.
func lights(phase: String):
	var regions = app.land.regions
	var w = app.game.wild
	var district = regions.outlands
	for i in district.floating.size():
		check(district.floating[i].visible == w.town.done(i), phase + " lamp " + str(i))
	for z in app.Atlas.FIELDS:
		var posts = regions.plain.posts if z == app.Atlas.Storm.ZONE else district.beacons[z]
		var correct = true
		for i in app.Atlas.Storm.CAMPS:
			correct = correct and posts[i].visible == w.book(z).done(i)
		check(correct, phase + " field " + str(z))


func checks():
	var g = app.game
	var a = app.archives
	a.base = base
	app.profile.paths(base)
	app.profile.allow = true
	for i in 3:
		var save = a.open_slot(i)
		files.append_array([save.file, save.previous, save.temporary])
	files.append_array([a.marker(), a.marker() + ".new"])
	g.start(true)
	g.advance(15.)
	g.settle()
	g.fashion.wear(g, 0, [9, 8, 2, 1])
	g.story.finish(g, 0)
	g.wild.steps[1] = 3
	g.wild.choices[1] = 2
	g.wild.finds[1] |= 1 << 4
	app.profile.options.night = true
	app.home()
	var before = g.snapshot()
	app.profile.write(g)
	check(app.profile.file == base + "terrace.json", "legacy file first")
	var record = FileAccess.get_file_as_string(app.profile.file)
	await refresh()
	click("volumes")
	await refresh()
	check(app.mode == "archives" and a.current == 0 and a.list.size() == 3, "select where to save")
	app.land.regions.posts.lamps[1].hide()
	click("volume1")
	await refresh()
	check(record == FileAccess.get_file_as_string(app.profile.file), "highlight never writes")
	click("switch")
	await refresh()
	check(app.mode == "home" and a.current == 1 and app.profile.primary_valid, "new profile")
	lights("fresh slot")
	check(
		(
			app.game.level == 1
			and app.game.kills == 0
			and app.game.story.seen == 0
			and app.game.fashion.current == -1
		),
		"independent"
	)
	check(
		app.profile.options.night and app.hud.g == app.game and app.wardrobe.fitted == -1,
		"shared display, fresh actor"
	)
	check(
		app.land.regions.posts.lamps[1].visible, "fresh character sees unclaimed lamps on distant islands"
	)
	app.game.start(true)
	app.game.advance(35.)
	app.game.settle()
	app.home()
	var second = app.game.snapshot()
	var marker = FileAccess.get_file_as_string(a.marker())
	check(marker == "1", "remember last slot")
	key(KEY_F2)
	key(KEY_LEFT)
	key(KEY_ENTER)
	await refresh()
	check(a.current == 0 and app.game.snapshot() == before, "switch back to legacy progress")
	lights("previous slot")
	check(
		not app.land.regions.posts.lamps[1].visible, "old character sees claimed lamps on distant islands"
	)
	check(app.wardrobe.fitted == 0 and app.hud.g == app.game, "wardrobe restored")
	check(FileAccess.get_file_as_string(a.marker()) == "0", "relaunch same active")
	var s = a.open_slot(2)
	spoil(s.file, "{corrupt")
	key(KEY_F2)
	await refresh()
	click("volume2")
	await refresh()
	click("switch")
	check(
		app.mode == "archives" and a.current == 0 and FileAccess.get_file_as_string(s.file) == "{corrupt",
		"never clobber broken slot"
	)
	key(KEY_ESCAPE)
	spoil(a.marker(), "42")
	check(a.preferred() == 0, "malformed preference")
	var t = a.open_slot(1)
	spoil(t.file, "broken primary")
	key(KEY_F2)
	key(KEY_RIGHT)
	key(KEY_ENTER)
	check(a.current == 1 and app.profile.recovered and app.game.kills == 0, "single slot recovers backup")
	check(FileAccess.get_file_as_string(s.file) == "{corrupt", "does not touch other slot")
	key(KEY_F2)
	key(KEY_ESCAPE)
	var cp = a.open_slot(0)
	var f = app.Trial.new()
	cp.read(f)
	check(f.snapshot() == before and second != before, "original preserved")
	# Simulate a separate launch and an interrupted rename. A fully written
	# temporary can only take priority when the primary file is absent.
	var reopen = {"profile": app.Album.new(), "game": app.Trial.new()}
	var another = app.archives.get_script().new()
	another.base = base
	another.boot(reopen)
	check(another.current == 1 and reopen.game.snapshot() == app.game.snapshot(), "boot same volume")
	var scratch = app.Trial.new()
	spoil(s.temporary, JSON.stringify({"progress": second}))
	spoil(s.previous, JSON.stringify({"progress": before}))
	s.read(scratch)
	check(s.recovered and scratch.snapshot() == before, "bad primary favors backup")
	DirAccess.remove_absolute(s.file)
	s.read(scratch)
	check(s.recovered and scratch.snapshot() == second, "valid temp wins in rename gap")
	s.write(g)
	spoil(s.file, "broken again")
	s.read(scratch)
	check(s.recovered and scratch.snapshot() == second, "recovered temp survives another failure")
	spoil(s.temporary, "bad")
	spoil(s.previous, "corrupted")
	s.read(scratch)
	s.write(g)
	check(
		s.blocked and s.failed and FileAccess.get_file_as_string(s.temporary) == "bad",
		"all sources corrupted read only"
	)
	another.remember(2)
	another.boot(reopen)
	check(reopen.profile.blocked and another.rescue != "", "all three occupied, no clobber")
	DirAccess.remove_absolute(t.file)
	if FileAccess.file_exists(t.previous):
		DirAccess.remove_absolute(t.previous)
	reopen = {"profile": app.Album.new(), "game": app.Trial.new()}
	another.boot(reopen)
	check(
		another.current == 1 and another.preferred() == 1 and not reopen.profile.blocked,
		"fallback empty slot tracked"
	)
	check(
		reopen.game.level == 1 and FileAccess.get_file_as_string(s.previous) == "corrupted",
		"original preserved for manual recovery"
	)
	app.start(true, 0)
	key(KEY_F2)
	check(app.mode == "play", "not during battle")


func run():
	base = "user://qa-volumes-%d-" % Time.get_ticks_usec()
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	app.game.wild.town.lanterns = 1 << 3
	for z in app.Atlas.FIELDS:
		app.game.wild.book(z).cleared = 1 << z
	root.add_child(app)
	lights("boot")
	app.set_process(false)
	await refresh()
	if "archives" in app:
		await checks()
	else:
		check(false, "missing slot selector")
	app.profile.allow = false
	await app.song.release_audio()
	app.queue_free()
	for i in 4:
		await process_frame
	for path in files:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	print("VOLUMES ", failures.size(), " failures, ", buttons, " clicks")
	quit(int(not failures.is_empty()))
