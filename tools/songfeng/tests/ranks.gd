extends SceneTree
const Trial = preload("res://scripts/trial.gd")
var failures = []


func check(ok: bool, message: String):
	if not ok and message not in failures:
		print("FAIL ", message)
		failures.append(message)


func check_cap():
	var g = Trial.new(711)
	g.level = 98
	g.xp = g.next_level() - 3
	g.start(false)
	for award in [3, 0]:
		g.events.clear()
		var cash = g.funds
		g.fell(g.foes[0])
		var kills = g.events.filter(func(e): return e.kind == "kill")
		check(kills.size() == 1 and kills[0].gain == award, "credit actual XP at cap")
		check(kills[0].get("jade", -1) == g.funds - cash, "show actual jade at cap")
		check(g.level == 99 and g.xp == 0, "XP stays empty at cap")
	var snapshot = g.snapshot()
	snapshot.xp = 10
	check(g.restore(snapshot) and g.xp == 0, "remove old max-level XP on load")


func _initialize():
	check_cap()
	var g = Trial.new(12)
	if not g.has_method("wear"):
		print("FAIL no wardrobe")
		quit(1)
		return
	var old = {
		"format": 1,
		"gear": [17, 27, 34, 22],
		"rarity": [0, 1, 2, 3],
		"level": 9,
		"xp": 26,
		"funds": 2400,
		"stage": 4,
		"best": 3,
		"kills": 31
	}
	check(g.restore(old), "old save migration")
	check(
		g.realm == 0 and g.gear == old.gear and g.level == 9 and g.funds == 2400,
		"retain rank, ratings and funds"
	)
	check(g.pieces() == 4 and g.best == 3 and g.ready(), "best qualifies without deleting old floor")
	var no = Trial.new(2)
	check(not no.promote(), "no prior task")
	check(g.promote() and g.realm == 1 and not g.promote(), "single breakthrough per quest")
	if not g.has_method("wear_robe"):
		check(false, "missing realm appearance")
		quit(1)
		return
	var old_wardrobe = g.snapshot()
	old_wardrobe.erase("robe")
	check(g.restore(old_wardrobe) and g.robe() == 1, "old snapshot defaults to achieved robe")
	var before = [g.attack(), g.hp, g.max_health(), g.defense(), g.lucky(), g.funds]
	check(not g.wear_robe(-1) and not g.wear_robe(2), "no unearned robes")
	check(g.wear_robe(0) and g.robe() == 0 and g.realm == 1 and g.unlocked(5), "old robe keeps unlocks")
	check(before == [g.attack(), g.hp, g.max_health(), g.defense(), g.lucky(), g.funds], "cosmetic only")
	var bad_robe = g.snapshot()
	bad_robe.robe = 3
	check(not g.restore(bad_robe) and g.robe() == 0, "do not equip unearned robe from profile")
	var saved = g.snapshot()
	var again = Trial.new(2)
	check(again.restore(saved) and again.snapshot() == saved, "initial round-trip")
	for i in 4:
		for j in 5:
			g.equip({"slot": i, "rank": j, "rating": 46 + j, "id": i * 5 + j})
	check(g.pieces() == 20 and g.rarity == [4, 4, 4, 4] and g.attuned() == 4, "twenty look collection")
	check(g.wear(0, 1) and g.gear[0] == 47 and g.pins[0], "wear lower score and pin")
	g.equip({"slot": 0, "rank": 3, "rating": 60, "id": 153})
	check(g.gear[0] == 47, "pin survives higher drop")
	check(g.wear(0, -1) and g.gear[0] == 60 and not g.pins[0], "restore auto best")
	var cash = g.funds
	g.equip({"slot": 0, "rank": 3, "rating": 59, "id": 154})
	check(g.funds == cash + 59 and g.gear[0] == 60, "only duplicates convert")
	g.refine(0)
	check(g.wear(0, 1) and g.gear[0] == 48 and g.temper[0] == 1, "refinement follows slot")
	var snapshot = g.snapshot()
	var h = Trial.new(63)
	check(h.restore(snapshot) and h.snapshot() == snapshot and h.pins[0], "wardrobe persisted")
	var wrong = g.snapshot()
	wrong.locker = [9]
	check(not h.restore(wrong) and h.snapshot() == snapshot, "reject truncated storage atomically")
	check(not g.wear(0, 5) and not g.wear(-1, -1), "invalid selection")
	check(not g.promote(), "second rank gated")
	g.level = 99
	for k in [1, 2, 3]:
		check(not g.ready(), "level alone is insufficient")
		for n in 16:
			g.quest_hit(k, false)
		check(not g.ready(), "boss required")
		g.quest_hit(k, true)
		if k < 3:
			check(not g.ready(), "requires exploration")
			g.relics |= 1 if k == 1 else 6
		check(g.ready() and g.promote(), "encounter and confirmation")
		check(g.robe() == g.realm, "promotion switches to earned robe")
	check(g.realm == 4 and not g.promote(), "realm cap")
	var roundtrip = Trial.new()
	check(roundtrip.restore(g.snapshot()) and roundtrip.snapshot() == g.snapshot(), "last realm persisted")
	print("RANKS ", failures.size(), " failures")
	quit(int(not failures.is_empty()))
