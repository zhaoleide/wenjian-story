extends SceneTree
## Exercise the runtime close request with pending drops on a disposable profile.
const Trial = preload("res://scripts/trial.gd")
const Profile = preload("res://scripts/save.gd")


func _initialize():
	call_deferred("run")


func run():
	var app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	var base = "user://close-%s-" % str(Time.get_ticks_usec())
	app.profile.paths(base)
	app.profile.allow = true
	app.tap("farm")
	for i in 360:
		app.simulate(1. / 30.)
		if app.game.pickups.size() != 0:
			break
	var earned = app.game.snapshot()
	var has_pending = app.game.pickups.size() > 0
	app._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	app.quit_game()
	var profile = Profile.new()
	profile.paths(base)
	var copy = Trial.new(1)
	profile.read(copy)
	var ok = app.closing and has_pending and copy.snapshot() == earned
	for path in [profile.file, profile.previous, profile.temporary]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	if ok:
		print("CLOSE pending loot saved")
	else:
		print("FAIL progress at shutdown")
