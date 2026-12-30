extends "controls.gd"
const Atlas = preload("res://scripts/atlas.gd")


func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	var r = app.land.regions
	var h = r.get("botany")
	check(h != null, "Mortal realm plants")
	var total = 0
	if h:
		var first_types = {}
		for k in Atlas.FIELDS + [0, 4]:
			var batches = h.beds[k]
			var amount = 0
			var types = {}
			for patch in batches:
				var batch = patch.multimesh
				amount += batch.instance_count
				check(
					patch.get_parent() == r.zones[k] and patch.material_override == h.tint, "spatial batch"
				)
				check(batch.mesh.get_faces().size() >= 420, "petals")
				types[batch.mesh] = true
				if DisplayServer.get_name() == "headless":
					continue
				for j in batch.instance_count:
					var a = batch.get_instance_transform(j)
					var pos = a.origin
					check(a.is_finite() and absf(pos.y - r.ground(k, Atlas.xz(pos))) < .072, "root contact")
			check(
				types.size() >= 2 and amount >= (86 if k in Atlas.FIELDS else 15),
				"botanical palette " + str(k)
			)
			total += amount
			first_types[batches[0].multimesh.mesh] = true
		check(first_types.size() == 9, "nine local plants")
		var patch = h.beds[8][0]
		r.quality(0)
		var near = patch.visibility_range_end
		var low = patch.multimesh.visible_instance_count
		r.quality(2)
		check(
			near < patch.visibility_range_end and low < patch.multimesh.visible_instance_count,
			"adjust density"
		)
		app.land.wind(16.4)
		app.land.hour(.75)
		app.land.eye(Vector3.ONE * 3., Vector3.ONE)
		check(
			(
				is_equal_approx(h.tint.get_shader_parameter("breeze"), 16.4)
				and h.tint.get_shader_parameter("traveler") == Vector3.ONE
				and h.tint.get_shader_parameter("dusk") == .75
			),
			"breeze, footsteps and moonlight"
		)
	print("WILDFLOWERS ", failures.size(), " failures • ", total, " sprigs")
	await app.song.release_audio()
	app.queue_free()
	for i in 3:
		await process_frame
	quit(int(not failures.is_empty()))
