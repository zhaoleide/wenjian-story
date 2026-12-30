extends RefCounted
## Shared local coordinates, in metres. The older northern skylines are
## preserved while a river terrace opens on both sides and to the south.
const Storm = preload("res://scripts/stormland.gd")
const Provinces = preload("res://scripts/provinces.gd")
const CAMP = 0
const WEST = 1
const EAST = 2
const VAULT = 3
const TALE = 4
const KING = 5
const CACHE = 6
const HIDDEN = 7
const INNER = [0., 36., 35., 0., 0., 38., 39., 42., 41., 43.]
const MAPS = {
	1: ["竹溪", "鹤影滩", "落笋坪", "青玉涧", "托灯问路", "饮露青狼"],
	2: ["芦汀", "瑶津", "照花浦", "映霞洞", "水上来书", "浮光灵主"],
	5: ["松下", "栖狼坡", "啸风寨", "夜狼窟", "狼烟渐熄", "踏月银狐"],
	6: ["旧渡", "桃花津", "千樱台", "芳菲岩", "送舟入梦", "离歌灯侯"],
	7: ["雷台", "三鼓坡", "震云垒", "鸣雷洞", "风过雷池", "擎霆古将"],
	8: ["雪原", "松雪台", "白鹿崖", "冰泉窟", "雪夜照归人", "衔霜龙王"],
	9: ["沙洲", "流火坪", "熔心坡", "烬明岩", "炉火犹温", "赤砂巨灵"]
}
const OUTER = [
	Vector3(-34, -8, 2.13),
	Vector3(35, -7, 2.37),
	Vector3(-30, 19, 2.21),
	Vector3(31, 21, 2.34),
	Vector3(-53, 25, 2.38),
	Vector3(54, 23, 2.61),
	Vector3(-58, 3, 2.63),
	Vector3(58, 1, 2.716),
	Vector3(-17, 31, 2.194),
	Vector3(17, 31, 2.194)
]
const RANGES = [12., 20., 32.]
const UPLIFT = [0, 2, 5, 4, 0, 7, 0, 0]
const ROAMERS = [0, 5, 6, 0, 0, 10, 11, 12, 14, 8]

const SECRET = 8
const LABELS = ["驻地", "猎场", "险境", "洞窟", "奇遇", "游荡首领", "宝匣", "宝匣", "宝匣"]


static func name_of(z: int, index: int) -> String:
	if z == Storm.ZONE and index >= 9:
		return Storm.NAMES[index - 9]
	if z in Provinces.WILD and index >= 9:
		return Provinces.NAMES[z][index - 9]
	if index >= CACHE:
		return ["琥珀匣", "映月匣", "山灵匣"][index - CACHE]
	return MAPS[z][index]


static func side(zone: int) -> int:
	return -1 if zone in [2, 6, 8] else 1


static func site(zone: int, index: int, spot: int = 0) -> Vector2:
	if zone == Storm.ZONE:
		if index == Storm.EYE:
			return Storm.CENTRES[spot]
		if index >= 9:
			return Storm.PLACES[index - 9]
		match index:
			TALE:
				return Vector2(72, 56)
			KING:
				return Storm.BELLS[spot]
			CACHE:
				return Vector2(-220, -47)
			HIDDEN:
				return Vector2(225, 63)
	if zone in Provinces.WILD and index >= 9:
		return Provinces.site(zone, index, spot)
	var sign0 = side(zone)
	match index:
		WEST:
			return Vector2(-44., 6. + zone % 3 * 2.)
		EAST:
			return Vector2(44., 9. - zone % 4 * 1.6)
		VAULT:
			return Vector2(float((zone % 5) - 2) * 3., 51.)
		TALE:
			return Vector2(27. * sign0, 35. + zone % 3)
		KING:
			return Vector2((-31. - spot * 5.) * sign0, 46. - spot * 4.)
		CACHE:
			return Vector2(51. * sign0, -12.)
		HIDDEN:
			return Vector2(-49. * sign0, -15.)
	return Vector2.ZERO


static func grotto(zone: int, point: Vector2) -> Vector2:
	if point.y < 36. or absf(point.x) > 22.:
		return point
	var center = site(zone, VAULT)
	var d = point - center
	var r = d.length()
	if r <= 7.15 or r >= 13.85:
		return point
	if d.y < .0 and absf(d.x) < 3.66:
		return point
	if d.y < -5.8 and absf(d.x) - 3.659 < minf(r - 7.15, 13.85 - r):
		return center + Vector2(signf(d.x) * 3.658, d.y)
	return center + d.normalized() * (7.149 if r < 10. else 13.851)


static func overland(zone: int, p: Vector2, base: float) -> float:
	if p.length_squared() < 576.:
		return base
	var fold = smoothstep(24., 58., p.length())
	var swell = 1.98 + .816 * sin(p.x * .137 + zone) * cos(p.y * .128) + .749 * cos(p.y * .223 + zone)
	var height = base + fold * swell
	if p.y > 30.:
		# The ring of rocks and the playable inside share a level floor.
		var r = p.distance_to(site(zone, VAULT))
		height = lerpf(1.67, height, smoothstep(11.8, 18.1, r))
	return height
