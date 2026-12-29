extends RefCounted
## The first fourteen seals belong to Chronicle. The story only records
## what was actually read and the player's new, separate finale records.
const Atlas = preload("res://scripts/atlas.gd")
const PAGES = 19
const RUNS = 7
const WISHES = [3, 8, 12]
const THRESHOLD = 15
const ENDING = 16
const LIMIT = 1200
const RECOMMENDED = [78, 82, 85, 88, 92, 96, 99]
const RANKS = ["引灯", "逐影", "问水", "照雪", "引霆", "燃星", "长明"]
var seen = 0
var vows = [0, 0, 0]
var victories = [0, 0, 0, 0, 0, 0, 0]
var best = [0, 0, 0, 0, 0, 0, 0]
var prize = 9


func decision(i: int) -> int:
	return WISHES.find(i)


func known(i: int) -> bool:
	return i >= 0 and i < PAGES and (seen & (1 << i)) != 0


func endings() -> int:
	return int(known(16)) + int(known(17)) + int(known(18))


func hidden(w) -> bool:
	return victories[0] > 0 and not vows.has(0) and w.total(Atlas.Country.TALE) == Atlas.FIELDS.size()


func permitted(book, w, i: int) -> bool:
	if i < 0 or i >= PAGES:
		return false
	if i == 0:
		return true
	if i < THRESHOLD:
		return book.wins[Atlas.CAMPAIGN[i - 1]] > 0
	if not book.cleared():
		return false
	if i == THRESHOLD:
		return true
	return hidden(w) if i == 18 else victories[0] > 0


func access(g, i: int) -> bool:
	return permitted(g.journal, g.wild, i)


func unfinished_wish() -> int:
	for p in WISHES:
		if not known(p):
			return p
	return -1


func pending_ending(g) -> int:
	if victories[0]:
		for p in range(ENDING, PAGES):
			if not known(p) and access(g, p):
				return p
	return -1


func mission(g) -> int:
	# Keep the map hint available for ongoing patrols and the hard campaign.
	if g.rite.active() or g.journal.ordeal or g.patrol.active() or not allowed(g, 0):
		return -1
	if not victories[0]:
		return 1
	if pending_ending(g) >= 0:
		return 2
	return 3 if not known(18) else -1


func next_page(g) -> int:
	for i in PAGES:
		if not known(i) and access(g, i):
			return i
	return THRESHOLD if g.journal.cleared() else 0


func finish(g, i: int, wish = 0) -> bool:
	if not access(g, i) or known(i):
		return false
	var n = decision(i)
	if n >= 0:
		if wish not in [1, 2]:
			return false
		vows[n] = wish
	elif wish:
		return false
	seen |= 1 << i
	g.arts.insight = mini(999999999, g.arts.insight + 2)
	return true


func highest() -> int:
	var i = victories.find(0)
	return i if i >= 0 else RUNS


func allowed(g, stage: int) -> bool:
	return (
		stage >= 0
		and stage < RUNS
		and g.journal.cleared()
		and g.realm == 4
		and g.level >= 78
		and stage <= highest()
	)


func score(stage: int, tenths: int) -> bool:
	if stage < 0 or stage >= RUNS or stage > highest() or tenths < 1 or tenths > LIMIT:
		return false
	victories[stage] = mini(999999999, victories[stage] + 1)
	if best[stage] == 0 or best[stage] > tenths:
		best[stage] = tenths
	return victories[stage] == 1


func snapshot() -> Dictionary:
	return {
		"seen": seen,
		"vows": vows.duplicate(),
		"victories": victories.duplicate(),
		"best": best.duplicate(),
		"prize": prize
	}


func read(data: Dictionary, g, journal, w) -> bool:
	if not data.has("story"):
		return true
	var d = data.story
	if not d is Dictionary or not g.number(d.get("seen")) or d.seen < 0 or d.seen >= (1 << PAGES):
		return false
	if not g.number(d.get("prize")) or d.prize < 0 or d.prize >= g.Treasures.SCHOOLS.size():
		return false
	if (
		not g.table(d, "vows", WISHES.size(), 2)
		or not g.table(d, "victories", RUNS, 999999999)
		or not g.table(d, "best", RUNS, LIMIT)
	):
		return false
	seen = int(d.seen)
	prize = int(d.prize)
	vows = g.unpack(d.vows)
	best = g.unpack(d.best)
	victories = g.unpack(d.victories)
	for j in WISHES.size():
		if known(WISHES[j]) != (vows[j] != 0):
			return false
	for j in RUNS:
		if (victories[j] > 0) != (best[j] > 0) or (j > 0 and victories[j] > 0 and victories[j - 1] == 0):
			return false
	if victories[0] > 0 and (not journal.cleared() or data.level < 78 or data.get("realm", 0) != 4):
		return false
	for i in PAGES:
		if known(i) and not permitted(journal, w, i):
			return false
	return true
