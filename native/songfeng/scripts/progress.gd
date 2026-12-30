extends RefCounted
## Persistent player data and promotion rules. Items are indexed by family and
## slot. Picking up a duplicate can improve one entry, never grow the save.
const EQUIPMENT = ["剑", "戒", "衣", "佩"]
const RANKS = ["凡", "青", "玄", "绝", "仙"]
const Treasures = preload("res://scripts/treasures.gd")
const SETS = Treasures.CATALOGUE[0]
const ITEM_COUNT = Treasures.COUNT
const REALMS = ["炼气", "筑基", "金丹", "元婴", "化神", "炼虚", "合体", "大乘", "渡劫"]
const ROBES = ["青玉行舟", "碧羽凌霄", "丹凤照夜", "月下霓裳", "金乌临世", "青霄听雨", "绛雪流霞", "太清鹤影", "紫极星阙"]
const LEVELS = [1, 3, 8, 16, 28, 42, 60, 78, 96]
const DUTIES = ["松风初试", "竹海寻踪", "霞浦听潮", "九重问心", "雷雨问心", "星火归身", "鹤游人间", "九霄渡劫"]
const TARGETS = [0, 6, 8, 0]
const REWARDS = [86, 188, 356, 888, 1288, 1888, 2888, 3888]
const MAX_SCORE = 550

const Chronicle = preload("res://scripts/chronicle.gd")
var journal = Chronicle.new()
const Immortal = preload("res://scripts/immortal.gd")
var immortal = Immortal.new()
const Patrol = preload("res://scripts/patrol.gd")
var patrol = Patrol.new()
const Cultivation = preload("res://scripts/cultivation.gd")
var arts = Cultivation.new()
const Runes = preload("res://scripts/runes.gd")
var runes = Runes.new()
const Exploration = preload("res://scripts/exploration.gd")
var wild = Exploration.new()
const Fashion = preload("res://scripts/fashion.gd")
var fashion = Fashion.new()
const Story = preload("res://scripts/story.gd")
var story = Story.new()
const Awakening = preload("res://scripts/awakening.gd")
var awakening = Awakening.new()
const Hunts = preload("res://scripts/hunts.gd")
var hunts = Hunts.new()
const Ascent = preload("res://scripts/ascension.gd")
var ascent = Ascent.new()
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
var families = [0, 0, 0, 0]
var locker = Treasures.blanks(ITEM_COUNT)
var marks = Treasures.blanks(ITEM_COUNT)
var seals = Treasures.blanks(Treasures.CATALOGUE.size())
var dust = 0
var gems = [0, 0, 0, 0]
var gem_levels = [0, 0, 0, 0]
var last_items = []
var pickups: Array[Dictionary] = []
var events: Array[Dictionary] = []


func set_count(family: int, grade = -1) -> int:
	var count = 0
	for i in 4:
		if gear[i] > 0 and families[i] == family and (family != 0 or grade == -1 or rarity[i] == grade):
			count += 1
	return count


func attuned() -> int:
	var same = 0
	for i in 4:
		if gear[i] > 0:
			same = maxi(same, set_count(families[i], rarity[i]))
	return same


func complete(family: int) -> bool:
	return families[0] == family and set_count(family, rarity[0]) == 4


func pieces() -> int:
	return locker.size() - locker.count(0)


func worn_mark(i: int) -> int:
	return marks[Treasures.key(i, rarity[i], families[i])]


func stat(kind: int) -> int:
	var points = 0
	for i in 4:
		if gear[i] <= 0:
			continue
		var mark = worn_mark(i)
		if mark and Treasures.kind(mark) == kind:
			points += Treasures.strength(mark) * [0, 1, 2, 1, 1, 3][kind]
		if gems[i] == kind:
			points += gem_levels[i] * [0, 2, 4, 2, 1][kind]
	return points


func max_health() -> int:
	var base = 425 + level * 24 + gear[2] * 7 + gear[1] * 2 + realm * 62
	return roundi(base * (1. + stat(2) * .01 + (.24 if complete(6) else .18 if complete(10) else .0)))


func attack() -> int:
	var base = 38 + level * 3 + gear[0] + int(gear[3] * .45) + realm * 6
	var bonus = .054 if attuned() >= 2 else .0
	if arts.meals[0] > 0:
		bonus += .25
	if complete(3):
		bonus += .12
	if complete(9):
		bonus += .22
	return roundi(base * (1. + bonus + .01 * stat(1)))


func defense() -> float:
	var armour = minf(.489, gear[1] * .003 + gear[2] * .0022 + realm * .013)
	if arts.focus == 1:
		armour += .06 + .012 * arts.mastery[0]
	return minf(.72, armour + stat(4) * .01 + (.08 if complete(10) else 0.))


func lucky() -> float:
	var base = minf(.53, .093 + gear[3] * .003 + .009 * realm)
	return minf(.88, base + stat(3) * .01 + (.072 if complete(0) else .15 if complete(4) else .0))


func next_level() -> int:
	var mastery = maxi(0, level - 28)
	return 75 + level * 27 + maxi(0, level - 3) * 33 + mastery * (66 + 18 * mastery)


func tag(i: int, r: int, family = 0) -> String:
	return Treasures.CATALOGUE[family][r][i] + EQUIPMENT[i]


func set_ordeal(enabled: bool) -> bool:
	if enabled and (not journal.cleared() or level < 85):
		return false
	journal.ordeal = enabled
	return true


func quest_hit(zone: int, leader: bool):
	if realm >= 4 or zone != realm:
		return
	if leader:
		quest_boss = true
	else:
		quest_count = mini(TARGETS[realm], quest_count + 1)


func ready() -> bool:
	if realm >= 4:
		return realm < 8 and ascent.wins[realm - 4] > 0 and ascent.allowed(self, realm - 4)
	if level < LEVELS[realm + 1] or not quest_boss:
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
	if realm >= 5:
		fashion.remove()
		awakening.current = -1
	funds += reward
	hp = max_health()
	quest_count = 0
	quest_boss = false
	events.append({"kind": "ascend", "rank": realm, "reward": reward})
	return true


func capacity(index: int, rank: int, family = 0) -> int:
	var raw = locker[Treasures.key(index, rank, family)]
	return mini(raw + temper[index], MAX_SCORE) if raw > 0 else 0


static func best_key(index: int, slots: Array) -> int:
	var result = -1
	var high = 0
	for family in Treasures.CATALOGUE.size():
		for j in 5:
			var key = Treasures.key(index, j, family)
			var score = slots[key]
			if score > high or (score == high and score > 0 and j >= result % 5):
				result = key
				high = score
	return result


func adjust_hp(prior: int):
	if hp > 0:
		# Keep the same life fraction even when an outfit would remove more than
		# the remaining HP. Round down so repeated swaps cannot create health.
		hp = clampi(floori(float(hp) * max_health() / prior), 1, max_health())


func wear(index: int, rank: int, family = 0) -> bool:
	if (
		index < 0
		or index > 3
		or rank < -1
		or rank >= RANKS.size()
		or family < 0
		or family >= Treasures.CATALOGUE.size()
	):
		return false
	var key = best_key(index, locker) if rank == -1 else Treasures.key(index, rank, family)
	if key < 0 or locker[key] == 0:
		return false
	var prior = max_health()
	pins[index] = rank != -1
	rarity[index] = key % 5
	families[index] = floori(key * .05)
	gear[index] = capacity(index, rarity[index], families[index])
	adjust_hp(prior)
	return true


# Select every piece before touching the loadout. This prevents a partial
# swap from clearing pins and rounds health once across the whole outfit.
func wear_set(family: int, grade: int) -> bool:
	if family < -1 or family >= Treasures.SCHOOLS.size() or grade < 0 or grade > 4:
		return false
	var chosen = []
	for i in 4:
		var key = -1
		if family == -1:
			key = best_key(i, locker)
		elif family == 0:
			key = Treasures.key(i, grade, 0)
		else:
			for j in 5:
				var n = Treasures.key(i, j, family)
				if key < 0 or locker[n] >= locker[key]:
					key = n
		if family >= 0 and (key < 0 or not locker[key]):
			return false
		chosen.append(key)
	var prior = max_health()
	for i in 4:
		var key = chosen[i]
		pins[i] = family >= 0
		if key >= 0:
			families[i] = floori(key * .05)
			rarity[i] = key % 5
			gear[i] = capacity(i, rarity[i], families[i])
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


func gem_cost(slot: int, gem: int) -> int:
	if gems[slot] != 0 and gems[slot] != gem:
		return 1
	return [2, 5, 10, 18, 30, 0][gem_levels[slot]]


func socket(slot: int, gem: int) -> bool:
	if slot < 0 or slot > 3 or gem < 1 or gem > 4 or not gear[slot]:
		return false
	var cost = gem_cost(slot, gem)
	if cost <= 0 or dust < cost:
		return false
	var prior = max_health()
	dust -= cost
	if gems[slot] == 0 or gems[slot] == gem:
		gem_levels[slot] += 1
	gems[slot] = gem
	adjust_hp(prior)
	return true


func inscribe(slot: int, kind: int) -> bool:
	if slot < 0 or slot > 3 or kind < 1 or kind > 5 or not gear[slot]:
		return false
	var f = families[slot]
	var key = Treasures.key(slot, rarity[slot], f)
	if seals[f] < 2 or Treasures.kind(marks[key]) == kind:
		return false
	var prior = max_health()
	seals[f] -= 2
	marks[key] = (maxi(rarity[slot] + 1, Treasures.strength(marks[key])) - 1) * 5 + kind
	pins[slot] = true
	adjust_hp(prior)
	return true


func collect(
	item: Dictionary, scores: Array, grades: Array, shelf: Array, styles: Array, traits: Array
) -> bool:
	var i: int = item.slot
	var key = Treasures.key(i, item.rank, item.get("family", 0))
	if item.rating <= shelf[key]:
		return false
	var held = Treasures.key(i, grades[i], styles[i])
	shelf[key] = item.rating
	# A pinned piece inherits its chosen inscription even when the base rating is raised.
	if not traits[key] or ((not pins[i] or key != held) and not awakening.protects(key)):
		traits[key] = item.get("mark", 0)
	if not pins[i] or scores[i] <= 0:
		held = best_key(i, shelf)
		grades[i] = held % 5
		styles[i] = floori(held * .05)
	scores[i] = mini(MAX_SCORE, shelf[held] + temper[i])
	return true


func equip(item: Dictionary):
	var i: int = item.slot
	var prev = gear[i]
	var old_rank = rarity[i]
	var old_style = families[i]
	var prior = max_health()
	Awakening.stamp(awakening.insignia, item)
	var fresh = collect(item, gear, rarity, locker, families, marks)
	var improved = old_rank != rarity[i] or old_style != families[i] or gear[i] != prev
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
		"family": item.get("family", 0),
		"mark": item.get("mark", 0),
		"imprint": item.get("imprint", 0),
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
	var styles = families.duplicate()
	var traits = marks.duplicate()
	var jade = funds
	for item in pickups:
		if not collect(item, scores, grades, shelf, styles, traits):
			jade += item.rating
	return {
		"format": 3,
		"journal": journal.snapshot(),
		"immortal": immortal.snapshot(),
		"patrol": patrol.snapshot(),
		"arts": arts.snapshot(),
		"runes": runes.snapshot(),
		"wild": wild.snapshot(),
		"fashion": fashion.snapshot(),
		"story": story.snapshot(),
		"awakening": awakening.snapshot(pickups),
		"hunts": hunts.snapshot(),
		"ascent": ascent.snapshot(),
		"families": styles,
		"marks": traits,
		"seals": seals.duplicate(),
		"dust": dust,
		"gems": gems.duplicate(),
		"gem_levels": gem_levels.duplicate(),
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


static func valid_treasury(data: Dictionary) -> bool:
	var n = Treasures.CATALOGUE.size()
	if not table(data, "families", 4, n - 1) or not table(data, "marks", ITEM_COUNT, 25):
		return false
	if (
		not table(data, "seals", n, 999999999)
		or not table(data, "gems", 4, 4)
		or not table(data, "gem_levels", 4, 5)
	):
		return false
	if not number(data.get("dust")) or data.dust < 0 or data.dust > 999999999:
		return false
	for i in 4:
		if (data.gems[i] == 0) != (data.gem_levels[i] == 0) or (data.gems[i] > 0 and data.gear[i] == 0):
			return false
	for k in ITEM_COUNT:
		if data.locker[k] == 0 and data.marks[k] > 0:
			return false
	return true


static func unpack(values: Array) -> Array:
	return values.map(func(v): return int(v))


# 1.7 and earlier format-three arrays are a strict prefix of 1.8.
# Only extend a complete old layout and never mutate the caller's backup.
static func extend_legacy(old: Dictionary) -> Dictionary:
	var d = old.duplicate(true)
	if not d.get("journal") is Dictionary:
		return {}
	for key in [
		"locker", "marks", "seals", "insignia", "wins", "records", "ordeals", "fastest", "encounters"
	]:
		var owner = d
		var n = 200
		var size = ITEM_COUNT
		if key == "seals":
			n = 10
			size = Treasures.CATALOGUE.size()
		elif key == "insignia":
			if not d.has("awakening"):
				continue
			if not d.awakening is Dictionary:
				return {}
			owner = d.awakening
		elif key not in ["locker", "marks"]:
			owner = d.journal
			n = 75 if key == "encounters" else 15
			size = 105 if key == "encounters" else 21
		if not owner.get(key) is Array or owner[key].size() != n:
			return {}
		owner[key].append_array(Treasures.blanks(size - n))
	d.immortal = Immortal.new().snapshot()
	return d


func restore(data: Dictionary) -> bool:
	if data.get("format") == 3 and not data.has("immortal"):
		data = extend_legacy(data)
	var expanded = data.get("format") == 3
	var modern = expanded or data.get("format") == 2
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
		if data.realm >= REALMS.size() or not data.get("quest_boss") is bool:
			return false
		var appearance = data.get("robe", data.realm)
		if not number(appearance) or appearance < 0 or appearance > data.realm:
			return false
		if (
			not table(data, "locker", ITEM_COUNT if expanded else 20, MAX_SCORE)
			or not table(data, "temper", 4, 50)
		):
			return false
		if expanded and not valid_treasury(data):
			return false
		if not data.get("pins") is Array or data.pins.size() != 4:
			return false
		for i in 4:
			if not data.pins[i] is bool:
				return false
			var family = int(data.families[i]) if expanded else 0
			var raw = int(data.locker[Treasures.key(i, int(data.rarity[i]), family)])
			var score = mini(MAX_SCORE, raw + int(data.temper[i])) if raw else 0
			if score != int(data.gear[i]):
				return false
	var chapter = Chronicle.new()
	if not chapter.read(data, self):
		return false
	var training = Cultivation.new()
	if not training.read(data, self, chapter):
		return false
	var circuit = Patrol.new()
	if not circuit.read(data, self, chapter):
		return false
	var engravings = Runes.new()
	if not engravings.read(data, self):
		return false
	var outskirts = Exploration.new()
	if not outskirts.read(data, self):
		return false
	var tale = Story.new()
	if not tale.read(data, self, chapter, outskirts):
		return false
	var heaven = Immortal.new()
	if not heaven.read(data, self):
		return false
	var outfits = Fashion.new()
	if not outfits.read(data, self, outskirts, tale, heaven, chapter):
		return false
	var schools = Awakening.new()
	if not schools.read(data, self, chapter, outfits):
		return false
	var contracts = Hunts.new()
	if not contracts.read(data, self):
		return false
	var path = Ascent.new()
	if not path.read(data, self, chapter, contracts, tale):
		return false
	immortal = heaven
	ascent = path
	hunts = contracts
	awakening = schools
	story = tale
	fashion = outfits
	wild = outskirts
	runes = engravings
	patrol = circuit
	arts = training
	journal = chapter
	# All validation precedes assignment so a rejected primary cannot leak into a backup.
	families = unpack(data.families) if expanded else Treasures.blanks(4)
	marks = unpack(data.marks) if expanded else Treasures.blanks(ITEM_COUNT)
	seals = unpack(data.seals) if expanded else Treasures.blanks(Treasures.CATALOGUE.size())
	gems = unpack(data.gems) if expanded else Treasures.blanks(4)
	gem_levels = unpack(data.gem_levels) if expanded else Treasures.blanks(4)
	dust = int(data.dust) if expanded else 0
	level = clampi(int(data.level), 1, 99)
	xp = 0 if level == 99 else clampi(int(data.xp), 0, next_level() - 1)
	funds = clampi(int(data.funds), 0, 999999999)
	kills = clampi(int(data.kills), 0, 999999999)
	stage = clampi(int(data.stage), 1, 9999)
	best = clampi(int(data.best), 0, 9999)
	locker.fill(0)
	if modern:
		for i in data.locker.size():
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
	realm_mask = int(data.realm_mask) & 32767 if modern else 0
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


func seal_price(rank: int, family = 0) -> int:
	return 0 if family == 0 else [1, 2, 3, 5, 12][rank]


func price(rank: int, family = 0) -> int:
	var base = [55, 115, 235, 426, 1080][rank]
	return base + Treasures.LEVELS[family] * rank * 2 if family > 0 else base


func make_score(rank: int, family = 0) -> int:
	if family == 0:
		return 5 + level + 2 * mini(45, maxi(mini(level, stage), realm * 4)) + 3 * rank
	var item_level = mini(
		level, Treasures.LEVELS[family] + [0, 12, 23, 67, 16, 17, 19, 25, 27, 21, 51, 42, 33][family]
	)
	return 5 + item_level * 3 + rank * (4 + floori(item_level * .10)) + (9 if family >= 4 else 0)


func craft(slot: int, rank: int, family = 0) -> bool:
	if (
		slot < 0
		or slot > 3
		or rank < 0
		or rank > realm
		or rank >= RANKS.size()
		or family < 0
		or family >= seals.size()
	):
		return false
	if (
		realm < Treasures.REALMS[family]
		or level < Treasures.LEVELS[family]
		or seals[family] < seal_price(rank, family)
	):
		return false
	var score = make_score(rank, family)
	if score <= locker[Treasures.key(slot, rank, family)] or funds < price(rank, family):
		return false
	funds -= price(rank, family)
	seals[family] -= seal_price(rank, family)
	equip(
		{
			"id": -1,
			"slot": slot,
			"rank": rank,
			"rating": score,
			"family": family,
			"mark": rank * 5 + 1 if family else 0
		}
	)
	return true


func choose_partner(index: int) -> bool:
	if index < 0 or index > 3 or (index and not journal.wins[Cultivation.KEYS[index]]):
		return false
	arts.pet = index
	return true


func choose_focus(index: int) -> bool:
	if index < 0 or index > 3 or (index and not journal.wins[Cultivation.SANCTUMS[index]]):
		return false
	arts.focus = index
	return true


func enhance_focus() -> bool:
	var cost = arts.focus_cost()
	if cost <= 0 or arts.cores < cost:
		return false
	arts.cores -= cost
	arts.mastery[arts.focus - 1] += 1
	return true


func brew(index: int) -> bool:
	if index < 0 or index > 2 or arts.herbs < Cultivation.COSTS[index]:
		return false
	arts.herbs -= Cultivation.COSTS[index]
	arts.pills[index] += 1
	return true


func take(index: int) -> bool:
	if index < 1 or index > 2 or arts.pills[index] <= 0 or arts.meals[index - 1] > 0:
		return false
	arts.pills[index] -= 1
	arts.meals[index - 1] = 40 if index == 1 else 60
	return true
