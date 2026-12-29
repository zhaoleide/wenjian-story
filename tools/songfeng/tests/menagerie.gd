extends SceneTree
## Verify the imported meshes, pivots and visible motion of every monster on disk.
const Puppet = preload("res://scripts/spirits.gd")
const Atlas = preload("res://scripts/atlas.gd")
const Trial = preload("res://scripts/trial.gd")
var failures = []


func check(valid, why):
	if not valid and why not in failures:
		print("FAIL ", why)
		failures.append(why)


func _initialize():
	call_deferred("run")


func run():
	var probe = Puppet.new()
	var ready = probe.has_method("model_for")
	probe.free()
	if not ready:
		print("FAIL regional model roster missing")
		quit(1)
		return
	var app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	var shapes = {}
	var pivots = 0
	for z in Atlas.CAMPAIGN:
		for k in 5:
			var s = Trial.Spirit.new()
			s.species = k
			s.district = z
			s.age = 5.
			s.id = z * 5 + k
			s.moving = true
			s.face = Vector2.DOWN
			var n = Puppet.new()
			app.actors.add_child(n)
			var shape = n.model_for(s)
			check(shape not in shapes, "unique silhouette " + shape)
			shapes[shape] = true
			if not ResourceLoader.exists("res://art/Stage/" + shape + ".glb"):
				check(false, "missing art " + shape)
				n.free()
				continue
			n.setup(s, app.land, app.blades)
			check(n.joints.size() >= 3 and n.body, "animated body " + shape)
			pivots += n.joints.size()
			var moves = {}
			for part in n.joints:
				moves[part] = n.joints[part].transform
			for i in 24:
				s.pos += Vector2.UP * .051
				s.age += .037
				n.advance(.037, s)
			var moving = 0
			for part in n.joints:
				var mesh = n.joints[part]
				check(
					mesh.mesh and mesh.material_override and mesh.global_transform.is_finite(),
					"valid geometry " + shape
				)
				if not mesh.transform.is_equal_approx(moves[part]):
					moving += 1
			check(moving >= 2, "joint animation " + shape)
			s.warning = .562
			s.duration = .76
			n.advance(.016, s)
			s.frost = 1.
			n.advance(.016, s)
			n.retire()
			check(n.fade(.63), "fade " + shape)
			n.free()
		await process_frame
	check(shapes.size() == 70, "full roster")
	print(
		"MENAGERIE ",
		failures.size(),
		" failures • ",
		shapes.size(),
		" imported spirits • ",
		pivots,
		" pivots"
	)
	await app.song.release_audio()
	app.queue_free()
	for i in 3:
		await process_frame
	quit(int(not failures.is_empty()))
