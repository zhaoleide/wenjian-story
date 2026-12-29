extends SceneTree
## Starts at level one, no equipment or imported quest state. Only casts
## chosen by the automatic controller are permitted in this campaign.
const Trial = preload("res://scripts/trial.gd")
const Atlas = preload("res://scripts/atlas.gd")
var failures = []


func check(ok, why):
	if not ok and why not in failures:
		print("FAIL ", why)
		failures.append(why)


func hunt(g, site, duration):
	check(g.start(true, site), "enter " + str(site))
	var prev = g.kills
	var last = .0
	var limit = g.stage
	for j in int(duration * 10.):
		g.advance(.1)
		if site == 3 and g.result == 1:
			check(g.last_items[0].rank == 4, "dungeon prize")
		if prev != g.kills:
			prev = g.kills
			last = g.clock
		if g.clock - last > 48.:
			print(
				"Halted ",
				site,
				" ",
				g.pos,
				" ",
				g.mode,
				" remaining ",
				g.foes.size(),
				" ",
				g.returns,
				" ",
				g.count,
				" ",
				g.selected.pos if g.selected else "-"
			)
			check(false, "automatic pursuit blocked")
			break
		g.events.clear()
		if site > 0:
			check(g.stage == limit, "tower progress isolated")
		if g.ready():
			break
	print(
		"Site ",
		site,
		" / ",
		roundi(g.clock),
		"s, level ",
		g.level,
		" • defeats ",
		g.sessions,
		" downs ",
		g.downs,
		" gear ",
		g.gear,
		" attempt ",
		g.attempt
	)
	check(g.ready(), "mission " + str(site) + " at " + str(g.level))
	var reward = g.funds
	check(g.promote() and not g.promote() and g.funds > reward, "one promotion")
	g.settle()
	var s = g.snapshot()
	var again = Trial.new(98)
	check(again.restore(s) and again.snapshot() == s, "save after promotion")


func run_campaign(seed0):
	var g = Trial.new(seed0)
	check(not g.start(true, 3), "gate at level 16")
	hunt(g, 0, 80.)
	g.start(true, 4)
	check(not g.auto_hunt and g.foes.is_empty() and not g.press(2), "town is safe")
	g.advance(3.12, Vector2.UP)
	check(g.relics == 1 and not g.discover(0), "shrine found once")
	var wallet = g.funds
	check(g.craft(0, 1) and g.funds == wallet - g.price(1), "artisan makes item")
	check(not g.craft(0, 2) and not g.craft(0, 1), "no charges for locked or redundant items")
	hunt(g, 1, 180.)
	for i in [6, 7]:
		g.start(false, 2, Atlas.STOPS[i])
		g.advance(.223)
	check(g.relics == 7, "find both tide seals")
	hunt(g, 2, 260.)
	hunt(g, 3, 250.)
	check(
		g.realm == 4 and g.record > 0 and g.dungeon_wins >= 1 and g.realm_mask == 31,
		"five regions and dungeon cleared"
	)
	var wins = g.dungeon_wins
	g.start(false, 3)
	g.time_left = .02
	g.advance(.12)
	check(g.result == -1 and g.foes.is_empty() and g.dungeon_wins == wins, "time loss gives no prize")
	g.retry()
	check(g.result == 0 and g.foes.size() == 4 and g.attempt == 2, "re-enter")
	g.set_auto(true)
	g.advance(121.)
	check(g.dungeon_wins > wins and g.attempt >= 3, "repeated runs")
	for zone in [1, 2]:
		g.start(true, zone)
		g.advance(90.)
		check(g.wave >= 2 and g.sessions > 12, "repeat field waves")
	for i in Atlas.STOPS.size():
		var district = Atlas.DISTRICTS[i]
		check(Atlas.suitable(district, Atlas.STOPS[i]), "land route " + str(i))


func _initialize():
	for s in [7, 175, 993]:
		run_campaign(s)
	print("PILGRIMAGE ", failures.size(), " failures")
	quit(0 if failures.is_empty() else 1)
