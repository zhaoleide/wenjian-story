extends RefCounted
## Tracks area clears and local discoveries independently of the current hunt.
const Atlas = preload("res://scripts/atlas.gd")
const Treasures = preload("res://scripts/treasures.gd")
var wins = Treasures.blanks(21)
var records = Treasures.blanks(21)
var ordeals = Treasures.blanks(21)
var fastest = Treasures.blanks(21)
var encounters = Treasures.blanks(105)
var secrets = 0
var ordeal = false
var wish = -1


func track(family: int, part: int) -> bool:
	if family < 0 or family >= Treasures.SCHOOLS.size() or part < 0 or part >= 4:
		return false
	var key = family * 4 + part
	wish = -1 if wish == key else key
	return true


func target(zone: int) -> int:
	if wish < 0 or zone < 0 or zone >= Atlas.LOOT.size() or Atlas.LOOT[zone] != floori(wish * .25):
		return -1
	return wish % 4


func remaining(zone: int, hard: bool) -> int:
	return 3 - (ordeals if hard else wins)[zone] % 3


func total(hard: bool) -> int:
	var n = 0
	for area in Atlas.CAMPAIGN:
		if (ordeals if hard else wins)[area] > 0:
			n += 1
	return n


func discovered() -> int:
	var n = 0
	for area in Atlas.CAMPAIGN:
		for species in 5:
			if encounters[area * 5 + species] > 0:
				n += 1
	return n


func has_keys() -> bool:
	for area in Atlas.CAMPAIGN:
		if area != 14 and wins[area] < 1:
			return false
	return true


func cleared() -> bool:
	return wins[14] > 0 and has_keys()


func best_time(zone: int) -> int:
	return (fastest if ordeal else records)[zone]


func victory(zone: int, elapsed: int) -> bool:
	var tally = ordeals if ordeal else wins
	var book = fastest if ordeal else records
	tally[zone] += 1
	if elapsed > 0 and (book[zone] == 0 or elapsed < book[zone]):
		book[zone] = elapsed
	return tally[zone] == 1


func snapshot() -> Dictionary:
	return {
		"wins": wins.duplicate(),
		"records": records.duplicate(),
		"ordeals": ordeals.duplicate(),
		"fastest": fastest.duplicate(),
		"encounters": encounters.duplicate(),
		"secrets": secrets,
		"ordeal": ordeal,
		"wish": wish
	}


func read(data: Dictionary, profile) -> bool:
	if data.get("format") != 3:
		var realm = int(data.get("realm", 0))
		for k in 3:
			# The old quest flag is proof of a boss kill even before promotion.
			wins[k] = int(k < realm or (k == realm and data.get("quest_boss", false)))
		wins[0] = maxi(wins[0], maxi(0, int(data.best)))
		wins[3] = int(data.get("dungeon_wins", 0))
		records[3] = int(data.get("record", 0))
		for i in 4:
			encounters[i * 5 + 2] = wins[i]
		return true
	var book = data.get("journal")
	if not book is Dictionary or not book.get("ordeal") is bool:
		return false
	for key in ["wins", "records", "ordeals", "fastest", "encounters"]:
		if not profile.table(book, key, 105 if key == "encounters" else 21, 999999999):
			return false
		set(key, profile.unpack(book[key]))
	if not profile.number(book.get("secrets")) or book.secrets < 0 or book.secrets > 1023:
		return false
	var chosen = book.get("wish", -1)
	if not profile.number(chosen) or chosen < -1 or chosen >= Treasures.SCHOOLS.size() * 4:
		return false
	wish = int(chosen)
	secrets = int(book.secrets)
	ordeal = book.ordeal
	return not (wins[14] > 0 and not has_keys()) and (not ordeal or (cleared() and data.level >= 85))
