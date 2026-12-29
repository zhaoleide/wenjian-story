extends "practice.gd"
## Run equipment procs through the same simulation and save paths as a normal fight.


func equipped():
	var g = veteran()
	for i in 4:
		g.equip({"id": -2, "slot": i, "rank": 2, "rating": 20})
	g.runes.ranks.fill(1)
	g.runes.lit = 15
	return g


func room():
	var g = equipped()
	g.start(false)
	g.returns.clear()
	for k in range(4, 10):
		g.spawn(k)
	for k in g.foes.size():
		var s = g.foes[k]
		s.pos = g.pos + Vector2(1.22, 0.).rotated(TAU * k / g.foes.size()) * (1.4 if k % 2 == 0 else 2.69)
		s.hp = 200000
		s.maximum = s.hp
		s.dazed = 44.
	g.events.clear()
	return g


func count_procs(g, kind):
	return g.events.filter(func(e): return e.kind == "proc" and e.rune == kind).size()


func carry():
	var g = equipped()
	g.runes.ranks = [1, 2, 3, 1]
	g.runes.dry = 4
	check(g.runes.active_count(g) == 4 and g.runes.toggle(2), "set on and off")
	check(g.runes.active_count(g) == 3 and not g.runes.active(g, 2), "individual switch")
	check(not g.runes.toggle(4) and not g.runes.toggle(-1), "slot bounds")
	var prior = g.runes.snapshot()
	g.equip({"id": -8, "slot": 2, "rank": 3, "rating": 66, "family": 3})
	check(g.runes.snapshot() == prior, "auto upgrades preserve both socket and switch")
	var now = g.snapshot()
	var copy = Trial.new(123)
	check(
		copy.restore(JSON.parse_string(JSON.stringify(now))) and copy.runes.snapshot() == prior,
		"round trip"
	)
	for change in [
		["ranks", [0, 0, 0, 0]],
		["ranks", [1, 4, 3, 2]],
		["ranks", [1., 2., .2, 1.]],
		["lit", 16],
		["lit", false],
		["dry", 6],
		["dry", -1]
	]:
		var bad = now.duplicate(true)
		bad.runes[change[0]] = change[1]
		check(not copy.restore(bad) and copy.runes.snapshot() == prior, "atomic rejection " + str(change))
	now.erase("runes")
	check(
		copy.restore(now) and copy.runes.active_count(copy) == 0 and not copy.runes.toggle(1),
		"0.6 default state"
	)
	var empty = Trial.new(17)
	empty.runes.ranks.fill(1)
	empty.runes.lit = 15
	check(empty.runes.active_count(empty) == 0, "no gear no bonus")
	for seed0 in 48:
		g = Trial.new(seed0 + 1)
		g.start(false)
		g.spawn(-1)
		var boss = g.boss
		g.runes.reward(g, boss)
		check(g.runes.ranks[0] == 1, "first leader guarantees a sword engraving")
		for n in 71:
			g.runes.reward(g, g.foes[3])
			if n == 17:
				check(
					g.runes.lit == 15 and g.runes.ranks.min() >= 1, "bad luck cap and missing pieces first"
				)
		check(g.runes.ranks == [3, 3, 3, 3], "bounded collection path")
		check(g.events.filter(func(e): return e.kind == "rune").size() == 12, "no drops after mastery")


func chain_test():
	for path in 3:
		for on in [false, true]:
			var g = room()
			g.runes.toggle(2)
			if not on:
				g.runes.toggle(1)
			g.arts.paths[10] = path
			g.press(10)
			g.advance(.91)
			var hits = g.events.filter(func(e): return e.kind == "hit" and e.slot == 10)
			var n = [4, 6, 2][path] + (3 if on else 0)
			check(hits.size() == n, "all extra leaps before cast ends %s %d got %d" % [on, n, hits.size()])
			var ids = []
			for e in hits:
				check(e.id not in ids, "unique arc")
				ids.append(e.id)


func passives():
	var g = room()
	var target = g.foes[0]
	g.immune = .0
	g.shield = 37
	g.protected_for = 3.
	g.hurt(10)
	check(count_procs(g, 2) == 0, "absorbed")
	g.hurt(70)
	g.hurt(21)
	check(count_procs(g, 2) == 1 and target.hp < target.maximum, "robe shock is immediate, capped")
	g.events.clear()
	for i in 18:
		g.hit(target, 1., 0)
		g.advance(.95)
	check(count_procs(g, 0) > 0 and count_procs(g, 0) < 18, "chance on a cut")
	check(count_procs(g, 4) > 0, "storm halo deals damage near fighting heroine")
	check(
		target.conductive > 0 or g.events.any(func(e): return e.kind == "proc" and e.rune == 0),
		"passive marks"
	)
	g.events.clear()
	g.hit(target, 1., 10, 0, true)
	g.hit(target, 1., 10, 1, true)
	check(count_procs(g, 3) == 1, "one return pulse on discharge")
	g.runes.toggle(2)
	g.advance(7.)
	check(count_procs(g, 4) == 0, "no halo after switching one off")
	g.runes.toggle(2)
	g.start(false, 4)
	g.advance(7.)
	check(count_procs(g, 4) == 0, "safe town")
	g = room()
	g.immune = .0
	g.hurt(99999999)
	g.advance(1.1)
	check(g.hp == 0 and count_procs(g, 2) == 0 and count_procs(g, 4) == 0, "no posthumous procs")
	g = room()
	g.advance(3.)
	check(count_procs(g, 4) == 0, "walking by never pulls a group")


func _initialize():
	var g = Trial.new(3)
	if not "runes" in g:
		check(false, "missing thunder engravings")
	else:
		carry()
		chain_test()
		passives()
	print("INSIGNIA ", failures.size(), " failures")
	quit(int(not failures.is_empty()))
