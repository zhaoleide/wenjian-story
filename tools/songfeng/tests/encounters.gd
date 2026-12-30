extends "controls.gd"
## Local hunters never consume a player target, a drop roll or an event.
const Atlas = preload("res://scripts/atlas.gd")
const Trial = preload("res://scripts/trial.gd")


func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	var g = app.game
	var visitor = app.people
	var plain = Trial.new(77)
	for game in [g, plain]:
		game.realm = 4
		game.level = 80
	app.start(true, 1)
	plain.start(true, 1)
	var score = 0
	var visited = 0
	var seen = {}
	var safe = true
	var matched = true
	var routines = {}
	var visible_fx = false
	check(visitor.get("hunts") != null and visitor.get("hunts").size() > 0, "parallel field hunt")
	if visitor.get("hunts") != null:
		var sim = 0
		for site in Atlas.FIELDS:
			if site != 1:
				app.start(true, site)
				plain.start(true, site)
			check(app.camera.vista > 1., "frame field on approach " + str(site))
			var here = 0
			var normal = false
			var elite = false
			var responsive = false
			var before = visitor.get_child_count()
			for frame in 228:
				var dt = .128
				g.advance(dt)
				plain.advance(dt)
				var log_size = g.events.size()
				var seed_state = g.random.state
				visitor.step(dt, app)
				safe = safe and log_size == g.events.size() and seed_state == g.random.state
				g.events.clear()
				plain.events.clear()
				for unit in visitor.hunts:
					seen[unit.actor.identity] = true
					routines[unit.actor.action] = true
					visible_fx = visible_fx or unit.slash.visible
					var p = Atlas.xz(unit.actor.position)
					safe = safe and Atlas.bound(site, p).distance_to(p) < .05
					if unit.prey:
						normal = normal or unit.prey.species in [0, 1]
						elite = elite or unit.prey.species == 3
						responsive = responsive or unit.model.recoil.weight > .01
						safe = (
							safe
							and unit.prey not in g.foes
							and unit.prey.district == site
							and unit.prey.species not in [2, 4]
						)
						safe = safe and Atlas.bound(site, unit.prey.pos).distance_to(unit.prey.pos) < .05
				sim += 1
			for unit in visitor.hunts:
				here += unit.victories
			score += here
			visited += 1
			check(normal and elite and responsive and here > 1, "active hunts " + str(site))
			check(before == visitor.get_child_count(), "bounded pool " + str(site))
			g.settle()
			plain.settle()
			matched = (
				matched
				and g.snapshot() == plain.snapshot()
				and g.random.state == plain.random.state
				and g.count == plain.count
				and g.wave == plain.wave
				and g.sessions == plain.sessions
				and g.sessions > 0
				and g.pos == plain.pos
				and g.hp == plain.hp
			)

		# count can legitimately be zero immediately after a boss. Compare
		# cumulative kills on every field as well as each wave above.
		check(matched and sim > 1400 and g.kills > 0, "same kills, reward stream and position")
		check(safe and visible_fx and seen.size() >= 5, "hunts distinct, FX and safety")
		check(
			["Run", "Rest", "Cut", "Thrust", "Ward"].all(func(clip): return clip in routines),
			"tactics and rests"
		)
		# The same small cast should be present at all outlying roads.
		for z in Atlas.FIELDS:
			app.start(false, z)
			var first = visitor.hunts[0].actor
			var before = visitor.get_child_count()
			for i in range(9, 18):
				g.pos = g.wild.location(z, i)
				g.wild.landing(g)
				var state = g.random.state
				visitor.step(.08, app)
				for duel in visitor.hunts:
					var p = Atlas.xz(duel.actor.position)
					check(
						duel.origin.distance_to(g.pos) < 35. and duel.origin.distance_to(g.pos) > 9.,
						"peripheral hunters " + str([z, i])
					)
					check(
						p.distance_to(duel.origin) < 11. and Atlas.bound(z, p).distance_to(p) < .05,
						"stand on ground " + str([z, i])
					)
				check(
					(
						state == g.random.state
						and first == visitor.hunts[0].actor
						and before == visitor.get_child_count()
					),
					"keep roster, loot and combat separate"
				)
		var old = weakref(visitor.hunts[0].actor)
		var target = weakref(visitor.hunts[0])
		app.tap("visitors")
		check(
			old.get_ref() == null and target.get_ref() == null and visitor.hunts.is_empty(),
			"free active actors"
		)
		app.tap("visitors")
		app.start(false, 14)
		check(g.zone == 9 and not visitor.hunts.is_empty(), "rejected journey keeps active scene")
		g.journal.wins.fill(1)
		for site in Atlas.DUNGEONS:
			app.start(false, site)
			check(
				g.zone == site and visitor.hunts.is_empty() and visitor.get_child_count() == 0,
				"no hunts in a dungeon " + str(site)
			)
	print(
		"ENCOUNTERS ",
		failures.size(),
		" failures • ",
		visited,
		" fields, ",
		score,
		" wins, ",
		seen.keys(),
		" ",
		routines.keys()
	)
	await app.song.release_audio()
	app.queue_free()
	await process_frame
	await process_frame
	quit(int(not failures.is_empty()))
