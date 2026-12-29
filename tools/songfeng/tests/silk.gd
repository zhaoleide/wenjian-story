extends "practice.gd"
const C = preload("res://scripts/country.gd")


func earn(g):
	for z in [1, 2, 5]:
		g.start(false, z)
		var w = g.wild
		for i in [3, 5, 6, 7]:
			w.acquire(g, i)
		w.steps[z] = 3
		g.pos = w.location(z, C.TALE)
		w.answer(g, 0)
	g.wild.silk += 9


func checks(g):
	var f = g.fashion
	var base = [0, 0, 0, 1]
	check(f.current == -1 and f.owns(0) and not f.owns(1), "original look by default")
	check(f.wear(g, 0, base) and g.wild.silk == 0, "starter free")
	check(not f.wear(g, -1, base) and not f.wear(g, 6, base), "bounds")
	for i in range(1, 6):
		check(not f.wear(g, i, base), "no unlock without progress")
	g.wild.silk = 100
	for i in range(1, 6):
		check(not f.wear(g, i, base), "milestone required")
	check(g.wild.silk == 100 and f.current == 0, "no losses")
	g = veteran()
	earn(g)
	f = g.fashion
	var start = g.wild.silk
	var paid = 0
	var hero = [
		g.defense(), g.max_health(), g.attack(), g.lucky(), g.hp, g.gear.duplicate(), g.realm, g.robe()
	]
	for i in 6:
		var design = [i + 1, 11 - i, i % 4, i % 2]
		check(f.wear(g, i, design), "unlock " + str(i))
		paid += f.COSTS[i]
		design[1] = 1
		check(f.current == i and f.dyes[i][1] == 11 - i and g.wild.silk == start - paid, "persist paid dye")
		check(f.wear(g, i, design) and g.wild.silk == start - paid, "free dye on owned")
		check(
			(
				[
					g.defense(),
					g.max_health(),
					g.attack(),
					g.lucky(),
					g.hp,
					g.gear.duplicate(),
					g.realm,
					g.robe()
				]
				== hero
			),
			"appearance only"
		)
		var save = JSON.parse_string(JSON.stringify(g.snapshot()))
		var h = Trial.new()
		check(h.restore(save) and h.snapshot() == g.snapshot(), "roundtrip " + str(i))
		f.remove()
		check(f.current == -1 and f.owns(i), "take off always")
	check(f.collected() == 6 and g.wild.silk == start - paid, "collection")
	f.wear(g, 4, base)
	g.wear_robe(3)
	g.start(true, 1)
	g.advance(43.)
	check(f.current == 4 and g.gear.min() > 0 and g.robe() == 3, "automatic gear independent")
	var before = g.snapshot()
	var h = Trial.new()
	check(h.restore(before), "clean")
	for key in ["current", "owned", "dyes"]:
		for val in [-33, 999, true, 1.1, null, "jade"]:
			var bad = before.duplicate(true)
			if key == "dyes":
				bad.fashion.dyes[0][1] = val
			else:
				bad.fashion[key] = val
			check(not h.restore(bad) and h.snapshot() == before, "reject " + key)
	for val in [[], [1, 2, 3], [13, 0, 0, 1], [0, -1, 0, 0], [1, 2, 4, 1], [0, 0, 1, 2], [1, 2, 0, true]]:
		check(not f.wear(g, 2, val) and g.snapshot() == before, "reject bad dye")
	var invalid = before.duplicate(true)
	invalid.fashion.owned = 1
	check(not h.restore(invalid), "cannot wear unearned")
	invalid = before.duplicate(true)
	invalid.erase("wild")
	check(not h.restore(invalid), "require milestone")
	before.erase("fashion")
	check(h.restore(before) and h.fashion.current == -1 and h.fashion.collected() == 1, "legacy load")


func _initialize():
	var g = Trial.new()
	if "fashion" in g:
		checks(g)
	else:
		check(false, "missing fashion")
	print("SILK ", failures.size(), " failures")
	quit(int(not failures.is_empty()))
