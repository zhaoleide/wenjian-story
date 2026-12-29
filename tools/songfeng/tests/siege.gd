extends SceneTree
## The three leaders aim at a snapshot, not a homing collider.
const Trial = preload("res://scripts/trial.gd")
var failures = []


func check(ok, label):
	if not ok and label not in failures:
		failures.append(label)
		print("FAIL ", label)


func arena(k, injured = false):
	var g = Trial.new(111)
	g.level = 24
	g.realm = 3
	g.start(false, k, Vector2(0., 2.))
	g.foes.clear()
	g.spawn(-1)
	g.boss.pos = Vector2(0., -4.)
	g.boss.delay = .0
	g.boss.age = 2.
	g.immune = .0
	if injured:
		g.boss.hp = g.boss.maximum / 2
	g.advance(.04)
	return g


func patterns():
	for zone in [1, 2, 3]:
		var g = arena(zone)
		check(g.hazards.size() == 3, "opening marks")
		var marks = []
		for h in g.hazards:
			check(h.id < 0 and h.warning > .803 and h.radius > 1., "enough warning")
			marks.append(h.aim)
		g.advance(.68)
		check(g.hp == g.max_health(), "no early damage")
		var left = g.hazards[0].warning
		g.boss.frost = .6
		g.advance(.311)
		check(is_equal_approx(g.hazards[0].warning, left), "frozen attacks stay frozen")
		g.advance(1.321)
		check(g.hp < g.max_health() and g.hazards.is_empty(), "standing in a mark hurts")
		for e in g.events:
			if e.kind == "rupture":
				check(e.at in marks and e.zone == zone, "damage at the marked spots")
				marks.erase(e.at)
		check(marks.is_empty(), "each eruption delivered once")
		g = arena(zone, true)
		if zone == 3:
			check(g.hazards.size() == 5, "warden closes the cross")
		g.advance(.71, Vector2(-1., -1.).normalized())
		g.advance(.951)
		check(g.hp == g.max_health() and g.hazards.is_empty(), "step out of danger")
		g = arena(zone, true)
		g.hit(g.boss, 5000., 0)
		check(g.hazards.is_empty(), "slain spirit cancels its attacks")
		g = arena(zone, true)
		g.hurt(100000)
		check(g.hazards.is_empty() and g.hp == 0, "down clears projectiles")
		g.advance(1.874)
		check(g.hp == g.max_health() and g.pos == g.Atlas.STOPS[g.zone], "respawn in the right district")
		g = arena(zone, true)
		var direct = .0
		for h in g.hazards:
			if h.aim.is_equal_approx(g.pos):
				direct = h.warning
		check(direct > .65, "centre of the cast targets the player")
		g.advance(direct - .201)
		g.cooldowns.fill(2.)
		g.cooldowns[4] = .0
		g.set_auto(true)
		g.advance(.03)
		check(g.mode == 4, "dodge before contact in zone " + str(zone))
		g.advance(.268)
		for h in g.hazards:
			check(h.aim.distance_to(g.pos) > h.radius, "automatic path avoids second wave")


func endurance():
	for k in [1, 2, 3]:
		for seed0 in [185, 309, 777]:
			var g = Trial.new(seed0)
			g.level = 24
			g.realm = 3
			g.start(true, k)
			var count = 0
			var gap = 0
			var worst = 0
			var strikes = 0
			for i in 3000:
				g.advance(.1)
				if g.kills > count:
					gap = 0
					count = g.kills
				gap += 1
				worst = maxi(gap, worst)
				check(
					(
						g.foes.size() <= (15 if k != 3 else 10)
						and g.hazards.size() <= 5
						and g.pickups.size() <= 15
					),
					"bounded battle"
				)
				for e in g.events:
					if e.kind == "rupture":
						strikes += 1
				g.events.clear()
			print(
				k,
				" / ",
				seed0,
				" kills ",
				count,
				" downs ",
				g.downs,
				" max idle ",
				worst * .1,
				" hits ",
				strikes
			)
			check(count > 60 and worst < 450, "no stuck auto hunt")
			check(g.wave >= 4 or g.dungeon_wins >= 3, "boss loop")


func _initialize():
	patterns()
	endurance()
	print("SIEGE ", failures.size(), " failures")
	quit(1 if failures.size() else 0)
