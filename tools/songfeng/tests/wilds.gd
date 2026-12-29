extends "practice.gd"

const Atlas = preload("res://scripts/atlas.gd")
const C = Atlas.Country


func circuit():
	for z in Atlas.FIELDS:
		var g = veteran()
		g.start(false, z)
		for i in [1, 2]:
			var w = g.wild
			g.start(false, z)
			var base = g.tier()
			check(w.guide(g, i), "set course")
			for t in 70:
				g.advance(.25)
				if not w.walking():
					break
			check(w.camp == i and g.tier() == base + C.UPLIFT[i] and g.auto_hunt, "new camp and tier")
			var kills = g.kills
			g.advance(44.)
			check(g.kills >= kills + 10 and w.camp == i, "keeps farming " + str([z, i]))
			check(g.foes.all(func(s): return s.home.distance_to(C.site(z, i)) < 18.3), "local homes")
			g.set_auto(false)
			g.pos = Vector2.ZERO
			g.advance(.02)
			check(w.camp == 0 and g.tier() <= base + 2, "returns to center")
			g.events.clear()
	for index in 3:
		var g = veteran()
		g.start(false, 7)
		var w = g.wild
		check(w.set_radius(index) and not w.set_radius(3) and not w.set_radius(-2), "valid radius")
		w.guide(g, 2)
		for t in 70:
			g.advance(.25)
			if not w.walking():
				break
		for j in 540:
			g.advance(.11)
			check(g.pos.distance_to(C.site(7, 2)) <= C.RANGES[index] + .025, "radius " + str(index))
		check(g.kills > 17 and g.auto_hunt, "tight area does not stall")
		g.advance(.05, Vector2.RIGHT)
		check(not g.auto_hunt, "movement cancels radius")


func battles():
	var sample = veteran()
	for z in Atlas.FIELDS:
		var g = veteran()
		var w = g.wild
		g.start(false, z)
		var pre = g.journal.snapshot()
		var wins = g.journal.wins[z]
		check(not w.guide(g, C.KING), "cannot summon early")
		g.advance(7.)
		var left = w.waits[z]
		g.start(false, 0)
		g.advance(4.)
		g.start(false, z)
		check(left == w.waits[z], "wait retained")
		g.advance(left + .32)
		var fresh = g.snapshot()
		check(
			(
				w.ready(z)
				and sample.restore(fresh)
				and sample.wild.ready(z)
				and sample.wild.spots[z] == w.spots[z]
			),
			"spawn location persists"
		)
		for i in [C.VAULT, C.KING]:
			var silk = w.silk
			g.start(false, z)
			check(w.guide(g, i), "set course to special " + str([z, i]))
			for t in 90:
				g.advance(.19)
				if not w.walking():
					break
			check(w.camp == i and g.auto_hunt, "begins encounter")
			if i == C.KING:
				check(
					g.boss != null and g.boss.skin() == C.ROAMERS[z] and g.title(2).contains(C.MAPS[z][5]),
					"roaming guardian"
				)
			else:
				check(g.foes.size() == 4 and g.boss == null, "cave wardens")
			for t in 300:
				g.advance(.25)
				if w.claimed(z, i):
					break
			check(w.claimed(z, i) and w.silk > silk, "battle finished " + str([z, i]))
			var after = w.silk
			g.advance(4.)
			check(
				g.journal.wins[z] == wins and g.journal.encounters[z * 5 + 2] == pre.encounters[z * 5 + 2],
				"no gate shortcuts"
			)
			check(w.silk == after and g.foes.is_empty() and not g.auto_hunt, "no ghost summons")
			if i == C.KING:
				check(w.waits[z] > 70 and not w.guide(g, C.KING), "boss cooldown")
				g.advance(190.)
				check(w.ready(z), "next boss available")
				g.start(false, z)
				w.guide(g, C.KING)
				g.advance(12.)
				check(w.camp == C.KING and g.boss != null or w.waits[z] > 0, "replay")


func tales():
	for z in Atlas.FIELDS:
		var g = veteran()
		g.start(false, z)
		var w = g.wild
		check(not w.answer(g, 0), "cannot skip")
		for i in 3:
			var pos = w.location(z, C.TALE)
			check(Atlas.suitable(z, pos), "clear light " + str([z, i]))
			check(w.guide(g, C.TALE), "find the wandering lamp")
			g.advance(14.)
			check(w.steps[z] == i + 1 and not w.walking(), "follow the tale " + str([z, i]))
			var restored = Trial.new()
			check(restored.restore(g.snapshot()) and restored.wild.steps == w.steps, "resumable")
		var data = g.snapshot()
		check(not w.answer(g, 3), "invalid option")
		g.pos = Vector2.ZERO
		check(not w.answer(g, 1), "read at the lantern")
		for choice in 2:
			var h = Trial.new()
			h.restore(data)
			var pos = h.wild.location(z, C.TALE)
			h.start(false, z, pos)
			check(h.wild.answer(h, choice), "choose ending")
			check(
				h.wild.claimed(z, C.TALE) and h.wild.choices[z] == choice + 1 and h.wild.silk >= 4,
				"one ending"
			)
			check(not h.wild.answer(h, choice) and not h.wild.guide(h, C.TALE), "no duplicate rewards")
			check(
				h.arts.herbs > g.arts.herbs if choice == 0 else h.arts.cores > g.arts.cores,
				"different gifts"
			)


func restore_state():
	var g = veteran()
	g.start(false, 5)
	g.wild.set_radius(2)
	g.wild.guide(g, 6)
	g.advance(31.)
	var data = g.snapshot()
	var h = Trial.new()
	check(h.restore(JSON.parse_string(JSON.stringify(data))) and h.snapshot() == data, "save roundtrip")
	for key in ["silk", "radius", "finds", "spots", "waits", "steps", "choices"]:
		for bad in [null, -1, true, .5, 1000000001]:
			var corrupt = data.duplicate(true)
			if corrupt.wild[key] is Array:
				corrupt.wild[key][5] = bad
			else:
				corrupt.wild[key] = bad
			check(not h.restore(corrupt) and h.snapshot() == data, "reject " + str(key))
	var old = data.duplicate(true)
	old.erase("wild")
	check(h.restore(old) and h.wild.silk == 0 and h.wild.radius == 1, "old save defaults")


func _initialize():
	var g = veteran()
	if "wild" in g and g.wild.has_method("answer"):
		battles()
		circuit()
		tales()
		restore_state()
	else:
		check(false, "missing gameplay")
	print("WILDS ", failures.size(), " failures")
	quit(int(not failures.is_empty()))
