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
	var g = app.game
	await refresh()
	click("realm")
	await refresh()
	var empty = g.snapshot()
	click("form4")
	await refresh()
	check(app.wardrobe.cloak == 4 and g.snapshot() == empty, "locked form preview only")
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
	print("ADVANCEMENT ", failures.size(), " failures, ", buttons, " clicks, hunt ", log.keys())
	await app.song.release_audio()
	app.queue_free()
	for i in 3:
		await process_frame
	quit(0 if failures.is_empty() else 1)
