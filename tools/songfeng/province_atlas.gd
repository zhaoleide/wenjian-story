extends "storm_atlas.gd"
## Cartographic plates use the same origin, metres per pixel and coast as the
## existing survey. Keep labels, discoveries and paths in the interactive layer.
const P = Atlas.P
const PALETTES = {
	1: ["164741", "5a8260", "86baa4"],
	2: ["355461", "86705c", "c0aa8b"],
	4: ["394c50", "68664c", "b69772"],
	5: ["192f40", "446869", "8a9899"],
	6: ["39435a", "916169", "c1969b"],
	8: ["235174", "7493ac", "c4d9d6"],
	9: ["382e3a", "884d39", "c88b59"]
}
var z: int
var tones = []
var district


func wash(p: Vector2) -> Color:
	var t = noise.get_noise_2dv(p)
	var coast = P.coast(z, p) - p.length()
	var grain = noise.get_noise_2dv(p * 18.) * .042
	if coast < .0:
		var ripple = absf(fposmod(coast + t * 3., 6.) - 3.)
		var sea = Color("091e30").lerp(
			Color("1b5267"), .36 + t * .31 + clampf((coast + 18.) * .016, -.27, .26)
		)
		return (
			sea * (1. + grain * 3.)
			+ Color("65b7ad") * ((1. - smoothstep(.0, .79, ripple)) * .224 * smoothstep(-21., .0, coast))
		)
	var land = tones[0].lerp(tones[1], .43 + t * .418)
	if z == P.CITY:
		var inset = maxf(absf(p.x) - 212., absf(p.y) - 163.)
		var paved = 1. - smoothstep(2.61, 10., district.path_distance(p))
		land = land.lerp(tones[2], paved * .361)
		land = land.lerp(Color("1a4741"), .82 * smoothstep(-16., 4., inset + t * 8.))
		land *= 1. + grain * 2.5
	else:
		var h = level(p)
		var normal = (
			Vector3(
				level(p - Vector2(1.5, 0)) - level(p + Vector2(1.5, 0)),
				1.21,
				level(p - Vector2(0, 1.5)) - level(p + Vector2(0, 1.5))
			)
			. normalized()
		)
		var rate = clampf((h - 1.3) / (P.RISE[z] + 1.), .0, 1.)
		land = land.lerp(tones[2], rate * .78)
		land *= .77 + .45 * normal.dot(SUN) + grain * 2.28 + t * .09
		var step = absf(fposmod(h + t * .117, 2.31) - 1.155)
		land = land.lerp(Color("0d2432"), (1. - smoothstep(.0, .104, step)) * .413)
	land = land.lerp(Color("c5a474"), .52 * (1. - smoothstep(1., 7., coast + t * 2.11)))
	var river = P.shore(z, p)
	var stream = Color("154160").lerp(Color("4ca8af"), .123 + smoothstep(2., 10., river) * .77 + t * .17)
	if z == 9:
		stream = Color("f49951").lerp(Color("671e36"), .26 + smoothstep(2., 10., river) * .5 + t * .15)
	return land.lerp(stream, 1. - smoothstep(8.92, 9.71, river))


func plate(zone: int) -> int:
	z = zone
	district = Atlas.District.at(z)
	tones = PALETTES[z].map(func(t): return Color(t))
	noise.seed = 217 + z * 41
	noise.frequency = .057
	noise.fractal_octaves = 4
	if z != P.CITY:
		for y in grid.get_height():
			for x in grid.get_width():
				grid.set_pixel(x, y, Color(Atlas.level(z, Vector2(x, y) - BASE), 0, 0))
	for y in SIZE.y:
		for x in SIZE.x:
			var p = (Vector2(x + .5, y + .5) - Vector2(SIZE) * .5) / SCALE
			paper.set_pixel(x, y, wash(p))
	var err = paper.save_webp("res://art/Relief%d.webp" % z, true, .942)
	print("RELIEF ", z, " ", error_string(err))
	return err


func _initialize():
	var args = OS.get_cmdline_user_args()
	var zones = P.AREAS if args.is_empty() else Array(args).map(func(s): return int(s))
	for zone in zones:
		if zone not in P.AREAS or plate(zone) != OK:
			quit(1)
			return
	quit()
