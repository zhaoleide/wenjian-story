extends "controls.gd"
const Trial = preload("res://scripts/trial.gd")


func roster():
	var g = Trial.new(157)
	g.realm = 4
	g.level = 48
	g.start(false, 7)
	g.pos = Vector2.ZERO
	g.foes.clear()
	g.returns.clear()
	return g


func mob(g, i, x, hp = 8000):
	g.spawn(i)
	var s = g.foes.back()
	s.pos = Vector2(x, 0.)
	s.home = s.pos
	s.hp = hp
	s.guard = 0.
	s.delay = 7.
	return s


func wear(g, kind, part = 0, quality = 4):
	var a = {"slot": part, "rank": quality, "id": 11 + part, "rating": 154, "family": 7, "imprint": kind}
	g.equip(a)
	return a


func test_items():
	var g = roster()
	var a = g.awakening
	check(not a.activate(g, 2), "locked until earned")
	for row in [[7, 1], [12, 2], [3, 3], [8, 4]]:
		var game = roster()
		game.start(false, row[0])
		var leader = mob(game, -1, 0.)
		game.Spoils.award(game, leader)
		var drop = game.pickups.back()
		check(drop.get("imprint") == row[1], "guaranteed leader mark " + str(row))
		var from_ground = Trial.new()
		check(
			from_ground.restore(game.snapshot()) and from_ground.awakening.owns(from_ground, row[1]),
			"pending stamp survives quit"
		)
		game.settle()
		check(
			game.snapshot() == from_ground.snapshot() and game.events.back().imprint == row[1], "award once"
		)
	var first = wear(g, 1)
	check(a.activate(g, 1) and a.bonus(g), "wear a matching affix")
	var weaker = first.duplicate()
	weaker.imprint = 2
	weaker.rating = 99
	g.equip(weaker)
	check(
		g.gear[0] == 154 and g.funds == 99 and a.activate(g, 2) and a.bonus(g),
		"low score still transfers new mark"
	)
	check(not a.temper(g, 0) and a.red(g) == 0, "no materials")
	g.seals[7] = 4
	g.dust = 8
	check(a.temper(g, 0) and not a.temper(g, 0), "only pay once")
	check(a.red(g) == 1 and g.seals[7] == 2 and g.dust == 4, "red piece awoken")
	wear(g, 3, 2, 3)
	check(a.activate(g, 3) and not a.temper(g, 2), "red only")
	g.equip({"slot": 0, "rank": 4, "id": 1, "rating": 160, "family": 7})
	check(a.red(g) == 1, "upgrade preserved")
	var old = g.snapshot()
	var clone = Trial.new()
	check(clone.restore(JSON.parse_string(JSON.stringify(old))) and clone.snapshot() == old, "roundtrip")
	for k in ["style", "insignia"]:
		var corrupt = old.duplicate(true)
		corrupt.awakening[k] = 900
		check(not g.restore(corrupt) and g.snapshot() == old, "reject invalid " + k)
	var missing = old.duplicate(true)
	missing.erase("awakening")
	check(clone.restore(missing) and clone.awakening.style == 0, "pre-1.2")


func test_effects():
	var g = roster()
	wear(g, 1)
	var a = g.awakening
	check(a.activate(g, 1), "arc")
	var first = mob(g, 0, 1., 1)
	var second = mob(g, 1, 3., 2)
	var third = mob(g, 2, 6.)
	var far = mob(g, 3, 20.)
	g.hit(first, 2., 10, 0, true)
	check(second.conductive > 0. and far.hp == 8000, "propagate")
	for i in 28:
		a.tick(g, .02)
	check(second.hp == 0 and third.hp < 8000 and far.hp == 8000, "successive arcs")
	check(a.queue.is_empty(), "finite lightning")
	g = roster()
	wear(g, 2)
	a = g.awakening
	a.activate(g, 2)
	var b = mob(g, -1, 3.)
	b.guard = 1.
	g.hit(b, 1., 9)
	var left = b.hp
	check(
		b.broken > 0. and g.events.any(func(e): return e.kind == "manifest" and e.school == 2),
		"dragon tracks sunder"
	)
	for i in 22:
		a.tick(g, .02)
	check(b.hp < left and g.events.any(func(e): return e.kind == "hit" and e.slot == -4), "delayed dive")
	g = roster()
	wear(g, 3)
	a = g.awakening
	a.activate(g, 3)
	g.engaged = true
	b = mob(g, 0, 2.)
	for i in 100:
		a.tick(g, .02)
	check(
		b.hp < 8000 and g.events.filter(func(e): return e.kind == "hit" and e.slot == -5).size() == 4,
		"four homing swords"
	)
	g = roster()
	wear(g, 4)
	a = g.awakening
	a.activate(g, 4)
	first = mob(g, 0, 2.)
	var neighbor = mob(g, 1, 4.)
	g.hit(first, 1., 9)
	check(first.frost > 0., "freeze")
	g.hit(first, 1., 10, 0, true)
	for i in 18:
		a.tick(g, .02)
	check(first.frost == 0. and neighbor.hp < 8000 and neighbor.frost > 0., "shatter spreads ice")
	g.start(false, 12)
	check(a.queue.is_empty(), "no attacks carried over")


func run():
	var g = Trial.new()
	check(g.get("awakening") != null, "four equipment styles")
	if g.get("awakening") != null:
		test_items()
		test_effects()
	print("AWAKEN ", failures.size(), " failures")
	quit(int(not failures.is_empty()))
