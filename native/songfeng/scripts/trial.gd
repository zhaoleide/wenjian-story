extends RefCounted
## Songfeng Terrace combat runs independently of rendering, save I/O and input events.
## Coordinates are metres on the X/Z plane. Every action uses simulation time.

const LIMIT = 12.16
const FOX = 0
const WICK = 1
const QUEEN = 2
const NAMES = ["赤尾狐", "青灯灵", "霜华 · 五尾灵君"]
const SKILLS = ["流云", "穿林", "回雪", "剑落天门", "踏风"]
const ICONS = [0, 1, 4, 5, 6]
const EQUIPMENT = ["剑", "戒", "衣", "佩"]
const RANKS = ["凡", "青", "玄", "绝"]
const SETS = [
	["听泉", "青芙", "绛云", "怀素"],
	["扶摇", "飞霞", "澄湖", "漱玉"],
	["流霜", "凌波", "衔月", "明珰"],
	["照夜", "云凰", "鹤唳", "白虹"],
]
const DELAY = [.0, 2.95, 6.35, 12.6, 1.62]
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
const ACTS = ["Cut", "Thrust", "Sweep", "Raise", "Dodge"]
const DURATIONS = [.38, .491, .606, .966, .274]
const MIDPOINT = [.424, .365, .377, .525, .0]


class Spirit:
	var id: int
	var slot: int
	var species: int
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
	var hurt = 0.
	var active = false
	var moving = false
	var feint = false

	func size() -> float:
		return 1.91 if species == 2 else (.842 if species == 0 else .914)

	func body() -> float:
		return 1.052 if species == 2 else (.546 if species == 0 else .474)


var random = RandomNumberGenerator.new()
var events: Array[Dictionary] = []
var foes: Array[Spirit] = []
var returns: Array[Dictionary] = []
var pickups: Array[Dictionary] = []
var cooldowns = [0., 0., 0., 0., 0.]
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
var hp: int
var power = 66.
var auto_hunt = false
var selected: Spirit
var pursuing = false
var boss: Spirit
var next_gate = 0.
var boss_ready = false
var count = 0
var wave = 1
var best = 0
var level = 1
var xp = 0
var funds = 0
var stage = 1
var kills = 0
var sessions = 0
var gear = [0, 0, 0, 0]
var rarity = [0, 0, 0, 0]
var downs = 0
var last_items = []
var heal_time = 0.
var dodge_vector = Vector2.ZERO
var force = Vector2.ZERO
var engaged = false


func _init(seed_value = 0):
	if seed_value == 0:
		random.randomize()
	else:
		random.seed = seed_value
	hp = max_health()


func max_health() -> int:
	return 425 + level * 24 + gear[2] * 7 + gear[1] * 2


func attack() -> int:
	return 38 + level * 3 + gear[0] + int(gear[3] * .45)


func defense() -> float:
	return minf(.489, gear[1] * .003 + gear[2] * .0022)


func lucky() -> float:
	return minf(.446, .093 + gear[3] * .003)


func next_level() -> int:
	return 75 + level * 27


func threshold() -> int:
	return mini(10, 6 + floori(float(stage - 1) / 2.))


func tag(i: int, r: int) -> String:
	return SETS[r][i] + EQUIPMENT[i]


static func claim(item: Dictionary, scores: Array, grades: Array) -> bool:
	var i: int = item.slot
	if item.rating > scores[i] or (item.rating == scores[i] and item.rank > grades[i]):
		scores[i] = item.rating
		grades[i] = item.rank
		return true
	return false


func snapshot() -> Dictionary:
	# A drop is earned on defeat. The ~1 s flight to the player is cosmetic.
	var scores = gear.duplicate()
	var grades = rarity.duplicate()
	var jade = funds
	for item in pickups:
		if not claim(item, scores, grades):
			jade += item.rating
	return {
		"format": 1,
		"level": level,
		"xp": xp,
		"funds": jade,
		"stage": stage,
		"kills": kills,
		"gear": scores,
		"rarity": grades,
		"best": best
	}


func restore(data: Dictionary) -> bool:
	if data.get("format") != 1:
		return false
	for id in ["level", "xp", "funds", "stage", "kills", "best"]:
		if not data.get(id) is int and not data.get(id) is float:
			return false
	for id in ["gear", "rarity"]:
		if not (data.get(id) is Array and data[id].size() == 4):
			return false
		for value in data[id]:
			if not value is int and not value is float:
				return false
	level = clampi(int(data.level), 1, 99)
	xp = clampi(int(data.xp), 0, next_level() - 1)
	funds = clampi(int(data.funds), 0, 999999999)
	kills = clampi(int(data.kills), 0, 999999999)
	stage = clampi(int(data.stage), 1, 9999)
	best = clampi(int(data.best), 0, 9999)
	for i in 4:
		gear[i] = clampi(int(data.gear[i]), 0, 550)
		rarity[i] = clampi(int(data.rarity[i]), 0, 3)
	hp = max_health()
	return true


func start(automatic: bool):
	settle()
	foes.clear()
	events.clear()
	returns.clear()
	pos = BEGIN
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
	auto_hunt = automatic
	count = 0
	wave = 1
	marks = 0
	sessions = 0
	downs = 0
	idle_time = 0.
	for i in 4:
		spawn(i)
	returns.append({"slot": 4, "after": 1.1})
	returns.append({"slot": 5, "after": 2.56})


func spawn(slot: int):
	serial += 1
	var s = Spirit.new()
	s.id = serial
	s.slot = slot
	var big = slot < 0
	s.species = QUEEN if big else (WICK if (slot + wave) % 3 == 0 else FOX)
	var center = Vector2(0., -5.) if big else HOMES[slot]
	if clock > 0.:
		center = center.rotated(.47 * (wave - 1) + random.randf_range(-.171, .171))
	if center.distance_to(pos) < 3.:
		center = -center
	s.home = center
	s.pos = s.home
	s.aim = pos
	s.face = (pos - s.pos).normalized()
	s.maximum = roundi([151., 122., 1248.][s.species] * (1. + minf(37., .163 * (stage - 1))))
	s.hp = s.maximum
	s.delay = .92 + random.randf_range(.07, .941)
	s.rate = [2.596, 1.621, 2.97][s.species] * random.randf_range(.93, 1.066)
	s.age = .0
	s.active = big or (engaged and clock >= 2.)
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
	auto_hunt = value
	pursuing = false
	if not value:
		pending = -1


func press(action: int, heading = Vector2.ZERO):
	if action < 0 or action > 4 or revive > 0 or cooldowns[action] > .14:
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
	if source != 3:
		power = minf(100., power + 5.)
	if spirit.species != QUEEN and spirit.warning == 0.:
		spirit.dazed = .093
		var n = (spirit.pos - pos).normalized()
		spirit.pos = (spirit.pos + n * (.315 if source == 2 else .141)).limit_length(LIMIT)
	events.append(
		{
			"kind": "hit",
			"at": spirit.pos,
			"value": amount,
			"critical": crit,
			"id": spirit.id,
			"slot": source,
			"size": spirit.size()
		}
	)
	if spirit.hp <= 0:
		fell(spirit)


func resolve(slot: int, tick: int):
	var origin = aim if slot == 3 else pos
	events.append({"kind": "effect", "slot": slot, "tick": tick, "at": origin, "face": face, "chain": chain})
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
	if n_hits > 0:
		if slot != 3:
			power = minf(100., power + 6.)
		hp = mini(max_health(), hp + mini(n_hits, 3) * 2)
		marks += n_hits


func fell(s: Spirit):
	var big = s.species == QUEEN
	kills += 1
	sessions += 1
	var gain = (219 if big else 29) + mini(stage, 100) * 3
	funds += 55 if big else 5
	xp += gain
	power = minf(100., power + (33. if big else 11.))
	hp = mini(max_health(), hp + int(max_health() * (.34 if big else .069)))
	events.append({"kind": "kill", "id": s.id, "at": s.pos, "gain": gain, "species": s.species})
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
		var stat = mini(550, 2 + level + 2 * stage + rank * 3 + random.randi_range(0, 3))
		var item = {
			"kind": "drop", "slot": slot, "rank": rank, "rating": stat, "at": s.pos, "after": .958, "id": s.id
		}
		pickups.append(item)
		events.append(item.duplicate())
	if big:
		best = maxi(best, stage)
		stage = mini(9999, stage + 1)
		count = 0
		wave += 1
		next_gate = 2.241
		boss = null
		events.append({"kind": "break", "stage": stage, "at": s.pos})
	elif not boss and not boss_ready and next_gate <= 0.:
		count += 1
		if count >= threshold():
			boss_ready = true
			returns.clear()
			returns.append({"slot": -1, "after": 1.073})
		else:
			returns.append({"slot": s.slot, "after": random.randf_range(2.199, 3.785)})


func equip(item: Dictionary):
	var i: int = item.slot
	var delta: int = item.rating - gear[i]
	var prior = max_health()
	var upgrade = claim(item, gear, rarity)
	if upgrade:
		hp += max_health() - prior
	else:
		funds += item.rating
	var record = {
		"kind": "gear",
		"id": item.id,
		"slot": i,
		"rank": item.rank,
		"rating": item.rating,
		"improved": upgrade,
		"delta": delta
	}
	last_items.push_front(record)
	if last_items.size() > 6:
		last_items.pop_back()
	events.append(record)


func settle():
	for item in pickups:
		equip(item)
	pickups.clear()


func hurt(amount: int):
	if immune > 0. or revive > 0.:
		return
	idle_time = 0.
	var n = maxi(1, roundi(amount * (1. - defense())))
	hp = maxi(hp - n, 0)
	power = minf(power + 8., 100.)
	events.append({"kind": "wound", "at": pos, "value": n})
	if hp == 0:
		revive = 1.776
		downs += 1
		pending = -1
		mode = -1
		running = false
		events.append({"kind": "down", "at": pos})
		for spirit in foes:
			spirit.warning = 0.
			spirit.delay = 1.33
			spirit.active = false


func enemy_ai(s: Spirit, dt: float):
	s.age += dt
	s.moving = false
	s.hurt = maxf(0., s.hurt - dt)
	s.dazed = maxf(0., s.dazed - dt)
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
			var leap = s.species == FOX or (big and s.variant == 1)
			var impact = s.aim
			s.lunge = .234
			s.delay = random.randf_range(1.51, 2.37) if not big else 1.079
			events.append({"kind": "impact", "at": impact, "radius": s.radius, "id": s.id, "heavy": big})
			if impact.distance_to(pos) < s.radius:
				var strength = [22., 28., 62.][s.species] * (1. + minf(.114 * (stage - 1), 12.))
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
		if s.species == FOX or (big and s.variant == 1):
			s.pos = s.pos.move_toward(s.aim - s.face * .735, dt * 5.3)
		return
	if dist > .022:
		s.face = delta / dist
	var reach = [1.586, 5.906, 2.243][s.species]
	s.delay = maxf(0., s.delay - dt)
	if dist > reach + .093:
		s.pos += (s.face * s.rate * dt)
		s.moving = true
	elif s.delay <= 0.:
		s.variant = (s.variant + 1) % 3
		s.duration = [.489, .789, .936][s.species]
		s.radius = [1.046, 1.657, 3.133][s.species]
		if big and s.variant == 0:
			s.radius = 4.347
		s.aim = s.pos if big and s.variant != 1 else pos
		s.warning = s.duration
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
		a.pos = a.pos.limit_length(LIMIT)


func decide_automatic() -> int:
	if cooldowns[4] <= 0.:
		for spirit in foes:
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
				if (pos + out * 3.).length() > LIMIT:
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
	if d < 8.8 and cooldowns[3] <= 0. and power >= 100.:
		return 3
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
		elif holding and not chase:
			cast(0)
		elif chase:
			move = pos.direction_to(selected.pos)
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
		if (mode == 2 or mode == 3) and f > .722 and not second:
			second = true
			resolve(mode, 1)
		if mode == 3 and f > .904 and not third:
			third = true
			resolve(3, 2)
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
	for i in cooldowns.size():
		cooldowns[i] = maxf(0., cooldowns[i] - dt)
	chain_time = maxf(0., chain_time - dt)
	immune = maxf(0., immune - dt)
	grace -= dt
	if grace <= 0.:
		pending = -1
	idle_time += dt
	if revive > 0.:
		revive = maxf(0., revive - dt)
		if revive == 0.:
			pos = BEGIN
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
		pos = (pos + force * dt).limit_length(LIMIT)
		force = force.lerp(Vector2.ZERO, minf(dt * 10.446, 1.))
	for i in range(foes.size() - 1, -1, -1):
		var s = foes[i]
		if s.hp <= 0:
			foes.remove_at(i)
		else:
			enemy_ai(s, dt)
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
		next_gate = maxf(0., next_gate - dt)
		if next_gate == 0.:
			for s in foes:
				events.append({"kind": "retire", "id": s.id, "at": s.pos})
			foes.clear()
			selected = null
			pursuing = false
			boss_ready = false
			count = 0
			for i in 6:
				returns.append({"slot": i, "after": .072 + i * .446})
			events.append({"kind": "round", "stage": stage})


func forge_cost(slot: int) -> int:
	return 40 + gear[slot] * 2


func refine(slot: int) -> bool:
	if slot < 0 or slot >= 4 or gear[slot] <= 0 or gear[slot] >= 550:
		return false
	var cost = forge_cost(slot)
	if funds < cost:
		return false
	var before = max_health()
	funds -= cost
	gear[slot] += 1
	hp += max_health() - before
	return true
