extends "controls.gd"
## Actual actors, action bursts and hazard visuals, independent of GPU availability.
const Atlas = preload("res://scripts/atlas.gd")


func followers():
	var g = app.game
	var team = app.companion
	for i in range(1, 4):
		check(g.choose_partner(i) and g.choose_focus(i), "set allies before departure")
		app.start(false, [1, 9, 14][i - 1])
		app.simulate(.24)
		check(is_instance_valid(team.model) and is_instance_valid(team.relic), "allies visible")
		if not is_instance_valid(team.model) or not is_instance_valid(team.relic):
			return
		check(
			team.model.model_for(team.spirit) == ["Roe", "CinderFox", "JadeHart"][i - 1],
			"regional pet model"
		)
		check(
			team.relic.find_child(["TideMirror", "StormSeal", "DeepPearl"][i - 1], true, false) != null,
			"three distinct treasures"
		)
		check(
			team.model.get_parent() == app.actors and team.relic.get_parent() == app.actors, "local actors"
		)
		for j in range(60):
			app.simulate(1. / 30., Vector2.RIGHT)
		var p = team.spirit.pos
		check(p.distance_to(g.pos) < 3.2 and p.distance_to(g.pos) > .32, "pet follows the moving heroine")
		check(absf(team.model.position.y - Atlas.level(g.zone, p)) < .01, "feet on current ground")
		check(
			team.relic.global_position.distance_to(app.hero.global_position) < 2.91, "relic stays in reach"
		)
		app.open_panel("gear", "arts")
		app.simulate(.347)
		check(p == team.spirit.pos and not team.relic.is_visible_in_tree(), "inspection suspends allies")
		app.resume_game()
		g.foes[0].pos = g.pos + Vector2.RIGHT
		g.foes[0].active = true
		g.partner_time = .0
		g.hp -= 80
		g.companion(.034)
		app.blades.arts.wipe()
		app.sync(.017)
		check(team.spirit.lunge > .0 and not app.blades.arts.active.is_empty(), "pet has an animated cast")
		g.choose_partner(0)
		g.choose_focus(0)
		app.simulate(.033)
		check(not team.model and not team.relic, "recall")
		app.home()
		await process_frame
	check(not team.model and not team.relic, "no orphan followers")


func signature(fx) -> String:
	var result = ""
	for a in fx.active:
		result += a.what + str(a.size) + str(a.birth) + str(a.end) + str(a.ink)
	return result


func bursts():
	var fx = app.blades.arts
	var forward = Vector2.UP
	for low in [false, true]:
		app.blades.simple = low
		for slot in 9:
			var variants = {}
			for path in 3:
				fx.wipe()
				var e = {
					"kind": "cast",
					"slot": slot,
					"chain": 2,
					"span": .7,
					"face": forward,
					"at": Vector2.ZERO,
					"to": Vector2.UP * 2.,
					"path": path
				}
				app.blades.handle(e)
				e.kind = "effect"
				e.tick = 0
				app.blades.handle(e)
				variants[signature(fx)] = true
				fx.advance(.18, app.camera)
				for burst in fx.active:
					check(burst.node.transform.is_finite(), "stable transform")
				check(fx.get_child_count() <= fx.MAX_ACTIVE, "particle pool remains bounded")
			check(variants.size() == 3, "three visible styles in skill " + str(slot))
		var shapes = {}
		for z in Atlas.CAMPAIGN:
			fx.wipe()
			fx.rupture(Vector3.ZERO, z, 2.)
			fx.advance(.121, app.camera)
			shapes[signature(fx)] = true
			check(fx.active.size() > 2, "distinct hazard " + str(z))
		check(shapes.size() == 14, "fourteen regional invocations")
		for kind in ["remedy", "reaction", "first", "cache"]:
			fx.wipe()
			app.blades.handle({"kind": kind, "at": Vector2.ZERO, "zone": 14, "ordeal": false})
			check(fx.active.size() > 0, "visible " + kind)
		fx.advance(4., app.camera)
		check(fx.active.is_empty(), "dissipation")


func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	var g = app.game
	g.realm = 4
	g.level = 93
	g.journal.wins.fill(1)
	app.start(false)
	g.cast(0)
	app.home()
	check(g.switch_art(0, 2), "leaving mid-attack releases training slot")
	if "companion" in app:
		await followers()
	else:
		check(false, "missing physical allies")
	bursts()
	print("RESONANCE ", failures.size(), " failures")
	await app.song.release_audio()
	app.queue_free()
	for i in 3:
		await process_frame
	quit(0 if failures.is_empty() else 1)
