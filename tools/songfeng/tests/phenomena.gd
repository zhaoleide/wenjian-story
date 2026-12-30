extends "controls.gd"


func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	key(KEY_1)
	await refresh()
	var g = app.game
	var b = app.blades
	var a = g.awakening
	var fx = b.get("school")
	check(fx != null, "manifest renderer")
	for clip in ["relay", "roar", "whistle", "sleet", "reveal", "seal"]:
		check(app.song.library.has(clip), clip)
	if fx != null:
		var blade = app.wardrobe.weapon()
		check(blade.material_override.get_shader_parameter("inscribed"), "glowing blade")
		for preset in [0, 1, 2]:
			b.simple = preset == 0
			for style in range(1, 5):
				check(a.activate(g, style), "learn")
				app.update_attire()
				var foe = g.foes.front()
				var goal = foe.pos
				b.cycle(.05, g, app.camera)
				check(
					fx.orbit.filter(func(o): return o.visible).size() == (4 if style == 3 else 0),
					"satellite swords"
				)
				if style == 4:
					foe.frost = .9
					b.cycle(.01, g, app.camera)
					check(fx.bound.has(foe.id), "frost cluster")
					foe.frost = .0
				var ch = {
					"kind": "manifest",
					"school": style,
					"from": g.pos,
					"at": goal,
					"height": foe.chest_height(),
					"id": foe.id,
					"index": 0,
					"grade": 1,
					"time": .296,
					"radius": 4.4
				}
				b.handle(ch)
				foe.pos.x += 1.
				b.cycle(.143, g, app.camera)
				if style == 1:
					check(b.arts.active.any(func(o): return o.what == "current"), "arcing")
				if style == 2:
					check(fx.dragon.visible and fx.dragon.spine.get_bone_count() == 26, "articulated dive")
					check(fx.dragon != app.land.rain.dragon, "separate from enemy")
				if style == 3:
					check(fx.orbit[0].global_position.is_finite(), "flight")
					check(not fx.flights.is_empty(), "seeking target")
				foe.pos = goal
				ch.kind = "manifest_hit"
				ch.hits = 1
				b.handle(ch)
				for j in 28:
					b.cycle(.05, g, app.camera)
				check(
					(
						fx.bound.is_empty()
						and fx.flights.is_empty()
						and (fx.dragon == null or not fx.dragon.visible)
					),
					"retire"
				)
				var item = {
					"kind": "drop",
					"slot": 2,
					"id": 655,
					"family": 0,
					"at": goal,
					"rank": 4,
					"trophy": true,
					"imprint": style
				}
				b.handle(item)
				check(b.drops[655].node.has_node("Insignia"), "imprinted loot")
				b.wipe()
				check(fx.orbit.all(func(o): return not o.visible), "no carry")
				await process_frame
		check(a.load_build(g, 1), "blade swap")
		a.insignia[a.worn(g, 0)] &= ~a.AWAKE
		app.update_attire()
		check(
			not app.wardrobe.weapon().material_override.get_shader_parameter("inscribed"),
			"don't transfer the engraving"
		)
	print("PHENOMENA ", failures.size(), " failures")
	await app.song.release_audio()
	app.queue_free()
	await process_frame
	await process_frame
	quit(int(not failures.is_empty()))
