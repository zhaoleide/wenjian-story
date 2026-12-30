extends RefCounted
## Local metres on the eastern island. The baker, pilots, collision solver
## and hiking map query this same coastline and river.
const ZONE = 7
const HALF = Vector2(250., 200.)
const RIVER_X = -96.
const BRIDGES = [-112., 0., 112.]
const BRIDGE_HALF = 3.2
const BANK = 9.5
const DECK = 2.4
const SUMMIT = Vector2(176., -152.)
# IDs 0–8 retain the same meaning across every field. The new page has
# permanent hunting grounds with their own population and clear record.
const TEMPLE = 18
const ALTAR = 19
const EYE = 20
const CHALLENGES = [TEMPLE, ALTAR, EYE]
const CENTRES = [Vector2(-25, 145), Vector2(-186, 63), Vector2(132, -55)]
const SPELLS = ["四方镇雷", "九霄落羽", "蛟龙逐电"]
const CAMPS = [0, 1, 2, 9, 10, 11, 12, 13, 14, 15, 16, 17]
const NAMES = ["雷鸣谷", "伏雷林", "枯桐村", "雾钟坡", "龙脊岭", "天雷峡", "风痕岗", "断戟台", "雷暴原", "震霄古殿", "问天祭坛", "雷暴降临"]
const PLACES = [
	Vector2(-169, 123),
	Vector2(-180, 0),
	Vector2(-161, -101),
	Vector2(-9, -143),
	Vector2(85, -115),
	Vector2(192, -26),
	Vector2(121, 21),
	Vector2(180, 139),
	Vector2(47, 127),
	Vector2(112, 92),
	SUMMIT
]
const UPLIFT = [2, 4, 3, 5, 8, 12, 6, 10, 7, 14, 20, 16]
const BELLS = [Vector2(-39, 57), Vector2(-48, -37), Vector2(40, 58)]
# The same polylines are inked on the survey, cut into the baked terrain
# and kept free of large vegetation. Each crosses the gorge at a bridge.
const ROADS = [
	[
		Vector2(-228, -122),
		Vector2(-198, -111),
		Vector2(-161, -101),
		Vector2(-119, -112),
		Vector2(-76, -112),
		Vector2(-48, -109),
		Vector2(-9, -143),
		Vector2(44, -140),
		Vector2(85, -115),
		Vector2(133, -116),
		SUMMIT
	],
	[
		Vector2(-228, 11),
		Vector2(-180, 0),
		Vector2(-152, -8),
		Vector2(-119, 0),
		Vector2(-76, 0),
		Vector2(-44, 8),
		Vector2(0, 0),
		Vector2(44, 4),
		Vector2(84, 21),
		Vector2(121, 21),
		Vector2(163, 9),
		Vector2(192, -26),
		Vector2(222, -36)
	],
	[
		Vector2(-213, 155),
		Vector2(-169, 123),
		Vector2(-151, 111),
		Vector2(-119, 112),
		Vector2(-74, 112),
		Vector2(-27, 132),
		Vector2(47, 127),
		Vector2(89, 108),
		Vector2(112, 92),
		Vector2(166, 116),
		Vector2(180, 139),
		Vector2(201, 163)
	],
	[
		Vector2(-180, -155),
		Vector2(-161, -101),
		Vector2(-171, -68),
		Vector2(-155, -38),
		Vector2(-180, 0),
		Vector2(-187, 65),
		Vector2(-169, 123)
	],
	[
		Vector2(-9, -143),
		Vector2(-42, -87),
		Vector2(-48, -37),
		Vector2(-44, 8),
		Vector2(-39, 57),
		Vector2(-27, 132),
		Vector2(-11, 173)
	],
	[Vector2(0, -44), Vector2.ZERO, Vector2(0, 41)],
	[
		Vector2(85, -115),
		Vector2(60, -68),
		Vector2(66, -27),
		Vector2(44, 4),
		Vector2(53, 45),
		Vector2(40, 58),
		Vector2(34, 94),
		Vector2(47, 127)
	],
	[
		Vector2(176, -152),
		Vector2(201, -115),
		Vector2(178, -65),
		Vector2(192, -26),
		Vector2(189, 20),
		Vector2(198, 62),
		Vector2(166, 116)
	],
	[
		Vector2(133, -116),
		Vector2(118, -85),
		Vector2(132, -55),
		Vector2(108, -24),
		Vector2(121, 21),
		Vector2(109, 51),
		Vector2(112, 92)
	],
	[Vector2(53, 45), Vector2(72, 56), Vector2(109, 51)]
]


static func coast(dir: Vector2) -> float:
	if dir.is_zero_approx():
		return HALF.y
	var a = dir.normalized() / HALF
	var b = a * a
	# A sixth-power superellipse with rounded headlands. Its four cardinal
	# intercepts are exact and all radial samples have only one shore.
	return pow(b.x * b.x * b.x + b.y * b.y * b.y, -1. / 6.)


static func crossing(z: float) -> float:
	return absf(z - clampf(roundf(z / 112.), -1., 1.) * 112.)


static func river(z: float) -> float:
	return RIVER_X + sin(z * PI / 112.) * 11. * smoothstep(9., 41., crossing(z))


static func bank(p: Vector2, gap := .0) -> Vector2:
	# A footpath follows the lip of the ravine. Prefer sliding along a
	# parapet to pushing back across the river when leaving a bridge.
	if absf(p.x - RIVER_X) > 23. or absf(p.y) > 175. + gap:
		return p
	var dx = p.x - river(p.y)
	var blocked = BANK + gap - absf(dx)
	var dist = crossing(p.y) - (BRIDGE_HALF - gap)
	if blocked <= .0 or dist <= .0:
		return p
	if dist < minf(blocked, 5.):
		p.y -= signf(p.y - roundf(p.y / 112.) * 112.) * dist
	elif 175. + gap - absf(p.y) < blocked:
		p.y = signf(p.y) * (175. + gap)
	else:
		p.x = river(p.y) + (BANK + gap) * (1. if dx >= .0 else -1.)
	return p


static func hill(p: Vector2, centre: Vector2, radii: Vector2) -> float:
	var q = (p - centre) / radii
	return 1. - smoothstep(.19, 1., q.length_squared())


static func highlands(p: Vector2, base: float) -> float:
	var d = p.length_squared()
	if d < 38. * 38.:
		return base
	var roll = 1.36 * sin(.051 * p.x + .034 * p.y) + .9 * cos(.085 * p.y - .024 * p.x)
	var h = 3.7 + roll + .26 * sin(p.x * .161) * cos(p.y * .124)
	# A winding approach to the high altar, terraced woods to the west,
	# a sheltered bowl at the river village and two opposing canyon walls.
	h += 12. * smoothstep(62., 169., p.x) * (1. - smoothstep(-81., 42., p.y))
	h += 22. * hill(p, SUMMIT, Vector2(107, 92))
	h += 8.2 * hill(p, Vector2(3, -146), Vector2(92, 76))
	h += 9.4 * hill(p, Vector2(-224, 32), Vector2(84, 82))
	h += 9.7 * hill(p, Vector2(194, 156), Vector2(93, 86))
	h += 7.4 * hill(p, Vector2(137, -41), Vector2(53, 68))
	h += 4.1 * hill(p, Vector2(-179, 129), Vector2(75, 58))
	h = lerpf(h, 4., hill(p, Vector2(-178, -112), Vector2(83, 81)))
	h = lerpf(h, 37.5, 1. - smoothstep(26., 46., p.distance_to(SUMMIT)))
	h = lerpf(h, 2.32, 1. - smoothstep(14., 27., p.distance_to(Vector2(-1.6, -54.2))))
	var mix0 = smoothstep(38., 73., sqrt(d))
	var here = lerpf(base, h, mix0)
	# The original grotto's level stone floor and entrance stay aligned.
	here = lerpf(here, 1.67, 1. - smoothstep(12., 21., p.distance_to(Vector2(0, 51))))
	if absf(p.x - RIVER_X) < 58.:
		var shore = maxf(absf(p.x - river(p.y)), absf(p.y) - 165.5)
		here = lerpf(DECK, here, smoothstep(17., 45., shore))
	return here
