extends "controls.gd"
const Game = preload("res://scripts/trial.gd")


func advanced(i: int):
	var g = Game.new(577 + i)
	g.realm = 4 + i
	g.level = g.LEVELS[5 + i]
	for zone in g.journal.Atlas.CAMPAIGN:
		g.journal.victory(zone, 203)
	for k in 6:
		if g.level >= g.hunts.LEVELS[k]:
			g.hunts.score(g, k, 347)
	for k in i:
		g.ascent.score(g, k, 150)
	if i == 3:
		g.story.score(0, 206)
	for k in 4:
		g.equip({"slot": k, "rank": 4, "id": 1000 + k, "rating": g.level * 3 + 37})
	return g


func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	var g = app.game
	for i in 4:
		var other = advanced(i)
		check(g.restore(other.snapshot()), "prepare challenger")
		var z = g.ascent.SITES[i]
		app.start(false, z, Vector2.INF, false, -1, -1, i)
		await refresh()
		var b = g.boss
		var s = app.living[b.id]
		check(s.kind == "mirror" and s.rig != app.rig and s.player != app.anim, "independent actor")
		check(s.wardrobe.cloak == i + 5 and s.wardrobe.weapon().visible, "duel in new clothes")
		check(not app.hud.zones.any(func(v): return v.id == "visit"), "no wild exploration in a mirror")
		app.lighting(.791)
		check(s.wardrobe.dusk == .791, "obeys night lighting")
		for k in 32:
			app.simulate(.04)
		check(s.player.current_animation == s.STRIKES[i], "winding up")
		g.hit(b, 999999., 1)
		app.simulate(.04)
		check(b.veiled and s.player.current_animation == s.TURNS[i], "phase turn animation")
		for k in 42:
			app.simulate(.04)
		g.hit(b, 999999., 1)
		app.simulate(.03)
		check(g.result == 1 and app.living.is_empty() and app.dead.size() == 1, "matching defeat")
		for k in 26:
			app.simulate(.04)
		await refresh()
		check(not is_instance_valid(s) and app.dead.is_empty(), "reflection cleaned up")
		app.start(false, z)
		check(not g.duel.active() and not g.dungeon() and g.foes.size() > 1, "same-site travel exits")
	print("REFLECTIONS ", failures.size(), " failures")
	await app.song.release_audio()
	app.queue_free()
	for k in 3:
		await process_frame
	quit(0 if failures.is_empty() else 1)
