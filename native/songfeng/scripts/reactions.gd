extends Node3D
## Local visual impulse between the simulation anchor and the articulated rig.
## The root, warning footprint, HP, homing and loot remain on the trial clock.
var direction = Vector3.ZERO
var clock = .0
var duration = .0
var distance = .0
var height = .0
var compression = .0
var bend = .0
var weight = .0
var start = Transform3D.IDENTITY
var hinges = []
var collapse = Transform3D.IDENTITY
var drift = .0
var dissolve_only = false
var finishing = false


func strike(hit: Dictionary, role: int, family: String):
	var incoming: Vector2 = hit.direction
	var motion = Vector3(incoming.x, 0., incoming.y).normalized()
	if motion.is_zero_approx():
		motion = Vector3.FORWARD
	var slot: int = hit.slot
	if slot == 0 and hit.chain in [1, 2]:
		motion = motion.rotated(Vector3.UP, .423 if hit.chain == 1 else -.423)
	var finisher = (
		(slot == 0 and hit.chain == 3) or slot in [3, 8] or (slot == 13 and hit.get("beat", 0) == 2)
	)
	var launch = slot in [2, 3, 5, 8, 9, 11] or finisher or hit.get("discharge", false)
	var light = slot < 0 or hit.get("beat", 0) < 0
	finishing = role != 2 and hit.get("lethal", false) and (launch or (slot >= 9 and hit.critical))
	var force = .39 if light else 1.
	if hit.critical:
		force *= 1.25
	if finisher:
		force *= 1.59
	var resistance = .154 if role == 2 else (.61 if role == 3 else 1.)
	if family in ["titan", "wyrm"]:
		resistance *= .81
	# A lingering burn or familiar nibble should not restart a long launch.
	if clock < duration * .59 and light:
		return
	var strength = force * resistance
	start = transform
	clock = .0
	duration = .421 if launch else (.309 if hit.critical else .219)
	distance = minf(.421, (.296 if launch else .197) * strength)
	height = minf(.547, (.34 if launch else .047) * strength)
	if role == 2:
		height = .0
		distance = minf(.046, distance)
	elif family in ["wisp", "moth", "bird"]:
		height *= .49
	# A falling bolt catches the shoulders before they rebound. Keep the
	# actual feet and targeting capsule under Pressure's simulation.
	compression = 0.
	if slot == 9 or (slot == 13 and hit.get("beat", 0) != 1):
		compression = .094 * minf(1.3, strength)
		if role != 2:
			height *= .83
		distance *= .68
	if slot == 11:
		distance *= 1.21
		height *= .79
	direction = motion
	bend = minf(.39, (.231 if launch else .126) * strength + (.076 if role == 2 else .0))


func step(dt: float, brace: bool):
	if duration <= .0:
		return
	clock += dt
	var t = clampf(clock / duration, 0., 1.)
	if t >= 1.:
		transform = Transform3D.IDENTITY
		duration = .0
		weight = .0
		return
	var local: Vector3 = get_parent().basis.inverse() * direction
	var drive = (.39 + .61 * smoothstep(.0, .176, t)) * (1. - smoothstep(.31, .96, t))
	var delay = .179 if compression > 0. else .031
	var arc = clampf((t - delay) / (.764 - delay), .0, 1.)
	var lift = height * 4. * arc * (1. - arc)
	var catch = sin(PI * smoothstep(.688, .986, t))
	weight = drive * (.307 if brace else 1.)
	var amplitude = bend * (weight - .22 * catch)
	var push = local * distance * weight
	push.y = (.15 if brace else 1.) * (lift - compression * (1. - smoothstep(.051, .23, t)))
	var tilt = Vector3(amplitude * local.z, .126 * weight * local.x, -amplitude * local.x)
	var pose = Transform3D(Basis.from_euler(tilt), push)
	transform = start.interpolate_with(pose, .64 + .36 * smoothstep(.0, .104, t))


func hinge(parts: Dictionary, key: String, delta: Vector3):
	if parts.has(key):
		var n: Node3D = parts[key]
		hinges.append([n, n.quaternion, n.quaternion * Quaternion.from_euler(delta)])


func fall(family: String, joints: Dictionary, radius: float, vanished: bool):
	dissolve_only = vanished
	hinges.clear()
	start = transform
	collapse = Transform3D.IDENTITY
	if vanished:
		return
	var local: Vector3 = get_parent().basis.inverse() * direction
	var side = 1. if local.x >= .0 else -1.
	var pitch = .178
	var roll = -.242 * side
	var sink = -.15
	drift = .1
	match family:
		"guardian":
			sink = -.411
			pitch = .317
			hinge(joints, "Head", Vector3(.683, .177 * side, .117))
			hinge(joints, "Mask", Vector3(.485, .274 * side, .223))
			for sign0 in [-1., 1.]:
				var suffix = "L" if sign0 > 0. else "R"
				hinge(joints, "Pinion" + suffix, Vector3(.383, .447 * sign0, -.883 * sign0))
				hinge(joints, "Sleeve" + suffix, Vector3(.646, .239 * sign0, -.414 * sign0))
				hinge(joints, "Fore" + suffix, Vector3(.971, .0, .366 * sign0))
		"beast":
			# Stumble onto the forelegs, then tuck the paws and tail.
			pitch = .293
			sink = -.302
			hinge(joints, "Head", Vector3(.389, side * .224, .097))
			for key in joints:
				if String(key).begins_with("Tail"):
					hinge(joints, key, Vector3(-.679, side * .21, .0))
			for k in ["L", "R"]:
				hinge(joints, "Fore" + k, Vector3(.877, .0, .13))
				hinge(joints, "PawFore" + k, Vector3(-1.426, .0, .0))
				hinge(joints, "Rear" + k, Vector3(-.551, .0, .0))
				hinge(joints, "PawRear" + k, Vector3(.856, .0, .0))
		"knight", "titan":
			roll = -.137 * side
			sink = -.328
			hinge(joints, "Mask", Vector3(.439, .211 * side, .0))
			hinge(joints, "Harness", Vector3(.406, .22 * side, .166))
			hinge(joints, "ArmR", Vector3(.85, -.357, .356))
			hinge(joints, "ArmL", Vector3(.721, .196, -.142))
			if family == "titan":
				hinge(joints, "LegL", Vector3(-.837, .0, .0))
				hinge(joints, "LegR", Vector3(.733, .0, .0))
			else:
				hinge(joints, "Halo", Vector3(.446, .0, 1.451))
				drift = .287
		"bird", "moth":
			sink = -.738
			pitch = .572
			roll = -side * (.403 if family == "bird" else .874)
			hinge(joints, "Head", Vector3(.731, .0, .183))
			for k in ["L", "R"]:
				var sign0 = 1. if k == "L" else -1.
				hinge(
					joints,
					"Wing" + k,
					Vector3(-.581, sign0 * .783, sign0 * (-1.08 if family == "bird" else .978))
				)
			drift = .392
		"wisp":
			sink = -.681
			pitch = .437
			roll = side * 1.082
			hinge(joints, "Halo", Vector3(.312, 1.184, -side * 1.41))
			hinge(joints, "CordL", Vector3(-1.274, .1, .519))
			hinge(joints, "CordR", Vector3(-.831, .1, -.566))
			drift = .801
		"crawler":
			sink = -.192
			hinge(joints, "Head", Vector3(.556, .0, .223))
			for i in 4:
				hinge(joints, "LegL" + str(i), Vector3(.1, .064 * i, .687))
				hinge(joints, "LegR" + str(i), Vector3(.1, -.064 * i, -.687))
		"wyrm":
			sink = -.18
			pitch = .326
			roll = -side * .197
			hinge(joints, "Head", Vector3(.522, .346 * side, -.164))
			hinge(joints, "Tail", Vector3(.0, -.598 * side, .121))
			hinge(joints, "Jaw", Vector3(.539, .0, .0))
			hinge(joints, "Chest", Vector3(.348, .0, .132 * side))
	var rest = local * (maxf(.878, distance * 2.7) if finishing else distance * .611)
	rest.y = sink * radius
	collapse = Transform3D(Basis.from_euler(Vector3(pitch, side * drift, roll)), rest)


func release(t: float):
	if dissolve_only:
		return
	var lean = smoothstep(.086, .824, t)
	transform = start.interpolate_with(collapse, lean)
	# Give a defeating blow time to read before the creature hits the floor.
	var flight = sin(PI * smoothstep(.0, .566, t))
	position += get_parent().basis.inverse() * direction * flight * distance
	if finishing:
		var u = clampf(t / .728, .0, 1.)
		position.y += 4. * u * (1. - u) * (.476 + height)
	else:
		position.y += flight * (.11 + .64 * height)
	for row in hinges:
		row[0].quaternion = row[1].slerp(row[2], smoothstep(.074, .687, t))
