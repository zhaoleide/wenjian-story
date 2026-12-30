extends "practice.gd"
const A = Trial.Atlas
const P = A.P
const S = A.Storm


func walk(g, site):
	var w = g.wild
	if not w.guide(g, site):
		check(false, "cannot set a course %d > %d" % [g.zone, site])
		return false
	var goal = w.route[-1]
	check(A.suitable(g.zone, goal), "open landing %d / %d" % [g.zone, site])
	# Stop exactly on the frame when path control yields to combat. The previous
	# cast may still be dashing until the first walking frame.
	for j in 5800:
		var prev = g.pos
		var cast = g.mode
		var recoil = g.force.length() / 60.
		g.events.clear()
		g.tick(1. / 60., Vector2.ZERO, false)
		var limit = 1.39 if cast == g.Thunder.DASH else .301 if cast >= 0 else .139
		check(prev.distance_to(g.pos) < limit + recoil, "walk without a jump %d %d" % [g.zone, site])
		if not w.walking():
			break
	var ok = w.camp == site and g.auto_hunt
	check(ok, "arrive %d / %d at %s with %s" % [g.zone, site, g.pos, goal])
	return ok


func circuit():
	var g = veteran()
	var w = g.wild
	var stops = 0
	for z in A.FIELDS:
		g.start(false, z)
		for i in [9, 10, 11, 16, 17, 15, 14, 13, 12, 1, 0, 2]:
			if not walk(g, i):
				return
			# A companion can finish a foe on the very tick that the pack spawns.
			var lost = g.events.filter(func(e): return e.kind == "kill").size()
			check(
				(
					g.foes.size() + lost >= 4
					and not g.foes.is_empty()
					and w.location(z, i).distance_to(g.pos) < .151
				),
				"resident pack %s" % [[z, i, g.foes.size(), lost, g.pos]]
			)
			var before = g.journal.wins[z]
			for j in 530:
				g.advance(.18)
				g.events.clear()
				if g.journal.wins[z] >= before + 2:
					break
			check(g.journal.wins[z] >= before + 2 and g.auto_hunt, "two cycles at %d / %d" % [z, i])
			g.set_auto(false)
			stops += 1
		check(not w.guide(g, 21), "no unknown hunt")
		check(w.book(z).total() == 12, "lit all stones in " + str(z))
	print("Continuous walks and two leader cycles at ", stops, " camps")
	check(stops == 84, "whole world")


func challenges():
	var g = veteran()
	var w = g.wild
	var titles = {}
	for z in P.WILD:
		g.start(false, z)
		if not w.has_method("book"):
			check(false, "each region needs its own departure and achievement record")
			return
		var record = w.book(z)
		check(record.total() == 0 and record.wins == [0, 0, 0], "regional record starts empty")
		check(not w.available(g, 18) and not w.available(g, 19) and not w.available(g, 20), "locked gates")
		for i in [0, 1, 2]:
			record.mark(g, i)
		check(w.available(g, 18) and not w.available(g, 19), "available first arena only")
		for i in [9, 10, 11]:
			record.mark(g, i)
		check(not w.available(g, 19), "six stones without victory")
		for site in [18, 19, 20]:
			if not walk(g, site):
				return
			if site == 18:
				check(g.boss == null and g.foes.size() == 4, "four guards at the first gate")
				for foe in g.foes.duplicate():
					foe.hp = 0
					g.fell(foe)
				for i in 17:
					g.advance(.083)
			if g.boss == null:
				check(false, "a challenger spawns")
				return
			var name0 = g.title(2)
			check(name0 == P.GUARDIANS[z][site - 18] and not titles.has(name0), "local name " + name0)
			titles[name0] = true
			check(g.boss.local_kind == -1 and g.boss.district == z, "no borrowing thunder challenge")
			g.invocation(g.boss)
			check(g.hazards.size() >= 3, "warn before special attack")
			check(g.Spoils.grade(g, 2) == 4, "first clear grade")
			g.boss.hp = 0
			g.fell(g.boss)
			check(record.wins[site - 18] == 1 and w.cleared and not g.auto_hunt, "payout " + name0)
			if site == 20:
				var old = record.eye
				check(record.timer >= 120. and not w.available(g, 20), "event cooldown")
				record.tick(g, 181.)
				check(record.eye != old and w.available(g, 20), "rotating location")
		check(w.warp(g, 10) and w.camp == 10 and g.auto_hunt, "return to a lit site")
		check(not w.warp(g, 12) and not w.warp(g, 19), "no return to dark or special sites")
		check(w.plain.total() == 0 and w.plain.seen == 0, "preserve storm record")
	print("Independent challenges ", titles.size())
	var raw = g.snapshot()
	var saved = veteran()
	check(saved.restore(JSON.parse_string(JSON.stringify(raw))), "valid save")
	for z in P.WILD:
		check(saved.wild.book(z).wins == [1, 1, 1], "site wins persist")
		check(saved.wild.book(z).total() == 6, "stones persist")
	for wrong in [{}, [], null, 3]:
		var bad = raw.duplicate(true)
		bad.wild.provinces = wrong
		check(not saved.restore(bad), "invalid province table")
	for pair in [["wins", [0, 1, 1]], ["timer", 181], ["eye", 3], ["cleared", 4096], ["seen", -1]]:
		var bad = raw.duplicate(true)
		bad.wild.provinces["1"][pair[0]] = pair[1]
		check(not saved.restore(bad), "invalid " + pair[0])
		check(saved.wild.book(1).wins == [1, 1, 1], "transactional load")
	raw.wild.erase("provinces")
	raw.wild.plain.cleared = 7
	check(saved.restore(raw), "1.6 import")
	check(saved.wild.plain.total() == 3, "old lightning progress")
	for z in P.WILD:
		check(saved.wild.book(z).total() == 0, "new journeys start fresh")


func _initialize():
	circuit()
	challenges()
	print("FIELDBOOK ", failures.size(), " failures")
	quit(int(not failures.is_empty()))
