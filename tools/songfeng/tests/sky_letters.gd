extends "cloud_hunt.gd"


func _initialize():
	var g = visitor()
	g.journal.wins.fill(0)
	g.immortal.guest = false
	var h = Trial.new()
	if not g.cloud.has_method("seek_letter"):
		check(false, "no sky courier")
		quit(1)
		return
	var notes = g.cloud.Notes
	var prizes = 0
	for z in I.FIELDS:
		check(g.start(false, z), "new sky field")
		var first = (z - 15) * 3
		check(not g.cloud.seek_letter(g, (first + 3) % 9), "cannot fly across maps")
		check(g.cloud.seek_letter(g, first), "pin a letter")
		g.advance(.24, Vector2.LEFT)
		check(g.cloud.tracing == -1 and g.immortal.letters == prizes, "movement cancels pin")
		for j in 3:
			var i = first + j
			var loc = notes.at(i)
			var island = notes.SITES[i]
			check(
				I.island(z, loc) == island and loc.distance_to(I.site(z, island)) > 30.,
				"on rim beyond encounter"
			)
			if j == 1:
				g.pos = loc + Vector2.LEFT * 3.36
				g.advance(.39, Vector2.RIGHT)
			else:
				check(g.cloud.seek_letter(g, i), "start flight")
				g.advance(27.)
			check(
				g.immortal.found(i) and g.immortal.lit(z, island) and not g.immortal.won(z, island),
				"letter does not defeat a camp"
			)
			prizes |= 1 << i
			check(
				not g.wild.walking() and g.cloud.tracing == -1 and not g.auto_hunt, "park outside the fight"
			)
			var funds = g.funds
			check(not g.cloud.seek_letter(g, i), "no duplicate rewards")
			g.advance(2.)
			check(g.funds == funds and g.immortal.letters == prizes, "repeat visits")
			var data = JSON.parse_string(JSON.stringify(g.snapshot()))
			check(h.restore(data) and h.snapshot() == g.snapshot(), "letter persists")
			data.immortal.lights[z - 15] = 0
			check(not h.restore(data) and h.snapshot() == g.snapshot(), "unvisited island cannot be read")
		for camp in [0, 1, 2, I.LORD]:
			g.immortal.clear(z, camp)
	check(g.immortal.letters == 511 and not g.immortal.afterword(g), "nine letters await verdict")
	g.journal.wins[20] = 1
	check(g.immortal.afterword(g), "recover forgotten names")
	g.start(false, 4)
	check(not g.cloud.seek_letter(g, 0), "skip the human world")
	print("SKY_LETTERS ", failures.size(), " failures")
	quit(int(not failures.is_empty()))
