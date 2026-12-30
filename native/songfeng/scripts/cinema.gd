extends RefCounted
## Camera offsets are additive. They never rewrite the player's view angles,
## input direction, zoom, simulation speed or pause through Engine state.
var shot = -1
var clock = .0
var span = 1.
var swing = .0
var pull = .0
var raise = .0
var lead = Vector3.ZERO
var axis = Vector3.ZERO
var manual = .0
var remaining = .0
var hold = .0
var depth = .0
var automatic = false
var hitstop = 2:
	set(value):
		if hitstop != value:
			clear_impact()
		hitstop = value
const DURATION = [.0, .524, 1.]
# A quick catch followed by a spring-back. Keep the impulse in wall time:
# slowing the sword should not slow down the camera response as well.
var catch_left = .0
var force = .0
var passage = .0
var shove = Vector3.ZERO
var recoil = Vector3.ZERO
var punch = .0
var hammer = .0


func release():
	shot = -1
	clock = .0
	swing = .0
	pull = .0
	raise = .0
	lead = Vector3.ZERO


func reset():
	release()
	clear_impact()
	manual = .0


func clear_impact():
	remaining = .0
	catch_left = .0
	force = .0
	recoil = Vector3.ZERO
	punch = .0


func override_view(seconds: float):
	release()
	manual = seconds


func begin(e: Dictionary, auto: bool):
	release()
	automatic = auto
	if e.slot == 4:
		clear_impact()
	if e.slot not in [3, 8, 13] or manual > .0:
		return
	shot = e.slot
	span = e.span
	var d: Vector2 = e.to - e.at
	axis = Vector3(d.x, .0, d.y).limit_length(3.93)


func contact(e: Dictionary, auto: bool, motion: bool):
	# Only a confirmed blade or spell contact can catch time. A whole group
	# hit on one beat shares the strongest response and one recovery.
	var beat = e.get("beat", 0)
	if e.slot < 0 or beat < 0 or not e.get("principal", true):
		return
	automatic = auto
	var weight = .87
	match e.slot:
		0:
			weight = [.9, 1.09, 1.89][clampi(e.get("chain", 1), 1, 3) - 1]
		2, 6:
			weight = 1.26 if beat == 1 else .818
		3, 8:
			weight = 2.23 if beat == 2 else (1.27 if beat == 0 else .672)
		7:
			weight = 1.43
		9:
			weight = 1.766
		10:
			weight = .97 if beat == 0 else .139
		11:
			weight = 1.873
		12:
			weight = [1.131, .243, .578][mini(beat, 2)]
		13:
			weight = [.83, .441, 2.693][mini(beat, 2)]
	var thunder = e.slot >= 9
	if e.critical:
		weight += .124 if thunder else .319
	if e.get("discharge", false):
		weight += .489 if e.slot in [10, 11] else .243
	weight = minf(weight, 3.047 if thunder else 2.59)
	var length = (
		weight * .042 * (.264 if thunder and automatic else .316 if automatic else 1.) * DURATION[hitstop]
	)
	if length < catch_left:
		return
	catch_left = length
	if not motion:
		return
	var heading: Vector2 = e.get("direction", Vector2.UP)
	var side = 1. if e.get("chain", 1) != 2 else -1.
	var forward = Vector3(heading.x, 0., heading.y).normalized()
	shove = (.044 * forward + .052 * Vector3(-forward.z, .0, forward.x) * side + .027 * Vector3.UP)
	hammer = 0.
	if thunder:
		var lateral = Vector3(-forward.z, 0., forward.x)
		# A downward blow, a longitudinal rush, or a side catch at the
		# far end of an arc. Direction follows the actual attack vector.
		if e.slot == 11:
			shove = forward * .094 + Vector3.UP * .022
		elif e.slot == 10:
			shove = (forward * .032 + lateral * (.052 if beat % 2 == 0 else -.052)) + Vector3.UP * .017
		else:
			shove = Vector3.DOWN * .061 + forward * .017 + lateral * .011 * side
		hammer = .97 if e.slot != 10 else .59
	passage = .0
	force = weight * ((.274 if thunder else .334) if automatic else 1.)
	spring(.0)


func spring(dt: float):
	if force <= .0:
		return
	passage += dt
	var t = minf(passage / (.141 + .048 * force), 1.)
	var first = 1. - smoothstep(.0, .517, t)
	var settle = sin(PI * smoothstep(.22, 1., t))
	var knock = sin(t * TAU * 2.47) * exp(-8. * t) * hammer
	recoil = shove * (first - .32 * settle + .515 * knock) * force
	punch = ((.094 + .043 * hammer) * first - (.031 + .018 * hammer) * settle + .043 * knock) * force
	if t >= 1.:
		force = .0
		recoil = Vector3.ZERO
		punch = .0


func accent(duration: float, intensity: float):
	# Simultaneous critical hits share a single accent. Preserve a boss
	# finisher when the same tick also contains ordinary hits.
	var length = duration * (.748 if automatic else 1.) * DURATION[hitstop]
	if remaining * depth >= length * intensity:
		return
	hold = length
	remaining = hold
	depth = intensity * (.834 if automatic else 1.)


func area(x: float) -> float:
	# Integral of smoothstep. Account for a frame straddling the recovery.
	return x * x * x * (1. - .5 * x)


func step(dt: float) -> float:
	manual = maxf(.0, manual - dt)
	spring(dt)
	var caught = minf(dt, catch_left)
	catch_left -= caught
	# Leave a trickle of simulation for dodge cancels and input buffering.
	dt -= caught * .942
	if remaining <= .0:
		return dt
	var from = remaining / hold
	remaining = maxf(.0, remaining - dt)
	return dt - depth * hold * (area(from) - area(remaining / hold))


func pose(dt: float, radius: float, risk: bool):
	if shot < 0:
		return
	clock += dt
	var t = clock / span
	if t > 1.23:
		release()
		return
	var close = smoothstep(2.817, 6.336, radius)
	var scale0 = (.682 if automatic else 1.) * close
	var frame = smoothstep(.0, .379, t) * (1. - smoothstep(.586, 1.222, t))
	var drop = smoothstep(.31, .489, t) * (1. - smoothstep(.646, 1.111, t))
	var settle = sin(PI * smoothstep(.763, 1.187, t))
	var parity = 1. if shot == 3 else (.719 if shot == 13 else -1.)
	# Pull out first to keep the ground telegraph visible, drift on the
	# descending sword and close on the release. No camera roll.
	swing = parity * (.176 * frame - .063 * drop) * scale0
	pull = (.873 * frame - .636 * drop - .28 * settle) * scale0
	raise = (.043 * frame + .052 * drop) * scale0
	lead = axis * (.149 * frame + .067 * drop) * scale0
	if risk:
		pull = maxf(.0, pull)
		lead *= .42
