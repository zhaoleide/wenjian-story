extends "practice.gd"
const SITE = [18, 19, 20]


func hunt(g, i: int, first: bool):
	var w = g.wild
	var old = g.journal.wins[7]
	var wins = w.plain.wins[i - 18]
	var issued = 0
	var opened = 0
	var leaders = 0
	var gear = -1
	var guards = 0
	var before = w.silk
	check(w.available(g, i), "challenge open %d" % i)
	var anchor = w.location(7, i)
	if not w.guide(g, i):
		check(false, "route to challenge %d" % i)
		return
	for j in 820:
		g.advance(.25)
		for e in g.events:
			if e.kind == "spawn" and w.camp == i:
				if e.species == 2:
					leaders += 1
				else:
					guards += 1
			elif e.kind == "drop" and e.trophy:
				gear = e.rank
			elif e.kind == "summit":
				issued += 1
				opened += int(e.first)
				check(e.place == i, "reward of the right site")
		g.events.clear()
		if issued:
			break
	print(
		i,
		" · guards ",
		guards,
		" leaders ",
		leaders,
		" reward ",
		issued,
		"  rank ",
		gear,
		"  clock ",
		g.clock,
		" downs ",
		g.downs
	)
	check(issued == 1 and opened == int(first), "clear and count once %d" % i)
	check(guards == (4 if i == 18 else 0) and leaders == 1, "guards before conductor %d" % i)
	check(
		w.camp == i and w.cleared and not g.auto_hunt and g.pos.distance_to(anchor) < 17.,
		"encounter ends %d" % i
	)
	check(gear >= (4 if first else 3), "first trophy guaranteed %d" % i)
	check(g.journal.wins[7] == old, "side fights preserve patrol progress")
	check(w.plain.wins[i - 18] == wins + 1 and w.silk > before, "per-site clear reward")
	var purse = w.silk
	for j in 32:
		g.advance(.2)
	check(w.silk == purse and not g.boss and g.returns.is_empty(), "no re-entry while idling")


func gates():
	var g = veteran()
	g.start(false, 7)
	var w = g.wild
	for i in SITE:
		check(not w.guide(g, i), "locked %d" % i)
	for i in [0, 9, 10]:
		w.plain.mark(g, i)
	if not w.available(g, 18):
		check(false, "three unique waystones unlock the temple")
		return
	check(not w.available(g, 19), "not enough for altar")
	for i in [11, 12, 13]:
		w.plain.mark(g, i)
	check(not w.available(g, 19), "must finish temple first")
	hunt(g, 18, true)
	hunt(g, 18, false)
	hunt(g, 19, true)
	check(w.available(g, 20), "storm waits while questing")
	hunt(g, 20, true)
	check(not w.available(g, 20) and w.plain.timer > 80., "storm recovery time")
	var raw = g.snapshot()
	var save = Trial.new(331)
	check(save.restore(JSON.parse_string(JSON.stringify(raw))), "campaign save")
	check(save.wild.plain.wins == [2, 1, 1] and save.wild.plain.total() == 6, "victories persist")
	save.start(false, 1)
	var old = save.wild.plain.timer
	save.advance(6.)
	check(old == save.wild.plain.timer, "no elapsed time on another island")
	for i in SITE:
		check(not save.wild.available(save, i), "plain only")
	save.start(false, 7)
	save.wild.tick(save, old + 1.)
	check(
		save.wild.available(save, 20) and save.events.any(func(e): return e.kind == "tempest"),
		"storm returns with notification"
	)
	var copy = Trial.new(13)
	check(
		copy.restore(save.snapshot()) and copy.wild.location(7, 20) == save.wild.location(7, 20),
		"storm location persists"
	)
	for row in [
		["timer", -1],
		["timer", 190],
		["eye", 3],
		["eye", .2],
		["wins", [1, 2]],
		["wins", [1, -1, 2]],
		["cleared", 4096],
		["seen", 5000]
	]:
		var bad = raw.duplicate(true)
		bad.wild.plain[row[0]] = row[1]
		check(not Trial.new(9).restore(bad), "reject " + str(row))


func _initialize():
	gates()
	print("STORMGATES ", failures.size(), " failures")
	quit(int(not failures.is_empty()))
