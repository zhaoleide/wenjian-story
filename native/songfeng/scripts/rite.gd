extends RefCounted
## Oath fight. It takes place on the Dragon Gate platform, independently
## of the normal and ordeal dungeon books. Two barriers split the fight in
## thirds, even when a single burst exceeds the boss's remaining health.
const Story = preload("res://scripts/story.gd")
const Pressure = preload("res://scripts/pressure.gd")
const LIFE = [116000, 164000, 216000, 284000, 365000, 486000, 660000]
const EXPERIENCE = [3750, 4720, 5980, 7300, 8950, 11200, 14400]
const THRESHOLDS = [.69, .34, .0]
const CELL = "灯锁"
const BOSS = "夺灯人  ·  无名"
const NAMES = ["截江火", "七星落", "万盏归潮"]
var stage = -1
var phase = 0
var remaining = 0
var pulse = .0
var volleys = 0
var first = false
var reward = {}
var time = 0
var school = 9


func base_experience(g, tier: int) -> int:
	return EXPERIENCE[tier] * (2 if g.story.victories[tier] == 0 else 1)


func active() -> bool:
	return stage >= 0


func reset(grade: int, family: int):
	phase = 0
	remaining = 0
	stage = grade
	school = family
	pulse = .0
	volleys = 0
	reward = {}
	first = false
	time = 0


func title() -> String:
	return "归灯  ·  " + Story.RANKS[stage]


func ready(g):
	reset(stage, g.story.prize)
	g.spawn(-1)
	var s = g.boss
	s.keeper = true
	s.maximum = LIFE[stage]
	s.hp = s.maximum
	s.pos = Vector2(.0, -3.2)
	s.home = s.pos
	s.delay = 1.247
	s.rate = 3. + .121 * stage
	s.face = s.pos.direction_to(g.pos)
	s.variant = 0
	g.power = 100.
	pulse = 1.41


func floor_hp(s) -> int:
	return roundi(s.maximum * THRESHOLDS[phase])


func lock(g, s):
	phase += 1
	remaining = 1 + phase
	g.hazards.clear()
	Pressure.stop(s)
	s.veiled = true
	s.broken = .0
	s.guard = 100.
	s.embers = 0
	s.conductive = .0
	s.frost = .0
	pulse = 1.38
	g.events.append({"kind": "sealwave", "at": s.pos, "total": remaining, "phase": phase})
	var center = s.pos.limit_length(10.6)
	var dir = center.direction_to(g.pos).rotated(.419)
	if dir.length_squared() < .01:
		dir = Vector2.DOWN
	for j in remaining:
		var point = center + dir.rotated(TAU * j / remaining) * (4.363 + .283 * phase)
		g.spawn(j)
		var lamp = g.foes.back()
		lamp.vessel = true
		lamp.species = g.WICK
		lamp.pos = point
		lamp.home = point
		lamp.affix = 0
		lamp.guard = .0
		lamp.maximum = roundi(LIFE[stage] * .046)
		lamp.hp = lamp.maximum
		g.events.back().species = g.WICK
	g.selected = g.nearest()
	g.pursuing = false
	g.cooldowns[10] = .0
	g.cooldowns[12] = .0


func release(g, s):
	g.events.append({"kind": "retire", "id": s.id, "at": s.pos})
	remaining -= 1
	if g.selected == s:
		g.selected = g.nearest()
	if remaining > 0:
		return
	var b = g.boss
	b.veiled = false
	b.guard = .0
	b.broken = Pressure.OPEN
	b.delay = .62
	g.hazards.clear()
	g.hp = mini(g.max_health(), g.hp + roundi(g.max_health() * .14))
	g.power = 100.
	g.cooldowns[13] = .0
	g.selected = b
	Pressure.effect(g, b, "sunder")
	g.events.append({"kind": "relight", "at": b.pos, "phase": phase})
	pulse = 1.46


func volley(g, b):
	var p = g.pos
	var dir = b.pos.direction_to(p)
	if dir.length_squared() < .01:
		dir = Vector2.DOWN
	var across = dir.orthogonal()
	var wind = 1.127 - .046 * stage
	if b.veiled:
		# Pulses still threaten the player while the keeper is invulnerable.
		g.hazard(p, 2.248, wind + .2)
		if stage >= 3:
			for sign0 in [-1, 1]:
				g.hazard(p + sign0 * across * 3.67, 1.693, wind + .58)
		return
	volleys += 1
	g.events.append({"kind": "edict", "at": b.pos, "phase": phase})
	match phase:
		0:
			# Parallel waves moving across the stage.
			for i in range(-3, 4):
				g.hazard(p + i * across * 3.151, 1.88, wind + absf(i) * .172)
		1:
			# A hollow rosette, then the centre.
			for i in 6:
				g.hazard(p + dir.rotated(TAU * i / 6.) * 3.913, 1.843, wind + .087 * i)
			g.hazard(p, 1.976, wind + .697)
		2:
			# Two converging arms leave diagonal escape routes.
			for j in [-1, 1]:
				for i in range(1, 5):
					g.hazard(p + across * 3.08 * i * j, 1.73, wind + .148 * (4 - i))
					if i < 3:
						g.hazard(p + dir * 3.043 * i * j, 1.634, wind + .239 * i)
			g.hazard(p, 2.04, wind + .696)


func tick(g, dt: float):
	if not active() or not g.boss or g.boss.hp <= 0 or g.revive > .0:
		return
	var b = g.boss
	if not b.veiled and phase < 2 and b.hp <= floor_hp(b):
		lock(g, b)
		return
	if b.broken > .0 or b.frost > .0:
		return
	pulse -= dt
	if pulse <= .0:
		volley(g, b)
		pulse = (3.88 if b.veiled else 5.57) - stage * .217 - phase * .36


func award(g, s):
	var count = g.story.victories[stage]
	first = count == 0
	var grade = 4 if first or count % 3 == 2 or g.random.randf() < .177 + .081 * stage else 3
	var part = g.random.randi_range(0, 3)
	if g.journal.wish >= 0 and g.journal.wish / 4 == school:
		part = g.journal.wish % 4
	var score = 334 + stage * 22 + g.random.randi_range(0, 18) + grade * 4
	reward = {
		"kind": "drop",
		"id": s.id,
		"rank": grade,
		"family": school,
		"slot": part,
		"rating": mini(500, score),
		"mark": grade * 5 + g.random.randi_range(1, 5),
		"at": s.pos,
		"after": .78,
		"trophy": true
	}
	g.pickups.append(reward.duplicate())
	g.events.append(reward.duplicate())
	var silk = 6 + stage if first else 1 + stage / 3
	g.wild.silk = mini(999999999, g.wild.silk + silk)
	var amount = 3 + stage
	g.dust += amount
	g.seals[school] += amount
	g.events.append({"kind": "resource", "family": school, "seals": amount, "dust": amount, "silk": silk})
