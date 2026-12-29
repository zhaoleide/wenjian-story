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


func release():
	shot = -1
	clock = .0
	swing = .0
	pull = .0
	raise = .0
	lead = Vector3.ZERO


func reset():
	release()
	remaining = .0
	manual = .0


func override_view(seconds: float):
	release()
	manual = seconds


func begin(e: Dictionary, auto: bool):
	release()
	automatic = auto
	if e.slot == 4:
		remaining = .0
	if e.slot not in [3, 8] or manual > .0:
		return
	shot = e.slot
	span = e.span
	var d: Vector2 = e.to - e.at
	axis = Vector3(d.x, .0, d.y).limit_length(3.93)


func accent(duration: float, intensity: float):
	# Simultaneous critical hits share a single accent. Preserve a boss
	# finisher when the same tick also contains ordinary hits.
	var length = duration * (.748 if automatic else 1.)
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
	var parity = 1. if shot == 3 else -1.
	# Pull out first to keep the ground telegraph visible, drift on the
	# descending sword and close on the release. No camera roll.
	swing = parity * (.176 * frame - .063 * drop) * scale0
	pull = (.873 * frame - .636 * drop - .28 * settle) * scale0
	raise = (.043 * frame + .052 * drop) * scale0
	lead = axis * (.149 * frame + .067 * drop) * scale0
	if risk:
		pull = maxf(.0, pull)
		lead *= .42
