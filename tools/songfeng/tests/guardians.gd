extends "controls.gd"
const Trial = preload("res://scripts/trial.gd")
const Puppet = preload("res://scripts/spirits.gd")


func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	var total = 0
	var names = []
	for k in 4:
		var s = Trial.Spirit.new()
		if s.get("guardian") == null:
			check(false, "guardian role")
			break
		s.guardian = k
		s.district = [2, 7, 9, 13][k]
		s.species = 2
		s.maximum = 6780
		s.hp = 6780
		s.guard = 100.
		s.age = .46
		s.moving = true
		var n = Puppet.new()
		app.actors.add_child(n)
		n.setup(s, app.land, app.blades)
		var shape = n.model_for(s)
		check(shape not in names and n.kind == "guardian" and s.body() > 1.3, "scale " + shape)
		names.append(shape)
		check(n.joints.size() > 10 and s.label_height() > 4., "silhouette " + shape)
		for part in n.joints.values():
			check(part.is_visible_in_tree() and part.mesh and part.material_override == n.mat, "material")
			total += 1
		check(
			(
				n.joints[["Jaw", "Jaw", "FanL", "SunR"][k]].get_parent()
				== n.joints[["Head", "Head", "PinionL", "SleeveR"][k]]
			),
			"parentage"
		)
		var last = {}
		var current = {}
		var paths = {}
		var peak = .0
		for i in 140:
			s.age += 1. / 60.
			s.pos.y += .015
			s.duration = 1.5
			s.warning = maxf(.0, 1.5 - i / 60.)
			s.lunge = clampf(1.5 - i / 60. + .234, .0, .234) if s.warning == 0. else .0
			n.advance(1. / 60., s)
			for key0 in n.joints:
				var p = n.joints[key0]
				var q = p.quaternion
				if last.has(key0):
					peak = maxf(peak, q.angle_to(current[key0]))
					if q.angle_to(last[key0]) > .028:
						paths[key0] = true
				else:
					last[key0] = q
				current[key0] = q
				check(p.global_transform.is_finite(), "finite")
		check(
			paths.size() >= n.joints.size() - 1 and peak < .739,
			"smooth attack " + shape + " " + str(paths.size()) + " " + str(peak)
		)
		s.frost = 1.
		n.advance(.017, s)
		n.retire()
		check(n.fade(.719), "retire " + shape)
		n.free()
	print("GUARDIANS ", failures.size(), " failures ", total, " parts")
	await app.song.release_audio()
	app.queue_free()
	for i in 3:
		await process_frame
	quit(int(not failures.is_empty()))
