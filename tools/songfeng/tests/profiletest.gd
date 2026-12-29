extends SceneTree
const Trial = preload("res://scripts/trial.gd")
const Profile = preload("res://scripts/save.gd")
var failures = []


func check(ok: bool, description: String):
	if not ok:
		print("FAIL ", description)
		failures.append(description)


func damage(file: String, message: String):
	var stream = FileAccess.open(file, FileAccess.WRITE)
	stream.store_string(message)
	stream.close()


func _initialize():
	# A private disposable path keeps this test isolated from player progress.
	var base = "user://qa-%s-" % str(Time.get_ticks_usec())
	var profile = Profile.new()
	if not profile.has_method("paths"):
		print("FAIL missing test profile directory")
		quit(1)
		return
	profile.paths(base)
	var g = Trial.new(86)
	g.start(true)
	g.advance(17.83)
	g.settle()
	g.realm = 3
	check(g.wear_robe(1), "equip earlier appearance")
	profile.options.quality = 2
	profile.options.shake = false
	profile.write(g)
	var saved = g.snapshot()
	g.advance(19.294)
	g.settle()
	profile.write(g)
	check(not profile.failed, "two writes")
	var again = Trial.new(1)
	var copy = Profile.new()
	copy.paths(base)
	copy.read(again)
	check(
		again.snapshot() == g.snapshot() and copy.options == profile.options,
		"progress and options round trip"
	)
	var invalid = g.snapshot()
	invalid.gear = [3]
	damage(copy.file, JSON.stringify({"progress": invalid, "options": {"quality": "bad"}}))
	copy.read(again)
	check(again.snapshot() == saved, "valid JSON with bad equipment falls back")
	damage(copy.file, "{incomplete")
	again = Trial.new(4)
	copy.read(again)
	check(again.snapshot() == saved, "bad JSON falls back")
	check(again.realm == 3 and again.robe() == 1 and again.unlocked(7), "worn robe survives disk recovery")
	copy.write(g)
	damage(copy.file, "bad")
	again = Trial.new(7)
	copy.read(again)
	check(again.snapshot() == saved, "do not rotate a damaged primary over the good backup")
	var earlier = again.snapshot()
	copy.allow = false
	copy.write(g)
	copy.read(again)
	check(
		again.snapshot() == earlier and FileAccess.get_file_as_string(copy.file) == "bad",
		"rehearsal never writes"
	)
	copy.allow = true
	damage(copy.file, JSON.stringify({"progress": saved, "options": {"shake": false}}))
	copy.read(again)
	check(copy.options.get("hitstop", -1) == 0, "older reduced motion preference")
	damage(copy.file, JSON.stringify({"progress": saved, "options": {"hitstop": 9}}))
	copy.read(again)
	check(copy.options.get("hitstop", -1) == 2, "hitstop preference bounded")
	for name in [copy.file, copy.previous, copy.temporary]:
		if FileAccess.file_exists(name):
			DirAccess.remove_absolute(name)
	var at_drop = Trial.new(18)
	at_drop.start(true)
	for i in range(180):
		at_drop.advance(.05)
		if at_drop.pickups.size():
			break
	check(at_drop.pickups.size() > 0, "found unclaimed drop")
	var startup = Trial.new(22)
	startup.restore(at_drop.snapshot())
	at_drop.settle()
	check(
		startup.snapshot() == at_drop.snapshot(),
		"dropping out between death and pickup preserves item exactly once"
	)
	print("PROFILE ", failures.size(), " failures")
	quit(1 if failures.size() else 0)
