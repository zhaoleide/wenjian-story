extends Node3D
## Each regional spirit has its own mesh pivots. Animate with the combat clock, so freezes hold the pose.

const Guardians = preload("res://scripts/guardians.gd")
const Atlas = preload("res://scripts/atlas.gd")
var species: int
var kind: String
var body: Node3D
const Pressure = preload("res://scripts/pressure.gd")
var stance = Node3D.new()
var mantle
var roar = .0
var recoil = preload("res://scripts/reactions.gd").new()
var mat: ShaderMaterial
var shadow: MeshInstance3D
var joints = {}
const HOSTS = {
	"beast": "Chest",
	"wisp": "Light",
	"bird": "Chest",
	"moth": "Chest",
	"crawler": "Shell",
	"knight": "Harness",
	"titan": "Harness",
	"wyrm": "Head"
}
var plumes = []
var fins = []
var flare = .0
var drums = []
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
var gleam = Vector3.ZERO
var shine = .0
var seal: MeshInstance3D
var ignition = .0
var scorch = .0


func _init():
	add_child(stance)
	stance.add_child(recoil)


func model_for(spirit) -> String:
	if spirit.dummy:
		return "WillowPost"
	if spirit.guardian >= 0:
		return Guardians.MODELS[spirit.guardian]
	if spirit.keeper:
		return "Keeper"
	if spirit.vessel:
		return "SealedWish"
	if Atlas.celestial(spirit.district):
		return Atlas.Isles.hosts[spirit.district - 15][5 if spirit.area_boss else spirit.species][0]
	if spirit.local_kind >= 0:
		return Atlas.storm_models[spirit.local_kind][1]
	return Atlas.models[spirit.skin()][spirit.appearance()][0]


func setup(spirit, land, art):
	seal = art.object(self, art.quad, art.charge)
	seal.visible = false
	species = spirit.species
	kind = spirit.rig()
	radius = spirit.size()
	body = land.carving(model_for(spirit), false, false)
	recoil.add_child(body)
	mat = land.lacquer.duplicate()
	mat.set_shader_parameter("camera_space", .0)
	mat.set_shader_parameter("creature", true)
	mat.set_shader_parameter("aura", Vector3.ZERO)
	for part in body.find_children("*", "MeshInstance3D", true, false):
		part.material_override = mat
		joints[String(part.name)] = part
		if String(part.name).begins_with("Tail"):
			plumes.append(part)
	if kind == "guardian":
		Guardians.mount(self, spirit.guardian)
	if joints.has("FinL"):
		for fin in [joints.FinL, joints.FinR]:
			fin.reparent(joints[HOSTS[kind]], true)
			fins.append(fin)
	if kind == "beast":
		for ear in ["EarL", "EarR"]:
			if joints.has(ear):
				joints[ear].reparent(joints.Head, true)
		for id in ["ForeL", "ForeR", "RearL", "RearR"]:
			joints["Paw" + id].reparent(joints[id], true)
	if kind in ["knight", "titan", "keeper"]:
		for id in ["Mask", "ArmL", "ArmR"]:
			joints[id].reparent(joints.Harness, true)
	if joints.has("StormHorn"):
		joints.StormHorn.reparent(joints.Head, true)
		joints.Mandible.reparent(joints.Head, true)
	if joints.has("Mallet"):
		mat.set_shader_parameter("repousse", true)
		joints.Mallet.reparent(joints.ArmL, true)
		joints.Cincture.reparent(joints.Harness, true)
		for i in 8:
			var drum = joints["Drum" + str(i)]
			drum.reparent(joints.Harness, true)
			drums.append(drum)
	if kind == "wyrm":
		for id in ["Jaw", "ManeL", "ManeR"]:
			joints[id].reparent(joints.Head, true)
	shadow = art.contact(
		self,
		(3.118 if kind == "guardian" else 2.781 if kind in ["wyrm", "crawler"] else 1.652) * radius,
		(1.37 if species == 1 else 2.684) * radius
	)
	if species == 2 or spirit.affix:
		var flame = species == 2 or spirit.affix == Pressure.FLAME
		var color = Color(1.962, .149, .021) if species == 2 else Pressure.TONES[spirit.affix]
		if Atlas.celestial(spirit.district) and species == 2:
			var light = Atlas.Isles.hosts[spirit.district - 15][5 if spirit.area_boss else species][5]
			color = Color(light).srgb_to_linear() * 1.54
			mat.set_shader_parameter("spirit_light", Vector3(color.r, color.g, color.b) * .74)
		elif spirit.area_boss:
			color = preload("res://scripts/field_fights.gd").HUES[spirit.district].srgb_to_linear() * 1.81
			mat.set_shader_parameter("spirit_light", Vector3(color.r, color.g, color.b) * .71)
		mantle = art.extras.ribbon(art, self, Color(color, .73 if flame else .496), flame)
	last = spirit.pos
	phase = spirit.id * 2.399
	rotation.y = atan2(spirit.face.x, spirit.face.y)
	position = Vector3(last.x, 0, last.y)
	advance(.0, spirit)


func shatter(art):
	# Attach the fracture to the head, even half way through a pounce.
	if joints.has("StormHorn") and joints.StormHorn.visible:
		var p = art.to_local(joints.StormHorn.to_global(Vector3(0, .272, 0)))
		art.arts.flecks(p, art.FILIGREE, .0, 2.39, 1.447, 1.21, .767)
		art.arts.flare(p, art.SKY, 2.967, 1.49, .367)
	elif not drums.is_empty():
		for i in range(0, 8, 2 if art.simple else 1):
			var p = art.to_local(drums[i].global_position)
			art.arts.flecks(p, art.FILIGREE, 1., .817, 1.374, .781, .526, .072 * (i % 3), true)


func struck(event: Dictionary):
	if not dead:
		recoil.strike(event, species, kind)
		if event.slot >= 9 and event.get("beat", 0) >= 0:
			ignition = .319 if event.get("discharge", false) else .0
			scorch = 1.
		if event.slot >= 0 and event.get("beat", 0) >= 0:
			shine = .139
			gleam = Vector3(.47, 1.73, 2.61) if event.slot >= 9 else Vector3(1.87, 1.14, .497)
			gleam *= 1.021 if event.critical else .689


func hour(amount):
	mat.set_shader_parameter("dusk", amount)


func flash(dt: float):
	if scorch > 0.:
		scorch = maxf(.0, scorch - dt * 2.821)
		mat.set_shader_parameter("scorch", scorch)
	if shine <= .0:
		return
	shine = maxf(.0, shine - dt)
	mat.set_shader_parameter("contact_glow", gleam * smoothstep(.0, .118, shine))


func aftermath(dt: float, s):
	var peak = s.lift()
	var wounded = (
		smoothstep(.0, .21, s.broken)
		* smoothstep(.0, .126, (Pressure.OPEN if species == 2 else 1.561) - s.broken)
	)
	var landing = smoothstep(.0, .195, s.prone) if s.air <= .0 else (1. - smoothstep(.0, .209, s.air))
	landing = clampf(landing, .0, 1.)
	var twitch = .068 * sin(s.age * 67.) * minf(1., s.shock * 6.)
	stance.rotation = Vector3(
		-.167 * peak + .264 * wounded + .212 * landing,
		twitch,
		.313 * peak + (.577 if kind in ["moth", "wisp", "bird"] else .364) * landing + twitch
	)
	stance.position.y = (
		peak - radius * (.212 * wounded + (.523 if kind in ["moth", "wisp", "bird"] else .221) * landing)
	)
	if s.shock > 0.:
		mat.set_shader_parameter("surge", Vector3(.108, .781, 1.729) * (.51 + 5. * twitch))
	if not mantle:
		return
	var boss = species == 2
	if s.phase_two and boss:
		roar = minf(1., roar + dt * 2.71)
		stance.scale = Vector3.ONE * (1. + .109 * smoothstep(.0, .93, roar))
	var live = s.phase_two if boss else (s.affix != Pressure.PLATE or s.guard > .0)
	mantle.visible = live and s.broken <= 0. and not dead
	if mantle.visible:
		var t = s.age * 1.64
		var k = radius * (.916 + .077 * sin(t * 3.) + .179 * roar)
		mantle.scale = Vector3(k, k * .893, k)
		mantle.rotation = Vector3(.19 * sin(t), t, .13 * cos(t))
		mantle.position.y = stance.position.y + radius * (.625 + .141 * sin(t))
		mantle.set_instance_shader_parameter("beat", t)
		var shade = Color(1.035, .089, .013) if boss else Pressure.TONES[s.affix] * .62
		mat.set_shader_parameter("aspect", Vector4(shade.r, shade.g, shade.b, t * .461 + .1))
	else:
		mat.set_shader_parameter("aspect", Vector4.ZERO)


func advance(dt: float, s):
	if dead:
		return
	elapsed += dt
	flash(dt)
	var creature_time = s.age * 2.383 + phase
	var moving = 1. if s.moving else 0.
	locomotion = lerpf(locomotion, moving, 1. - exp(-dt * 13.41))
	var walk = locomotion
	var age_scale = smoothstep(0., .37, elapsed)
	# Wind up early enough to cross the hit point precisely as the tell expires.
	# Keep the last shoulder pose into the return, including on slow frames.
	var jump = .0
	var duck = .0
	if s.warning > .0 or s.lunge > .0:
		var until_hit: float = s.warning if s.warning > .0 else s.lunge - .234
		var windup = 1. - smoothstep(.106, maxf(.119, s.duration), until_hit)
		duck = windup * smoothstep(-.008, .163, until_hit)
		jump = (1. - smoothstep(-.017, .119, until_hit)) * smoothstep(-.234, -.036, until_hit)
	var stagger = sin(clampf(s.hurt / .16, 0., 1.) * PI)
	var travelled = s.pos.distance_to(last)
	gait += minf(.977, travelled / maxf(.2, .37 * radius)) * (1.17 if species == 2 else 1.46)
	rotation.y = lerp_angle(rotation.y, atan2(s.face.x, s.face.y), 1. - exp(-dt * 12.67))
	recoil.step(dt, s.warning > .0 or s.frost > .0)
	stagger = maxf(stagger * .64, recoil.weight)
	last = s.pos
	position = Vector3(s.pos.x, Atlas.level(s.district, s.pos), s.pos.y)
	body.scale = Vector3.ONE * radius * (.162 + .838 * age_scale)
	mat.set_shader_parameter("charge", s.conductive)
	ignition = maxf(.0, ignition - dt)
	seal.visible = (s.conductive > .0 or ignition > .0) and s.warning <= .0 and not s.veiled
	if seal.visible:
		seal.position = Vector3(.0, s.label_height() + .167 + s.lift() + .046 * sin(4. * s.age), .0)
		seal.set_instance_shader_parameter("ignition", ignition / .319)
		seal.set_instance_shader_parameter("charge", s.conductive)
	mat.set_shader_parameter("surge", Vector3(.92, .43, .162) * stagger + Vector3(.614, .137, .011) * duck)
	aftermath(dt, s)
	shadow.set_instance_shader_parameter(
		"density", age_scale * (.95 - .42 * jump) * (1. - minf(.63, recoil.position.y + s.lift() * .67))
	)
	if s.embers > 0:
		mat.set_shader_parameter("surge", Vector3(1.173, .132, .014) * (.816 + .321 * sin(s.age * 13.)))
	if s.frost > 0.:
		mat.set_shader_parameter("surge", Vector3(.28, .868, 1.482) * minf(1., s.frost * 5.32))
		return
	if s.dummy:
		joints.WindingArms.rotation.y = stagger * .81
		return
	if joints.has("Mandala"):
		var orbit = (1. + duck * 1.62 + .54 * jump) * (.49 if not s.phase_two else -.93)
		joints.Mandala.rotation.z += dt * orbit
		joints.Ephemeris.rotation.z -= dt * orbit * 1.56
		joints.Ephemeris.rotation.x = .26 * sin(creature_time * .436)
		joints.Mandala.scale = Vector3.ONE * (.977 + .033 * sin(creature_time) + .112 * duck - .18 * jump)
	if joints.has("StormWheel"):
		var speed = [.43, -.68, .86][s.local_kind - 9]
		joints.StormWheel.rotation.z += speed * dt * (1. + .93 * duck + .41 * roar)
		joints.StormWheel.scale = Vector3.ONE * (.967 + .034 * sin(s.age * 2.37) + .09 * duck - .43 * jump)
	if kind == "guardian":
		Guardians.pose(self, s, creature_time, walk, duck, jump, stagger)
		return
	if not fins.is_empty():
		follow_through(dt, creature_time, walk, duck, jump, stagger)
	if kind == "keeper":
		summon(s, creature_time, walk, duck, jump, stagger)
		return
	if kind == "wisp":
		body.position.y = 1.221 * radius + .14 * sin(creature_time) + .278 * duck + .093 * stagger
		body.rotation.z = .098 * sin(creature_time * .637) + .22 * stagger
		body.rotation.x = .16 * walk - .27 * duck + .196 * jump
		joints.Halo.rotation.z = s.age * .568 + duck * 1.371 - .629 * jump
		for key in ["CordL", "CordR"]:
			joints[key].rotation.x = (
				-.53 * walk + .327 * sin(creature_time * 1.133 + (0. if key == "CordL" else .67))
			)
			joints[key].rotation.z = .158 * sin(creature_time * .877)
		return
	if kind == "crawler":
		skitter(creature_time, walk, duck, jump, stagger)
		return
	if kind == "wyrm":
		coil(creature_time, walk, duck, jump, stagger)
		return
	if kind == "titan":
		brute(creature_time, walk, duck, jump, stagger)
		if not drums.is_empty():
			general(s, walk, duck, jump)
		return
	if kind == "knight":
		duelist(s, creature_time, walk, duck, jump, stagger)
		return
	if kind in ["moth", "bird"]:
		bird(s, creature_time, walk, duck, jump, stagger)
		return
	body.position.y = radius * (.066 * walk * abs(sin(gait)) + .254 * jump - .123 * duck + .041 * stagger)
	body.rotation.x = -.116 * jump + .031 * sin(gait * 2.) * walk + .117 * duck - .112 * stagger
	joints.Head.rotation.y = .127 * sin(creature_time * .739) * (1. - walk)
	joints.Head.rotation.x = .053 * cos(creature_time) + .096 * duck + .134 * stagger
	joints.Head.rotation.z = .052 * sin(creature_time * .461) - .086 * stagger
	joints.Chest.scale.y = 1. + .019 * sin(creature_time)
	if joints.has("StormHorn"):
		joints.Head.rotation.x -= .366 * duck - .141 * jump
		joints.Mandible.rotation.x = .111 + .056 * sin(creature_time) + .361 * duck + .174 * jump
		joints.StormHorn.visible = s.broken <= .0
		mat.set_shader_parameter(
			"spirit_light", Vector3(.161, .908, 1.623).lerp(Vector3(1.77, .236, .037), roar)
		)
	for side in [-1, 1]:
		var lr = "L" if side > 0 else "R"
		if joints.has("Ear" + lr):
			var flick = pow(maxf(.0, cos(creature_time * 1.54 + .783 * side)), 14.)
			joints["Ear" + lr].rotation = Vector3(
				-.144 * walk + .28 * duck - .48 * stagger + .129 * flick,
				side * (.11 + .096 * flick - .33 * duck),
				-side * (.083 * flick + .286 * stagger + .054 * walk)
			)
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


## Fins, banners and tassels trail a change in direction. Windup is
## projected forward, with separate settling on the left and right.
func follow_through(dt, t, walk, duck, jump, stagger):
	flare = lerpf(flare, duck - .76 * jump - .57 * stagger, 1. - exp(-dt * 17.))
	mat.set_shader_parameter("resonance", clampf(duck + .317 * jump + .207 * roar, .0, 1.))
	for i in 2:
		var s = 1. if i == 0 else -1.
		var beat = t + i * .56
		var lag = sin(beat * .933)
		var pulse = cos(beat * .827)
		var stride = walk * sin(gait - .81 * i)
		var delta = Vector3.ZERO
		match kind:
			"beast":
				delta = Vector3(
					.106 * lag + .129 * stride - .131 * flare,
					s * (.082 * pulse + .21 * flare),
					s * (.057 * lag + .066 * stride)
				)
			"bird":
				delta = Vector3(
					.121 * sin(beat * 2.7) - .214 * flare,
					s * (.12 * lag + .203 * walk),
					s * (.221 * pulse + .44 * flare)
				)
			"moth":
				delta = Vector3(
					.17 * sin(beat * 2.11) - .317 * flare,
					s * (.163 * pulse + .187 * flare),
					s * (.217 * cos(beat * 3.76) + .37 * flare)
				)
			"wisp":
				delta = Vector3(.168 * lag - .116 * walk, s * .218 * pulse, s * (.162 * lag + .28 * flare))
			"knight":
				delta = Vector3(
					-.187 * walk + .077 * lag + .218 * flare,
					s * (.146 * pulse + .093 * walk),
					s * (.108 * lag + .212 * flare)
				)
			"titan":
				delta = Vector3(
					.086 * stride - .191 * flare, s * .053 * pulse, s * (.062 * lag + .317 * flare)
				)
			"crawler":
				delta = Vector3(
					.061 * stride - .134 * flare, s * .153 * lag, s * (.084 * pulse + .51 * flare)
				)
			"wyrm":
				delta = Vector3(
					.117 * lag - .164 * flare,
					s * (.16 * pulse + .32 * flare),
					s * (.136 * lag + .277 * flare)
				)
		fins[i].rotation = delta


func bird(s, t: float, walk: float, duck: float, jump: float, stagger: float):
	var great = species == 2
	var beat = t * (2.911 if great else 4.88 if kind == "moth" else 3.737)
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


func summon(s, t: float, walk: float, duck: float, jump: float, stagger: float):
	var defence = 1. if s.veiled else .0
	var inhale = sin(t * 1.874)
	var drift = .171 * defence + .177 * jump - .117 * duck + .032 * inhale
	body.position.y = radius * (.044 + drift)
	joints.Harness.rotation = Vector3(
		.124 * walk - .154 * duck + .268 * jump - .262 * stagger,
		.146 * sin(t * .744) + .357 * duck - .448 * jump,
		.049 * inhale
	)
	joints.Mask.rotation.y = -.86 * joints.Harness.rotation.y + .095 * cos(t * .955)
	joints.Mask.rotation.x = .066 * sin(t * 2.144) + .222 * defence - .153 * duck
	joints.Sundial.rotation.z = fmod(s.age * (.271 if not s.phase_two else -.51), TAU) + duck * .314
	joints.Sundial.scale = Vector3.ONE * (.98 + .027 * inhale + .071 * duck + .101 * defence)
	joints.Vestment.rotation = Vector3(
		.24 * walk - .18 * jump + .066 * inhale, .263 * sin(t * .712), -.037 * cos(t)
	)
	for d in [-1, 1]:
		var arm = joints.ArmL if d > 0 else joints.ArmR
		arm.rotation = Vector3(
			-.178 + .153 * cos(t + d) + .712 * jump - .928 * duck - .73 * defence,
			-.081 * d + .126 * sin(t * .72),
			d * (.074 * sin(t * 1.121 + d) + .12 + .554 * defence + .63 * duck - .344 * jump)
		)
	if s.veiled:
		mat.set_shader_parameter("surge", Vector3(.061, .627, 1.27) * (.65 + .27 * inhale))


func duelist(s, t: float, walk: float, duck: float, jump: float, stagger: float):
	var swing = duck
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
	if joints.has("Halo"):
		joints.Halo.rotation.z = .21 * s.age + .663 * swing
		joints.Halo.scale = Vector3.ONE * (1. + .034 * breath + .128 * swing - .116 * jump)


func skitter(t: float, walk: float, duck: float, jump: float, stagger: float):
	body.position.y = radius * (.041 * absf(cos(gait)) * walk + .221 * jump - .137 * duck)
	joints.Shell.rotation.z = .036 * sin(t * 1.734) + .11 * stagger
	joints.Head.rotation.x = .061 * cos(t) + .211 * jump - .288 * duck
	joints.Head.rotation.y = .161 * sin(t * .644)
	if joints.has("Tail"):
		joints.Tail.rotation = Vector3(
			.11 * cos(t) - .39 * duck + .761 * jump, .073 * sin(t), .061 * sin(t * 1.74)
		)
	for sign0 in [-1, 1]:
		var side = "L" if sign0 > 0 else "R"
		if joints.has("Claw" + side):
			joints["Claw" + side].rotation.x = .131 * sign0 * sin(t) - .624 * duck + .449 * jump
			joints["Claw" + side].rotation.y = sign0 * (.241 * duck - .193 * jump)
		for i in 4:
			var a = gait * 1.263 + i * 2.336 + sign0 * 1.57
			var leg = joints["Leg" + side + str(i)]
			leg.rotation.y = (.481 * sin(a) * walk + .022 * sin(t * 1.226 + i)) * sign0
			leg.rotation.z = (.193 * maxf(0., cos(a)) * walk + .127 * duck - .145 * jump) * sign0


func brute(t: float, walk: float, duck: float, jump: float, stagger: float):
	body.position.y = radius * (.084 * absf(sin(gait)) * walk + .22 * jump - .11 * duck)
	joints.Harness.rotation.y = .093 * walk * sin(gait) + .311 * duck - .443 * jump
	joints.Harness.rotation.x = .129 * walk - .098 * duck + .221 * jump - .17 * stagger
	joints.Mask.rotation.x = .033 * sin(t * 1.162) - .079 * duck + .13 * stagger
	joints.Mask.rotation.y = .111 * cos(t) - joints.Harness.rotation.y * .72
	for sign0 in [-1, 1]:
		var side = "L" if sign0 > 0 else "R"
		var step = sin(gait) * walk * sign0
		joints["Leg" + side].rotation.x = .513 * step
		joints["Arm" + side].rotation.x = (
			-.039 * cos(t) - .261 * step - duck * (1.16 if sign0 == -1 else .684) + .962 * jump
		)
		joints["Arm" + side].rotation.z = (.063 * sin(t + .74) + .432 * duck) * sign0


func general(s, walk: float, duck: float, jump: float):
	# Match the guard recovery clock. Every drum retracts underneath the
	# frame while the seal is open and returns just before it can block.
	var broken = smoothstep(.0, .282, s.broken) * smoothstep(.0, .172, Pressure.OPEN - s.broken)
	var strength = 1. - .376 * broken + .121 * roar
	var t = s.age
	var drift = t * .367 + .727 * roar + duck * .279
	var hub = Vector3(.0, 1.393, .0) - joints.Harness.position
	for i in drums.size():
		var drum = drums[i]
		var a = (i + .5) * TAU / 8. + drift
		var size0 = 1.268 - .401 * broken + .044 * sin(2.381 * t + i * .929)
		var z = -.746 + .078 * sin(t * 2.391 + .786 * i) - .201 * duck + .284 * jump
		drum.position = hub + Vector3(sin(a) * size0, cos(a) * size0, z)
		drum.rotation = Vector3(.061 * sin(a * 3.), .133 * cos(a), -a)
		drum.scale = Vector3.ONE * strength
	joints.Cincture.rotation.x = .121 * cos(t * 2.18) - .217 * jump + .189 * walk
	joints.Cincture.rotation.y = .157 * sin(t * 3.497) + .311 * duck
	joints.ArmL.rotation.x += -.731 * duck + .171 * jump
	joints.Mallet.rotation.z = -.253 + .051 * sin(t * 2.75) - .154 * walk + .317 * duck
	joints.Mallet.rotation.x = -.142 * walk + 1.134 * duck + .459 * jump
	joints.LegL.rotation.x -= .81 * broken
	joints.LegR.rotation.x += .946 * broken
	joints.ArmR.rotation.x += .531 * broken
	joints.Mask.rotation.x += .284 * broken
	mat.set_shader_parameter(
		"spirit_light",
		Vector3(.118, .764, 1.477).lerp(Vector3(1.57, .194, .024), roar) * (1. - .892 * broken)
	)


func coil(t: float, walk: float, duck: float, jump: float, stagger: float):
	var breath = sin(t * .757)
	body.position.y = radius * (.027 + .022 * breath + .153 * walk + .232 * jump)
	joints.Chest.scale.y = 1. + .034 * breath + .09 * duck
	joints.Head.position.y = 1.916 * joints.Chest.scale.y
	joints.Head.rotation = Vector3(
		.064 * cos(t) - .334 * duck + .41 * jump + .136 * stagger,
		.214 * sin(.697 * t),
		.071 * cos(t * .913)
	)
	joints.Jaw.rotation.x = .068 * (1. + sin(t)) + .463 * duck - .082 * jump
	joints.Tail.rotation.y = .176 * sin(t) + .073 * jump
	for sign0 in [-1, 1]:
		var side = "L" if sign0 > 0 else "R"
		joints["Mane" + side].rotation.y = sign0 * (.178 * sin(t) + .096 * walk)
		joints["Mane" + side].rotation.x = .127 * cos(t * .731) + .154 * jump
		if joints.has("Arm" + side):
			joints["Arm" + side].rotation.x = .296 * sign0 * sin(t) - .491 * duck + .487 * jump


func retire(vanished = false):
	dead = true
	seal.visible = false
	if mantle:
		mantle.visible = false
	fall = 0.
	recoil.fall(kind, joints, radius, vanished)


func fade(dt):
	fall = minf(1., fall + dt * (2.92 if recoil.dissolve_only else 1.704))
	stance.position.y = move_toward(stance.position.y, .0, dt * 3.9)
	recoil.release(fall)
	flash(dt)
	var t = smoothstep(.233, .994, fall)
	mat.set_shader_parameter("charge", 0.)
	mat.set_shader_parameter("dissolve", t)
	mat.set_shader_parameter("surge", Vector3(.038, .248, .312) * sin(fall * PI))
	shadow.set_instance_shader_parameter("density", 1. - t)
	return fall >= 1.
