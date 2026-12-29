extends Node3D
## Separate world-space orbit. The birds carry on flying when the rider hovers.
const KNOTS = [
	Vector3(-28., 14., 11.5),
	Vector3(-9., 7.6, 28.2),
	Vector3(8.9, 10.31, 38.366),
	Vector3(27.56, 15.61, 42.38),
	Vector3(35.6, 15.3, 20.87),
	Vector3(29.71, 14.2, 1.23),
	Vector3(15.73, 12.16, -8.611),
	Vector3(6.1, 11.326, -28.76),
	Vector3(21.33, 13.81, -41.61),
	Vector3(5.04, 16.35, -37.729),
	Vector3(-8.64, 14.36, -17.66),
	Vector3(-19., 11.691, -5.2)
]
var flock = []


func spawn(land):
	for i in 3:
		var body = land.carving("RedCrown", false, true)
		add_child(body)
		var joints = []
		for side in ["L", "R"]:
			var upper = body.find_child("Wing" + side, true, false)
			var outer = body.find_child("Fan" + side, true, false)
			outer.reparent(upper, true)
			joints.append([upper, outer])
		flock.append([body, joints])


func point(clock: float) -> Vector3:
	var u = fposmod(clock / 3., KNOTS.size())
	var k = floori(u)
	return KNOTS[k].cubic_interpolate(
		KNOTS[(k + 1) % KNOTS.size()],
		KNOTS[posmod(k - 1, KNOTS.size())],
		KNOTS[(k + 2) % KNOTS.size()],
		u - floorf(u)
	)


func advance(age: float):
	for i in flock.size():
		var clock = age - [0., .632, 1.13][i]
		var p = point(clock)
		var ahead = (point(clock + .237) - p).normalized()
		var back = (p - point(clock - .267)).normalized()
		var bank = clampf(-back.cross(ahead).y * 1.67, -.61, .61)
		var forward = (back + ahead).normalized()
		var frame = Basis.looking_at(forward, Vector3.UP, true) * Basis(Vector3.BACK, bank)
		var phase = age * 12.07 + i * 2.4
		var effort = smoothstep(-.76, .45, sin(age * 1.431 + i * .617))
		var sway = .107 * sin(clock * 1.21) + .07 * effort * sin(phase - .2)
		var body: Node3D = flock[i][0]
		var size0 = 1.143 - .068 * i
		var offset = Vector3([0., 2.73, -2.16][i], sway + i * .326, 0.)
		body.transform = Transform3D(frame.scaled(Vector3.ONE * size0), p + frame * offset)
		for side in 2:
			var joints = flock[i][1][side]
			var sign0 = 1. if side == 0 else -1.
			var stroke = .136 + .647 * effort * sin(phase)
			joints[0].rotation.z = sign0 * stroke
			joints[0].rotation.x = .084 * effort * cos(phase - .427)
			joints[1].rotation.z = sign0 * (-.127 + .432 * effort * sin(phase - 1.484))
			joints[1].rotation.y = sign0 * (.071 + .147 * effort * cos(phase))
