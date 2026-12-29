extends "controls.gd"
const Atlas = preload("res://scripts/atlas.gd")
const ROSTER = "res://art/Travellers.glb"


func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	var g = app.game
	g.level = 77
	g.realm = 4
	app.start(false, Atlas.TOWN)
	var people = app.get("people")
	check(people != null, "local travellers")
	check(ResourceLoader.exists(ROSTER), "original rigged travellers")
	check(app.profile.options.get("visitors", false), "default for old saves")
	var seen = {}
	var states = {}
	if people:
		var names = {}
		var temper = {}
		for entry in people.ROSTER:
			names[entry[0]] = true
			temper[entry[1]] = true
		check(names.size() == 8 and temper.size() == 8, "independent names and traits")
		var models = {}
		for guest in people.guests:
			models[guest.body.mesh] = true
			check(guest.rig.get_bone_count() == 57 and guest.body.skin != null, "bound to actor")
			check(
				guest.anim.has_animation("Walk") and guest.anim.has_animation("Bow"), "town motion library"
			)
		check(models.size() >= 5, "unique town silhouettes")
		var guard = people.guests[0]
		var old = guard.position
		guard.global_position = app.hero.position.lerp(app.camera.position, .49)
		app.simulate(.001)
		check(not guard.is_visible_in_tree(), "player sightline")
		guard.position = old
		app.simulate(.001)
		check(guard.is_visible_in_tree(), "walker returns after passing")
		var p0 = people.guests[0].position
		var steps = .0
		var safe = true
		var spoken = {}
		for frame in 486:
			people.step(.127, app)
			for guest in people.guests:
				if not guest.visible:
					continue
				seen[guest.identity] = true
				states[guest.action] = true
				if guest.speech != "":
					spoken[guest.identity] = true
				if guest.action == "Fly":
					safe = safe and guest.position.y > 3. and guest.blade.visible
				else:
					var p = Atlas.xz(guest.position)
					safe = safe and Atlas.bound(4, p).distance_to(p) < .04
			steps += people.guests[0].position.distance_to(p0)
			p0 = people.guests[0].position
		check(steps > 9. and safe, "walking routes avoid walls")
		check(spoken.size() >= 3, "contextual speech")
		check(
			(
				seen.size() >= 6
				and ["Walk", "Bow", "Gather", "Fly"].all(func(name0): return states.has(name0))
			),
			"town life and flyby"
		)
		app.open_panel("photo")
		app.simulate(.13)
		check(not people.is_visible_in_tree(), "clear view in gallery")
		app.resume_game()
		app.simulate(.033)
		check(people.is_visible_in_tree(), "restore travellers")
		app.tap("pause")
		var t = people.age
		app.simulate(.199)
		check(people.age == t, "hold on pause")
		await process_frame
		await process_frame
		click("visitors")
		check(not app.profile.options.visitors and not people.visible, "hide in settings")
		app.tap("back")
		app.start(false, 1)
		app.simulate(.021)
		check(people.guests.is_empty(), "no disabled travel cost")
		app.tap("visitors")
		app.simulate(.057)
		check(people.visible and people.guests.size() > 0, "restore while playing")
		app.start(false, 3)
		check(people.guests.is_empty(), "leave boss rooms clear")
		app.home()
		check(not people.visible and people.guests.is_empty(), "home cleanup")
	print("TRAVELLERS ", failures.size(), " failures • ", seen.size(), " on screen • ", states.keys())
	await app.song.release_audio()
	app.queue_free()
	await process_frame
	await process_frame
	quit(int(not failures.is_empty()))
