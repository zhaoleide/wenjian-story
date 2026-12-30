extends RefCounted
## Permanent progress is one bit per address. Navigation and training live only
## for the current visit. Keep their IDs outside the range of field encounters.
const W = preload("res://scripts/wards.gd")
const START = 30
const YARD = 6
const SESSION = 30.
const SERVICE = [
	"街巷图",
	"境界修行",
	"铸剑",
	"整理行囊",
	"试穿时装",
	"100 玉换 5 灵草",
	"试剑 30 秒",
	"切换流派",
	"锻造装备",
	"御剑出城",
	"切换昼夜",
	"饮茶凝神",
	"留影",
	"山海舆图",
	"研习功法",
	"赏灯入夜"
]
const ACTIONS = [
	"street",
	"realm",
	"shelf",
	"gear",
	"fashion",
	"",
	"",
	"schools",
	"shelf",
	"soar",
	"night",
	"",
	"photo",
	"map",
	"arts",
	"night"
]
var lanterns = 0
var drill = .0
var damage = 0


func read(value, g) -> bool:
	if not g.number(value) or value < 0 or value >= 1 << W.STOPS.size():
		return false
	lanterns = int(value)
	return true


func valid(id: int) -> bool:
	return id >= START and id < START + W.STOPS.size()


func done(i: int) -> bool:
	return i >= 0 and bool(lanterns & (1 << i))


func total() -> int:
	var count = 0
	for i in W.STOPS.size():
		count += int(done(i))
	return count


func near(g) -> int:
	if g.zone != 4:
		return -1
	var nearest = -1
	var limit = 4.25 * 4.25
	for i in W.STOPS.size():
		var d = g.pos.distance_squared_to(W.STOPS[i])
		if d < limit:
			limit = d
			nearest = i
	return nearest


func visit(g):
	var i = near(g)
	if i < 0 or done(i):
		return
	lanterns |= 1 << i
	var n = total()
	var silk = 6 if n == W.STOPS.size() else 2 if n % 4 == 0 else 0
	var jade = n * 12 if silk else 0
	g.wild.silk = mini(999999999, g.wild.silk + silk)
	g.funds = mini(999999999, g.funds + jade)
	g.events.append({"kind": "lampvisit", "at": g.pos, "place": i, "count": n, "silk": silk, "jade": jade})


func label(i: int, night: bool) -> String:
	if drill > 0.:
		return "结束试剑"
	if i == 15 and night:
		return "赏灯迎晓"
	return SERVICE[i] if i >= 0 else "街巷图"


func service(app):
	var g = app.game
	if g.wild.walking():
		app.tap("auto")
		return
	if drill > .0:
		g.end_drill()
		app.sync(.0)
		return
	var i = near(g)
	if i < 0:
		app.tap("street")
		return
	g.set_auto(false)
	match i:
		5:
			if g.funds < 100 or g.arts.herbs > 999999994:
				app.hud.notice("灵玉不足或灵草已满")
				return
			g.funds -= 100
			g.arts.herbs += 5
			app.hud.notice("购得 5 份灵草    ·    剩余 %d 灵玉" % g.funds)
			app.profile.write(g)
		YARD:
			if g.start_drill():
				app.sync(.0)
				app.look_around(atan2(-g.face.x, -g.face.y))
				app.hud.notice("试剑开始   ·   雷诀与剑招均可施展", 1.55)
		11:
			g.arts.meals[1] = maxi(g.arts.meals[1], 10)
			app.hud.notice("一盏清茶    ·    凝神剩余 %d 斩" % g.arts.meals[1])
			app.profile.write(g)
		_:
			app.tap(ACTIONS[i])
