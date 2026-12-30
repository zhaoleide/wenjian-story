extends Node3D
## The drum summons a river dragon. The body is a single skin. Equal-distance
## samples along the neck and tail keep the plates together as the path bends.
const BONES = 26
const RED = Color(1.76, .201, .047)
const ICE = Color(.176, 1.279, 1.94)
var spine = Skeleton3D.new()
var body: MeshInstance3D
var head: MeshInstance3D
var jaw: MeshInstance3D
var whiskers = []
var limbs = []
var enamel: ShaderMaterial
var age = .0
var breath = .0
var aim = Vector3.ZERO
var wrath = .0


func assemble(land):
	var parts = land.carving("Longyin", false, true)
	add_child(parts)
	enamel = land.lacquer.duplicate()
	enamel.set_shader_parameter("creature", true)
	enamel.set_shader_parameter("storm", .24)
	enamel.set_shader_parameter("camera_space", 36.)
	for n in parts.find_children("*", "MeshInstance3D", true, false):
		n.material_override = enamel
	head = parts.find_child("CloudMaw", true, false)
	jaw = parts.find_child("JadeFang", true, false)
	body = parts.find_child("ThunderSpine", true, false)
	jaw.reparent(head, false)
	for side in ["L", "R"]:
		var s = 1. if side == "L" else -1.
		var w = parts.find_child("Barbel" + side, true, false)
		w.reparent(head, false)
		w.position = Vector3(.453 * s, -.104, 2.279)
		whiskers.append(w)
		var fore = parts.find_child("Claw" + side, true, false)
		var hind = fore.duplicate()
		parts.add_child(hind)
		limbs.append([fore, 4, s, 1.])
		limbs.append([hind, 14, s, .734])
	add_child(spine)
	bind_skin()
	reset()


func bind_skin():
	var skin = Skin.new()
	for i in BONES:
		spine.add_bone("Ring_%02d" % i)
		var rest = Transform3D(Basis.IDENTITY, Vector3.FORWARD * i)
		spine.set_bone_rest(i, rest)
		spine.set_bone_pose(i, rest)
		skin.add_bind(i, rest.affine_inverse())
	var data = body.mesh.surface_get_arrays(0)
	var vertices = data[Mesh.ARRAY_VERTEX]
	var weights = PackedFloat32Array()
	var joints = PackedInt32Array()
	weights.resize(4 * vertices.size())
	joints.resize(4 * vertices.size())
	for i in vertices.size():
		var p = clampf(-vertices[i].z, .0, BONES - 1.)
		var first = mini(floori(p), BONES - 2)
		var frac = p - first
		joints[4 * i] = first
		joints[4 * i + 1] = first + 1
		weights[4 * i] = 1. - frac
		weights[4 * i + 1] = frac
	data[Mesh.ARRAY_BONES] = joints
	data[Mesh.ARRAY_WEIGHTS] = weights
	var scales = ArrayMesh.new()
	scales.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	body.reparent(spine, false)
	body.mesh = scales
	body.skeleton = NodePath("..")
	body.skin = skin
	body.custom_aabb = AABB(Vector3(-22, -4, -32), Vector3(44, 25, 46))


func reset():
	visible = false
	age = .0
	breath = .0
	wrath = .0
	jaw.rotation.x = .0


func mouth() -> Vector3:
	return transform * (head.transform * Vector3(0, -.464, 2.389))


# A station is (horizontal bearing, height), at three vertebrae intervals.
# Interpolate the tangent instead of fitting through fixed landmarks. Even
# when the head faces the tail, no pair of neck targets can cross.
const PITCH = 1.478


func station(knots: Array, index: float) -> Vector2:
	var f = index / 3.
	var i = floori(f)
	return knots[i].cubic_interpolate(
		knots[i + 1], knots[maxi(0, i - 1)], knots[mini(knots.size() - 1, i + 2)], f - i
	)


func coil(t: float, point: Vector3, direction: Vector3):
	var first = atan2(direction.x, direction.z)
	var knots = [
		Vector2(first, point.y),
		Vector2(.043 + .121 * sin(t * .941) + .076 * first, 5.741 + .74 * sin(t * 1.273 - .744)),
		Vector2(1.491 + .149 * sin(t * .826), 6.353 + .954 * sin(t * 1.26 - 1.523)),
		Vector2(2.083 + .223 * cos(t * .931), 5.289 + 1.18 * sin(t * 1.216 - 2.12)),
		Vector2(1.457 + .173 * cos(t * .91 - 1.22), 4.583 + 1.11 * sin(t * 1.34 - 3.116)),
		Vector2(1.107 + .126 * sin(t * .88 + .71), 5.889 + 1.289 * sin(t * 1.318 - 4.291)),
		Vector2(-.139 + .156 * cos(t * .79), 7.489 + 1.211 * sin(t * 1.411 - 5.396)),
		Vector2(-1.372 + .191 * sin(t * .909 - 3.), 7.867 + 1.413 * sin(t * 1.239 - 6.47)),
		Vector2(-1.998 + .237 * cos(t * 1.374), 6.481 + 1.284 * sin(t * 1.266 - 7.613)),
		Vector2(-2.439 + .661 * cos(t * 1.449), 5.527 + 1.883 * sin(t * 1.167 - 8.513))
	]
	var path = PackedVector3Array([point])
	for i in range(1, BONES + 1):
		var angle = station(knots, i - .5).x
		var dy = clampf(station(knots, i).y - point.y, -1.09, 1.09)
		var reach = sqrt(PITCH * PITCH - dy * dy)
		point += Vector3(-reach * sin(angle), dy, -reach * cos(angle))
		path.append(point)
	for j in BONES:
		var axis = direction if j == 0 else path[j - 1] - path[j + 1]
		var basis = (
			Basis.looking_at(axis, Vector3.UP, true) * Basis(Vector3.BACK, .206 * sin(1.55 * t - j * .406))
		)
		spine.set_bone_pose(j, Transform3D(basis, path[j]))
	for paw in limbs:
		var joint = spine.get_bone_pose(paw[1])
		var swing = .399 * sin(t * 1.271 + paw[2] * 1.516 + paw[1] * .249)
		joint = joint.translated_local(Vector3(paw[2] * .524, -.131, .0) * paw[3])
		paw[0].transform = joint.rotated_local(Vector3.RIGHT, swing).scaled_local(Vector3.ONE * paw[3])


# The allied spirit runs along a wave with a steep leading tangent.
# Use the same skeleton, skin weights and jaw pivot as the temple dragon.
func lunge(t: float):
	visible = true
	var p = Vector3.ZERO
	var path = []
	for i in BONES + 1:
		var u = float(i) / BONES
		var wave = 5.93 * u + t * 2.1
		var away = Vector3(
			-.62 * sin(wave - .69) * smoothstep(.0, .334, u),
			.416 + .52 * sin(wave - .759),
			-1. + .55 * sin(wave)
		)
		if i < 2:
			away.y = .467
		path.append(p)
		p += away.normalized() * PITCH
	for j in BONES:
		var axis = path[maxi(0, j - 1)] - path[j + 1]
		var frame = (
			Basis.looking_at(axis, Vector3.UP, true) * Basis(Vector3.BACK, .251 * sin(6.17 * t - j * .289))
		)
		spine.set_bone_pose(j, Transform3D(frame, path[j]))
	head.transform = spine.get_bone_pose(0)
	jaw.rotation.x = .16 + .36 * sin(clampf(t, .0, 1.) * 2.137)
	for j in 2:
		whiskers[j].rotation.z = .23 * sin(12. * t + .62 * j) * (-1. if j else 1.)
	for paw in limbs:
		var joint = spine.get_bone_pose(paw[1])
		var swing = Basis(Vector3.RIGHT, .477 * cos(4. * t + paw[1]))
		joint.origin += joint.basis * Vector3(paw[2] * .824, -.131, .0) * paw[3]
		paw[0].transform = Transform3D(
			(joint.basis * swing).scaled_local(Vector3.ONE * paw[3]), joint.origin
		)
	enamel.set_shader_parameter("dive", t)
	enamel.set_shader_parameter("centre", global_position)


func pose(g, dt: float):
	if g.vault.stage not in [1, 2]:
		if visible:
			reset()
		return
	var v = g.vault
	var fresh = not visible
	visible = true
	if g.boss and g.boss.frost > .0:
		dt = .0
	age += dt
	var summon = .045 + .955 * smoothstep(.0, .976, age)
	scale = Vector3.ONE * summon
	position = Vector3(0, 8.9, -23.1) * (1. - summon)
	var sweep = false
	for h in g.hazards:
		if h.dragon:
			sweep = true
			break
	if v.reversed and breath <= .0 and wrath > .0:
		breath = .662
	breath = maxf(.0, breath - dt)
	var angry = sweep or breath > .0
	wrath = .0 if v.reversed else .93 if angry else .43
	var target = v.focus if angry else g.pos
	var gaze = Vector3(target.x, .947, target.y)
	aim = gaze if fresh else aim.lerp(gaze, 1. - exp(-dt * 8.262))
	var p = Vector3(
		5.436 + 2.483 * sin(age * .611), 3.746 + .862 * sin(1.41 * age), -9.39 + 1.619 * cos(age * .773)
	)
	# The head can scan across the court but cannot turn inside the neck.
	# Keep a horizontal bearing even if a dash ends directly below the jaw.
	var toward = aim - p
	var yaw = clampf(atan2(toward.x, maxf(2.6, toward.z)), -1.073, .503)
	var f = (
		Vector3(
			sin(yaw), clampf(toward.y / maxf(4.7, Vector2(toward.x, toward.z).length()), -.48, .0), cos(yaw)
		)
		. normalized()
	)
	jaw.rotation.x = move_toward(
		jaw.rotation.x, .482 if angry else .045 + .029 * sin(age * 2.23), dt * 1.84
	)
	var windup = smoothstep(.052, .36, jaw.rotation.x)
	var pitch = -.033 - .122 * windup + .061 * sin(age * 1.841)
	var glance = (-.372 - .289 * sin(1.263 * age)) * (1. - windup)
	p += f * jaw.rotation.x * 2.01
	var axis = (
		Basis.looking_at(f, Vector3.UP, true)
		* Basis.from_euler(Vector3(pitch, glance, .119 * sin(age * 1.638)))
	)
	head.transform = Transform3D(axis, p)
	for j in 2:
		whiskers[j].rotation.z = (
			(.152 * sin(age * 2.34 + .823 * j) - .142 * jaw.rotation.x) * (-1 if j else 1)
		)
	coil(age, p, axis.z)
	var bright = smoothstep(.054, .352, jaw.rotation.x)
	var tone = ICE if v.reversed else RED
	enamel.set_shader_parameter(
		"spirit_light", Vector3(.09, .747, 1.35).lerp(Vector3(tone.r, tone.g, tone.b), bright)
	)
	enamel.set_shader_parameter(
		"surge", Vector3(.062, .211, .316) + Vector3(tone.r, tone.g, tone.b) * bright * .51
	)
	enamel.set_shader_parameter("breeze", age)


func handle(e, b):
	if not visible:
		return
	var fx = b.arts
	var start = mouth()
	match e.kind:
		"breath":
			fx.flecks(start, RED, 2., 1.78, 1.073, 1.23, .994)
			fx.flare(start, RED, 3.83, 3.02, .638)
		"resonate":
			b.tempest.arc(fx, b.point(e.at, 1.127), start, ICE, .119, .378)
		"rupture", "reversal":
			var turning = e.kind == "reversal"
			if not turning and not e.get("dragon", false):
				return
			var end = b.point(e.at, e.get("height", .071))
			var tone = ICE if turning else RED
			b.tempest.arc(fx, start, end, tone, .343 if turning else .244, .379 if turning else .232)
			fx.flare(start, tone, 3.09, 2.168, .219)
			fx.flare(end, tone, 3.762, 2.484, .314)
			if turning:
				b.tempest.circle(b, b.point(e.at), 4.671, tone, .84)
				fx.impacts.quake(fx, b.district, b.point(e.at), 4.721, tone)
				fx.flecks(end, tone, 1., 4.268, 3.723, 1.39, .764)
				fx.pulse(end, tone, 1.21)
