extends Node3D
## Each regional spirit has its own mesh pivots. Animate with the combat clock, so freezes hold the pose.

const Atlas = preload("res://scripts/atlas.gd")
var species: int
var body: Node3D
var mat: ShaderMaterial
var shadow: MeshInstance3D
var joints = {}
var plumes = []
var gait = 0.
var phase = 0.
var locomotion = 0.
var fall = 0.
var dead = false
var radius = 1.
var pitch = 0.
var elapsed = 0.
var last = Vector2.ZERO
var roll = 0.


func setup(spirit, land, art):
	species = spirit.species
	radius = spirit.size()
	var models = [
		["MistFox", "Wick", "SnowQueen"],
		["Roe", "Wick", "Stag"],
		["Luan", "Wick", "Empress"],
		["Swordguard", "Wick", "Warden"]
	]
	body = land.carving(models[spirit.district][species], false, false)
	add_child(body)
	mat = land.lacquer.duplicate()
	mat.set_shader_parameter("camera_space", .0)
	mat.set_shader_parameter("aura", Vector3.ZERO)
	if species == 1 and spirit.district != 0:
		mat.set_shader_parameter(
			"spirit_light",
			[Vector3.ZERO, Vector3(.39, 1., .284), Vector3(1., .183, .093), Vector3(.686, .241, 1.)][
				spirit.district
			]
		)
	for part in body.find_children("*", "MeshInstance3D", true, false):
		part.material_override = mat
		joints[String(part.name)] = part
		if String(part.name).begins_with("Tail"):
			plumes.append(part)
	if species != 1 and spirit.district <= 1:
		for id in ["ForeL", "ForeR", "RearL", "RearR"]:
			joints["Paw" + id].reparent(joints[id], true)
	if species != 1 and spirit.district == 3:
		for id in ["Mask", "ArmL", "ArmR"]:
			joints[id].reparent(joints.Harness, true)
	shadow = art.contact(self, 1.652 * radius, (1.37 if species == 1 else 2.684) * radius)
	last = spirit.pos
	phase = spirit.id * 2.399
	rotation.y = atan2(spirit.face.x, spirit.face.y)
	position = Vector3(last.x, 0, last.y)
	advance(.0, spirit)


func advance(dt: float, s):
	if dead:
		return
	elapsed += dt
	var creature_time = s.age * 2.383 + phase
	var moving = 1. if s.moving else 0.
	locomotion = lerpf(locomotion, moving, 1. - exp(-dt * 13.41))
	var walk = locomotion
	var age_scale = smoothstep(0., .37, elapsed)
	var jump = sin(s.lunge / .234 * PI) if s.lunge > 0. else 0.
	var duck = 1. - s.warning / maxf(.001, s.duration) if s.warning > 0. else 0.
	var stagger = sin(clampf(s.hurt / .16, 0., 1.) * PI)
	var travelled = s.pos.distance_to(last)
	gait += minf(.977, travelled / maxf(.2, .37 * radius)) * (1.17 if species == 2 else 1.46)
	rotation.y = lerp_angle(rotation.y, atan2(s.face.x, s.face.y), 1. - exp(-dt * 12.67))
	last = s.pos
	position = Vector3(s.pos.x, Atlas.level(s.district, s.pos), s.pos.y)
	body.scale = Vector3.ONE * radius * (.162 + .838 * age_scale)
	mat.set_shader_parameter("surge", Vector3(.92, .43, .162) * stagger + Vector3(.614, .137, .011) * duck)
	shadow.set_instance_shader_parameter("density", age_scale * (.95 - .42 * jump))
	if s.embers > 0:
		mat.set_shader_parameter("surge", Vector3(1.173, .132, .014) * (.816 + .321 * sin(s.age * 13.)))
	if s.frost > 0.:
		mat.set_shader_parameter("surge", Vector3(.28, .868, 1.482) * minf(1., s.frost * 5.32))
		return
	if species == 1:
		body.position.y = 1.221 + .14 * sin(creature_time) + .278 * duck + .093 * stagger
		body.rotation.z = .098 * sin(creature_time * .637) + .22 * stagger
		body.rotation.x = .16 * walk - .27 * duck
		joints.Halo.rotation.z = s.age * .568 + duck * 1.371
		for key in ["CordL", "CordR"]:
			joints[key].rotation.x = (
				-.53 * walk + .327 * sin(creature_time * 1.133 + (0. if key == "CordL" else .67))
			)
			joints[key].rotation.z = .158 * sin(creature_time * .877)
		return
	if s.district == 3:
		duelist(s, creature_time, walk, duck, jump, stagger)
		return
	if s.district == 2:
		bird(s, creature_time, walk, duck, jump, stagger)
		return
	body.position.y = radius * (.066 * walk * abs(sin(gait)) + .254 * jump - .123 * duck + .041 * stagger)
	body.rotation.x = -.116 * jump + .031 * sin(gait * 2.) * walk + .117 * duck - .112 * stagger
	joints.Head.rotation.y = .127 * sin(creature_time * .739) * (1. - walk)
	joints.Head.rotation.x = .053 * cos(creature_time) + .096 * duck + .134 * stagger
	joints.Head.rotation.z = .052 * sin(creature_time * .461) - .086 * stagger
	joints.Chest.scale.y = 1. + .019 * sin(creature_time)
	for side in [-1, 1]:
		var lr = "L" if side > 0 else "R"
		for leg in ["Fore", "Rear"]:
			var t = gait + (PI if (side > 0) == (leg == "Fore") else 0.)
			var lift = maxf(0., cos(t))
			var step = sin(t) * .629 * walk
			var bent = lift * .71 * walk
			var front = leg == "Fore"
			var thigh: Node3D = joints[leg + lr]
			thigh.rotation.x = (
				step + (bent * .43 if front else -bent * .46) + (-.811 if front else .668) * jump
			)
			joints["Paw" + leg + lr].rotation.x = (
				-step * .527 + (-bent if front else bent) * 1.181 + (.573 if front else -.782) * jump
			)
	for i in plumes.size():
		var wave = sin(creature_time * .784 + i * .79)
		plumes[i].rotation.x = .104 * wave + .136 * jump + .23 * duck + .058 * sin(gait) * walk
		plumes[i].rotation.y = (.254 if species == 0 else .117) * cos(creature_time * .713 + i * .222)
		plumes[i].rotation.z = .134 * wave + .119 * stagger


func bird(s, t: float, walk: float, duck: float, jump: float, stagger: float):
	var great = species == 2
	var beat = t * (2.911 if great else 3.737)
	var flap = sin(beat)
	var glide = .837 - .342 * walk
	var stroke = glide * flap + .114 * sin(beat * 2.) + .297 * duck - .191 * jump
	body.position.y = radius * (1.22 + .1 * cos(beat - .69) + .276 * duck - .252 * jump + .046 * stagger)
	body.rotation.x = -.148 * duck + .321 * jump + .084 * walk + .075 * cos(beat + .14)
	body.rotation.z = .043 * cos(t) + .079 * stagger
	joints.Head.rotation.x = .123 * cos(beat + .473) - .076 * walk + .441 * duck
	joints.Head.rotation.y = .173 * sin(t * .9)
	for side in [-1, 1]:
		var wing = joints.WingL if side == 1 else joints.WingR
		wing.rotation.z = stroke * .792 * side
		wing.rotation.y = side * (.121 * sin(beat - .792) + .291 * jump + .077)
		wing.rotation.x = -.224 * cos(beat + .241)
	for i in plumes.size():
		var side = (-1. if i % 2 else 1.) * float((i + 1) / 2)
		var phase0 = beat * .736 - absf(side) * .39
		plumes[i].rotation.x = .083 * sin(phase0) + .112 * walk + .159 * jump
		plumes[i].rotation.y = .129 * cos(t * .923 - .13 * side) + side * .019 * flap
		plumes[i].rotation.z = .037 * sin(t * .713 - .51 * side)


func duelist(s, t: float, walk: float, duck: float, jump: float, stagger: float):
	var swing = smoothstep(.0, .81, duck)
	var lean = (1. - smoothstep(.18, .63, duck)) * duck
	var breath = sin(t * 1.201)
	body.position.y = radius * (.154 + .072 * breath + .046 * walk + .23 * swing - .154 * jump)
	joints.Harness.rotation.x = .116 * walk + .187 * jump - .098 * swing - .287 * stagger
	joints.Harness.rotation.y = .057 * cos(t) + .48 * swing - .89 * jump
	joints.Mask.rotation = Vector3(
		.016 + .098 * sin(t) - .107 * swing + .203 * jump,
		-joints.Harness.rotation.y * .763,
		.047 * cos(t * .796)
	)
	joints.ArmR.rotation = Vector3(
		-.077 * breath - .176 * walk - 1.386 * swing + 1.143 * jump,
		.183 * walk - .41 * swing + .882 * jump,
		-.062 - .47 * swing + lean
	)
	joints.ArmL.rotation = Vector3(
		.121 * breath - .066 * walk - .519 * swing + .746 * jump,
		-.21 * walk + .61 * swing - .46 * jump,
		.19 + .036 * breath + .652 * swing - .21 * jump
	)
	if species == 2:
		joints.Halo.rotation.z = .21 * s.age + .663 * swing
		joints.Halo.scale = Vector3.ONE * (1. + .034 * breath + .128 * swing - .116 * jump)


func retire():
	dead = true
	fall = 0.


func fade(dt):
	fall = minf(1., fall + dt * 1.852)
	var t = smoothstep(.0, 1., fall)
	body.rotation.z += dt * .881
	body.scale = Vector3.ONE * radius * (1. - .957 * t)
	body.position.y += dt * .496
	mat.set_shader_parameter("surge", Vector3(.28, .836, .84) * sin(fall * PI))
	shadow.set_instance_shader_parameter("density", 1. - t)
	return fall >= 1.
