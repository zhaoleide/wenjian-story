extends "practice.gd"


func training():
	var g = Trial.new(141)
	g.start(false)
	g.returns.clear()
	g.foes.clear()
	g.events.clear()
	g.immune = 0.
	return g


func combatant(g, index):
	g.spawn(index)
	var s = g.foes.back()
	s.active = true
	s.age = 1.
	s.maximum = 400000
	s.hp = s.maximum
	s.pos = g.pos + Vector2.UP * 1.64
	s.face = Vector2.DOWN
	s.duration = .75
	s.warning = .13
	s.aim = g.pos
	s.radius = 1.78
	return s


func control():
	var g = training()
	var s = combatant(g, 0)
	g.hit(s, .1, 0)
	check(s.warning > 0., "light attack does not move an announced attack")
	g.chain = 3
	g.hit(s, .7, 0)
	var start = s.pos
	check(s.warning == 0. and s.air > 0., "cleave interrupts and launches")
	g.advance(.2)
	check(
		s.lift() > .6 and s.pos.distance_to(start) > .4 and g.hp == g.max_health(),
		"real flight without queued damage"
	)
	g.hit(s, .3, 0)
	check(s.air < .4, "no infinite juggle")
	g.advance(.37)
	check(s.air <= .0 and s.prone > 0. and s.lift() == 0. and not s.moving, "land before recovery")
	g.advance(.686)
	check(s.prone == .0 and s.moving, "stands up and chases")
	g = training()
	s = combatant(g, 0)
	g.hit(s, 1., 9)
	check(s.shock > 0. and s.warning == 0., "electric interruption")
	g.advance(.33)
	check(s.shock > 0. and g.hp == g.max_health(), "stopped")
	g = training()
	s = combatant(g, 3)
	s.affix = 0
	g.hit(s, .2, 9)
	check(s.warning > 0. and s.shock == 0., "elite braces against one bolt")
	g.hit(s, .2, 10, 0, true)
	check(s.warning == 0. and s.shock > 0., "a relay detonation cancels the cast")
	g = training()
	s = combatant(g, 3)
	s.affix = 2
	s.guard = 32.
	g.hit(s, .7, 0)
	check(s.guard > 0. and s.guard < 32., "stone armour takes strain")
	g.hit(s, .2, 10, 0, true)
	check(s.guard == 0. and s.broken > 0., "stone sunder")


func boss():
	var g = training()
	g.start(false, 1)
	g.returns.clear()
	g.foes.clear()
	var s = combatant(g, -1)
	s.variant = 1
	g.invocation(s)
	var old = s.rate
	g.hit(s, 1., 10, 0, true)
	check(s.guard > 0. and s.warning > 0. and not g.hazards.is_empty(), "boss cannot be stunlocked")
	s.guard = 1.
	g.hit(s, 1., 9)
	check(s.broken > 2. and not s.warning and g.hazards.is_empty(), "break cancels the pattern")
	var base = g.attack()
	var damage = 0
	for i in 5:
		var before = s.hp
		g.hit(s, 1., 0)
		damage += before - s.hp
	check(damage > 6 * base, "damage window")
	check(g.events.filter(func(e): return e.kind == "sunder").size() == 1, "one break, no retrigger")
	s.hp = int(s.maximum * .4)
	g.advance(.46)
	check(s.broken > 0. and not s.moving and not s.warning, "no rage attack inside break")
	g.advance(2.9)
	check(s.guard > 0. and s.broken == 0. and s.phase_two and s.rate > old, "rallies from stun")
	check(g.events.filter(func(e): return e.kind == "fury").size() == 1, "single phase transition")
	g.hit(s, 100000., 0)
	check(not g.boss and g.hazards.is_empty(), "phase does not prevent death")


func groups():
	var g = veteran()
	for z in [0, 1, 8]:
		g.start(false, z)
		g.advance(6.)
		check(
			g.foes.size() == g.population() and g.population() >= (10 if z == 0 else 14),
			"reinforcements in " + str(z)
		)
		var spots = []
		for s in g.foes:
			check(s.home not in spots, "fresh origin")
			spots.append(s.home)
			check(g.border(s.home).distance_to(s.home) < .01, "legal home")
	g = training()
	var s = combatant(g, 0)
	var t = combatant(g, 4)
	t.pos = g.pos + Vector2(-2., -6.)
	t.active = false
	t.warning = 0.
	g.hit(s, .1, 1)
	check(t.active, "nearby pack joins the chase")
	var traits = []
	for i in 80:
		g.spawn(3)
		var v = g.foes.pop_back()
		if v.affix not in traits:
			traits.append(v.affix)
	traits.sort()
	check(traits == [0, 1, 2, 3], "random mutations")
	g = training()
	for i in 10:
		s = combatant(g, i)
		s.warning = 0.
		s.delay = .0
		s.pos = g.pos + Vector2.UP.rotated(i * TAU / 10.) * 1.42
		s.affix = 0
	g.advance(.02)
	var count = g.foes.filter(func(q): return q.warning > 0.).size()
	check(count >= 1 and count <= 3, "stagger attack lanes")
	check(g.events.any(func(e): return e.kind == "warning"), "danger is always announced")


func _initialize():
	var g = training()
	if not g.has_method("population"):
		check(false, "missing pack logic")
	else:
		control()
		boss()
		groups()
	print("BREAKER ", failures.size(), " failures")
	quit(int(not failures.is_empty()))
