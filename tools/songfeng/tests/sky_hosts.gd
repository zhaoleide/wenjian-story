extends "controls.gd"
const A = preload("res://scripts/atlas.gd")
const Actor = preload("res://scripts/spirits.gd")


func run():
	var file = "res://art/SkyHosts.json"
	if not FileAccess.file_exists(file):
		print("FAIL sky models absent")
		quit(1)
		return
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	var g = app.game
	var all = {}
	var names = {}
	for z in A.Isles.ZONES:
		for role in 6 if z in A.Isles.FIELDS else 5:
			g.zone = z
			g.wild.camp = A.Isles.LORD if role == 5 else 0
			var s = g.Spirit.new()
			s.district = z
			s.species = 2 if role == 5 else role
			s.area_boss = role == 5
			s.hp = 100
			s.maximum = 100
			s.id = all.size() + 1
			s.face = Vector2.DOWN
			var a = Actor.new()
			var model = a.model_for(s)
			var name0 = g.title(s.species)
			check(not all.has(model) and not names.has(name0), "unique sky spirit " + name0)
			names[name0] = true
			all[model] = true
			if not ResourceLoader.exists("res://art/Stage/" + model + ".glb"):
				check(false, "missing " + model)
				a.free()
				continue
			app.add_child(a)
			a.setup(s, app.land, app.blades)
			check(a.fins.size() == 2 and a.joints.size() >= 5, "articulated " + name0)
			s.moving = true
			s.warning = .39
			s.duration = .74
			for n in 24:
				s.age += .042
				s.pos.x += .08
				s.warning = maxf(.0, s.warning - .042)
				s.lunge = .16 if n == 10 else .0
				a.advance(.042, s)
			if role == 5 or (s.species == 2 and A.dungeon(z)):
				check(
					a.joints.has("Mandala") and absf(a.joints.Mandala.rotation.z) > .01,
					"animated crown " + model
				)
			a.free()
		await process_frame
	check(all.size() == 33, "all six locales")
	g.zone = 0
	g.wild.camp = 0
	await app.song.release_audio()
	app.queue_free()
	await process_frame
	print("SKY_HOSTS ", failures.size(), " failures")
	quit(int(not failures.is_empty()))
