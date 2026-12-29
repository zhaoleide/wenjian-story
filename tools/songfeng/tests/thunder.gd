extends "practice.gd"
## The five lightning techniques share progression but have distinct hit patterns.


func circle():
	var g = veteran()
	g.start(false)
	g.returns.clear()
	g.events.clear()
	for i in g.foes.size():
		var s = g.foes[i]
		s.pos = g.pos + Vector2(.0, -3.8) + Vector2.RIGHT * (i * 2.68)
		s.hp = 1000000
		s.maximum = s.hp
		s.dazed = 20.
	g.selected = g.foes[0]
	return g


func strikes(g, slot):
	return g.events.filter(func(e): return e.kind == "hit" and e.slot == slot)


func saves():
	var g = Trial.new(41)
	g.start(false)
	check(g.press(9) and g.press(10), "two starter lightning skills")
	for i in [11, 12, 13]:
		check(not g.press(i) and not g.switch_art(i, 0) and not g.study(i), "realm gate " + str(i))
	for row in [[0, 2], [1, 3], [2, 4], [3, 4], [4, 5]]:
		g.realm = row[0]
		var unlocked = 0
		for i in range(9, 14):
			if g.unlocked(i):
				unlocked += 1
		check(unlocked == row[1], "skill progression " + str(row))
	g = veteran()
	var old = g.snapshot()
	old.arts.paths = [1, 0, 2, 1, 0, 0, 1, 0, 1]
	old.arts.training = [4, 0, 1, 5, 0, 1, 2, 3, 2]
	old.arts.erase("style")
	var read = Trial.new(9)
	check(read.restore(old), "v0.5 save migration")
	check(
		(
			read.arts.paths == old.arts.paths + [0, 0, 0, 0, 0]
			and read.arts.training == old.arts.training + [0, 0, 0, 0, 0]
		),
		"append without disturbing trained arts"
	)
	for i in range(9, 14):
		check(read.switch_art(i, 2) and read.study(i), "study new art")
	read.arts.style = 1
	var current = read.snapshot()
	check(g.restore(current) and g.arts.snapshot() == read.arts.snapshot(), "round-trip")
	for pair in [["style", 3], ["style", false], ["paths", [0]], ["training", old.arts.training]]:
		var bad = current.duplicate(true)
		bad.arts[pair[0]] = pair[1]
		check(not g.restore(bad), "reject corrupt " + str(pair[0]))
	check(g.arts.snapshot() == current.arts, "failed restore leaves skills intact")


func sequence():
	var g = circle()
	var target = g.selected
	check(g.press(9), "bolt accepted")
	g.advance(.116)
	check(target.hp == target.maximum, "anticipation")
	check(g.press(10), "buffer arc")
	g.advance(.276)
	check(strikes(g, 9).size() == 1 and target.conductive > 5., "bolt on primary target")
	g.advance(.377)
	check(strikes(g, 10).size() > 0 and strikes(g, 10).size() < 4, "visible travel time between contacts")
	g.advance(.68)
	var chain = strikes(g, 10)
	var victims = []
	for e in chain:
		check(e.id not in victims, "do not double-hit")
		victims.append(e.id)
	check(
		chain.size() == 4 and chain[0].discharge and target.conductive == .0,
		"marked target discharges once"
	)
	check(g.hit_count == 5 and not g.press(10), "count individual jumps and share cooldown")
	g = circle()
	g.press(9)
	g.advance(.06)
	g.press(4, Vector2.DOWN)
	g.advance(.9)
	check(strikes(g, 9).is_empty(), "cancel before contact")
	g = circle()
	g.press(9)
	g.advance(6.68)
	check(g.foes[0].conductive == 0., "mark expires")
	g = circle()
	for s in g.foes:
		s.hp = 1
	g.press(10)
	g.advance(1.1)
	check(g.kills == 4 and strikes(g, 10).size() == 4, "chain continues past a kill")


func quick_input():
	# At low frame rates a rapid 4 → 5 can arrive between the same two ticks.
	var g = circle()
	g.press(9)
	g.press(10)
	g.advance(1.2)
	check(strikes(g, 9).size() == 1 and strikes(g, 10).size() == 4, "rapid keys keep both spells")
	g = circle()
	g.press(9)
	g.press(10)
	g.press(4, Vector2.RIGHT)
	g.advance(1.5)
	check(strikes(g, 9).is_empty() and strikes(g, 10).is_empty(), "dodge clears queued relay")
	for slot in [10, 11]:
		g = circle()
		var s = g.foes[1]
		s.conductive = 5.
		g.focus(null, false)
		g.press(slot)
		g.advance(.75)
		var hits = strikes(g, slot)
		check(hits.any(func(e): return e.id == s.id and e.discharge), "consume an available seal")
		if slot == 10:
			check(hits.size() and hits[0].id == s.id, "open on the marked enemy")
		g = circle()
		g.foes[1].conductive = 5.
		g.press(slot)
		g.advance(.75)
		hits = strikes(g, slot)
		check(hits.size() and hits[0].id == g.selected.id, "respect manual target")


func movement():
	var g = circle()
	g.foes[1].pos = g.pos + Vector2(0., -6.9)
	g.selected = g.foes[1]
	var start = g.pos
	g.press(11)
	g.advance(.211)
	check(
		g.pos.distance_to(start) > 1. and g.pos.distance_to(start) < 5.8 and g.immune > .0,
		"dash interpolates"
	)
	g.advance(.47)
	check(strikes(g, 11).size() == 2 and g.pos.distance_to(start) > 5., "cuts along the path")
	g = circle()
	g.start(false, 1)
	var tree = g.Atlas.groves(1)[0]
	var center = Vector2(tree.x, tree.y)
	g.pos = center + Vector2.DOWN * (tree.z + 1.36)
	start = g.pos
	g.foes[0].pos = center + Vector2.UP * (tree.z + .36)
	g.selected = g.foes[0]
	g.press(11)
	g.advance(.831)
	check(
		g.pos.y >= center.y + tree.z - .001 and g.pos.distance_to(start) < 1.5,
		"cannot pass through a grove"
	)


func field():
	var g = circle()
	g.press(12)
	g.advance(.698)
	check(g.mode < 0 and strikes(g, 12).size() >= 2, "field persists past cast")
	check(not g.switch_art(12, 1) and not g.study(12), "field cannot change mid-pulse")
	var n = strikes(g, 12).size()
	g.press(9)
	g.advance(1.631)
	check(strikes(g, 12).size() > n * 2 and not strikes(g, 9).is_empty(), "overlap with other spells")
	check(g.switch_art(12, 1), "released after storm")
	g = circle()
	g.press(12)
	g.advance(.694)
	g.start(false, 1)
	g.advance(2.)
	check(strikes(g, 12).is_empty(), "no strike after travel")
	g = circle()
	g.press(12)
	g.advance(.771)
	g.immune = .0
	g.hurt(999999999)
	g.events.clear()
	g.advance(1.44)
	check(g.revive > .0 and strikes(g, 12).is_empty() and g.hp == 0, "no posthumous pulse")
	g = circle()
	g.press(13)
	g.advance(1.47)
	var primary = strikes(g, 13).filter(func(e): return e.id == g.selected.id)
	check(primary.size() == 3 and primary[-1].beat == 2 and primary[-1].discharge, "three-stage execution")


func casting():
	for style in 3:
		var g = veteran()
		g.arts.style = style
		g.start(true, 7)
		var used = {}
		for frame in 2700:
			g.advance(.05)
			for e in g.events:
				if e.kind == "cast":
					used[e.slot] = true
			g.events.clear()
		print("Hunt ", style, "  ", used.keys(), "  kills ", g.kills)
		if style != 2:
			for i in range(9, 14):
				check(used.has(i), "auto uses " + str(i) + " style " + str(style))
		else:
			check(not used.keys().any(func(i): return i >= 9), "opt out of automatic thunder")
		check(g.kills > 8 and g.auto_hunt, "hunt makes progress")


func _initialize():
	if Trial.SKILLS.size() != 14:
		check(false, "fourteen skills on the action bar")
	else:
		saves()
		sequence()
		quick_input()
		movement()
		field()
		casting()
	print("THUNDER ", failures.size(), " failures")
	quit(int(not failures.is_empty()))
