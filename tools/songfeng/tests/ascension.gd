extends "controls.gd"
## Promotion evidence must survive travel, old saves and a restart before confirmation.
const Game = preload("res://scripts/trial.gd")


func run():
	var g = Game.new(413)
	g.realm = 4
	g.level = 41
	check(g.REALMS.size() == 9 and g.ROBES.size() == 9, "four promotions follow deity")
	if g.REALMS.size() != 9:
		quit(1)
		return
	var old = g.snapshot()
	old.erase("ascent")
	check(g.restore(old) and not g.ready() and not g.promote(), "1.4 save remains usable")
	check(not g.ascent.allowed(g, -1) and not g.ascent.allowed(g, 4), "reject invalid challenges")
	var legacy = g.snapshot()
	for i in 4:
		var path = g.ascent
		check(not path.allowed(g, i), "minimum level")
		g.level = g.LEVELS[5 + i]
		check(not path.allowed(g, i), "requires deed")
		match i:
			0:
				g.journal.victory(7, 120)
				check(not path.allowed(g, i), "two seals")
				g.journal.victory(12, 140)
			1:
				for k in 3:
					g.hunts.score(g, k, 210)
			2:
				g.hunts.score(g, 3, 307)
				for k in g.journal.Atlas.CAMPAIGN:
					g.journal.victory(k, 244)
			3:
				g.hunts.score(g, 4, 508)
				g.hunts.score(g, 5, 591)
				check(not path.allowed(g, i), "requires finale")
				g.story.score(0, 319)
		g.level -= 1
		check(not path.allowed(g, i), "level checked separately")
		g.level += 1
		check(path.allowed(g, i) and not path.allowed(g, i + 1) and not g.ready(), "sequential challenge")
		if i == 0:
			legacy = g.snapshot()
			legacy.erase("ascent")
			check(g.restore(legacy) and g.ascent.allowed(g, 0), "old world victories count")
			path = g.ascent
		check(
			not path.score(g, i, 0) and not path.score(g, i, 10000) and not path.score(g, i + 1, 18),
			"invalid or locked record"
		)
		check(path.score(g, i, 355) and g.ready() and path.wins[i] == 1, "first duel won")
		path.score(g, i, 394)
		check(path.best[i] == 355 and path.wins[i] == 2, "keep best")
		var before = g.snapshot()
		g = Game.new(41)
		check(g.restore(before) and g.snapshot() == before and g.ready(), "return to pending promotion")
		var funds = g.funds
		check(
			g.promote() and g.realm == i + 5 and g.funds == funds + g.REWARDS[i + 4] and not g.promote(),
			"one reward"
		)
		check(
			g.learned(g.realm) == g.ascent.ARTS[i] and g.robe() == g.realm, "new outfit and automatic art"
		)
		check(
			g.wear_robe(3) and g.robe() == 3 and g.ascent.allowed(g, i),
			"rechallenge previous mirror, independent of dress"
		)
		check(not g.craft(0, i + 5), "no sixth equipment rarity")
	check(
		g.story.allowed(g, 1) and g.hunts.allowed(g, 5) and not g.ready(),
		"late ranks still reach story and tower"
	)
	var ok = g.snapshot()
	var h = Game.new(12)
	check(h.restore(ok) and h.snapshot() == ok, "complete save reload")
	for n in 9:
		var bad = ok.duplicate(true)
		match n:
			0:
				bad.ascent.wins[1] = 0
			1:
				bad.ascent.best[2] = 10000
			2:
				bad.ascent.wins[0] = 1.5
			3:
				bad.erase("ascent")
			4:
				bad.level = 95
			5:
				bad.ascent.best.pop_back()
			6:
				bad.realm = 9
			7:
				bad.realm = 5
			8:
				bad.story.victories[0] = 0
				bad.story.best[0] = 0
		check(not h.restore(bad) and h.snapshot() == ok, "atomic rejection " + str(n))
	print("ASCENSION ", failures.size(), " failures")
	quit(0 if failures.is_empty() else 1)
