extends "controls.gd"
## Read the imported motion, not just a table of names.
const REQUIRED = [
	"Cut",
	"Return",
	"Cleave",
	"Thrust",
	"Sweep",
	"Raise",
	"Dodge",
	"Ward",
	"Vermilion",
	"Frost",
	"Starfall",
	"Thunderbolt",
	"Relay",
	"Flash",
	"Storm",
	"Judgment"
]


func blade(title, f):
	app.anim.play(title, 0.)
	app.anim.seek(f * app.anim.get_animation(title).length, true)
	return app.rig.get_bone_global_pose(app.sword)


func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	var g = app.game
	app.start(false)
	var registered = {}
	g.dodge_vector = Vector2.UP
	var hand = app.rig.find_bone("HandR")
	for i in REQUIRED.size():
		var slot = maxi(0, i - 2)
		g.cast(slot)
		app.sync(.0)
		app.hero_pose(.02)
		var title = g.clip
		check(title == REQUIRED[i] and app.anim.current_animation == title, "game clip " + REQUIRED[i])
		registered[title] = true
		check(app.anim.get_animation(title).get_track_count() >= 40, "skeleton " + title)
		var t = g.MIDPOINT[slot] if slot != 4 else .39
		var hit = blade(title, t)
		var high = hit.origin
		check(
			hit.origin.distance_to(app.rig.get_bone_global_pose(hand).origin) < .116, "grip stays in palm"
		)
		var a = blade(title, maxf(.01, t - .09))
		var b = blade(title, minf(1., t + .09))
		var swing = (b * (Vector3.UP * 1.48)).distance_to(a * (Vector3.UP * 1.48))
		if slot == 0:
			check(swing > 1.38, "strike carries through contact " + title)
			check(hit.basis.y.z > .42, "edge faces the locked target on " + title)
		if slot == 1:
			check(high.z > .63 and hit.basis.y.z > .935, "thrust fully extends")
		for sample in range(0, 21):
			var pose = blade(title, sample * .05)
			var tip = pose * (Vector3.UP * 1.49)
			check(
				pose.origin.is_finite() and tip.y > -.11 and tip.length() < 4.4,
				"sword clearance " + title + str(sample)
			)
	check(registered.size() == 16, "sixteen unique attack and movement clips")
	for j in 2:
		var end = blade(REQUIRED[j], 1.)
		var start = blade(REQUIRED[j + 1], 0.)
		check(
			end.origin.distance_to(start.origin) < .06 and end.basis.y.dot(start.basis.y) > .99,
			"linked recoveries"
		)
	app.tap("home")
	app.tap("photo")
	check(
		app.photo_clips.has("Vermilion") and app.photo_clips.has("Cut") and app.photo_clips.has("Starfall"),
		"new poses in gallery"
	)
	check(app.hud.POSES.size() == app.photo_clips.size(), "all selectable poses have titles")
	app.tap("next")
	app.tap("next")
	app.tap("fullshot")
	app.simulate(.4)
	check(app.camera.radius > 6.9, "frame raised sword in full view")
	app.tap("back")
	app.start(false)
	g.cast(0)
	app.simulate(.062)
	app.tap("photo")
	app.simulate(.2)
	app.tap("back")
	app.simulate(.15)
	var fraction = app.anim.current_animation_position / app.anim.current_animation_length
	check(absf(fraction - g.elapsed / g.span) < .004, "same phase after inspection")
	print("FORMS ", failures.size(), " failures • ", registered.size(), " actions")
	await app.song.release_audio()
	app.queue_free()
	await process_frame
	await process_frame
	quit(int(not failures.is_empty()))
