extends RefCounted
## Only appearance and saved dye swatches live here. No item score or
## combat calculation depends on whether the player wears a costume.
const C = preload("res://scripts/country.gd")
const NAMES = ["烟雨行", "桃夭", "踏雪寻梅", "紫霄夜狩", "锦绣长安", "水月瑶", "灯市同游", "星河长明", "朝霞织锦", "霜鹤裁风", "绛霄引电", "照水长歌"]
const NOTES = [
	"青竹斗笠  ·  交领短袍",
	"花簪垂珠  ·  三重花裙",
	"雪晶银冠  ·  绒领披风",
	"流电束发  ·  叠甲劲装",
	"牡丹金冠  ·  广袖华服",
	"弦月步摇  ·  双环披帛",
	"绯灯簪  ·  玉兔短裳",
	"七星冠  ·  银河长裙",
	"日轮簪  ·  重瓣霞裙",
	"寒玉梳  ·  霜羽窄袖",
	"紫电冠  ·  雷纹战袍",
	"金莲钗  ·  青玉广袖"
]
const NEED = [
	"初见相赠",
	"完成一段奇遇",
	"探索两座不同洞窟",
	"击败一位游荡首领",
	"完成三段奇遇",
	"境界达到元婴",
	"读完任一结局",
	"读完隐藏结局或通过第七层",
	"平定太虚仙宫十二岛",
	"平定万剑天域十二岛",
	"平定风雷天海十二岛",
	"通关封仙台"
]
const COSTS = [0, 6, 10, 12, 18, 16, 0, 0, 0, 0, 0, 0]
const FRESH = [0, 0, 0, 1]
const BASE = [
	["144E55", "183040", "AACDBB", "E9C486", "62E0CD"],
	["E96A8D", "87234C", "FFE9D1", "F8C882", "AAEFD1"],
	["DAF0FF", "283F64", "7EA9D4", "D4E5FF", "53DFFF"],
	["231D43", "5E4CBA", "111328", "C6CDFF", "5DDEFF"],
	["B02428", "5D1429", "FFD3AA", "F8CA62", "E78657"],
	["3094AD", "274173", "E5FAEB", "FFF5CB", "A7FFEB"],
	["C52C36", "35142B", "FFE7C4", "FFBD64", "FF8546"],
	["1C234E", "5C4C9F", "ACDAED", "FFE2A8", "74E8FF"],
	["FFAD82", "B73D49", "FFEBD0", "FFCE72", "85FCE7"],
	["E0F2FF", "16364B", "5796AC", "D2E9FF", "72EEFF"],
	["392653", "5946B2", "181C44", "ECB6FB", "56EEFF"],
	["FCF6EB", "116365", "B6262B", "F1BB64", "72D9C1"]
]
const DYES = [
	"",
	"ffefd6",
	"fff8fa",
	"ef8eaa",
	"c92345",
	"953040",
	"e77936",
	"96c28c",
	"179889",
	"379ad2",
	"474ba6",
	"9156bd",
	"161826"
]
const LABELS = ["原色", "杏白", "月白", "绯樱", "朱砂", "绛红", "秋橙", "松绿", "碧青", "天蓝", "靛青", "紫藤", "玄墨"]
const GOLD = ["", "ffcf76", "edf5ff", "ffad9d"]
const METAL = ["原绣", "赤金", "流银", "玫瑰金"]
var owned = 1
var current = -1
var dyes = []


func _init():
	for i in NAMES.size():
		dyes.append(FRESH.duplicate())


func snapshot() -> Dictionary:
	return {"owned": owned, "current": current, "dyes": dyes.duplicate(true)}


func valid(i: int) -> bool:
	return i >= 0 and i < NAMES.size()


func owns(i: int) -> bool:
	return valid(i) and (owned & (1 << i)) != 0


func collected() -> int:
	var num = 0
	for i in NAMES.size():
		num += int(owns(i))
	return num


func unlocked(g, i: int) -> bool:
	return achieved(g.wild, g.realm, i, g.story, g.immortal, g.journal)


func achieved(w, realm: int, i: int, tale = null, heaven = null, chapter = null) -> bool:
	if i >= 8 and heaven and heaven.guest:
		return valid(i)
	match i:
		0:
			return true
		1:
			return w.total(C.TALE) >= 1
		2:
			return w.total(C.VAULT) >= 2
		3:
			return w.total(C.KING) >= 1
		4:
			return w.total(C.TALE) >= 3
		5:
			return realm >= 3
		6:
			return tale != null and tale.endings() > 0
		7:
			return tale != null and (tale.known(18) or tale.highest() == tale.RUNS)
		8, 9, 10:
			return heaven != null and heaven.count(i + 7) == 12
		11:
			return (
				heaven != null
				and heaven.arts()
				and chapter != null
				and (chapter.wins[20] > 0 or chapter.ordeals[20] > 0)
			)
	return false


func available(g, i: int) -> bool:
	return owns(i) or (unlocked(g, i) and g.wild.silk >= COSTS[i])


func qualified(g, d) -> bool:
	if not d is Array or d.size() != 4:
		return false
	for j in 4:
		if not g.number(d[j]) or d[j] < 0 or d[j] >= [DYES.size(), DYES.size(), GOLD.size(), 2][j]:
			return false
	return true


func wear(g, i: int, d: Array) -> bool:
	if not available(g, i) or not qualified(g, d):
		return false
	if not owns(i):
		g.wild.silk -= COSTS[i]
		owned |= 1 << i
	dyes[i] = g.unpack(d)
	current = i
	return true


func remove():
	current = -1


func palette(i: int, d: Array) -> Array:
	var out = BASE[i].duplicate()
	for j in 2:
		if d[j]:
			out[j] = DYES[d[j]]
	if d[2]:
		out[3] = GOLD[d[2]]
	return out


func read(data: Dictionary, g, w, tale = null, heaven = null, chapter = null) -> bool:
	if not data.has("fashion"):
		return true
	var row = data.fashion
	if not row is Dictionary:
		return false
	if not g.number(row.get("owned")) or row.owned <= 0 or row.owned >= (1 << NAMES.size()):
		return false
	if not g.number(row.get("current")) or row.current < -1 or row.current >= NAMES.size():
		return false
	if not row.get("dyes") is Array or row.dyes.size() not in [6, 8, NAMES.size()]:
		return false
	if int(row.owned) >= (1 << row.dyes.size()) or (row.dyes.size() == 6 and data.has("story")):
		return false
	current = int(row.current)
	owned = int(row.owned)
	if not owns(0) or (current >= 0 and not owns(current)):
		return false
	for i in row.dyes.size():
		if not qualified(g, row.dyes[i]):
			return false
		dyes[i] = g.unpack(row.dyes[i])
		if owns(i) and not achieved(w, int(data.get("realm", 0)), i, tale, heaven, chapter):
			return false
		if not owns(i) and dyes[i] != FRESH:
			return false
	return true
