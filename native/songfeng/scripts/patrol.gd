extends RefCounted
## A user-specified loop through previously conquered areas. Only the preset is
## saved. Live counters and the transfer clock belong to this combat session.
const Atlas = preload("res://scripts/atlas.gd")
const QUOTAS = [1, 3, 5]
const TRANSIT = 2.06
var route = []
var quota = 3
var index = -1
var done = 0
var laps = 0
var delay = -1.


func available(zone: int, g) -> bool:
	return (
		(zone in Atlas.FIELDS or Atlas.dungeon(zone))
		and Atlas.can_enter(zone, g)
		and g.journal.wins[zone] > 0
	)


func launch(g, selection: Array, limit: int) -> bool:
	if g.realm < 4 or selection.size() < 2 or not limit in QUOTAS:
		return false
	var proposed = []
	for zone in selection:
		if not g.number(zone) or zone in proposed or not available(int(zone), g):
			return false
		proposed.append(int(zone))
	route = proposed
	quota = limit
	stop()
	index = 0
	return true


func stop():
	index = -1
	done = 0
	laps = 0
	delay = -1.


func active() -> bool:
	return index >= 0


func current() -> int:
	return route[index] if active() else -1


func following() -> int:
	return route[(index + 1) % route.size()] if active() else -1


func finish(won: bool):
	if not active() or leaving():
		return
	if won:
		done += 1
	# Never loop on a timed-out dungeon or spend the quota without a victory.
	if not won or done >= quota:
		delay = TRANSIT


func leaving() -> bool:
	return delay >= .0


func ready() -> bool:
	return delay == .0


func advance() -> int:
	if not ready():
		return -1
	delay = -1.
	done = 0
	index = (index + 1) % route.size()
	if not index:
		laps += 1
	return current()


func snapshot() -> Dictionary:
	return {"route": route.duplicate(), "quota": quota}


func read(data: Dictionary, profile, book) -> bool:
	if data.get("format") != 3 or not data.has("patrol"):
		return true
	var raw = data.patrol
	if (
		not raw is Dictionary
		or not raw.get("route") is Array
		or not profile.number(raw.get("quota"))
		or int(raw.quota) not in QUOTAS
	):
		return false
	if raw.route.size() == 1 or raw.route.size() > 13:
		return false
	quota = int(raw.quota)
	for value in raw.route:
		if not profile.number(value) or data.realm < 4:
			return false
		var z = int(value)
		if (
			(z not in Atlas.FIELDS and not Atlas.dungeon(z))
			or z in route
			or not book.wins[z]
			or data.level < Atlas.REQUIRED[z]
		):
			return false
		route.append(z)
	return true
