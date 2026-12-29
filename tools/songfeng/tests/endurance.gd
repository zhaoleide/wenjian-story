extends SceneTree
const Trial = preload("res://scripts/trial.gd")


func _initialize():
	var g = Trial.new(9501)
	g.start(true)
	var prev = 0
	var drops = 0
	var stale = 0
	for minute in 30:
		for i in range(1200):
			g.advance(.05)
			for e in g.events:
				if e.kind == "drop":
					drops += 1
			g.events.clear()
			if g.foes.size() > 7 or g.returns.size() > 6 or g.pickups.size() > 9 or g.last_items.size() > 6:
				print("FAIL unbounded state")
				quit(1)
				return
		if g.kills - prev < 2:
			stale += 1
		if minute in [0, 4, 9, 14, 19, 24, 29]:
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
	print("ENDURANCE auto=", g.auto_hunt, " stale=", stale, " hp=", g.hp, " best=", g.best)
	quit(0 if g.auto_hunt and stale == 0 and g.best >= 25 and g.gear.min() > 0 else 1)
