extends SceneTree
const Trial = preload("res://scripts/trial.gd")


func _initialize():
	var g = Trial.new(9501)
	g.start(true)
	var prev = 0
	var drops = 0
	var stale = 0
	var extended = OS.get_cmdline_user_args().has("--long")
	var at_cap = -1
	# The mortal chapter deliberately extends the late XP curve beyond three hours.
	var minutes = 240 if extended else 30
	for minute in minutes:
		for i in range(1200):
			g.advance(.05)
			if g.level > 99 or (g.level == 99 and g.xp != 0):
				print("FAIL level cap")
				quit(1)
				return
			if g.level == 99 and at_cap == -1:
				at_cap = drops
				print("Reached 99 after ", minute * 60 + (i + 1) * .05, " s")
			for e in g.events:
				if e.kind == "drop":
					drops += 1
			g.events.clear()
			if (
				g.population() != 10
				or g.foes.size() > 11
				or g.returns.size() > 10
				or g.pickups.size() > 11
				or g.last_items.size() > 6
			):
				print("FAIL unbounded state")
				quit(1)
				return
		if g.kills - prev < 2:
			stale += 1
		var snapshot = g.snapshot()
		var restored = Trial.new(601)
		if not restored.restore(snapshot) or restored.snapshot() != snapshot:
			print("FAIL save roundtrip at minute ", minute + 1)
			quit(1)
			return
		if minute in [0, 4, 9, 14, 19, 24] or (minute + 1) % 30 == 0:
			print(
				minute + 1,
				" min +",
				g.kills - prev,
				" kills · ",
				g.level,
				" lvl · floor ",
				g.stage,
				" · downs ",
				g.downs,
				" · gear ",
				g.gear,
				" · ",
				drops,
				" drops"
			)
		prev = g.kills
	if extended and (at_cap < 0 or drops <= at_cap):
		print("FAIL no drops beyond level cap")
		quit(1)
		return
	print("Kills ", g.kills, " · saves ", minutes, " · drops at 99 ", drops - at_cap if at_cap >= 0 else 0)
	print("ENDURANCE auto=", g.auto_hunt, " stale=", stale, " hp=", g.hp, " best=", g.best)
	quit(0 if g.auto_hunt and stale == 0 and g.best >= 25 and g.gear.min() > 0 else 1)
