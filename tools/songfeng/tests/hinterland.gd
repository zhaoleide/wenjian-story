extends SceneTree
## Every playable district has its own boss, a local drop source, a valid port
## and repeat encounters. All combat here uses the real sixty-hertz simulation.
const Trial = preload("res://scripts/trial.gd")
const Atlas = preload("res://scripts/atlas.gd")
var failures = []
const CAMPAIGN = [0, 1, 5, 2, 10, 3, 6, 11, 7, 12, 8, 13, 9, 14]


func check(ok, why):
	if not ok and why not in failures:
		failures.append(why)
		print("FAIL ", why)


func routes(a):
	var g = Trial.new(94)
	var names = {}
	var fields = 0
	var dungeons = 0
	check(a.ORIGINS.size() == 15 and a.ROUTES.size() == 19, "fifteen locations and four task routes")
	for i in a.ROUTES.size():
		var k = a.DISTRICTS[i]
		var p = a.destination(i)
		check(a.seek(a.xz(p)) == k and a.suitable(k, a.STOPS[i]), "safe landing " + a.ROUTES[i])
		check(a.open(i, g) == a.can_enter(k, g), "map matches pilot gate")
		check(a.port(k) == i or i in [5, 6, 7, 8], "stable port " + str(i))
	for k in CAMPAIGN:
		if a.dungeon(k):
			dungeons += 1
		else:
			fields += 1
		for n in a.OPPONENTS[k]:
			check(not names.has(n), "distinct opponent " + n)
			names[n] = true
		check(a.OPPONENTS[k].size() == 5, "full roster " + str(k))
		if k >= 5:
			g.level = a.REQUIRED[k] - 1
			g.realm = 4
			check(not g.start(true, k), "low level refused " + str(k))
			g.level = 99
			g.realm = a.RANK[k] - 1
			check(not g.start(true, k), "realm gate " + str(k))
	check(
		dungeons == 6 and fields == 8 and names.size() == 70,
		"six trials, eight hunting grounds, seventy spirits"
	)
	g.level = 99
	g.realm = 4
	check(not g.start(true, 14), "last tribulation needs all previous seals")
	check(not g.set_ordeal(true), "no postgame before clear")
	check(not g.start(true, -1) and not g.start(true, a.LEVEL.size()), "invalid zone")


func journey(a):
	var g = Trial.new(2185)
	g.level = 91
	g.realm = 4
	for i in 4:
		g.equip({"id": 0, "slot": i, "rank": 3, "family": 3, "rating": 281})
	var seen = {}
	for z in CAMPAIGN:
		if not g.start(true, z):
			check(false, "missing entry " + str(z))
			return
		var family = a.LOOT[z]
		seen[family] = true
		var before = g.seals[family]
		var elite = false
		var loot = false
		var last_kill = .0
		var worst = .0
		var previous = g.kills
		var home = g.stage
		var boss_prizes = 0
		var seen_at = {}
		for i in 1800:
			g.advance(.1)
			for e in g.events:
				if e.kind == "spawn":
					seen_at[e.species] = true
					if e.species == 3:
						elite = true
				if e.kind == "drop":
					loot = true
					check(e.family == family, "regional loot " + str(z))
					if e.get("trophy", false):
						boss_prizes += 1
						check(e.rank >= 2 and e.mark > 0, "boss item " + str(z))
			g.events.clear()
			if g.kills > previous:
				previous = g.kills
				last_kill = g.clock
			worst = maxf(worst, g.clock - last_kill)
			if g.journal.wins[z] >= 2 and elite:
				break
		g.settle()
		check(g.journal.wins[z] >= 2 and boss_prizes >= 2, "boss and re-entry " + str(z))
		check(
			g.seals[family] >= before + 2 and elite and loot, "elite, loot and exchange materials " + str(z)
		)
		check(worst < 45. and g.auto_hunt, "continuous hunt " + str(z))
		check(g.stage == home or z == 0, "tower isolated")
		check(
			g.journal.records[z] > 0 if a.dungeon(z) else g.journal.records[z] == 0,
			"individual best " + str(z)
		)
		check(
			g.journal.encounters[z * 5 + 2] >= 2 and g.journal.encounters[z * 5 + 3] > 0,
			"bestiary " + str(z)
		)
		print(
			a.name_of(z),
			" ",
			int(g.clock),
			"s ",
			g.sessions,
			" foes • ",
			seen_at.keys(),
			" • downs ",
			g.downs
		)
	check(seen.size() == 10 and g.journal.cleared(), "complete mortal chapter")
	var s = g.snapshot()
	var h = Trial.new(821)
	check(
		h.restore(JSON.parse_string(JSON.stringify(s))) and h.snapshot() == s and h.journal.cleared(),
		"persistent ending"
	)
	var bad = s.duplicate(true)
	bad.journal.wins[1] = -1
	check(not h.restore(bad) and h.snapshot() == s, "reject corrupt bestiary atomically")
	check(
		h.set_ordeal(true) and h.start(true, 10) and h.tier() > 90, "can revisit the fox grotto on calamity"
	)
	for zone in a.DUNGEONS:
		check(h.start(true, zone), "unlocked ordeal")
		for roll in 15:
			check(h.Spoils.grade(h, 2) == 4, "legendary guaranteed on first ordeal " + str(zone))
	check(h.start(true, 10), "return to test arena")
	var prior = h.journal.wins[10]
	var record = h.journal.records[10]
	h.time_left = .015
	h.advance(.1)
	check(
		h.result == -1 and h.journal.wins[10] == prior and h.journal.records[10] == record,
		"failure grants nothing"
	)
	h.advance(5.1)
	check(h.result == 0 and h.attempt == 2, "automatic re-entry after timeout")
	for i in 1200:
		h.advance(.1)
		h.events.clear()
		if h.result == 1:
			break
	check(h.journal.ordeals[10] > 0 and h.journal.records[10] == record, "separate ordeal records")


func sightings(a):
	var g = Trial.new(386)
	g.level = 51
	g.realm = 4
	g.start(true, 7)
	var rare = false
	var rare_drop = false
	var rare_id = -1
	var species = {}
	for i in 3300:
		g.advance(.1)
		for ev in g.events:
			if ev.kind == "spawn":
				species[ev.species] = true
				if ev.species == 4:
					rare_id = ev.id
					rare = true
			if ev.kind == "drop" and ev.id == rare_id:
				rare_drop = ev.rank >= 2 and ev.family == a.LOOT[7]
		g.events.clear()
		if rare_drop and species.size() == 5:
			break
	check(rare and rare_drop and species.size() == 5, "rare has a real spawn and upgraded loot")
	check(g.journal.encounters[7 * 5 + 4] >= 1 and g.dust > 0, "rare grants gem material")
	g.start(true, 4)
	g.journal.encounters.fill(1)
	if g.journal.has_method("discovered"):
		check(g.journal.discovered() == 70, "town has no spirits in the bestiary")
		g.journal.encounters[72] = 0
		check(g.journal.discovered() == 69, "absent species excluded from count")
	else:
		check(false, "bestiary counts only discoverable spirits")
	check(not g.auto_hunt and not g.foes.size(), "town still safe")


func _initialize():
	if Atlas.ORIGINS.size() < 15 or not Trial.new().snapshot().has("journal"):
		print("FAIL missing human realm and encounter chronicle")
		quit(1)
		return
	routes(Atlas)
	journey(Atlas)
	sightings(Atlas)
	print("HINTERLAND ", failures.size(), " failures")
	quit(int(not failures.is_empty()))
