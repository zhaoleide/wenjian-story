extends "cloud_hunt.gd"


## No debug flags or injected encounters in this run. A complete sweep must
## not stop at the gate after the third island or re-clear it forever.
func _initialize():
	var g = visitor()
	var f = g.fashion
	g.immortal.guest = false
	g.journal.wins.fill(0)
	var legacy = g.snapshot()
	legacy.fashion.dyes.resize(8)
	var h = Trial.new()
	check(h.restore(legacy) and h.fashion.dyes.size() == 12, "keep old swatches, add four fresh ones")
	check(f.NAMES.size() == 12, "four celestial looks")
	var start = g.wild.silk
	for z in I.FIELDS:
		var index = z - 7
		check(not f.available(g, index), "no free court robe")
		check(g.start(true, z) and g.cloud.sweep(g), "start complete sweep")
		var elapsed = 0.
		while elapsed < 600. and g.immortal.count(z) < 12:
			g.advance(.3)
			elapsed += .3
			g.events.clear()
		print(
			A.name_of(z),
			" ",
			g.immortal.count(z),
			" islands · ",
			snappedf(elapsed, .1),
			" s · ",
			g.downs,
			" falls"
		)
		check(g.immortal.count(z) == 12 and g.immortal.won(z, I.LORD), "all islands and lord " + str(z))
		check(f.wear(g, index, [3, 6, 1, 0]), "earn island attire " + str(index))
		var data = JSON.parse_string(JSON.stringify(g.snapshot()))
		check(h.restore(data) and h.snapshot() == g.snapshot(), "restore after travel")
		data.immortal.clears[z - 15] = 7
		check(
			not h.restore(data) and h.snapshot() == g.snapshot(),
			"three islands cannot claim a whole domain"
		)
	for z in I.HALLS:
		check(not f.available(g, 11), "still seeking final gown")
		check(g.start(true, z), "hall " + str(z))
		for i in 375:
			g.advance(.3)
			g.events.clear()
			if g.result:
				break
		check(g.result == 1, "hall cleared " + str(z))
	check(f.wear(g, 11, [1, 9, 1, 1]) and f.current == 11 and g.wild.silk == start, "finale wardrobe free")
	check(h.restore(g.snapshot()) and h.snapshot() == g.snapshot(), "final gown persists")
	print("SKY_SILK ", failures.size(), " failures")
	quit(int(not failures.is_empty()))
