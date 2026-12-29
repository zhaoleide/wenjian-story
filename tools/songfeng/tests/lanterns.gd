extends "practice.gd"
## The playable book derives the seal chapters from the existing victories.
## Reading and rereading must never duplicate a reward.


func checks():
	var g = Trial.new(13)
	var b = g.story
	var legacy = g.snapshot()
	legacy.erase("story")
	check(b.access(g, 0) and b.next_page(g) == 0, "festival prologue")
	check(b.finish(g, 0), "prologue")
	check(not b.finish(g, 0) and b.seen == 1, "prologue once")
	for i in range(1, 19):
		check(not b.access(g, i) and not b.finish(g, i), "locked chapter " + str(i))
	check(not b.access(g, 19) and not b.access(g, -1), "page bounds")
	check(g.restore(legacy) and g.story.seen == 0, "old save fresh")
	g = veteran()
	b = g.story
	check(b.access(g, 15) and b.allowed(g, 0) and not b.allowed(g, 1), "old boss wins open final")
	for i in range(16):
		var start = g.arts.insight
		check(b.next_page(g) == i, "next " + str(i))
		if b.decision(i) >= 0:
			check(not b.finish(g, i) and not b.finish(g, i, 3), "decision required")
			check(b.finish(g, i, 1), "first choice")
			check(not b.finish(g, i, 2) and b.vows[b.decision(i)] == 1, "first wish remembered")
		else:
			check(b.finish(g, i), "read " + str(i))
		check(g.arts.insight == start + 2 and not b.finish(g, i), "one award")
		var copy = Trial.new()
		check(
			(
				copy.restore(JSON.parse_string(JSON.stringify(g.snapshot())))
				and copy.snapshot() == g.snapshot()
			),
			"page persisted"
		)
	check(b.next_page(g) == 15, "go to finale")
	check(not b.access(g, 16) and not b.access(g, 18), "no premature epilogue")
	b.score(0, 742)
	check(b.access(g, 16) and b.access(g, 17) and not b.access(g, 18), "two regular endings")
	check(b.finish(g, 16) and b.finish(g, 17), "replay both paths")
	check(b.endings() == 2 and not b.finish(g, 16), "two unique")
	for z in g.Atlas.FIELDS:
		g.start(false, z)
		g.wild.steps[z] = 3
		g.pos = g.wild.location(z, 4)
		check(g.wild.answer(g, z % 2), "return memories")
	check(b.access(g, 18) and b.finish(g, 18) and b.endings() == 3, "secret ending")
	for i in b.RUNS:
		check(b.allowed(g, i), "next trial")
		check(b.score(i, 758) == (i != 0), "first grade")
		b.score(i, 692)
		b.score(i, 920)
		check(b.best[i] == 692 and b.victories[i] == (4 if i == 0 else 3), "records")
	check(not b.allowed(g, -1) and not b.allowed(g, b.RUNS), "fight bounds")
	var state = g.snapshot()
	var h = Trial.new()
	check(h.restore(state) and h.snapshot() == state, "full book restores")
	for key in ["seen", "vows", "victories", "best"]:
		for val in [null, "false", -1, 9988776655, false, 1.22]:
			var bad = state.duplicate(true)
			if key == "seen":
				bad.story[key] = val
			else:
				bad.story[key][0] = val
			check(not h.restore(bad) and h.snapshot() == state, "bad " + key)
	var bad = state.duplicate(true)
	bad.story.seen &= ~(1 << b.WISHES[0])
	check(not h.restore(bad) and h.snapshot() == state, "no phantom decision")
	bad = state.duplicate(true)
	bad.story.victories[0] = 0
	bad.story.best[0] = 0
	check(not h.restore(bad) and h.snapshot() == state, "all stages in order")
	bad = state.duplicate(true)
	bad.story.best[2] = 0
	check(not h.restore(bad), "missing best time")
	bad = state.duplicate(true)
	bad.journal.wins[14] = 0
	check(not h.restore(bad), "missing seal")
	bad = state.duplicate(true)
	bad.erase("wild")
	check(not h.restore(bad), "hidden ending needs seven adventures")


func _initialize():
	checks()
	print("LANTERNS ", failures.size(), " failures")
	quit(int(not failures.is_empty()))
