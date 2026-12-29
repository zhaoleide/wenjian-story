extends SceneTree
## Simulates a player levelling from scratch and following the recommended
## route, without spawning equipment or presetting progress. --long reaches the end.
const Trial = preload("res://scripts/trial.gd")
const Atlas = preload("res://scripts/atlas.gd")
var failures = []


func check(valid, description):
	if not valid and description not in failures:
		failures.append(description)
		print("FAIL ", description)


func _initialize():
	var args = OS.get_cmdline_user_args()
	var seed0 = 1445
	for token in args:
		if token.begins_with("--seed="):
			seed0 = token.substr(7).to_int()
	var g = Trial.new(seed0)
	var complete = args.has("--complete")
	var extended = args.has("--long") or complete
	var duration = 6 * 3600 if extended else 630
	var last_kill = 0
	var previous = 0
	var level_time = 0
	var level = 1
	var route = -1
	var zones = {}
	for second in duration:
		if g.ready():
			check(g.promote(), "promotion succeeds")
		var next = Atlas.next_stop(g)
		if (
			route != next
			and (route < 0 or g.result != 0 or not g.dungeon() or g.zone == Atlas.SUMMIT and g.realm >= 4)
		):
			route = next
			var z = Atlas.DISTRICTS[route]
			zones[z] = true
			check(Atlas.open(route, g), "suggestions respect all gates")
			check(g.start(true, z, Atlas.STOPS[route]), "arrival")
			print(
				(
					"[%d:%02d] %s • level %d • realm %d • gear "
					% [second / 60, second % 60, Atlas.ROUTES[route], g.level, g.realm]
				),
				g.gear
			)
		g.advance(1.)
		g.events.clear()
		if previous != g.kills:
			last_kill = second
			previous = g.kills
		check(second - last_kill < 60, "one minute without a kill")
		if level != g.level:
			level = g.level
			level_time = second
		if second == 180:
			check(g.level >= 10 and g.level < 25, "early pace leaves room for the first two relic hunts")
		if second == 600:
			check(
				g.realm >= 3 and g.level >= 24 and g.level <= 43, "later areas not exhausted in ten minutes"
			)
		if g.level < 78 and second - level_time > 1720:
			check(false, "level stuck at " + str(g.level))
			break
		if second - last_kill > 65 or g.journal.cleared():
			break
	print(
		"Adventure ",
		g.kills,
		" kills • level ",
		g.level,
		" • seals ",
		g.journal.total(false),
		" / 14 • districts ",
		zones.size(),
		" • seconds ",
		last_kill
	)
	check(zones.has(5) and zones.has(10) and g.realm >= 3, "early detours and ascension")
	if extended:
		check(g.journal.cleared() and zones.size() == 15, "all stamps from a fresh save")
		check(last_kill > 2700, "long term idle adventure")
	if complete and g.journal.cleared():
		# Run the finale on a copy of the natural level 78 save, so
		# the intended gear floor is independent of its guaranteed prize.
		var first = Trial.new(seed0)
		check(first.restore(g.snapshot()), "finale inherits actual playthrough")
		check(first.start(true, 14, Vector2.INF, false, 0), "open gate")
		var locks = 0
		for tick in 1200:
			first.advance(.1)
			for event in first.events:
				if event.kind == "sealwave":
					locks += 1
			first.events.clear()
			if first.result:
				break
		print(
			"Gatekeeper ",
			first.result,
			" • level ",
			first.level,
			" • gear ",
			first.gear,
			" • ",
			locks,
			" seals, ",
			first.downs,
			" downs, ",
			first.rite.time * .1,
			"s"
		)
		check(
			first.result == 1 and first.story.highest() == 1 and locks == 2, "fresh save beats gatekeeper"
		)
		finish(g, last_kill)
	print("JOURNEY ", failures.size(), " failures")
	quit(int(not failures.is_empty()))


# Retain every actual drop and let the two maps of records evolve independently.
# This includes an exit/re-entry at the transition to verify the on-disk fields.
func finish(g, elapsed):
	while g.level < 85 and elapsed < 5 * 3600:
		g.advance(1.)
		g.events.clear()
		elapsed += 1
	check(g.level >= 85, "level 85 reachable after Dragon Gate")
	g.settle()
	var save = g.snapshot()
	var resumed = Trial.new(812)
	check(resumed.restore(JSON.parse_string(JSON.stringify(save))) and resumed.snapshot() == save, "resume")
	if not resumed.set_ordeal(true):
		check(false, "ordeal entry")
		return
	g = resumed
	print("Ordeal at ", elapsed, "s • level ", g.level, " • gear ", g.gear, " • collected ", g.pieces())
	var before = g.journal.wins.duplicate()
	for z in Atlas.CAMPAIGN:
		var route = Atlas.next_stop(g)
		check(Atlas.DISTRICTS[route] == z, "guide to missing ordeal stamp " + str(z))
		check(g.start(true, z), "enter " + str(z))
		var elapsed0 = 0
		var marks = 0
		var drops = 0
		var damage = 0
		while elapsed0 < 360 and not g.journal.ordeals[z]:
			g.advance(1.)
			for e in g.events:
				if e.kind == "drop":
					drops += 1
				if e.kind == "resource":
					marks += e.seals
				if e.kind == "wound":
					damage += e.value
			g.events.clear()
			elapsed0 += 1
		g.settle()
		elapsed += elapsed0
		check(g.journal.ordeals[z] and drops and marks >= 2, "real ordeal win " + str(z))
		check(g.journal.wins == before, "ordinary history unaffected")
		print(
			Atlas.name_of(z),
			" • ",
			elapsed0,
			"s • ",
			g.downs,
			" downs • ",
			g.sessions,
			" kills • ",
			damage,
			" injuries • ",
			drops,
			" drops"
		)
		if not g.journal.ordeals[z]:
			break
	check(g.journal.total(true) == 14, "all calamity stamps")
	print(
		"End: ",
		elapsed,
		"s level ",
		g.level,
		" • ",
		g.pieces(),
		" pieces • ",
		g.journal.total(true),
		" / 14"
	)
