extends RefCounted
## Only completed duels are saved. The campaign, hunt and story ledgers supply
## their own evidence, including clears made before the player reached a gate.
const ARTS = ["踏虚双剑", "红莲照血", "鹤唳千锋", "九霄劫雷"]
const SITES = [6, 7, 8, 9]
const LIMITS = [75, 80, 90, 100]
const NAMES = ["听雨", "绛雪", "太清", "紫极"]
const TITLES = ["听雨 · 踏虚剑影", "绛雪 · 流火剑影", "太清 · 归鹤剑影", "紫极 · 渡劫剑影"]
const TONES = [Color("7effdf"), Color("ff735a"), Color("ffda7c"), Color("c794ff")]
const DETAILS = ["突进后双剑追斩最近的敌人", "命中引燃红莲，恢复自身气血", "击破架势时落下三柄金剑", "引爆雷印时追加三道劫雷"]
const HINTS = ["侧闪青锋，回身追击", "绕开火莲，留意脚下余烬", "避开交叉金芒，近身破势", "绕开雷池，侧闪三道劫雷"]
var wins = [0, 0, 0, 0]
var best = [0, 0, 0, 0]


func evidence(i: int, book, contracts, tale) -> Array:
	match i:
		0:
			return [["取得惊雷原首领印", book.wins[7] > 0], ["通关沉雷地宫", book.wins[12] > 0]]
		1:
			var count = 3 - contracts.wins.slice(0, 3).count(0)
			return [["平息三地星灾    %d / 3" % count, count == 3]]
		2:
			return [
				["集齐人间印    %d / 14" % book.total(false), book.cleared()], ["攻克天关一重", contracts.wins[3] > 0]
			]
		3:
			return [["通关人间终章「引灯」", tale.victories[0] > 0], ["攻克天关绝顶", contracts.wins[5] > 0]]
	return []


func tasks(g, i: int) -> Array:
	var lv = g.LEVELS[i + 5]
	var goals = [["角色达到 %d 级" % lv, g.level >= lv]]
	goals.append_array(evidence(i, g.journal, g.hunts, g.story))
	goals.append(["问心试剑    " + TITLES[i], wins[i] > 0])
	return goals


func allowed(g, i: int) -> bool:
	if i < 0 or i >= 4 or i + 4 > g.realm or g.level < g.LEVELS[i + 5]:
		return false
	return evidence(i, g.journal, g.hunts, g.story).all(func(goal): return goal[1])


func score(g, i: int, tenths: int) -> bool:
	if not allowed(g, i) or tenths < 1 or tenths > LIMITS[i] * 10:
		return false
	var first = wins[i] == 0
	if first or best[i] > tenths:
		best[i] = tenths
	wins[i] = mini(999999999, wins[i] + 1)
	return first


func snapshot() -> Dictionary:
	return {"wins": wins.duplicate(), "best": best.duplicate()}


func read(data: Dictionary, g, book, contracts, tale) -> bool:
	var rank = int(data.get("realm", 0))
	if not data.has("ascent"):
		return rank <= 4
	var d = data.ascent
	if (
		not d is Dictionary
		or not g.table(d, "wins", 4, 999999999)
		or not g.table(d, "best", 4, LIMITS[3] * 10)
	):
		return false
	wins = g.unpack(d.wins)
	best = g.unpack(d.best)
	for i in 4:
		if (wins[i] == 0) != (best[i] == 0) or best[i] > LIMITS[i] * 10:
			return false
		if not wins[i]:
			if rank > i + 4:
				return false
			continue
		if rank < i + 4 or data.level < g.LEVELS[i + 5]:
			return false
		if not evidence(i, book, contracts, tale).all(func(goal): return goal[1]):
			return false
	return true
