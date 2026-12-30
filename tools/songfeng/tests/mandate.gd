extends "cloud_hunt.gd"
## Timed halls use real attacks, midpoint rescues and a moving, interruptible
## counterplay objective. Also verify the permanent art in the mortal realm.
const Book = preload("res://scripts/ledger.gd")


func hall(g, z):
	check(g.start(true, z) and g.dungeon() and g.cloud.toggle(g), "enter flying trial")
	var elapsed = 0.
	var stages = {}
	var sigils = 0
	var strikes = 0
	var first = 0
	var clock0 = g.time_left
	while not g.result and elapsed < 144.:
		g.advance(.1)
		elapsed += .1
		stages[g.mandate.room(g)] = true
		for e in g.events:
			match e.kind:
				"sky_repel":
					sigils += 1
				"sky_chase":
					strikes += 1
				"drop":
					if e.trophy and e.rank == 4:
						first += 1
		g.events.clear()
	print(
		A.name_of(z), " ", elapsed, "s • ", sigils, " sigils • ", strikes, " thunder • ", g.downs, " falls"
	)
	check(
		stages.size() == 3 and g.result == 1 and g.journal.wins[z] == 1 and g.journal.best_time(z) > 0,
		"play all three rooms " + str(z)
	)
	check(first == 1 and strikes > 0 and sigils == g.mandate.steps(z), "counterplay and first legendary")
	g.advance(5.2)
	check(
		not g.result and g.attempt == 2 and g.mandate.room(g) == 0 and g.time_left > clock0 - 1.,
		"fresh timed raid"
	)
	g.set_auto(false)
	g.time_left = .12
	g.advance(.31)
	check(g.result == -1 and g.journal.wins[z] == 1 and not g.mandate.active(), "timeout gives nothing")


func patterns():
	var g = visitor()
	var signatures = {}
	for z in I.ZONES:
		g.start(false, z)
		g.foes.clear()
		g.returns.clear()
		if z in I.FIELDS:
			g.wild.camp = I.LORD
		g.spawn(-1)
		var s = g.boss
		g.invocation(s)
		var signature = []
		for h in g.hazards:
			check(h.duration >= .7 and h.aim.is_equal_approx(g.border(h.aim)), "telegraphs inside court")
			signature.append([h.radius, h.duration])
		check(g.hazards.size() >= 3 and not signatures.has(str(signature)), "different danger patterns")
		signatures[str(signature)] = true
		g.hit(s, 1e6, 0)
		check(s.hp > 0 and g.mandate.active() and not g.can_hit(s), "one-shot cannot skip")
		g.hazards.clear()
		g.pos = g.mandate.point + Vector2.LEFT * 4.
		g.immune = 99.
		g.advance(13.)
		check(
			not g.mandate.active() and g.can_hit(s) and g.events.any(func(e): return e.kind == "sky_miss"),
			"missed window cannot deadlock"
		)
		g.hit(s, 1e6, 0)
		check(s.hp == 0, "unlocked for kill")


func thunder_art():
	var g = veteran()
	var foe = dummy(g)
	g.hit(foe, .05, 9)
	g.advance(.5)
	check(not g.events.any(func(e): return e.kind == "sky_chase"), "not yet unlocked")
	g.immortal.lords = [1, 1, 1]
	var b = Book.new()
	g.events.clear()
	g.hit(foe, .1, 9)
	g.hit(foe, .1, 12)
	foe.pos += Vector2.RIGHT * 3.
	g.advance(1.59)
	var count = 0
	var hits = 0
	var step = Vector2.ZERO
	for e in g.events:
		b.account(e, g.zone)
		if e.kind == "sky_chase":
			count += 1
			check(e.at.x > 1.5 and e.at.distance_to(step) > .13, "follows the marked enemy")
			step = e.at
		if e.kind == "hit" and e.slot == g.mandate.SOURCE:
			hits += 1
			check(e.at.distance_to(step) < .19, "visual lands on target")
	check(
		hits == 3 and count == 3 and b.sources[25] > 0 and g.mandate.recharge > 0.,
		"one burst of three, tallied separately"
	)
	g.start(false, 4)
	check(not g.mandate.beats, "no damage carried to new map")


func _initialize():
	if not Trial.new().get("mandate"):
		print("FAIL missing trials")
		quit(1)
		return
	patterns()
	thunder_art()
	var g = visitor()
	g.journal.wins.fill(0)
	for z in I.HALLS:
		hall(g, z)
	check(not g.dungeon_wins and not g.journal.total(false), "separate from human history")
	print("MANDATE ", failures.size(), " failures")
	quit(int(not failures.is_empty()))
