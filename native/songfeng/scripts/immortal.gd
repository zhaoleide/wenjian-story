extends RefCounted
## The seals of the three sky courts are separate from the fourteen mortal
## seals. Guest access never contributes a seal or an exploration bit.
const I = preload("res://scripts/firmament.gd")
const COUNT = 3
const ALL = (1 << 12) - 1
const Notes = preload("res://scripts/cloud_letters.gd")
var guest = false
var letters = 0
var lights = [0, 0, 0]
var clears = [0, 0, 0]
var lords = [0, 0, 0]


func snapshot() -> Dictionary:
	return {
		"lights": lights.duplicate(),
		"clears": clears.duplicate(),
		"lords": lords.duplicate(),
		"letters": letters
	}


func read(data: Dictionary, g) -> bool:
	if data.get("format") != 3:
		return true
	var d = data.get("immortal")
	if (
		not d is Dictionary
		or not g.table(d, "lights", 3, ALL)
		or not g.table(d, "clears", 3, ALL)
		or not g.table(d, "lords", 3, 999999999)
	):
		return false
	var mask = d.get("letters", 0)
	if not g.number(mask) or mask < 0 or mask > 511:
		return false
	letters = int(mask)
	lights = g.unpack(d.lights)
	clears = g.unpack(d.clears)
	lords = g.unpack(d.lords)
	for i in 9:
		if found(i) and not lit(Notes.district(i), Notes.SITES[i]):
			return false
	for i in 3:
		if clears[i] & ~lights[i]:
			return false
		if lords[i] > 0 and count(15 + i) < COUNT:
			return false
		if i and lights[i] and not lords[i - 1]:
			return false
	return true


func found(i: int) -> bool:
	return i >= 0 and i < 9 and (letters & (1 << i)) != 0


func pages() -> int:
	var total = 0
	for i in 9:
		total += int(found(i))
	return total


func afterword(g) -> bool:
	return letters == 511 and (g.journal.wins[20] > 0 or g.journal.ordeals[20] > 0)


func seals() -> int:
	return 3 - lords.count(0)


func arts() -> bool:
	return seals() == 3


func count(z: int) -> int:
	var n = 0
	for k in I.CAMPS.size():
		n += int((clears[z - 15] & (1 << k)) != 0)
	return n


func ready(z: int) -> bool:
	return guest or count(z) >= COUNT


func lit(z: int, i: int) -> bool:
	return i in I.CAMPS and (lights[z - 15] & (1 << I.CAMPS.find(i))) != 0


func won(z: int, i: int) -> bool:
	if i == I.LORD:
		return lords[z - 15] > 0
	return i in I.CAMPS and (clears[z - 15] & (1 << I.CAMPS.find(i))) != 0


func visit(z: int, i: int):
	if z in I.FIELDS and i in I.CAMPS:
		lights[z - 15] |= 1 << I.CAMPS.find(i)


func clear(z: int, i: int) -> bool:
	if i == I.LORD and ready(z):
		lords[z - 15] += 1
		return lords[z - 15] == 1
	if i not in I.CAMPS or won(z, i):
		return false
	visit(z, i)
	clears[z - 15] |= 1 << I.CAMPS.find(i)
	return true


func gate(z: int, journal) -> String:
	if guest:
		return ""
	match z:
		16, 18:
			if not lords[0]:
				return "击败太虚仙尊"
		17, 19:
			if not lords[1]:
				return "击败万剑道君"
		20:
			if not arts():
				return "三域仙印 %d/3" % seals()
			for hall in [18, 19]:
				if not (journal.wins[hall] or journal.ordeals[hall]):
					return "通关" + I.NAMES[hall - 15]
	return ""


func next_camp(z: int) -> int:
	if ready(z) and not won(z, I.LORD):
		return I.LORD
	for i in I.CAMPS:
		if not won(z, i):
			return i
	return I.LORD
