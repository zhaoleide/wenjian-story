extends "controls.gd"
const Puppet = preload("res://scripts/spirits.gd")
const Trial = preload("res://scripts/trial.gd")


func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	app.start(false)
	var g = app.game
	var target = g.foes[0]
	target.hp = 100000
	target.maximum = target.hp
	target.pos = g.pos + Vector2.RIGHT * 2.1
	var enemy = app.living[target.id]
	enemy.advance(.57, target)
	g.chain = 3
	g.hit(target, 1., 0)
	var strike = g.events.filter(func(e): return e.kind == "hit").back()
	check(
		(
			strike.get("direction", Vector2.ZERO).is_equal_approx(Vector2.RIGHT)
			and strike.get("chain", 0) == 3
		),
		"incoming direction and finisher"
	)
	app.sync(.093)
	check(enemy.has_method("struck"), "directional reaction layer")
	var types = {}
	if enemy.has_method("struck"):
		var anchor = target.pos
		var q = enemy.recoil.global_position - enemy.global_position
		check(q.x > .057 and q.y > .123, "real event launches away from sword")
		enemy.advance(.057, target)
		var chest = Vector3.UP * target.chest_height()
		app.select(app.camera.unproject_position(enemy.recoil.to_global(chest)))
		check(g.selected == target and g.pursuing, "select the airborne silhouette")
		g.focus(null, false)
		app.select(app.camera.unproject_position(enemy.to_global(chest)))
		check(g.selected == target and g.pursuing, "preserve the grounded target")
		g.focus(null, false)
		enemy.advance(.611, target)
		check(
			enemy.recoil.transform.is_equal_approx(Transform3D.IDENTITY) and target.pos == anchor,
			"pose resets without simulation displacement"
		)
		target.embers = 1
		target.burn = .001
		g.enemy_ai(target, .011)
		check(g.events.filter(func(e): return e.kind == "hit").back().get("beat", 0) < 0, "sustain tag")
		var saved = g.snapshot()
		for area in app.Atlas.CAMPAIGN:
			for slot in 5:
				var s = Trial.Spirit.new()
				s.species = slot
				s.district = area
				s.age = 5.7
				s.id = area * 5 + slot
				var model = Puppet.new()
				app.actors.add_child(model)
				model.setup(s, app.land, app.blades)
				model.advance(.5, s)
				s.duration = .562
				s.warning = .162
				var previous = {}
				var peak = .0
				for frame in 27:
					s.age += 1. / 60.
					var countdown = .15 - frame / 60.
					s.warning = maxf(.0, countdown)
					s.lunge = maxf(.0, .234 + countdown) if countdown <= 0. else .0
					model.advance(1. / 60., s)
					for key in model.joints:
						var current = model.joints[key].quaternion
						if previous.has(key):
							peak = maxf(peak, previous[key].angle_to(current))
						previous[key] = current
				check(peak < .621, "continuous strike " + model.kind)
				model.struck({"slot": 8, "direction": Vector2.LEFT, "critical": true, "chain": 0})
				model.advance(.132, s)
				if slot == 2:
					check(
						absf(model.recoil.position.y) < .042 and model.recoil.position.length() < .091,
						"boss stays readable"
					)
				else:
					check(
						model.recoil.global_position.x < model.global_position.x,
						"push direction " + model.kind
					)
				var live = model.body.scale
				var joints = {}
				for k in model.joints:
					joints[k] = model.joints[k].transform
				model.retire()
				check(not model.fade(.284), "hold silhouette while falling")
				check(model.body.scale.y > live.y * .74, "no shrinking into an orb")
				check(
					joints.keys().any(
						func(k): return not joints[k].is_equal_approx(model.joints[k].transform)
					),
					"articulated fall " + model.kind
				)
				model.fade(.161)
				var dissolve = model.mat.get_shader_parameter("dissolve")
				check(dissolve and dissolve > 0., "dissolve begins")
				check(model.fade(.261), "bounded retirement")
				types[model.kind] = true
				model.free()
		check(types.size() == 8 and saved == g.snapshot(), "all families no reward mutation")
		target.hp = 0
		app.select(app.camera.unproject_position(enemy.global_position + chest))
		check(g.selected != target, "fallen figures cannot intercept a click")
	print("REACTIONS ", failures.size(), " failures • ", types.size(), " families")
	await app.song.release_audio()
	app.queue_free()
	await process_frame
	await process_frame
	quit(int(not failures.is_empty()))
