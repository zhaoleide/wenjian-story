extends "controls.gd"
## Check unlock gates, effect timing and real preview/confirm controls.
const Trial = preload("res://scripts/trial.gd")


func exam(technique):
	var g = Trial.new(306)
	g.realm = technique - 4
	g.start(false)
	var target = g.foes[0]
	g.foes.assign([target])
	g.returns.clear()
	target.maximum = 45670
	target.hp = target.maximum
	target.pos = g.pos + Vector2.UP * 1.39
	target.delay = 5.
	g.hp -= 132
	var prev = g.hp
	check(g.press(technique), "press " + str(technique))
	g.advance(.76)
	check(g.cooldowns[technique] > 0. and not g.press(technique), "locked during cooldown")
	var remaining = target.hp
	match technique:
		5:
			check(g.shield > 0 and g.hp >= prev + 43, "heal and ward")
			var high = g.hp
			var shield = g.shield
			g.hurt(41)
			check(g.hp == high and g.shield < shield, "ward absorbs")
			g.advance(3.12)
			check(g.shield == 0, "barrier expires")
		6:
			check(target.embers == 3 and remaining < target.maximum, "fire contact")
			g.advance(1.51)
			check(target.embers == 0 and target.hp < remaining - 30, "three lingering hits")
			target.hp = 1
			target.burn = .01
			target.embers = 2
			g.advance(.03)
			check(g.kills == 1 and g.foes.is_empty(), "lingering kill removed immediately")
		7:
			var hold = target.pos
			g.advance(.81)
			check(target.frost > 0. and target.pos == hold, "frozen enemy still")
			g.advance(1.)
			check(target.frost == .0, "thaw")
		8:
			g.advance(.57)
			var count = 0
			for e in g.events:
				if e.kind == "effect" and e.slot == 8:
					count += 1
			check(count == 3 and target.hp < remaining, "three convergent volleys")


func check_replays():
	var g = app.game
	var book = app.hud.book
	g.realm = 4
	g.level = 99
	g.xp = 0
	for slot in 4:
		g.equip({"id": 400 + slot, "rank": 4, "slot": slot, "rating": 81})
	app.update_attire()
	app.tap("realm")
	await refresh()
	for rank in range(1, 5):
		click("form" + str(rank))
		await refresh()
		if g.robe() != rank:
			click("dress")
			await refresh()
		var snapshot = g.snapshot()
		click("replay")
		await refresh()
		var fx = book.ritual
		if not fx:
			check(false, "missing replay " + str(rank))
			continue
		match rank:
			1:
				check(fx.active.any(func(o): return o.node.mesh == fx.snowcup), "petal tier")
			2:
				check(fx.active.any(func(o): return o.what == "phoenix"), "phoenix")
			3:
				check(fx.active.any(func(o): return o.what == "ice"), "frost")
			4:
				check(fx.active.any(func(o): return o.what == "corona"), "solar blades")
		app.tap("replay")
		check(
			book.ritual == fx and not app.hud.zones.any(func(z): return z.id == "replay"), "single effect"
		)
		check(app.anim.current_animation == book.RITES[rank], "distinct skeletal action " + str(rank))
		var framed = true
		var previous = Vector3.INF
		var jump = .0
		for n in 170:
			app.simulate(1. / 60.)
			# The longest blade extends 1.74 m along the grip bone. Check
			# both the camera frustum and clearance from the right panel.
			var blade = app.rig.global_transform * app.rig.get_bone_global_pose(app.sword)
			var tip = blade * (Vector3.UP * 1.74)
			var point = app.camera.unproject_position(tip) / root.get_visible_rect().size
			framed = framed and point.x > .01 and point.y > .025 and point.x < .51 and point.y < .964
			if previous != Vector3.INF:
				jump = maxf(jump, previous.distance_to(tip))
			previous = tip
		check(framed and jump < .19, "sword in view through ceremony " + str(rank))
		check(app.anim.current_animation == "Idle", "settle after ceremony")
		await refresh()
		check(g.snapshot() == snapshot, "replay never grants rewards " + str(rank))
		check(not book.ritual and not is_instance_valid(fx), "effect cleanup " + str(rank))
	click("replay")
	await refresh()
	click("back")
	check(not book.ritual and g.robe() == 4 and app.mode == "play", "close during replay")
	app.hud.handle({"kind": "kill", "gain": 0, "jade": 55, "at": Vector2.ZERO})
	check(app.hud.glyphs.back().label == "灵玉 +55", "no false XP at 99")


func run():
	for slot in range(5, 9):
		exam(slot)
	var log = {}
	var trial = Trial.new(771)
	trial.realm = 4
	trial.start(true)
	for i in 3000:
		trial.advance(.05)
		for e in trial.events:
			if e.kind == "cast":
				log[e.slot] = true
		trial.events.clear()
	for slot in [5, 6, 7, 8]:
		check(log.has(slot), "hunt uses " + str(slot))
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	# DisplayServerHeadless ignores --resolution. Set the window directly so
	# Control layout and unprojection both use the aspect ratio under test.
	for option in OS.get_cmdline_user_args():
		if option.begins_with("--size="):
			var dims = option.trim_prefix("--size=").split("x")
			if dims.size() != 2 or not dims[0].is_valid_int() or not dims[1].is_valid_int():
				print("FAIL expected --size=WIDTHxHEIGHT")
				quit(1)
				return
			var requested = Vector2i(int(dims[0]), int(dims[1]))
			root.size = requested
			check(root.size == requested, "test window size")
			print("Window ", root.size, " canvas ", root.get_visible_rect().size)
	var g = app.game
	await refresh()
	click("realm")
	await refresh()
	var empty = g.snapshot()
	click("form4")
	await refresh()
	check(app.wardrobe.cloak == 4 and g.snapshot() == empty, "locked form preview only")
	check(not app.hud.zones.any(func(z): return z.id == "dress"), "locked form cannot be worn")
	key(KEY_I)
	await refresh()
	click("relic14")
	click("outfit")
	await refresh()
	check(app.wardrobe.worn == [4, 4, 4, 4] and g.snapshot() == empty, "preview set without unlock")
	key(KEY_ESCAPE)
	check(app.wardrobe.cloak == 0 and app.wardrobe.worn == [-1, -1, -1, -1], "preview reverted")
	await refresh()
	click("farm")
	await refresh()
	for slot in range(5, 9):
		check(not g.press(slot), "future skill locked")
	for i in 405:
		app.simulate(.05)
		if g.ready():
			break
	check(g.ready() and g.level >= 3, "first mission from a new player")
	await refresh()
	click("mission")
	await refresh()
	var t = g.clock
	var money = g.funds
	click("ascend")
	await refresh()
	check(
		not app.hud.can_rise and not app.hud.pending.any(func(i): return i[0].ends_with("可突破")),
		"expired notification dismissed"
	)
	check(app.hud.book.shine > 0. and app.wardrobe.cloak == 1, "ceremony updates model")
	check(g.funds == money + 86 and g.realm == 1 and g.unlocked(5) and not g.unlocked(6), "rank and skill")
	for i in 34:
		app.simulate(.083)
	check(not app.hud.book.ritual and t == g.clock, "ceremony cleaned; fight frozen")
	click("form0")
	await refresh()
	check(app.wardrobe.cloak == 0 and g.robe() == 1, "old robe initially preview only")
	click("dress")
	await refresh()
	check(g.robe() == 0 and g.realm == 1 and g.unlocked(5), "wear prior appearance with new skills")
	key(KEY_I)
	await refresh()
	click("relic4")
	click("outfit")
	await refresh()
	check(app.wardrobe.cloak == 0 and g.robe() == 0, "set preview preserves robe")
	key(KEY_K)
	await refresh()
	click("form1")
	await refresh()
	key(KEY_ESCAPE)
	check(app.wardrobe.cloak == 0 and g.robe() == 0, "escape cancels new preview only")
	key(KEY_K)
	await refresh()
	click("form1")
	await refresh()
	click("dress")
	await refresh()
	check(g.robe() == 1 and app.wardrobe.cloak == 1, "restore current rank appearance")
	key(KEY_B)
	await refresh()
	click("inspect0")
	await refresh()
	var first = g.rarity[0]
	click("relic" + str(first))
	await refresh()
	click("wear")
	check(g.pins[0], "lock")
	click("best")
	check(not g.pins[0], "auto highest")
	click("back")
	await refresh()
	check(g.auto_hunt and app.mode == "play", "resume hunt")
	click("mission")
	await refresh()
	check(app.mode == "map" and app.next_port == 5, "next mission opens the chart on the tablet")
	key(KEY_ESCAPE)
	await check_replays()
	print("ADVANCEMENT ", failures.size(), " failures, ", buttons, " clicks, hunt ", log.keys())
	await app.song.release_audio()
	app.queue_free()
	for i in 3:
		await process_frame
	quit(0 if failures.is_empty() else 1)
