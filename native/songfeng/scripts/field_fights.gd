extends RefCounted
## Each plate pairs one of the game's articulated models with an attack
## formation. Loot, difficulty, element and AI rank remain those of the area.
const P = preload("res://scripts/provinces.gd")
const GUARDS = {
	1: [Vector2i(1, 2), Vector2i(3, 2), Vector2i(0, 3)],
	2: [Vector2i(2, 2), Vector2i(14, 2), Vector2i(14, 0)],
	5: [Vector2i(5, 2), Vector2i(5, 4), Vector2i(5, 3)],
	6: [Vector2i(10, 2), Vector2i(6, 4), Vector2i(6, 2)],
	8: [Vector2i(8, 2), Vector2i(8, 4), Vector2i(8, 3)],
	9: [Vector2i(9, 2), Vector2i(9, 4), Vector2i(9, 0)]
}
const HUES = {
	1: Color("56ffad"),
	2: Color("67dcff"),
	5: Color("bd93ff"),
	6: Color("ff7993"),
	8: Color("81f7ff"),
	9: Color("ff6832")
}
const GUESTS = {1: [0, 5, 6], 2: [6, 14, 1], 5: [0, 1, 8], 6: [2, 10, 1], 8: [5, 1, 13], 9: [10, 5, 11]}
const LOCAL = Vector2i(-1, -1)


static func model(z: int, place: int, role: int) -> Vector2i:
	if z not in P.WILD or place < 9:
		return LOCAL
	if place >= 18:
		return GUARDS[z][place - 18] if role == 2 else LOCAL
	# Outlying sites have two resident roles and two from a nearby habitat.
	# Keep each area's original chief, campaign and ordinary journal entries.
	if role == 2 or (role + (place - 9)) % 3 == 1:
		return LOCAL
	var pick = (place - 9 + int(role >= 3)) % 3
	return Vector2i(GUESTS[z][pick], role)


static func warning(g, s):
	var f = s.face.normalized() if s.face.length_squared() > .01 else Vector2.UP
	var side = f.orthogonal()
	var focus = g.pos
	var k = g.wild.camp - 18
	# The aim is fixed at the start of each attack. Each wave leaves a gap,
	# with a later return on the enraged phase.
	match g.zone:
		1:
			if k == 0:
				for i in [-1, 0, 1]:
					g.hazard(focus + side * i * 2.84, 1.58, 1.17 + abs(i) * .19)
			elif k == 1:
				for j in 5:
					g.hazard(focus + f.rotated(j * TAU / 5.) * 4.47, 1.74, 1.24 + j * .162)
				g.hazard(focus, 1.93, 2.051)
			else:
				for j in 6:
					g.hazard(focus + f.rotated(j * 2.399) * (.14 + j * .93), 1.46, 1.04 + j * .186)
		2:
			if k == 0:
				for i in 3:
					for j in [-1., 1.]:
						g.hazard(
							focus + f * (i - 1.) * 2.43 + side * j * (1.38 + i * .39), 1.477, 1.12 + i * .32
						)
			elif k == 1:
				for i in 7:
					g.hazard(focus + f.rotated(i * TAU / 7.) * 3.94, 1.52, 1.21 + .187 * (i % 3))
				g.hazard(focus, 2.1, 1.962)
			else:
				for i in [-2, -1, 0, 1, 2]:
					g.hazard(focus + side * 2.58 * i + f * sin(i * 1.32) * 1.77, 1.78, 1.26 + i * .127)
		5:
			var span = 3 + k
			for i in span:
				g.hazard(focus + f * (i - 1) * 2.56, 1.57, .92 + i * .219)
			if k > 0:
				for j in [-1., 1.]:
					g.hazard(focus + side * j * (3.6 if k == 1 else 4.72), 1.92, 1.41 + k * .22)
		6:
			var petals = [4, 6, 5][k]
			for j in petals:
				var step = j * TAU / petals + .32 * k
				g.hazard(focus + f.rotated(step) * (4.47 - .41 * k), 1.518, 1.053 + .144 * (j % 3))
			g.hazard(focus, 1.89 + .1 * k, 1.751)
		8:
			for i in range(-2, 3):
				var v = side * (i * 2.831) + f * (abs(i) * .53 if k != 1 else cos(i * 1.26) * 2.29)
				g.hazard(focus + v, 1.621, 1.39 - abs(i) * .204)
			if k == 1:
				g.hazard(focus, 1.917, 1.82)
			if k == 2:
				for j in [-1., 1.]:
					g.hazard(focus + f * j * 3.41, 1.88, 1.69)
		9:
			if k == 1:
				for i in 8:
					g.hazard(focus + f.rotated(i * PI * .25) * 4.97, 1.719, .954 + .162 * i)
				g.hazard(focus, 2.37, 1.62)
			else:
				for i in 5:
					g.hazard(focus + f * (i - 2) * 2.59 + side * sin(i * 1.713) * k, 1.76, 1.04 + .207 * i)
	if s.phase_two:
		for j in [-1., 1.]:
			g.hazard(focus + (side + f * j).normalized() * 4.89, 1.83, 2.41)
