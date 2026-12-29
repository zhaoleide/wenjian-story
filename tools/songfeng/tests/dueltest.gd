extends SceneTree

const Trial = preload("res://scripts/trial.gd")
var mistakes = []


func verify(yes: bool, reason: String):
	if not yes:
		if reason not in mistakes:
			print("FAIL ", reason)
			mistakes.append(reason)


func _initialize():
	var g = Trial.new(118)
	g.start(false)
	verify(g.foes.size() >= 4, "Monsters ready on arrival")
	var home = g.pos
	for i in range(450):
		g.advance(1. / 60)
	verify(g.pos == home and g.hp == g.max_health() and g.kills == 0, "No idle attack before moving")
	for i in range(120):
		g.advance(1. / 60, Vector2.RIGHT)
	verify(g.pos.x > 9 and g.pos.length() <= g.LIMIT + .001, "Manual movement and boundaries")
	g.start(false)
	var closest = g.nearest()
	closest.pos = g.pos + Vector2(0., -1.85)
	var initial = closest.hp
	g.press(0)
	g.advance(.075)
	verify(closest.hp == initial, "Hit frame follows preparation")
	g.advance(.16)
	verify(closest.hp < initial and g.chain == 1, "Basic attack")
	g.advance(.26)
	g.press(1)
	g.advance(.05)
	verify(g.cooldowns[1] > 1 and g.clip == "Thrust", "Skill cooldown and animation")
	g.press(4, Vector2.RIGHT)
	var start = g.pos
	g.advance(.126)
	verify(g.immune > 0. and (g.pos - start).x > 1.21, "Dodge can interrupt attacks")
	var before = g.hp
	g.hurt(100)
	verify(before == g.hp, "Dodge invulnerability")
	g.advance(.54)
	g.hurt(100)
	verify(g.hp < before - 85, "Incoming damage after recovery")
	g.hurt(999999)
	verify(g.revive > 0, "Down and revive")
	g.advance(3.)
	verify(g.hp > 0 and not g.revive > 0, "Recovered")
	for seed0 in [17, 40, 131, 807]:
		g = Trial.new(seed0)
		g.start(true)
		var used = {}
		var spawn_count = 0
		var loot_count = 0
		var level_seen = false
		var boss_seen = false
		var total_time = 180.
		var step = 1. / (60 if seed0 == 17 else 24)
		for i in range(int(total_time / step)):
			g.advance(step)
			verify(g.pos.length() <= g.LIMIT + .001, "Auto movement and boundaries")
			verify(g.hp <= g.max_health() and g.hp >= 0., "HP range")
			for event in g.events:
				match event.kind:
					"cast":
						used[event.slot] = true
					"drop":
						loot_count += 1
					"spawn":
						spawn_count += 1
					"level":
						level_seen = true
					"break":
						boss_seen = true
			g.events.clear()
		print(
			"3 min ",
			seed0,
			" kills ",
			g.kills,
			" floors ",
			g.stage,
			" level ",
			g.level,
			" loot ",
			loot_count,
			" downs ",
			g.downs,
			" skills ",
			used.keys()
		)
		verify(g.kills >= 28 and g.stage >= 3 and g.level >= 4, "Auto hunt progresses")
		verify(
			spawn_count > 16 and loot_count > 5 and level_seen and boss_seen,
			"Continuous spawns, loot, levels and bosses"
		)
		verify(used.size() >= 4 and used.has(3), "Active abilities used")
		verify(g.gear.min() > 0 and g.downs <= 2, "Equip all slots and survive")
		var old = g.gear[0]
		var cash = g.funds
		var cost = g.forge_cost(0)
		verify(
			g.refine(0) and g.gear[0] == old + 1 and g.funds == cash - cost,
			"Refine exchanges jade for one rating"
		)
		g.funds = 0
		verify(not g.refine(0) and g.gear[0] == old + 1, "No refinement on credit")
		var stash = g.snapshot()
		var other = Trial.new(11)
		other.restore(stash)
		verify(other.snapshot() == stash, "Local progress round-trip")
		g.advance(.08, Vector2.LEFT)
		verify(not g.auto_hunt, "Manual direction ends auto hunt")
	print("CHECKS ", mistakes.size(), " failures")
	quit(0 if mistakes.is_empty() else 1)
