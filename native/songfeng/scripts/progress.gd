extends RefCounted
## Persistent player data and promotion rules. Items are indexed by family and
## slot. Picking up a duplicate can improve one entry, never grow the save.
const EQUIPMENT = ["剑", "戒", "衣", "佩"]
const RANKS = ["凡", "青", "玄", "绝", "仙"]
const SETS = [
	["听泉", "青芙", "绛云", "怀素"],
	["扶摇", "飞霞", "澄湖", "漱玉"],
	["流霜", "凌波", "衔月", "明珰"],
	["照夜", "云凰", "鹤唳", "白虹"],
	["赤霄", "朱雀", "九曜", "南明"],
]
const REALMS = ["炼气", "筑基", "金丹", "元婴", "化神"]
const ROBES = ["青玉行舟", "碧羽凌霄", "丹凤照夜", "月下霓裳", "金乌临世"]
const LEVELS = [1, 3, 8, 16, 28]
const DUTIES = ["松风初试", "竹海寻踪", "霞浦听潮", "九重问心"]
const TARGETS = [0, 6, 8, 0]
const REWARDS = [86, 188, 356, 888]
const MAX_SCORE = 550

var hp: int
var level = 1
var xp = 0
var funds = 0
var stage = 1
var best = 0
var kills = 0
var realm = 0
var robe_override = -1
var quest_count = 0
var quest_boss = false
var relics = 0
var realm_mask = 0
var dungeon_wins = 0
var record = 0
var gear = [0, 0, 0, 0]
var rarity = [0, 0, 0, 0]
var pins = [false, false, false, false]
var temper = [0, 0, 0, 0]
var locker = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
var last_items = []
var pickups: Array[Dictionary] = []
var events: Array[Dictionary] = []


func attuned() -> int:
	var same = 0
	for i in 4:
		if gear[i] > 0:
			var n = 0
			for j in 4:
				if rarity[j] == rarity[i] and gear[j] > 0:
					n += 1
			same = maxi(same, n)
	return same


func pieces() -> int:
	return locker.size() - locker.count(0)


func max_health() -> int:
	return 425 + level * 24 + gear[2] * 7 + gear[1] * 2 + realm * 62


func attack() -> int:
	var base = 38 + level * 3 + gear[0] + int(gear[3] * .45) + realm * 6
	return roundi(base * (1.054 if attuned() >= 2 else 1.))


func defense() -> float:
	return minf(.489, gear[1] * .003 + gear[2] * .0022 + realm * .013)


func lucky() -> float:
	return minf(.53, .093 + gear[3] * .003 + (.072 if attuned() == 4 else .0) + .009 * realm)


func next_level() -> int:
	var mastery = maxi(0, level - 28)
	return 75 + level * 27 + 4 * mastery * mastery


func tag(i: int, r: int) -> String:
	return SETS[r][i] + EQUIPMENT[i]


func quest_hit(zone: int, leader: bool):
	if realm >= 4 or zone != realm:
		return
	if leader:
		quest_boss = true
	else:
		quest_count = mini(TARGETS[realm], quest_count + 1)


func ready() -> bool:
	if realm >= 4 or level < LEVELS[realm + 1] or not quest_boss:
		return false
	if realm == 1 and (relics & 1) == 0:
		return false
	if realm == 2 and (relics & 6) != 6:
		return false
	return quest_count >= TARGETS[realm]


func robe() -> int:
	return realm if robe_override < 0 else robe_override


func wear_robe(rank: int) -> bool:
	if rank < 0 or rank > realm:
		return false
	robe_override = -1 if rank == realm else rank
	return true


func promote() -> bool:
	if not ready():
		return false
	var reward = REWARDS[realm]
	realm += 1
	robe_override = -1
	funds += reward
	hp = max_health()
	quest_count = 0
	quest_boss = false
	events.append({"kind": "ascend", "rank": realm, "reward": reward})
	return true


func capacity(index: int, rank: int) -> int:
	var raw = locker[index * 5 + rank]
	return mini(raw + temper[index], MAX_SCORE) if raw > 0 else 0


static func best_rank(index: int, slots: Array) -> int:
	var result = -1
	var high = 0
	for j in 5:
		var score = slots[index * 5 + j]
		if score > 0 and score >= high:
			result = j
			high = score
	return result


func adjust_hp(prior: int):
	if hp > 0:
		# Keep the same life fraction even when an outfit would remove more than
		# the remaining HP. Round down so repeated swaps cannot create health.
		hp = clampi(floori(float(hp) * max_health() / prior), 1, max_health())


func wear(index: int, rank: int) -> bool:
	if index < 0 or index > 3 or rank < -1 or rank >= RANKS.size():
		return false
	var r = best_rank(index, locker) if rank == -1 else rank
	if r < 0 or capacity(index, r) == 0:
		return false
	var prior = max_health()
	pins[index] = rank != -1
	rarity[index] = r
	gear[index] = capacity(index, r)
	adjust_hp(prior)
	return true


func forge_cost(slot: int) -> int:
	return 40 + gear[slot] * 2


func refine(slot: int) -> bool:
	if slot < 0 or slot >= 4 or gear[slot] <= 0 or gear[slot] >= MAX_SCORE or temper[slot] >= 50:
		return false
	var cost = forge_cost(slot)
	if funds < cost:
		return false
	var prior = max_health()
	funds -= cost
	temper[slot] += 1
	gear[slot] += 1
	adjust_hp(prior)
	return true


func collect(item: Dictionary, scores: Array, grades: Array, shelf: Array) -> bool:
	var i: int = item.slot
	var key: int = i * 5 + item.rank
	if item.rating <= shelf[key]:
		return false
	shelf[key] = item.rating
	if not pins[i] or scores[i] <= 0:
		grades[i] = best_rank(i, shelf)
	scores[i] = mini(MAX_SCORE, shelf[i * 5 + grades[i]] + temper[i])
	return true


func equip(item: Dictionary):
	var i: int = item.slot
	var prev = gear[i]
	var old_rank = rarity[i]
	var prior = max_health()
	var fresh = collect(item, gear, rarity, locker)
	var improved = old_rank != rarity[i] or gear[i] != prev
	if fresh:
		adjust_hp(prior)
	else:
		funds += item.rating
	var receipt = {
		"kind": "gear",
		"id": item.id,
		"slot": i,
		"rank": item.rank,
		"rating": item.rating,
		"improved": improved,
		"stored": fresh,
		"delta": gear[i] - prev
	}
	last_items.push_front(receipt)
	if last_items.size() > 6:
		last_items.pop_back()
	events.append(receipt)


func settle():
	for item in pickups:
		equip(item)
	pickups.clear()


func snapshot() -> Dictionary:
	# Credit already earned drops even if the app closes during their flight.
	var scores = gear.duplicate()
	var grades = rarity.duplicate()
	var shelf = locker.duplicate()
	var jade = funds
	for item in pickups:
		if not collect(item, scores, grades, shelf):
			jade += item.rating
	return {
		"format": 2,
		"level": level,
		"xp": 0 if level == 99 else xp,
		"funds": jade,
		"stage": stage,
		"kills": kills,
		"best": best,
		"gear": scores,
		"rarity": grades,
		"locker": shelf,
		"pins": pins.duplicate(),
		"temper": temper.duplicate(),
		"realm": realm,
		"robe": robe(),
		"quest_count": quest_count,
		"quest_boss": quest_boss,
		"relics": relics,
		"realm_mask": realm_mask,
		"dungeon_wins": dungeon_wins,
		"record": record,
	}


static func number(value) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and floor(value) == value


static func table(data: Dictionary, key: String, n: int, maximum: int) -> bool:
	if not data.get(key) is Array or data[key].size() != n:
		return false
	for v in data[key]:
		if not number(v) or v < 0 or v > maximum:
			return false
	return true


func restore(data: Dictionary) -> bool:
	var modern = data.get("format") == 2
	if not modern and data.get("format") != 1:
		return false
	for k in ["level", "xp", "funds", "stage", "kills", "best"]:
		if not number(data.get(k)):
			return false
	if not table(data, "gear", 4, MAX_SCORE) or not table(data, "rarity", 4, 4):
		return false
	if modern:
		for k in ["realm", "quest_count", "relics", "realm_mask", "dungeon_wins", "record"]:
			if not number(data.get(k)) or data[k] < 0:
				return false
		if data.realm > 4 or not data.get("quest_boss") is bool:
			return false
		# Saves made before cosmetic selection always wore the highest earned robe.
		var appearance = data.get("robe", data.realm)
		if not number(appearance) or appearance < 0 or appearance > data.realm:
			return false
		if not table(data, "locker", 20, MAX_SCORE) or not table(data, "temper", 4, 50):
			return false
		if not data.get("pins") is Array or data.pins.size() != 4:
			return false
		for i in 4:
			if not data.pins[i] is bool:
				return false
			var raw = int(data.locker[i * 5 + int(data.rarity[i])])
			var score = mini(MAX_SCORE, raw + int(data.temper[i])) if raw else 0
			if score != int(data.gear[i]):
				return false
	level = clampi(int(data.level), 1, 99)
	xp = 0 if level == 99 else clampi(int(data.xp), 0, next_level() - 1)
	funds = clampi(int(data.funds), 0, 999999999)
	kills = clampi(int(data.kills), 0, 999999999)
	stage = clampi(int(data.stage), 1, 9999)
	best = clampi(int(data.best), 0, 9999)
	locker.fill(0)
	if modern:
		for i in 20:
			locker[i] = int(data.locker[i])
	for i in 4:
		gear[i] = int(data.gear[i])
		rarity[i] = int(data.rarity[i])
		pins[i] = data.pins[i] if modern else false
		temper[i] = int(data.temper[i]) if modern else 0
		if not modern:
			locker[i * 5 + rarity[i]] = gear[i]
	realm = int(data.realm) if modern else 0
	wear_robe(int(data.get("robe", realm)) if modern else 0)
	quest_count = mini(int(data.quest_count), 99) if modern else 0
	quest_boss = data.quest_boss if modern else best > 0
	relics = int(data.relics) & 7 if modern else 0
	realm_mask = int(data.realm_mask) & 31 if modern else 0
	dungeon_wins = mini(int(data.dungeon_wins), 999999) if modern else 0
	record = mini(int(data.record), 999999) if modern else 0
	hp = max_health()
	return true


func discover(index: int) -> bool:
	if index < 0 or index > 2 or (relics & (1 << index)) != 0:
		return false
	relics |= 1 << index
	funds += 35
	events.append({"kind": "discover", "index": index})
	return true


func price(rank: int) -> int:
	return [55, 115, 235, 426, 1080][rank]


func make_score(rank: int) -> int:
	return mini(MAX_SCORE, 5 + level + 2 * maxi(stage, realm * 4) + 3 * rank)


func craft(slot: int, rank: int) -> bool:
	if slot < 0 or slot > 3 or rank < 0 or rank > realm:
		return false
	var score = make_score(rank)
	if score <= locker[slot * 5 + rank] or funds < price(rank):
		return false
	funds -= price(rank)
	equip({"id": -1, "slot": slot, "rank": rank, "rating": score})
	return true
