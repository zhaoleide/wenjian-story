extends SceneTree
const Trial = preload("res://scripts/trial.gd")
var failures = 0


func check(passed, label):
	if not passed:
		print("FAIL ", label)
		failures += 1


func _initialize():
	var g = Trial.new(4201)
	if g.get("hunts") == null:
		check(false, "world event board")
		quit(1)
		return
	var h = g.hunts
	var legacy = g.snapshot()
	legacy.erase("hunts")
	check(not h.allowed(g, 0) and not h.allowed(g, -1) and not h.allowed(g, 6), "locked")
	g.level = 99
	g.realm = 4
	for i in 3:
		check(h.allowed(g, i) and not h.allowed(g, i + 3), "gates")
	var seen = []
	for t in 6:
		for i in 3:
			if h.site(i) not in seen:
				seen.append(h.site(i))
		h.advance(g, 119.98)
		check(h.remaining() == 1, "seconds round up")
		h.advance(g, .02)
		check(h.remaining() == 120, "location changes")
	check(h.clock == 0 and seen.size() == 7, "whole circuit of wilderness")
	g.start(true, 1)
	g.advance(.2)
	check(h.clock == 20 and not g.incursion.active(), "plays alongside normal hunts")
	var before = g.snapshot()
	check(not g.start(true, 2, Vector2.INF, false, -1, 0), "expired location")
	check(not g.start(true, 1, Vector2.INF, false, -1, 9), "bad contract")
	check(g.snapshot() == before and g.foes.size() >= 4, "atomic refusal")
	for i in 6:
		check(h.allowed(g, i), "eligible " + str(i))
		var site = h.site(i)
		check(g.start(true, site, Vector2.INF, false, -1, i), "enter " + str(i))
		if not g.incursion.active():
			break
		check(g.dungeon() and g.boss and g.boss.guardian == h.LINEUP[i][0], "first")
		if i == 0:
			h.advance(g, 120.)
			check(h.site(0) != site and g.zone == site and g.incursion.index == i, "in progress")
			g.time_left = .01
			g.advance(.02)
			check(g.result == -1 and not h.wins[i] and not g.boss and not h.rank(0), "timeout")
			g.advance(5.1)
			check(g.result == 0 and g.attempt == 2 and g.zone == site, "replay after shift")
		for k in h.LINEUP[i]:
			var boss = g.boss
			check(boss != null and boss.guardian == k and not boss.veiled, "next boss " + str(k))
			if not boss:
				break
			g.hit(boss, 100000., 3)
			g.advance(.032)
			check(
				boss.hp > 0 and boss.veiled and not g.can_hit(boss) and g.foes.size() >= 3, "intermission"
			)
			var partial = boss.hp
			g.hit(boss, 100000., 3)
			check(boss.hp == partial and g.nearest() != boss, "sealed")
			for s in g.foes:
				if s != boss:
					g.hit(s, 100000., 1)
			g.advance(.06)
			check(g.can_hit(boss) and boss.phase_two and g.foes.size() == 1, "guard falls")
			g.hit(boss, 100000., 13)
			g.advance(1.65)
		check(g.result == 1 and h.best[i] and h.wins[i] == 1, "records")
		check(not g.boss and g.foes.is_empty() and g.hazards.is_empty(), "all clear")
		check(h.rank(mini(i, 3)) >= 1 and h.equip(mini(i, 3)), "collect star " + str(i))
		check(
			g.journal.total(false) == 0 and not g.dungeon_wins and not g.quest_boss and not g.quest_count,
			"separate rewards"
		)
	check(h.copies(3) == 6 and h.rank(3) == 2, "star growth")
	check(not h.equip(4) and h.equipped == 3, "invalid choice")
	g.start(false, 1)
	check(not g.incursion.active() and not g.dungeon() and g.incursion.rounds == 0, "leave")
	var state = g.snapshot()
	var p = Trial.new(542)
	check(p.restore(JSON.parse_string(JSON.stringify(state))), "load")
	check(p.hunts.snapshot() == h.snapshot(), "retained")
	for patch in [
		{"equipped": 4},
		{"clock": 72000},
		{"wins": []},
		{"wins": [1, 1, 1, 0, 1, 1]},
		{"best": [1, 1, 1, 1, 1, 7000]},
		{"clock": .5},
		{"wins": [1, 1, 1, 1, -1, 1]}
	]:
		var bad = state.duplicate(true)
		bad.hunts.merge(patch, true)
		check(not p.restore(bad) and p.hunts.snapshot() == h.snapshot(), "reject " + str(patch))
	check(p.restore(legacy) and p.hunts.equipped == -1 and not p.hunts.copies(0), "old client")
	print("INCURSIONS ", failures, " failures")
	quit(int(failures > 0))
