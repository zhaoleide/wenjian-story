extends "controls.gd"


## Ceremony geometry, staged hits, resource bounds and sound cues.
func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	var b = app.blades
	var fx = b.arts
	for name0 in ["raincut", "blossom", "windfeather", "stormseal"]:
		check(app.song.library.has(name0) and app.song.library[name0].get_length() > .44, "foley " + name0)
	var labels = ["rainblade", "lotusblade", "flying", "current"]
	for i in 4:
		fx.wipe()
		fx.awakening(i + 5, .57)
		check(fx.active.any(func(a): return a.what == labels[i]), "distinct rite " + labels[i])
		fx.advance(.44, app.camera)
		for part in fx.active:
			if part.node.visible:
				check(part.node.global_transform.is_finite(), "finite geometry")
		fx.advance(3., app.camera)
		check(fx.active.is_empty(), "clean-up")
		for lite in [false, true]:
			b.simple = lite
			for kind in ["mirror_turn", "mirror_ready", "mirror_cast", "lineage", "innate"]:
				fx.wipe()
				b.handle(
					{
						"kind": kind,
						"index": i,
						"at": Vector2.ZERO,
						"to": Vector2.UP * 3.,
						"origin": Vector2.ONE,
						"second": true,
						"beat": 0,
						"restored": 0
					}
				)
				check(fx.active.size() >= 1 and fx.active.size() <= fx.MAX_ACTIVE, "bounded " + kind)
				fx.advance(.08, app.camera)
				fx.advance(3., app.camera)
		force_update(b, i)
	check(fx.active.is_empty() and fx.pool.size() <= fx.MAX_ACTIVE, "bounded pool")
	print("ILLUMINATIONS ", failures.size(), " failures, pool ", fx.pool.size())
	await app.song.release_audio()
	app.queue_free()
	for i in 3:
		await process_frame
	quit(0 if failures.is_empty() else 1)


func force_update(b, i):
	var msg = {
		"kind": "innate", "index": i, "at": Vector2.ZERO, "origin": Vector2.ZERO, "beat": 0, "restored": 0
	}
	for tick in 40:
		b.handle(msg)
		b.arts.advance(.016, app.camera)
	b.arts.advance(4., app.camera)
