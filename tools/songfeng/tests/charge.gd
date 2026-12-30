extends "controls.gd"


func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	var g = app.game
	g.level = 78
	g.realm = 4
	g.journal.wins.fill(2)
	app.start(false, 7)
	var s = g.foes[0]
	s.hp = 999999
	s.maximum = s.hp
	s.pos = g.pos + Vector2.UP * 4.71
	s.dazed = 33.
	var puppet = app.living[s.id]
	puppet.advance(.48, s)
	var seal = puppet.get("seal")
	check(seal != null, "mark on a moving body")
	if seal:
		check(not seal.visible, "not primed")
		g.selected = s
		g.cast(9)
		g.thunder.strike(g, 9, 0)
		app.sync(.016)
		check(seal.visible and s.conductive > 0., "hit actually marks")
		check(puppet.recoil.position.y < -.006, "first response absorbs vertical strike")
		check(puppet.mat.get_shader_parameter("scorch") > .7, "filaments on skin")
		puppet.advance(.193, s)
		check(puppet.recoil.position.y > .078, "recover off the ground")
		check(seal.position.y >= s.label_height() + s.lift(), "seal clears the crown")
		var anchor = seal.global_position
		s.pos.x += 1.5
		puppet.advance(.36, s)
		check(seal.global_position.x - anchor.x > 1.15, "mark tracks movement")
		check(puppet.mat.get_shader_parameter("scorch") == 0., "no permanent flash")
		g.cast(10)
		g.thunder.strike(g, 10, 0)
		app.sync(.016)
		check(s.conductive == 0. and seal.visible, "ignition consumes mark")
		check(seal.get_instance_shader_parameter("ignition") > 0., "shattered rune phase")
		puppet.advance(.417, s)
		check(not seal.visible, "ignition clears")
		s.conductive = 1.27
		s.warning = .5
		s.duration = .5
		puppet.advance(.01, s)
		check(not seal.visible, "priority to red telegraph")
		s.warning = 0.
		puppet.advance(.01, s)
		check(seal.visible, "mark returns after warning")
		puppet.retire()
		check(not seal.visible, "clear mark on corpse")
	print("CHARGE ", failures.size(), " failures")
	await app.song.release_audio()
	app.queue_free()
	await process_frame
	await process_frame
	quit(int(not failures.is_empty()))
