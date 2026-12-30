extends RefCounted
## Engravings are kept on the album entry, including on a low-scoring duplicate.
## A build refers to an entry, never a copy of its score, inscription or materials.
const Items = preload("res://scripts/treasures.gd")
const Arts = preload("res://scripts/cultivation.gd")
const NAMES = ["未启用", "万雷流", "雷龙流", "御剑流", "冰雷流"]
const TRAITS = ["", "连霆", "逆鳞", "分光", "霜心"]
const SCHOOLS = [0, 7, 12, 3, 8]
const SOURCES = ["", "惊雷原 · 独角雷兽", "沉雷地宫 · 铜甲雷将", "凌霄阙 · 守阙人", "白鹿雪岭 · 冰角巨灵"]
const TONES = [Color("#c0b69b"), Color("#62dcff"), Color("#ffb453"), Color("#92f9c9"), Color("#c8acff")]
const SLOTS = [9, 10, 11, 12, 13, 1, 2, 3, 5, 6, 7, 8]
const HOTKEYS = ["J", "Q", "E", "R", "空格", "Z", "X", "V", "G", "4", "5", "6", "7", "8"]
const TITLES = ["一", "二", "三", "四"]
const AWAKE = 16
const EXTRA = 0.12
const SHARDS = 2
const DUST = 4
var insignia = Items.blanks(Items.COUNT)
var style = 0
var builds = [{}, {}, {}, {}]
var pair = []
var order = []
var current = -1
var queue = []
var blades_due = .0
var echoed = []
var shock = .0


static func drop(zone: int, leader: bool, rare: bool, rank: int, kills: int) -> int:
	if leader:
		if zone == 0 and rank == 4:
			return 1
		if zone == 13:
			return 3
		if zone in SCHOOLS and zone != 0:
			return SCHOOLS.find(zone)
	if rare and rank == 4:
		# An occasional off-site discovery without moving the normal loot RNG.
		return 1 + (zone + kills) % 4
	return 0


static func stamp(album: Array, item: Dictionary):
	var kind = int(item.get("imprint", 0))
	if kind > 0 and kind <= 4:
		var index = Items.key(item.slot, item.rank, item.get("family", 0))
		album[index] |= 1 << (kind - 1)


func owns(g, kind: int) -> bool:
	return unlocked(kind, insignia, g.journal)


static func unlocked(kind: int, album: Array, journal) -> bool:
	if kind < 0 or kind >= NAMES.size():
		return false
	if kind == 0 or journal.wins[SCHOOLS[kind]] > 0 or (kind == 3 and journal.wins[13] > 0):
		return true
	var mask = 1 << (kind - 1)
	for item in album:
		if item & mask:
			return true
	return false


static func worn(g, i: int) -> int:
	return Items.key(i, g.rarity[i], g.families[i])


func red(g) -> int:
	var count = 0
	for i in 4:
		if g.gear[i] and insignia[worn(g, i)] & AWAKE:
			count += 1
	return count


func bonus(g) -> bool:
	if not style:
		return false
	for i in 4:
		if g.gear[i] and insignia[worn(g, i)] & ((1 << (style - 1)) | AWAKE):
			return true
	return false


func activate(g, kind: int) -> bool:
	if not owns(g, kind):
		return false
	if kind != style:
		style = kind
		reset_attack()
	return true


func temper(g, slot: int) -> bool:
	if slot < 0 or slot >= 4 or not g.gear[slot] or g.rarity[slot] != 4:
		return false
	var key = worn(g, slot)
	var family = g.families[slot]
	if insignia[key] & AWAKE or g.seals[family] < SHARDS or g.dust < DUST:
		return false
	g.seals[family] -= SHARDS
	g.dust -= DUST
	insignia[key] |= AWAKE
	return true


func priority(g, slots: Array) -> bool:
	for i in slots.size():
		if not g.number(slots[i]) or slots[i] not in SLOTS or slots.find(slots[i]) != i:
			return false
		if not g.unlocked(slots[i]):
			return false
	order = g.unpack(slots)
	return true


func capture(g) -> Dictionary:
	var keys = []
	for i in 4:
		if g.gear[i] <= 0 or not g.locker[worn(g, i)]:
			return {}
		keys.append(worn(g, i))
	return {
		"keys": keys,
		"fashion": g.fashion.current,
		"order": order.duplicate(),
		"paths": g.arts.paths.duplicate(),
		"style": style,
		"strategy": g.arts.style
	}


func save_build(g, n: int) -> bool:
	if n < 0 or n >= builds.size():
		return false
	var record = capture(g)
	if record.is_empty():
		return false
	builds[n] = record
	return true


func protects(key: int) -> bool:
	for row in builds:
		if not row.is_empty() and key in row.keys:
			return true
	return false


func load_build(g, n: int) -> bool:
	if n < 0 or n >= builds.size() or builds[n].is_empty():
		return false
	var row = builds[n]
	for i in 4:
		if not g.locker[row.keys[i]]:
			return false
	if not activate(g, row.style):
		return false
	g.fashion.current = row.fashion
	var was = g.max_health()
	for i in 4:
		var key: int = row.keys[i]
		g.families[i] = key / 20
		g.rarity[i] = key % 5
		g.pins[i] = true
		g.gear[i] = g.capacity(i, key % 5, key / 20)
	g.adjust_hp(was)
	order = row.order.duplicate()
	g.arts.paths = row.paths.duplicate()
	g.arts.style = row.strategy
	return true


func dual(_g, field: int, boss: int) -> bool:
	if field == boss or mini(field, boss) < 0 or maxi(field, boss) >= 4:
		return false
	if builds[field].is_empty() or builds[boss].is_empty():
		return false
	pair = [field, boss]
	current = -1
	return true


func switch_for(g):
	if pair.is_empty() or not g.auto_hunt:
		return
	var index = pair[int(g.boss != null and g.boss.hp > 0)]
	# A chain and the three pulses of a thunder circle share the paths,
	# gear and school chosen at launch. Never change them mid-cast.
	if current == index or g.mode >= 0 or g.thunder.pulses or not queue.is_empty():
		return
	if load_build(g, index):
		current = index
		g.events.append({"kind": "build", "build": index, "school": style})


func pick(g, d: float) -> int:
	for slot in order:
		if g.cooldowns[slot] > .0 or not g.unlocked(slot):
			continue
		if slot == 3 and g.power < 100.:
			continue
		if slot == 5 and g.shield > 0:
			continue
		if d <= [0., 8.5, 3.6, 8.8, 0., 3., 8.5, 7.3, 8.7, 14., 12., 8.95, 10.9, 9.9][slot]:
			return slot
	return -1


func snapshot(pickups: Array) -> Dictionary:
	var projected = insignia.duplicate()
	for item in pickups:
		stamp(projected, item)
	return {
		"style": style,
		"insignia": projected,
		"builds": builds.duplicate(true),
		"pair": pair.duplicate(),
		"order": order.duplicate()
	}


static func allowed(slots, realm: int, profile) -> bool:
	if not slots is Array or slots.size() > SLOTS.size():
		return false
	for i in slots.size():
		var s = slots[i]
		if not profile.number(s) or int(s) not in SLOTS or slots.find(s) != i or Arts.GATES[int(s)] > realm:
			return false
	return true


func read(data: Dictionary, profile, journal, outfits) -> bool:
	if not data.has("awakening"):
		return true
	var a = data.awakening
	if data.get("format") != 3 or not a is Dictionary or not profile.table(a, "insignia", Items.COUNT, 31):
		return false
	insignia = profile.unpack(a.insignia)
	for i in Items.COUNT:
		if (insignia[i] and not data.locker[i]) or (insignia[i] & AWAKE and i % 5 != 4):
			return false
	if not profile.number(a.get("style")) or not unlocked(int(a.style), insignia, journal):
		return false
	style = int(a.style)
	if not allowed(a.get("order"), data.realm, profile):
		return false
	order = profile.unpack(a.order)
	if not a.get("builds") is Array or a.builds.size() != 4:
		return false
	for i in 4:
		var row = a.builds[i]
		if not row is Dictionary:
			return false
		if row.is_empty():
			continue
		if not profile.table(row, "keys", 4, Items.COUNT - 1) or not profile.table(row, "paths", 14, 2):
			return false
		for j in 4:
			var key = int(row.keys[j])
			if (key % 20) / 5 != j or data.locker[key] < 1:
				return false
		for slot in 14:
			var path = int(row.paths[slot])
			if path > 0 and Arts.GATES[slot] > data.realm:
				return false
			if path == 1 and data.level < Arts.DEGREES[slot]:
				return false
			if path == 2 and not journal.wins[Arts.TUTORS[slot]]:
				return false
		if not profile.number(row.get("style")) or not unlocked(int(row.style), insignia, journal):
			return false
		if not profile.number(row.get("strategy")) or row.strategy < 0 or row.strategy > 2:
			return false
		if not allowed(row.get("order"), data.realm, profile):
			return false
		var look = row.get("fashion", -1)
		if not profile.number(look) or look < -1 or (look >= 0 and not outfits.owns(int(look))):
			return false
		builds[i] = {
			"fashion": int(look),
			"keys": profile.unpack(row.keys),
			"paths": profile.unpack(row.paths),
			"style": int(row.style),
			"strategy": int(row.strategy),
			"order": profile.unpack(row.order)
		}
	if not a.get("pair") is Array:
		return false
	return (
		a.pair.is_empty()
		or (profile.table(a, "pair", 2, 3) and dual(profile, int(a.pair[0]), int(a.pair[1])))
	)


func reset_attack():
	queue.clear()
	blades_due = .24
	echoed.clear()
	shock = .0


func reset():
	reset_attack()
	current = -1


# A cast schedules a bounded number of travelling strikes. They re-check
# living targets at impact, never trigger each other via the regular hit hook,
# and never borrow a target from a different wave.
func launch(g, s, origin: Vector2, travel: float, mult: float, index = 0, radius = .0, depth = 0):
	if queue.size() >= 20:
		return
	var e = {
		"kind": "manifest",
		"school": style,
		"at": s.pos,
		"id": s.id,
		"from": origin,
		"height": s.chest_height(),
		"time": travel,
		"index": index,
		"radius": radius,
		"grade": red(g)
	}
	g.events.append(e)
	queue.append(
		{"target": s, "wait": travel, "cast": e, "mult": mult * (1. + EXTRA * e.grade), "depth": depth}
	)


func spread(g, center: Vector2, depth: int):
	var count = 0
	for s in g.foes:
		if not g.can_hit(s) or s.id in echoed or center.distance_squared_to(s.pos) > 36.:
			continue
		echoed.append(s.id)
		s.conductive = 6.
		launch(g, s, center, .139 + count * .037, 1.29 if depth == 0 else .878, count, .0, depth)
		count += 1
		if count >= 4:
			break


func dive(g, s):
	if not g.can_hit(s):
		return
	launch(g, s, g.pos, .296, 3.57 if s.species == g.QUEEN else 2.42, 0, 4.6)


func contact(g, s, hit):
	match style:
		1:
			if hit.lethal and (hit.discharge or s.conductive > .0):
				if shock <= .0:
					echoed.clear()
				shock = .62
				spread(g, hit.at, 0)
		4:
			if hit.slot < 9:
				return
			if s.frost > .0 and shock <= .0:
				s.frost = .0
				shock = .43
				launch(g, s, hit.at, .074, 2.23, 0, 4.4)
			elif s.hp > 0 and (hit.slot == 9 or (hit.slot == 12 and hit.beat == 0)):
				s.frost = maxf(s.frost, .739 if s.species == g.QUEEN else 2.11)


func swords(g):
	var targets = []
	for s in g.foes:
		if not g.can_hit(s) or g.pos.distance_squared_to(s.pos) > 13. * 13.:
			continue
		if s == g.selected or s == g.boss:
			targets.push_front(s)
		else:
			targets.append(s)
	if targets.is_empty():
		return
	blades_due = 2.64
	for j in 4 if bonus(g) else 3:
		var s = targets[j % targets.size()]
		launch(g, s, g.pos, .211 + .118 * j, .458, j)


func land(g, q):
	var e = q.cast
	var target = q.target
	var center = e.at
	var hits = 0
	if g.foes.has(target) and g.can_hit(target):
		center = target.pos
	elif e.radius <= .0:
		return
	for s in g.foes:
		if (
			not g.can_hit(s)
			or (s != target and (e.radius <= .0 or s.pos.distance_to(center) > e.radius + s.body()))
		):
			continue
		var ratio = 1. if s == target else .62
		# Shards can freeze bystanders, never their own point of origin.
		if style == 4 and s != target and s.species != g.QUEEN and bonus(g):
			s.frost = maxf(s.frost, .88)
		var amount = q.mult * ratio
		var record = g.hit(s, amount, -2 - style, e.index, false, e.from.direction_to(s.pos))
		if record.is_empty():
			continue
		hits += 1
		if style == 1 and record.lethal and q.depth < 2 and bonus(g):
			spread(g, s.pos, q.depth + 1)
	if hits > 0:
		g.events.append(
			{
				"kind": "manifest_hit",
				"school": style,
				"at": center,
				"id": e.id,
				"height": e.height,
				"radius": e.radius,
				"index": e.index,
				"hits": hits
			}
		)


func tick(g, dt: float):
	shock = maxf(.0, shock - dt)
	if style == 3 and g.engaged:
		blades_due = maxf(.0, blades_due - dt)
		if blades_due <= .0:
			swords(g)
	for idx in range(queue.size() - 1, -1, -1):
		var q = queue[idx]
		q.wait -= dt
		if q.wait <= .0:
			queue.remove_at(idx)
			land(g, q)
