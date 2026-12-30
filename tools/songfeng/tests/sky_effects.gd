extends "controls.gd"
## Run through the actual scene and HUD. Tests that only advance Trial miss
## failures in casting, the airborne minimap, telegraphs and prize banners.
const A = preload("res://scripts/atlas.gd")
const I = A.Isles


func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	app.visit_sky()
	var g = app.game
	var b = app.blades
	for simple in [false, true]:
		b.simple = simple
		for beat in 3:
			var serial = b.tempest.serial
			b.handle({"kind": "sky_chase", "beat": beat, "radius": 4.1, "at": g.pos, "to": g.pos})
			check(b.tempest.serial > serial, "arcs on each heavenly bolt")
		var size = b.arts.active.size()
		b.handle({"kind": "sky_invoke", "zone": g.zone, "at": g.pos, "to": g.pos + Vector2.UP * 5.})
		check(b.arts.active.size() > size, "sovereign aura")
		b.wipe()
	b.simple = false
	for z in I.ZONES:
		app.navigate_sky(z, true)
		if z in I.FIELDS:
			key(KEY_P)
		else:
			key(KEY_F)
		var battle = false
		var stamped = false
		var ticks = 0
		var held = {}
		var time = 0.
		while time < (150. if z in I.FIELDS else 85.):
			app.simulate(.097)
			time += .097
			ticks += 1
			if g.mandate.active():
				battle = true
				if not held.has(g.mandate.left):
					held[g.mandate.left] = true
					await refresh()
					check(app.land.aerie.seal.visible, "visible seal")
					var north = app.hud.voyage.guide_marker(app.hud, Vector2.UP * 7., false)
					check(north[1].is_equal_approx(Vector2.UP), "off-screen target keeps true bearing")
					check(
						(
							app.land.aerie.pillar.visible
							and app.land.aerie.pillar.position.y > app.land.aerie.seal.position.y
						),
						"pillar follows objective"
					)
			if g.result or (z in I.FIELDS and g.immortal.won(z, I.LORD)):
				stamped = g.result >= 0
				break
			if ticks % 73 == 1:
				await refresh()
		await refresh()
		var h = app.hud
		check(not (h.alert_age > 0. and "震怒" in h.alert), "stale warning removed")
		print(
			z, " ", snappedf(time, .1), " s ", held.size(), " seals · ", h.announcement, " ", h.subheading
		)
		check(
			stamped and battle and held.size() == g.mandate.steps(z),
			"complete each seal in " + A.name_of(z)
		)
		check("人间印" not in h.subheading and "回车" not in h.subheading, "no human map text")
		check(
			(
				("仙印" in h.announcement or "天律" in h.announcement)
				if z in I.FIELDS
				else (A.name_of(z) in h.announcement or "照水城" in h.announcement)
			),
			"distinct victory " + str(z)
		)
	check(app.ledger.sources[25] > 0, "three bolts accounted for")
	app.home()
	await app.song.release_audio()
	app.queue_free()
	await process_frame
	print("SKY_EFFECTS ", failures.size(), " failures")
	quit(int(not failures.is_empty()))
