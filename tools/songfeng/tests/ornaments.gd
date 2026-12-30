extends "controls.gd"
const Atlas = preload("res://scripts/atlas.gd")
const Trial = preload("res://scripts/trial.gd")
const Puppet = preload("res://scripts/spirits.gd")
const HOSTS = {
	"beast": "Chest",
	"wisp": "Light",
	"bird": "Chest",
	"moth": "Chest",
	"crawler": "Shell",
	"knight": "Harness",
	"titan": "Harness",
	"wyrm": "Head"
}


func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	var seen = {}
	var mounted = 0
	for z in Atlas.CAMPAIGN:
		for i in 5:
			var s = Trial.Spirit.new()
			s.district = z
			s.id = z * 5 + i
			s.species = i
			s.age = 1.3
			var node = Puppet.new()
			app.actors.add_child(node)
			node.setup(s, app.land, app.blades)
			node.advance(.56, s)
			var desc = node.model_for(s)
			check(node.joints.has("FinL") and node.joints.has("FinR"), "pair " + desc)
			if not node.joints.has("FinL"):
				node.free()
				continue
			var left = node.joints.FinL
			var right = node.joints.FinR
			for part in [left, right]:
				var parent = HOSTS[node.kind]
				check(part.get_parent() == node.joints[parent], "anatomy " + desc)
				check(
					part.mesh.get_faces().size() > 258 and part.global_transform.is_finite(),
					"silhouette " + desc
				)
				mounted += 1
			var pose = left.transform
			s.age += .78
			s.moving = true
			node.advance(.15, s)
			check(not left.transform.is_equal_approx(pose), "wind " + desc)
			var moving = left.transform
			s.warning = .18
			s.duration = .67
			node.advance(.04, s)
			check(
				(
					not left.transform.is_equal_approx(moving)
					and node.mat.get_shader_parameter("resonance") > .3
				),
				"windup " + desc
			)
			pose = left.transform
			s.frost = .7
			s.age += .27
			node.advance(.08, s)
			check(left.transform.is_equal_approx(pose), "frost " + desc)
			seen[node.kind] = true
			node.free()
		await process_frame
	check(mounted == 140 and seen.size() == 8, "complete catalogue")
	print("ORNAMENTS ", failures.size(), " failures ", mounted, " secondary joints")
	await app.song.release_audio()
	app.queue_free()
	for i in 3:
		await process_frame
	quit(int(not failures.is_empty()))
