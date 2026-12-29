extends "res://scripts/progress.gd"
## Songfeng Terrace combat runs independently of rendering, save I/O and input events.
## Coordinates are metres on the X/Z plane. Every action uses simulation time.

const Atlas = preload("res://scripts/atlas.gd")
const LIMIT = Atlas.LIMITS[0]
const DURATION = 90.
const FOX = 0
const WICK = 1
const QUEEN = 2
const NAMES = ["赤尾狐", "青灯灵", "霜华 · 五尾灵君"]
const SKILLS = ["流云", "穿林", "回雪", "剑落天门", "踏风", "莲华护体", "丹凤燎原", "霜月凝", "万剑归宗"]
const ICONS = [0, 1, 4, 5, 6, 8, 3, 10, 15]
const SKILL_TEXT = [
	"三段剑斩，收势时横扫身后",
	"五剑齐发，贯穿前方十米扇面",
	"冰莲绽开，反向横扫周围两次",
	"消耗全部剑意，三次落剑镇压目标",
	"向移动方向闪避，可中断出招",
	"回复一成气血，护体三秒并击退近敌",
	"双翼连斩，灼烧前方九米内的妖灵",
	"凝结寒月，冻结目标周围的妖灵",
	"剑阵合围三次，重创残血目标"
]
const DELAY = [.0, 2.95, 6.35, 12.6, 1.62, 16., 8.4, 11.3, 19.8]
const INVOCATIONS = ["霜华奔袭", "千枝破土", "赤羽焚波", "归墟断剑"]
const BEGIN = Vector2(0., 4.68)
const HOMES = [
	Vector2(-2.16, -1.51),
	Vector2(3.114, -2.75),
	Vector2(.48, -7.53),
	Vector2(7.772, .71),
	Vector2(-7.14, -1.146),
	Vector2(-4.49, -6.51)
]
const COMBO = ["Cut", "Return", "Cleave"]
const ACTS = ["Cut", "Thrust", "Sweep", "Raise", "Dodge", "Ward", "Thrust", "Sweep", "Raise"]
const DURATIONS = [.38, .491, .606, .966, .274, .568, .714, .63, 1.056]
const MIDPOINT = [.424, .365, .377, .525, .0, .347, .448, .466, .41]


class Spirit:
	var id: int
	var slot: int
	var species: int
	var district = 0
	var hp: int
	var maximum: int
	var pos: Vector2
	var home: Vector2
	var face = Vector2.DOWN
	var aim: Vector2
	var rate: float
	var age: float
	var delay: float
	var warning = 0.
	var duration = 0.
	var radius = 0.
	var lunge = 0.
	var variant = 0
	var dazed = 0.
	var frost = .0
	var burn = .0
	var embers = 0
	var hurt = 0.
	var active = false
	var moving = false
	var feint = false

	func size() -> float:
		if species == 1:
			return .914
		if species == 2:
			return [1.91, 1.73, 1.54, 1.61][district]
		return .781 if district == 2 else .842

	func chest_height() -> float:
		return 1.221 if species == 1 else [.936, 1.094, 1.226, 1.365][district] * size()

	func body() -> float:
		return 1.052 if species == 2 else (.546 if species == 0 else .474)


var random = RandomNumberGenerator.new()
var foes: Array[Spirit] = []
var returns: Array[Dictionary] = []
var cooldowns = [0., 0., 0., 0., 0., 0., 0., 0., 0.]
var shield = 0
var protected_for = .0
var pos = BEGIN
var face = Vector2.UP
var glide = Vector2.ZERO
var aim = Vector2.ZERO
var mode = -1
var clip = "Idle"
var span = 0.
var elapsed = 0.
var struck = false
var second = false
var third = false
var running = false
var immune = 0.
var revive = 0.
var pending = -1
var grace = 0.
var chain = 0
var chain_time = 0.
var marks = 0
var idle_time = 0.
var serial = 0
var clock = 0.
var power = 66.
var auto_hunt = false
var selected: Spirit
var pursuing = false
var boss: Spirit
var next_gate = 0.
var boss_ready = false
var count = 0
var wave = 1
var sessions = 0
var downs = 0
var heal_time = 0.
var dodge_vector = Vector2.ZERO
var force = Vector2.ZERO
var engaged = false
var zone = 0
var time_left = .0
var result = 0
var again = .0
var attempt = 0


# Negative ids let the ground warnings share the same rendering path as a melee warning.
# A cast is a snapshot of the target's position. Walking out of the circles always works.
class Hazard:
	var id: int
	var aim: Vector2
	var warning: float
	var duration: float
	var radius: float


var hazards: Array[Hazard] = []
var pulse_serial = -1
var field_tier = 1


func _init(seed_value = 0):
	if seed_value == 0:
		random.randomize()
	else:
		random.seed = seed_value
	hp = max_health()


func tier() -> int:
	return stage if zone == 0 else field_tier


func title(kind: int) -> String:
	return Atlas.OPPONENTS[zone][kind]


func threshold() -> int:
	if zone in [1, 2, 3]:
		return [0, 8, 10, 9][zone]
	return mini(10, 6 + floori(float(stage - 1) / 2.))


func start(automatic: bool, site = 0, arrival = Vector2.INF):
	if not Atlas.open(site, self) or site >= Atlas.ORIGINS.size():
		return false
	settle()
	zone = site
	realm_mask |= 1 << zone
	time_left = DURATION if zone == 3 else .0
	result = 0
	attempt = 1
	again = .0
	hazards.clear()
	field_tier = encounter_level()
	foes.clear()
	events.clear()
	returns.clear()
	pos = Atlas.bound(zone, Atlas.STOPS[zone] if arrival == Vector2.INF else arrival)
	face = Vector2.UP
	force = Vector2.ZERO
	glide = Vector2.ZERO
	selected = null
	boss = null
	pursuing = false
	boss_ready = false
	engaged = false
	next_gate = 0.
	clock = 0.
	hp = max_health()
	power = 66.
	immune = .65
	revive = 0.
	pending = -1
	mode = -1
	clip = "Idle"
	running = false
	chain = 0
	chain_time = 0.
	cooldowns.fill(0.)
	protected_for = .0
	shield = 0
	auto_hunt = automatic and zone != 4
	count = 0
	wave = 1
	marks = 0
	sessions = 0
	downs = 0
	idle_time = 0.
	heal_time = .0
	if zone == 4:
		find_marks()
		return true
	if zone == 2:
		find_marks()
	for i in 4:
		spawn(i)
	if zone != 3:
		for i in range(4, 9 if zone in [1, 2] else 6):
			returns.append({"slot": i, "after": 1.1 + (i - 4) * 1.46})
	return true


func encounter_level() -> int:
	if zone == 0:
		return stage
	if zone == 4:
		return 1
	var base = [1, 3, 7, 16][zone]
	return maxi(base, mini(186, roundi(level * .56) + zone + int(best * .28)))


func find_marks():
	if zone == 4 and pos.length() <= 4.:
		discover(0)
	elif zone == 2:
		for i in [1, 2]:
			if pos.distance_squared_to(Atlas.LANDMARKS[i]) <= 6.25:
				discover(i)


func retry():
	if result == 0 or zone != 3:
		return
	attempt += 1
	wave += 1
	time_left = DURATION
	again = .0
	count = 0
	result = 0
	field_tier = encounter_level()
	pos = Atlas.STOPS[3]
	face = Vector2.UP
	hp = max_health()
	power = 66.
	revive = .0
	immune = 1.
	force = Vector2.ZERO
	cooldowns.fill(.0)
	for i in 4:
		spawn(i)
	events.append({"kind": "round", "stage": stage})


func conclude(won: bool):
	if result != 0:
		return
	result = 1 if won else -1
	var elapsed0 = clampi(ceili((DURATION - time_left) * 10.), 1, 900)
	if won:
		dungeon_wins += 1
		funds += 136
		if record == 0 or elapsed0 < record:
			record = elapsed0
	again = 5.
	boss = null
	boss_ready = false
	selected = null
	pursuing = false
	mode = -1
	clip = "Idle"
	shield = 0
	protected_for = .0
	pending = -1
	revive = .0
	running = false
	engaged = false
	for s in foes:
		if s.hp > 0:
			events.append({"kind": "retire", "id": s.id, "at": s.pos})
	foes.clear()
	returns.clear()
	hazards.clear()
	settle()
	events.append({"kind": "verdict", "won": won, "used": elapsed0})


func border(p: Vector2) -> Vector2:
	return p.limit_length(LIMIT) if zone == 0 else Atlas.bound(zone, p)


func steer(p: Vector2, goal: Vector2) -> Vector2:
	var line = p.direction_to(goal)
	if zone not in [1, 2]:
		return line
	for row in Atlas.GROVES:
		var d = Vector2(row.x, row.y) - p
		var along = d.dot(line)
		if along < .0 or along > minf(row.z + 2.87, p.distance_to(goal)):
			continue
		var offset = absf(d.cross(line))
		if offset >= row.z + .29:
			continue
		var side = 1. if d.cross(line) >= .0 else -1.
		var toward = d.normalized()
		return (
			(toward.orthogonal() * side + toward * clampf((d.length() - row.z - .59) * .44, -.28, .98))
			. normalized()
		)
	return line


func spawn(slot: int):
	serial += 1
	var s = Spirit.new()
	s.id = serial
	s.slot = slot
	s.district = zone
	var big = slot < 0
	s.species = QUEEN if big else (WICK if (slot + wave) % 3 == 0 else FOX)
	var wild = zone in [1, 2]
	var spots = Atlas.WILD_ORIGINS if wild else HOMES
	var center = Vector2(0., -5.) if big else spots[slot]
	if zone == 3:
		center *= 1.16
	if clock > 0.:
		center = center.rotated(.47 * (wave - 1) + random.randf_range(-.171, .171))
	if center.distance_to(pos) < 3.:
		center = -center
	s.home = border(center)
	s.pos = s.home
	s.aim = pos
	s.face = (pos - s.pos).normalized()
	s.maximum = roundi(
		(
			[151., 122., 1248.][s.species]
			* (1. + minf(37., .163 * (tier() - 1)))
			* ([1.33, 1.31, 1.91][s.species] if zone == 3 else 1.)
		)
	)
	s.hp = s.maximum
	s.delay = .92 + random.randf_range(.07, .941)
	s.rate = [2.596, 1.621, 2.97][s.species] * random.randf_range(.93, 1.066)
	s.age = .0
	s.active = big or zone == 3 or (zone == 0 and engaged and clock >= 2.)
	foes.append(s)
	if big:
		boss = s
		boss_ready = false
	events.append({"kind": "spawn", "id": s.id, "species": s.species, "at": s.pos})


func nearest(near = Vector2.INF) -> Spirit:
	var best_dist = INF
	var result: Spirit
	if near == Vector2.INF:
		near = pos
	for spirit in foes:
		if spirit.hp <= 0:
			continue
		var d = near.distance_to(spirit.pos) - spirit.body()
		if d < best_dist:
			best_dist = d
			result = spirit
	return result


func focus(s: Spirit, chase: bool):
	selected = s
	pursuing = chase and s != null
	if chase:
		auto_hunt = false


func lock_next():
	if foes.is_empty():
		return
	var i = foes.find(selected)
	focus(foes[(i + 1) % foes.size()], false)


func set_auto(value: bool):
	auto_hunt = value and zone != 4
	pursuing = false
	if not value:
		pending = -1


func unlocked(action: int) -> bool:
	return action >= 0 and action < SKILLS.size() and action <= 4 + realm


func press(action: int, heading = Vector2.ZERO):
	if (
		result
		or (zone == 4 and action != 4)
		or not unlocked(action)
		or revive > 0
		or cooldowns[action] > .14
	):
		return false
	if action == 3 and power < 100.:
		return false
	if action == 4 and heading.length_squared() > .005:
		dodge_vector = heading.normalized()
	else:
		dodge_vector = face
	if action == 4 and cooldowns[4] <= 0:
		cast(4)
		return true
	pending = action
	grace = .256
	return true


func cast(slot: int):
	engaged = true
	mode = slot
	elapsed = 0.
	struck = false
	second = false
	third = false
	pending = -1
	cooldowns[slot] = DELAY[slot]
	span = DURATIONS[slot]
	clip = ACTS[slot]
	var target = selected if selected and selected.hp > 0 else nearest()
	if slot != 4:
		if slot == 0 and target and pos.distance_to(target.pos) > 3.2 + target.body() and not pursuing:
			target = nearest()
		if target:
			var direction = target.pos - pos
			if direction.length_squared() > .01:
				face = direction.normalized()
		aim = target.pos if target else pos + face * 2.5
		aim = pos + (aim - pos).limit_length(9.37)
	if slot == 0:
		chain = (chain % 3) + 1 if chain_time > 0 else 1
		chain_time = .986
		clip = COMBO[chain - 1]
		span = [.349, .373, .455][chain - 1]
	elif slot == 2:
		immune = maxf(immune, .166)
	elif slot == 3:
		power = 0.
		immune = .889
	elif slot == 8:
		immune = .813
	elif slot == 4:
		immune = .368
		glide = dodge_vector
		face = glide
	running = false
	events.append(
		{"kind": "cast", "slot": slot, "at": pos, "to": aim, "face": face, "span": span, "chain": chain}
	)


func hit(spirit: Spirit, mult: float, source: int):
	if spirit.hp <= 0:
		return
	spirit.active = true
	var crit = random.randf() < lucky()
	var amount = roundi(attack() * mult * random.randf_range(.922, 1.09) * (1.73 if crit else 1.))
	spirit.hurt = .161
	spirit.hp = maxi(0, spirit.hp - amount)
	if source not in [3, 8]:
		power = minf(100., power + 5.)
	if spirit.species != QUEEN and spirit.warning == 0.:
		spirit.dazed = maxf(spirit.dazed, .093)
		var n = (spirit.pos - pos).normalized()
		spirit.pos = border(spirit.pos + n * (.315 if source == 2 else .141))
	events.append(
		{
			"kind": "hit",
			"at": spirit.pos,
			"value": amount,
			"critical": crit,
			"id": spirit.id,
			"slot": source,
			"height": spirit.chest_height()
		}
	)
	if spirit.hp <= 0:
		fell(spirit)


func resolve(slot: int, tick: int):
	var origin = aim if slot in [3, 7, 8] else pos
	if slot == 5:
		var was = hp
		hp = mini(max_health(), hp + roundi(max_health() * .1))
		shield = ceili(max_health() * .23)
		protected_for = 3.
		events.append({"kind": "ward", "at": pos, "restored": hp - was, "shield": shield})
	events.append(
		{"kind": "effect", "slot": slot, "tick": tick, "at": origin, "face": face, "chain": chain}
	)
	var n_hits = 0
	for s in foes:
		if s.hp <= 0:
			continue
		var delta = s.pos - origin
		var dist = delta.length() - s.body()
		var dot = delta.normalized().dot(face)
		match slot:
			0:
				if dist < 2.63 and (dot > -.36 or dist < .8 or chain == 3):
					hit(s, [.99, 1.09, 1.593][chain - 1], slot)
					n_hits += 1
			1:
				if dist < 9.97 and (dot > .731 or dist < 1.):
					hit(s, 1.924, slot)
					n_hits += 1
			2:
				if dist < 4.166:
					hit(s, 1.43 if tick == 0 else 1.17, slot)
					n_hits += 1
			3:
				if dist < 4.893:
					hit(s, 1.776, slot)
					n_hits += 1
			5:
				if dist < 3.14:
					hit(s, 1.034, slot)
					if s.species != QUEEN:
						s.pos = border(s.pos + delta.normalized() * 1.057)
					n_hits += 1
			6:
				if dist < 9.21 and (dot > .626 or dist < 1.1):
					hit(s, 1.381 if tick == 0 else 1.09, slot)
					s.embers = 3
					s.burn = .499
					n_hits += 1
			7:
				if dist < 4.27:
					hit(s, 2.364, slot)
					s.frost = .475 if s.species == QUEEN else 1.678
					n_hits += 1
			8:
				if dist < 6.13:
					var multiplier = [1.73, 1.73, 2.52][tick]
					if s.hp < s.maximum * .265:
						multiplier *= 1.397
					hit(s, multiplier, slot)
					n_hits += 1
	if n_hits > 0:
		if slot != 3:
			power = minf(100., power + 6.)
		hp = mini(max_health(), hp + mini(n_hits, 3) * 2)
		marks += n_hits


func fell(s: Spirit):
	var big = s.species == QUEEN
	kills += 1
	quest_hit(zone, big)
	sessions += 1
	var gain = (219 if big else 29) + mini(tier(), 100) * 3
	if level == 99:
		gain = 0
	elif level == 98:
		gain = mini(gain, next_level() - xp)
	var jade = 55 if big else 5
	funds += jade
	xp += gain
	power = minf(100., power + (33. if big else 11.))
	hp = mini(max_health(), hp + int(max_health() * (.34 if big else .069)))
	events.append(
		{"kind": "kill", "id": s.id, "at": s.pos, "gain": gain, "jade": jade, "species": s.species}
	)
	if s == selected:
		focus(null, false)
	while level < 99 and xp >= next_level():
		xp -= next_level()
		level += 1
		hp = max_health()
		events.append({"kind": "level", "value": level, "at": pos})
	if level == 99:
		xp = 0
	if big or kills == 1 or sessions == 1 or random.randf() < .438:
		var left = gear.find(0)
		var slot = left if left >= 0 else random.randi_range(0, 3)
		var roll = random.randf()
		var rank = 3 if big or roll > .947 else (2 if roll > .75 else (1 if roll > .351 else 0))
		if (
			(big and (zone == 3 or (zone == 0 and stage % 5 == 0) or (zone in [1, 2] and wave % 5 == 0)))
			or (tier() >= 3 and roll > .986)
		):
			rank = 4
		var stat = mini(
			MAX_SCORE,
			2 + level + 2 * tier() + rank * 3 + random.randi_range(0, 3) + (9 if big and zone == 3 else 0)
		)
		var item = {
			"kind": "drop",
			"slot": slot,
			"rank": rank,
			"rating": stat,
			"at": s.pos,
			"after": .958,
			"id": s.id
		}
		pickups.append(item)
		events.append(item.duplicate())
	if big:
		if zone == 0:
			best = maxi(best, stage)
			stage = mini(9999, stage + 1)
		else:
			field_tier = encounter_level()
		count = 0
		wave += 1
		next_gate = 2.241
		hazards.clear()
		boss = null
		events.append({"kind": "break", "stage": stage, "at": s.pos})
	elif not boss and not boss_ready and next_gate <= 0.:
		count += 1
		if count >= threshold():
			boss_ready = true
			returns.clear()
			returns.append({"slot": -1, "after": 1.073})
		else:
			if zone == 3:
				if count == 4:
					for j in 5:
						returns.append({"slot": j, "after": .976 + .336 * j})
					events.append({"kind": "reinforce"})
			else:
				returns.append({"slot": s.slot, "after": random.randf_range(2.199, 3.785)})


func hurt(amount: int):
	if immune > 0. or revive > 0.:
		return
	idle_time = 0.
	var n = maxi(1, roundi(amount * (1. - defense())))
	if shield > 0:
		var absorb = mini(shield, n)
		shield -= absorb
		n -= absorb
		events.append({"kind": "absorb", "at": pos, "value": absorb})
		if n == 0:
			return
	hp = maxi(hp - n, 0)
	power = minf(power + 8., 100.)
	events.append({"kind": "wound", "at": pos, "value": n})
	if hp == 0:
		revive = 1.776
		downs += 1
		if zone == 3:
			time_left = maxf(.0, time_left - 4.)
		pending = -1
		mode = -1
		running = false
		hazards.clear()
		events.append({"kind": "down", "at": pos})
		for spirit in foes:
			spirit.warning = 0.
			spirit.delay = 1.33
			spirit.active = false


func hazard(at: Vector2, radius: float, delay: float):
	var h = Hazard.new()
	h.id = pulse_serial
	pulse_serial -= 1
	h.aim = border(at)
	h.radius = radius
	h.duration = delay
	h.warning = delay
	for other in hazards:
		if other.aim.distance_squared_to(h.aim) < 1.44:
			return
	hazards.append(h)
	events.append({"kind": "warning", "at": h.aim, "id": h.id, "time": delay, "radius": radius})


func invocation(s: Spirit):
	var front = s.face
	var side = front.orthogonal()
	match zone:
		1:
			# A three-step line of roots, running beyond the original target.
			for j in 3:
				hazard(pos + front * (j * 2.68), 1.417, .931 + j * .264)
		2:
			# The wings mark two outlying flames before the centre erupts.
			for i in [-1, 1]:
				hazard(pos + side * 3.166 * i + front * .778, 1.721, .975)
			hazard(pos, 1.948, 1.404)
		3:
			# The swords close in from either side. At half life a delayed pair
			# covers both ends of the cross, leaving diagonal escape paths.
			for i in [-1, 1]:
				hazard(pos + side * 3.053 * i, 1.647, .947)
			hazard(pos, 1.976, 1.259)
			if s.hp * 2 <= s.maximum:
				for i in [-1, 1]:
					hazard(pos + front * 3.21 * i, 1.514, 1.593)


func resolve_hazards(dt: float):
	if not boss or boss.frost > .0 or revive > .0:
		return
	for i in range(hazards.size() - 1, -1, -1):
		var h = hazards[i]
		h.warning = maxf(.0, h.warning - dt)
		if h.warning > 0.:
			continue
		hazards.remove_at(i)
		events.append({"kind": "rupture", "at": h.aim, "zone": zone, "radius": h.radius})
		if h.aim.distance_squared_to(pos) < h.radius * h.radius:
			if immune > 0.:
				events.append({"kind": "evade", "at": pos})
			else:
				hurt(roundi([0., 57., 67., 92.][zone] * (1. + minf(.114 * (tier() - 1), 12.))))
				if revive > .0:
					return


func enemy_ai(s: Spirit, dt: float):
	s.age += dt
	s.moving = false
	s.hurt = maxf(0., s.hurt - dt)
	s.dazed = maxf(0., s.dazed - dt)
	if s.embers > 0 and revive <= .0:
		s.burn -= dt
		if s.burn <= 0.:
			s.burn += .499
			s.embers -= 1
			hit(s, .388, 6)
			if s.hp <= 0:
				return
	if s.frost > 0.:
		s.frost = maxf(0., s.frost - dt)
		return
	var delta = pos - s.pos
	var dist = delta.length()
	var big = s.species == QUEEN
	if not s.active and (dist < 4.61 or (engaged and dist < 9.673)) and s.age > .445:
		s.active = true
	if revive > 0. or s.age < .391 or s.dazed > 0.:
		return
	if not s.active:
		var t = clock * .46 + s.id * 1.43
		var goal = s.home + Vector2(sin(t), .621 * cos(t * .72)) * .82
		s.pos = s.pos.move_toward(goal, .376 * dt)
		return
	if s.warning > 0.:
		s.warning = maxf(0., s.warning - dt)
		if s.warning == 0.:
			if big and zone != 0 and s.variant == 1:
				s.lunge = .234
				s.delay = 1.563
				return
			var leap = s.species == FOX or (big and s.variant == 1)
			var impact = s.aim
			s.lunge = .234
			s.delay = random.randf_range(1.51, 2.37) if not big else 1.079
			events.append({"kind": "impact", "at": impact, "radius": s.radius, "id": s.id, "heavy": big})
			if impact.distance_to(pos) < s.radius:
				var strength = [22., 28., 62.][s.species] * (1. + minf(.114 * (tier() - 1), 12.))
				if immune > 0.:
					events.append({"kind": "evade", "at": pos})
				else:
					hurt(roundi(strength))
					force = (pos - impact).normalized() * (3.86 if big else 1.18)
			if leap:
				s.pos = s.pos.lerp(impact, .233)
		return
	if s.lunge > 0.:
		s.lunge = maxf(0., s.lunge - dt)
		if s.species == FOX or (big and zone == 0 and s.variant == 1):
			s.pos = s.pos.move_toward(s.aim - s.face * .735, dt * 5.3)
		return
	if dist > .022:
		s.face = delta / dist
	var reach = [1.586, 5.906, 2.243][s.species]
	if big and zone != 0 and s.variant == 0:
		reach = 8.973
	s.delay = maxf(0., s.delay - dt)
	if dist > reach + .093:
		s.pos += steer(s.pos, pos) * s.rate * dt
		s.moving = true
	elif s.delay <= 0.:
		s.variant = (s.variant + 1) % 3
		s.duration = [.489, .789, .936][s.species]
		s.radius = [1.046, 1.657, 3.133][s.species]
		if big and s.variant == 0:
			s.radius = 4.347
		s.aim = s.pos if big and s.variant != 1 else pos
		s.warning = s.duration
		if big and zone != 0 and s.variant == 1:
			invocation(s)
			return
		events.append({"kind": "warning", "at": s.aim, "id": s.id, "time": s.duration, "radius": s.radius})
	elif s.species != WICK and dist < reach * .764:
		s.pos -= s.face * .776 * dt


func avoid(dt: float):
	for i in foes.size():
		var a = foes[i]
		if a.hp <= 0:
			continue
		for j in range(i):
			var b = foes[j]
			var diff = a.pos - b.pos
			var d2 = diff.length_squared()
			var safe = (a.body() + b.body()) * 1.664
			if d2 >= safe * safe:
				continue
			var len0 = sqrt(d2)
			var away = diff / len0 if len0 > .001 else Vector2.RIGHT
			var push = away * ((safe - len0) * minf(.495, dt * 6.68))
			if a.warning <= 0.:
				a.pos += push
			if b.warning <= 0.:
				b.pos -= push
		var delta = a.pos - pos
		var safe_dist = a.body() + .434
		if delta.length() < safe_dist and a.warning <= 0. and mode != 4:
			var away = delta.normalized() if delta.length() > .011 else -face
			a.pos = a.pos.lerp(pos + away * safe_dist, minf(1., dt * 12.03))
		a.pos = border(a.pos)


func escape_direction() -> Vector2:
	var best = -INF
	var path = face
	for i in 12:
		var option = face.rotated(TAU * i / 12.)
		var target = border(pos + option * 3.176)
		var safe = 6.
		for h in hazards:
			safe = minf(safe, target.distance_to(h.aim) - h.radius)
		var score = safe + .113 * target.distance_to(pos) - .118 * boss.pos.distance_to(target)
		if score > best:
			best = score
			path = option
	return path


func decide_automatic() -> int:
	if cooldowns[4] <= 0.:
		for h in hazards:
			if .0 < h.warning and h.warning <= .246 and h.aim.distance_to(pos) < h.radius + .131:
				dodge_vector = escape_direction()
				return 4
		for spirit in foes:
			if spirit == boss and zone != 0 and spirit.variant == 1:
				continue
			if (
				spirit.warning > .022
				and spirit.warning < .197
				and spirit.aim.distance_to(pos) < spirit.radius
				and (spirit.species == QUEEN or hp < max_health() * .512)
			):
				var out = (pos - spirit.aim).normalized()
				if out.length_squared() < .45:
					out = (pos - spirit.pos).normalized()
				if out.length_squared() < .45:
					out = -face
				if border(pos + out * 3.).distance_to(pos + out * 3.) > .2:
					out = -pos.normalized()
				dodge_vector = out
				return 4
	var near = nearest()
	if not near:
		return -1
	if (
		not selected
		or not foes.has(selected)
		or selected.hp <= 0
		or (selected != boss and pos.distance_to(selected.pos) > pos.distance_to(near.pos) + 1.342)
	):
		selected = near
	if boss and pos.distance_to(boss.pos) < 6.53:
		selected = boss
	var d = pos.distance_to(selected.pos) - selected.body()
	if realm >= 1 and cooldowns[5] <= .0 and (hp < max_health() * .753 or d < 2.763 and boss):
		return 5
	if realm >= 4 and cooldowns[8] <= .0 and d < 8.7 and (boss or foes.size() >= 3):
		return 8
	if d < 8.8 and cooldowns[3] <= 0. and power >= 100.:
		return 3
	if realm >= 3 and cooldowns[7] <= .0 and d < 7.337:
		return 7
	if realm >= 2 and cooldowns[6] <= .0 and d < 8.61:
		return 6
	if d < 3.253 and cooldowns[2] <= 0.:
		return 2
	if d < 8.832 and cooldowns[1] <= 0.:
		return 1
	if d <= 1.917:
		return 0
	return -1


func act(dt: float, move: Vector2, holding: bool):
	if move.length_squared() > .021:
		if auto_hunt:
			set_auto(false)
		pursuing = false
		engaged = true
	var decision = decide_automatic() if auto_hunt else -1
	if decision == 4 and mode != 4 and immune <= 0.:
		cast(4)
	if pending >= 0 and mode < 0 and cooldowns[pending] <= 0.:
		if pending != 3 or power >= 100.:
			cast(pending)
	if mode < 0:
		var chase = (auto_hunt or pursuing) and selected and selected.hp > 0
		if decision >= 0:
			cast(decision)
		elif chase and pos.distance_to(selected.pos) < 1.91 + selected.body():
			cast(0)
		elif holding and not chase and zone != 4:
			cast(0)
		elif chase:
			move = steer(pos, selected.pos)
	if mode < 0:
		if move.length_squared() > .001:
			face = move.normalized()
			running = true
			pos += move.limit_length(1.) * 6.448 * dt
			clip = "Run"
		else:
			running = false
			clip = "Idle"
		return
	elapsed += dt
	var f = elapsed / span
	if mode == 4:
		pos += glide * dt * (16.1 - 8.32 * f)
	else:
		if mode == 0 and f < .47 and aim.distance_to(pos) > 1.556:
			pos += face * (2.44 if chain == 3 else 1.905) * dt
		if mode == 1 and f < .47 and aim.distance_to(pos) > 2.421:
			pos += face * 4.45 * dt
		if not struck and f >= MIDPOINT[mode]:
			struck = true
			resolve(mode, 0)
		if mode in [2, 3, 6, 8] and f > .722 and not second:
			second = true
			resolve(mode, 1)
		if mode in [3, 8] and f > .904 and not third:
			third = true
			resolve(mode, 2)
	if f >= 1.:
		mode = -1
		clip = "Idle"


func advance(delta: float, move = Vector2.ZERO, holding = false):
	var remaining = delta
	while remaining > .000001:
		var dt = minf(1. / 60., remaining)
		remaining -= dt
		tick(dt, move, holding)


func tick(dt: float, move: Vector2, holding: bool):
	clock += dt
	if zone == 3:
		if result:
			if move.length_squared() > .021:
				set_auto(false)
			if auto_hunt:
				again -= dt
				if again <= 0.:
					retry()
			return
		time_left -= dt
		if time_left <= 0.:
			time_left = 0.
			conclude(false)
			return
	for i in cooldowns.size():
		cooldowns[i] = maxf(0., cooldowns[i] - dt)
	chain_time = maxf(0., chain_time - dt)
	immune = maxf(0., immune - dt)
	protected_for = maxf(.0, protected_for - dt)
	if protected_for <= 0.:
		shield = 0
	grace -= dt
	if grace <= 0.:
		pending = -1
	idle_time += dt
	if revive > 0.:
		revive = maxf(0., revive - dt)
		if revive == 0.:
			pos = Atlas.STOPS[zone]
			hp = max_health()
			face = Vector2.UP
			immune = 2.351
			power = 100.
			clip = "Idle"
			events.append({"kind": "revive", "at": pos})
	else:
		if idle_time > 4.6 and hp < max_health():
			heal_time -= dt
			if heal_time <= 0.:
				heal_time = .5
				hp = mini(max_health(), hp + ceili(max_health() * .019))
		act(dt, move, holding)
		pos = border(pos + force * dt)
		if zone == 2 or zone == 4:
			find_marks()
		force = force.lerp(Vector2.ZERO, minf(dt * 10.446, 1.))
	if not hazards.is_empty():
		resolve_hazards(dt)
	for i in range(foes.size() - 1, -1, -1):
		var s = foes[i]
		if s.hp > 0:
			enemy_ai(s, dt)
		if s.hp <= 0:
			foes.remove_at(i)
	avoid(dt)
	for i in range(returns.size() - 1, -1, -1):
		returns[i].after -= dt
		if returns[i].after <= 0.:
			spawn(returns[i].slot)
			returns.remove_at(i)
	for item in pickups:
		item.after -= dt
	while not pickups.is_empty() and pickups[0].after <= 0.:
		equip(pickups.pop_front())
	if next_gate > 0.:
		if zone == 3:
			next_gate = .0
			conclude(true)
			return
		next_gate = maxf(0., next_gate - dt)
		if next_gate == 0.:
			for s in foes:
				events.append({"kind": "retire", "id": s.id, "at": s.pos})
			foes.clear()
			selected = null
			pursuing = false
			boss_ready = false
			count = 0
			for i in 6 if zone == 0 else 9:
				returns.append({"slot": i, "after": .072 + i * .446})
			events.append({"kind": "round", "stage": stage})
