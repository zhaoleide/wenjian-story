extends SceneTree
## Bounded gear storage, real upgrade choices and migration from the released client.
const Trial = preload("res://scripts/trial.gd")
var failures = []


func check(ok, why):
	if not ok and why not in failures:
		print("FAIL ", why)
		failures.append(why)


func item(family, part, grade, score, mark = 0):
	return {"id": 8, "slot": part, "rank": grade, "family": family, "rating": score, "mark": mark}


func migrate(g):
	var old = {
		"format": 2,
		"level": 63,
		"stage": 155,
		"xp": 17,
		"funds": 18121,
		"kills": 1572,
		"best": 154,
		"realm": 4,
		"robe": 2,
		"quest_count": 0,
		"quest_boss": false,
		"relics": 7,
		"realm_mask": 31,
		"dungeon_wins": 3,
		"record": 217,
		"pins": [true, false, false, false],
		"gear": [81, 108, 413, 188],
		"rarity": [1, 3, 4, 3],
		"temper": [10, 0, 13, 1],
		"locker": [23, 71, 0, 0, 181, 0, 0, 0, 108, 0, 0, 0, 0, 0, 400, 0, 0, 0, 187, 0]
	}
	check(g.restore(JSON.parse_string(JSON.stringify(old))), "read the actual v2 disk layout")
	check(
		(
			g.pieces() == 6
			and g.locker.slice(0, 20) == old.locker
			and g.gear == old.gear
			and g.pins == old.pins
		),
		"retain chosen and unchosen items"
	)
	check(
		g.level == 63 and g.robe() == 2 and g.stage == 155 and g.record == 217 and g.realm == 4,
		"progress retained"
	)
	check(g.tag(0, 1, 0) == "扶摇剑" and g.families == [0, 0, 0, 0], "old looks retained")
	var saved = g.snapshot()
	check(saved.format == 3, "format migration")
	var copy = Trial.new(912)
	check(copy.restore(saved) and copy.snapshot() == saved, "v2 -> v3 roundtrip")
	for i in [1, 2]:
		var ongoing = old.duplicate(true)
		ongoing.realm = i
		ongoing.robe = i
		ongoing.dungeon_wins = 0
		ongoing.record = 0
		ongoing.quest_boss = true
		ongoing.quest_count = 0
		check(copy.restore(ongoing) and not copy.ready(), "boss killed before completing the full quest")
		check(
			copy.journal.wins[i] == 1 and copy.journal.encounters[i * 5 + 2] == 1,
			"old boss evidence counts towards the human seal"
		)
		ongoing.quest_boss = false
		check(copy.restore(ongoing) and copy.journal.wins[i] == 0, "do not credit an unearned seal")
	g.equip(item(5, 0, 1, 204, 11))
	check(g.families[0] == 0 and g.gear[0] == 81, "legacy pin protects against a different set")
	check(g.wear(0, -1) and g.gear[0] == 214 and g.families[0] == 5, "auto best can cross sets")


func collect_all(g):
	var names = {}
	for f in 10:
		for i in 4:
			for r in 5:
				var name0 = g.tag(i, r, f)
				check(name0.ends_with(g.EQUIPMENT[i]) and name0.length() >= 3, "named wearable")
				check(not names.has(name0), "duplicate catalogue name " + name0)
				names[name0] = true
				g.equip(item(f, i, r, 14 + f * 5 + r, 1 + r))
	check(g.pieces() == 200 and g.locker.size() == 260, "200 mortal items plus sixty empty celestial slots")
	check(
		g.families == [9, 9, 9, 9] and g.rarity == [4, 4, 4, 4] and g.attuned() == 4,
		"auto best across entire shelf"
	)
	var full = g.attack()
	for i in 4:
		check(g.wear(i, 4 - i, 9), "pin mixed rarities in one school")
	check(g.attuned() == 4 and g.set_count(9) == 4, "regional sets mix grades")
	g.wear(3, 4, 1)
	check(g.set_count(9) == 3 and g.attack() < full, "remove a set bonus")
	check(not g.wear(0, 1, 13) and not g.wear(0, 1, -1), "reject nonexistent school")
	var prior = g.snapshot()
	g.pickups.append(item(9, 2, 2, 182, 19))
	g.pickups.append(item(9, 2, 2, 109, 11))
	g.pickups.append(item(5, 0, 4, 419, 24))
	var after = g.snapshot()
	check(
		prior.gear != after.gear and prior.gear == g.gear and after.funds == prior.funds + 109,
		"pending drops credited without mutating anything"
	)
	g.settle()
	check(g.snapshot() == after and g.families[0] == 9, "pending items credited once and pin held")
	var copy = Trial.new(5)
	check(
		copy.restore(JSON.parse_string(JSON.stringify(after))) and copy.snapshot() == after,
		"expanded disk roundtrip"
	)
	for bad in [
		{"marks": [1]},
		{"locker": [1]},
		{"families": [13, 0, 0, 0]},
		{"gems": [9, 1, 1, 1]},
		{"gem_levels": [-1, 1, 1, 1]},
		{"seals": []},
		{"dust": -1},
		{"gear": [92, 0, 0, 1]}
	]:
		var broken = after.duplicate(true)
		broken.merge(bad, true)
		check(not copy.restore(broken) and copy.snapshot() == after, "atomic failure " + str(bad.keys()))


func workbench(g):
	g.level = 99
	g.realm = 4
	g.funds = 100000
	check(not g.socket(2, 1) and not g.craft(2, 4, 9), "no free boss gear or empty sockets")
	g.seals[9] = 100
	var before = g.funds
	check(
		g.craft(2, 4, 9) and g.families[2] == 9 and g.rarity[2] == 4,
		"exchange boss trophies for a chosen piece"
	)
	check(g.seals[9] == 100 - g.seal_price(4, 9) and g.funds == before - g.price(4, 9), "exact materials")
	var now = g.snapshot()
	check(not g.craft(2, 4, 9) and g.snapshot() == now, "no redundant debit")
	check(not g.socket(2, 1), "dust required")
	g.dust = 128
	g.hp = int(g.hp * .41)
	var ratio = float(g.hp) / g.max_health()
	var power = g.attack()
	for i in 5:
		var old_dust = g.dust
		var cost = g.gem_cost(2, 1)
		check(
			g.socket(2, 1) and g.dust == old_dust - cost and g.gem_levels[2] == i + 1,
			"gem fusion " + str(i + 1)
		)
	check(g.attack() > power and not g.socket(2, 1), "offensive gem and cap")
	var health = g.max_health()
	check(
		g.socket(2, 2) and g.gem_levels[2] == 5 and g.max_health() > health,
		"re-cut gem without losing level"
	)
	check(float(g.hp) / g.max_health() <= ratio + .0001, "sockets cannot heal by toggling")
	var crit = g.lucky()
	check(g.inscribe(2, 3) and g.lucky() > crit, "retune to critical affix")
	check(not g.inscribe(2, 3) and not g.inscribe(2, 6), "inscription cost only for valid changes")
	check(g.wear(2, 4, 9), "pin chosen affix")
	var mark = g.worn_mark(2)
	g.equip(item(9, 2, 4, g.gear[2] + 1, 1))
	check(g.worn_mark(2) == mark, "better duplicates do not wipe an inscription on pinned item")
	g.equip(item(1, 2, 2, 49, 5))
	check(g.wear(2, 2, 1) and g.gems[2] == 2 and g.gem_levels[2] == 5, "gem follows slot")
	var copy = Trial.new(78)
	check(
		copy.restore(g.snapshot()) and copy.snapshot() == g.snapshot() and copy.attack() == g.attack(),
		"customization persists"
	)


func _initialize():
	var g = Trial.new(81)
	if g.snapshot().get("format") != 3 or not g.has_method("socket"):
		print("FAIL regional sets, sockets and v3 migration not available")
		quit(1)
		return
	migrate(g)
	collect_all(Trial.new(1))
	workbench(Trial.new(3))
	print("TREASURY ", failures.size(), " failures")
	quit(int(not failures.is_empty()))
