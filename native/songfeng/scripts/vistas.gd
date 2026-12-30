extends RefCounted
## Coordinates use district metres. The last two columns bound all moving
## parts, even at the widest swing. They feed both manual and guided flight.
const PLANS = [
	["AutumnBell", -11.821, -10.137, .012, .931, .912, 4.28, 8.26, "CopperBell"],
	["FallsMill", 7.77, -39.63, -.718, -.321, 1.213, 10.93, 9.11, "Waterwheel"],
	["SilkBarge", .73, -39.806, -.626, -.181, 1.38, 9.52, 9.86, ""],
	["StarCourt", .0, -39.11, -1.324, .114, .673, 17.76, 24.69, "Sunwheel"],
	["PearlScreen", .0, -14.39, .022, .0, 1.251, 6.68, 8.11, ""],
	["MoonShrine", -21.33, -47.366, -.041, .501, 1.132, 10.14, 11.38, ""],
	["MoonKite", -7.86, -25.31, 10.71, -.347, 1.123, 4.729, 4.884, "PaperRibbons"],
	["WindChime", 15.174, -200.08, -.12, -.318, 1.236, 5.245, 8.231, "StormBells"],
	["FrostAbbey", .32, -56.49, -.517, .032, 1.391, 19.273, 19.94, ""],
	["Brazier", -16.37, -50.415, .143, .284, 1.069, 15.04, 14.81, ""],
	["Foxtail", 0., -22.124, 1.779, .0, 1.22, 8.718, 8.473, ""],
	["WardenStatue", 12.92, -19.32, -1.36, -.56, 1.066, 6.315, 13.82, ""],
	["HangingSeal", -15.177, -17.45, 1.518, .373, .917, 4.531, 10.19, "Capacitor"],
	["SwordHalo", 0., -22.61, 1.628, .0, 1.003, 12.67, 18.61, "SwordOrbit"],
	["PearlCurrent", 14.716, -21.04, 1.31, -.421, .937, 9.652, 14.642, ""]
]
var pieces = []
var moving = {}
var rests = {}
var echoes = {}
var counter = {}


func place(r, k, row, mirror):
	var side = -1. if mirror else 1.
	var p = Vector2(row[1] * side, row[2])
	var node = r.prop(k, row[0], p, row[3], row[4] * side, row[5], 1., 179.)
	r.register(node.global_position, row[6] * row[5], row[7] * row[5])
	if mirror:
		echoes[k] = node
		if row[8]:
			counter[k] = node.find_child(row[8], true, false)
		return
	pieces.append(node)
	if row.size() > 8 and (row[8] or k == 2):
		var pivot = node.find_child(row[8], true, false) if row[8] else node
		moving[k] = pivot
		rests[k] = pivot.transform


func build(r):
	for k in 15:
		var row = PLANS[k]
		place(r, k, row, false)
		if k in [0, 7, 9, 11, 12, 14]:
			place(r, k, row, true)


func wind(t: float):
	for k in moving:
		var part = moving[k]
		if not part.is_visible_in_tree():
			continue
		var frame = rests[k]
		match k:
			0:
				frame = frame.rotated_local(
					Vector3.RIGHT, .167 * sin(1.66 * t) * (.55 + .45 * cos(t * .46))
				)
			1:
				frame = frame.rotated_local(Vector3.BACK, -t * .246)
			2:
				frame.origin.y += .138 * sin(t * 1.04)
				frame = frame.rotated_local(Vector3.BACK, .031 * cos(t * .711))
			3:
				frame = frame.rotated_local(Vector3.BACK, -t * .09)
			6:
				pieces[k].position.y = PLANS[k][3] + .73 * cos(.86 * t)
				pieces[k].rotation.z = .184 * sin(1.411 * t)
				frame = frame.rotated_local(Vector3.RIGHT, .235 + .224 * sin(2.19 * t))
			7:
				frame = frame.rotated_local(Vector3.RIGHT, .227 * sin(2.683 * t))
			12:
				frame = frame.rotated_local(Vector3.UP, t * 1.288)
				frame.origin.y += .42 * sin(t * 2.144)
				var off = rests[k].rotated_local(Vector3.UP, -t * 1.288)
				off.origin.y -= .42 * sin(t * 2.144)
				counter[k].transform = off
			13:
				frame = frame.rotated_local(Vector3.BACK, t * .137)
		if k in [0, 7]:
			var swing = .151 * sin(1.66 * t + 1.372) if k == 0 else .239 * sin(2.683 * t - .816)
			counter[k].transform = rests[k].rotated_local(Vector3.RIGHT, swing)
		part.transform = frame
