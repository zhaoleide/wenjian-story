extends SceneTree
## Orthographic relief cut directly from the playable coast, river and
## elevation. Navigation, discovery, captioning and markers are live ink.
const Atlas = preload("res://scripts/atlas.gd")
const S = Atlas.Storm
const SIZE = Vector2i(1328, 1068)
const SCALE = 2.46
const BASE = Vector2(282, 229)
const SUN = Vector3(-.64, .54, -.546)
var grid = Image.create(564, 458, false, Image.FORMAT_RF)
var paper = Image.create(SIZE.x, SIZE.y, false, Image.FORMAT_RGB8)
var noise = FastNoiseLite.new()


func level(p: Vector2) -> float:
	var v = p + BASE
	var x = floori(v.x)
	var y = floori(v.y)
	return lerpf(
		lerpf(grid.get_pixel(x, y).r, grid.get_pixel(x + 1, y).r, v.x - x),
		lerpf(grid.get_pixel(x, y + 1).r, grid.get_pixel(x + 1, y + 1).r, v.x - x),
		v.y - y
	)


func ink(p: Vector2) -> Color:
	var t = noise.get_noise_2dv(p)
	var coast = S.coast(p) - p.length()
	var grain = noise.get_noise_2dv(p * 18.) * .042
	var water = Color("0c2635").lerp(
		Color("226177"), .43 + t * .21 + clampf((coast + 18.) * .018, -.31, .24)
	)
	if coast < 0.:
		var ripple = absf(fposmod(coast + t * 3., 6.) - 3.)
		return (
			water * (1. + grain * 3.)
			+ Color("66baa8") * ((1. - smoothstep(.0, .79, ripple)) * .224 * smoothstep(-21., .0, coast))
		)
	var h = level(p)
	var n = (
		Vector3(
			level(p - Vector2(1.5, 0)) - level(p + Vector2(1.5, 0)),
			1.31,
			level(p - Vector2(0, 1.5)) - level(p + Vector2(0, 1.5))
		)
		. normalized()
	)
	var k = clampf(h * .025, 0., 1.)
	var land = Color("1d4d4a").lerp(Color("46696b"), .431 + t * .52)
	var wood = 1. - smoothstep(20., 100., absf(p.y) + t * 34.)
	var village = Color("625541").lerp(Color("1a4e3e"), wood)
	land = land.lerp(village, 1. - smoothstep(-159., -109., p.x + t * 37.))
	land = land.lerp(Color("48596b"), smoothstep(42., 136., p.x + t * 44.))
	land = land.lerp(Color("62604a"), smoothstep(60., 145., p.y + t * 31.) * .83)
	land = land.lerp(Color("628b9e"), k)
	land = land.lerp(Color("aacac5"), smoothstep(26., 39., h + t * 6.))
	land *= .79 + .47 * n.dot(SUN) + grain * 2.23 + t * .079
	var step = absf(fposmod(h + t * .104, 2.5) - 1.25)
	var edge = 1. - smoothstep(0., .108, step)
	land = land.lerp(Color("091d27"), edge * .43)
	land = land.lerp(Color("b49d68"), .51 * (1. - smoothstep(1., 7., coast + t * 2.17)))
	var river = maxf(absf(p.x - S.river(p.y)), absf(p.y) - 165.5)
	var stream = Color("184b68").lerp(Color("59a8b3"), .151 + smoothstep(3., 11., river) * .72 + t * .18)
	land = land.lerp(stream, 1. - smoothstep(8.95, 9.74, river))
	return land


func _initialize():
	noise.seed = 731
	noise.frequency = .061
	noise.fractal_octaves = 4
	for y in grid.get_height():
		for x in grid.get_width():
			var p = Vector2(x, y) - BASE
			grid.set_pixel(x, y, Color(Atlas.level(7, p), 0, 0))
	for y in SIZE.y:
		for x in SIZE.x:
			var p = (Vector2(x + .5, y + .5) - Vector2(SIZE) * .5) / SCALE
			paper.set_pixel(x, y, ink(p))
	var err = paper.save_webp("res://art/StormRelief.webp", true, .962)
	print("STORM RELIEF ", err)
	quit(int(err != OK))
