extends "controls.gd"


## The four late forms share the heroine's real skeleton, sword and motion.
func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	var g = app.game
	var w = app.wardrobe
	var antes = g.snapshot()
	check(not app.anim.has_animation_library("Beyond"), "defer loading the high-tier wardrobe")
	var actions = ["Mist", "Ember", "Crane", "Ascension"]
	var seen = {}
	for i in 4:
		var tier = 5 + i
		w.fit(tier, [4, 2, 4, 4], [2, 4, 1, 0])
		check(w.fitted == w.BEYOND + i and w.cloak == tier, "independent cut " + str(tier))
		if w.fitted < 0:
			continue
		check(
			w.weapon().visible and not w.garment(2).visible and not w.originals.Collar.visible,
			"weapon and no overlapping armour"
		)
		for knot in w.FROST:
			check(
				bool(w.originals[knot].material_override.get_shader_parameter("silver")) == (tier == 8),
				"frosted strands at 96"
			)
		var action = "Beyond/" + actions[i]
		check(
			app.anim.has_animation(action) and app.anim.get_animation(action).length > 2.51,
			"bound ceremony " + action
		)
		var part = w.looks[w.fitted][0]
		check(
			part.visible and part.get_parent() == app.rig and part.skin.get_bind_count() == 57,
			"wear the rigged model"
		)
		check(not seen.has(part.mesh) and part.mesh.get_faces().size() > 115000, "a complete new mesh")
		seen[part.mesh] = true
		check(part.material_override.get_shader_parameter("stitches") is Texture2D, "brocade")
		var gold = part.material_override.get_shader_parameter("inlay")
		w.fit(tier, [4, 2, 1, 4], [2, 4, 1, 0])
		check(
			part.material_override.get_shader_parameter("inlay") < gold,
			"armour rarity still visible on embroidery"
		)
		w.costume(g.fashion, 1, g.fashion.dyes[1])
		check(not part.visible and w.looks[1][0].visible, "fashion takes priority")
		for knot in w.FROST:
			check(
				not w.originals[knot].material_override.get_shader_parameter("silver"),
				"costume hides frost"
			)
		w.fit(2, [4, 4, 4, 4])
		check(
			w.items.Realm2.visible and w.fitted == -1 and w.originals.Collar.visible, "early rank restored"
		)
	app.update_attire()
	check(g.snapshot() == antes, "fitting leaves save alone")
	print("REGENTS ", failures.size(), " failures, ", seen.size(), " distinct wardrobe meshes")
	await app.song.release_audio()
	app.queue_free()
	for i in 3:
		await process_frame
	quit(0 if failures.is_empty() else 1)
