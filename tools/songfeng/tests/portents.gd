extends SceneTree
const Trial = preload("res://scripts/trial.gd")
var bad = 0


func check(cond, why):
	if not cond:
		print("FAIL ", why)
		bad += 1


func _initialize():
	var shapes = []
	for k in 4:
		var g = Trial.new(6231 + k)
		g.level = 96
		g.realm = 4
		g.hunts.exhibition = true
		var i = k if k < 3 else 5
		g.start(false, g.hunts.site(i), Vector2.INF, false, -1, i)
		var f = g.incursion
		if k == 3:
			g.foes.clear()
			f.rounds = 3
			f.summon(g)
		var s = g.boss
		s.phase_two = true
		g.immune = .0
		var health = g.hp
		g.advance(1.59)
		check(g.hp == health and g.hazards.size() >= 3 and s.warning > .0, "windup")
		shapes.append(g.hazards.size())
		var aim = g.pos
		check(g.hazards.any(func(h): return h.aim.distance_to(aim) < .01), "captured")
		g.pos = Vector2(6., 5.31)
		g.advance(1.044)
		check(g.hp == health and s.warning == 0., "manual escape")
		if k == 3:
			g.advance(.416)
			check(
				(
					g.events.any(func(e): return e.kind == "pursuit")
					and g.hazards.any(func(h): return h.aim == g.pos)
				),
				"late pursuit snapshots new position"
			)
			g.advance(.9)
			check(g.hp < health, "late hit")
		g.immune = .0
		g.hazards.clear()
		s.guard = 1.
		f.volley(g, s)
		g.hit(s, 1., 9)
		check(g.hazards.is_empty() and s.broken > 0. and s.warning == .0, "stagger saves")
		var old = g.hp
		g.advance(1.63)
		check(g.hp == old, "no ghost damage")
	var won = 0
	for i in 6:
		var g = Trial.new(90221 + i)
		g.level = 96
		g.realm = 4
		g.hunts.exhibition = true
		g.arts.training.fill(4)
		for j in 4:
			g.equip({"id": -1, "slot": j, "rank": 4, "rating": 397, "family": 7, "imprint": 2})
		g.awakening.activate(g, 2)
		g.start(true, g.hunts.site(i), Vector2.INF, false, -1, i)
		for t in 2000:
			g.advance(.112)
			g.events.clear()
			if g.result:
				break
		won += int(g.result == 1)
		check(g.result == 1 and g.hunts.wins[i] == 1, "auto " + str(i))
	print("PORTENTS ", bad, " failures · shapes ", shapes, " · automatic ", won)
	quit(int(bad != 0))
