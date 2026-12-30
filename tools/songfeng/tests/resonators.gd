extends "controls.gd"


func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	app.tap("stormvault")
	var g = app.game
	g.spawn(-1)
	app.sync(.01)
	var s = g.boss
	var soldier = app.living[s.id]
	var joints = soldier.joints
	var working = true
	for k in 8:
		if not joints.has("Drum" + str(k)):
			working = false
	check(
		working and joints.has("Mallet") and joints.has("Cincture"),
		"eight articulated thunder drums, bell hammer and silk"
	)
	if working:
		var p = joints.Drum0
		var origin = p.position
		var full = p.scale.x
		for i in 30:
			s.age += .02
			soldier.advance(.02, s)
		check(p.position.distance_to(origin) > .056, "floating orbit")
		s.broken = 2.1
		s.guard = .0
		soldier.advance(.1, s)
		check(p.scale.x < full * .85, "collapsed drum guard")
		s.broken = .0
		s.guard = 100.
		s.phase_two = true
		for i in 12:
			soldier.advance(.1, s)
		check(p.scale.x >= full, "drums restored")
		s.frost = .93
		var held = p.transform
		soldier.advance(.1, s)
		check(held.is_equal_approx(p.transform), "frozen")
		check(joints.Mallet.get_parent() == joints.ArmL, "hammer grip")
	app.start(false, 7)
	g.spawn(-1)
	app.sync(.01)
	s = g.boss
	soldier = app.living[s.id]
	joints = soldier.joints
	check(joints.has("StormHorn") and joints.has("Mandible"), "qilin crown and jaw")
	if joints.has("StormHorn") and joints.has("Mandible"):
		check(joints.StormHorn.get_parent() == joints.Head, "horn follows head")
		var before = joints.Mandible.rotation.x
		s.warning = .14
		s.duration = 1.64
		soldier.advance(.02, s)
		check(joints.Mandible.rotation.x > before + .14, "roar telegraphs pounce")
		s.broken = 2.13
		s.guard = .0
		soldier.advance(.1, s)
		check(not joints.StormHorn.visible, "horn lost while open")
		s.broken = .0
		s.guard = 100.
		soldier.advance(.1, s)
		check(joints.StormHorn.visible, "horn restored")
	print("RESONATORS ", failures.size(), " failures")
	await app.song.release_audio()
	app.queue_free()
	await process_frame
	await process_frame
	quit(int(not failures.is_empty()))
