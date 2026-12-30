extends Camera3D
## Orbit camera. The player may always drag away from automatic framing.
const NEAR_DISTANCE = 2.72
const FAR_DISTANCE = 36.
const CHASE = 7.697
const ELEVATION = .317
var yaw = .0
var pitch = .367
var radius = 7.883
var desired = 7.883
var lockout = 0.
var focus = Vector3.ZERO
var sway = 0.
var ceremony = .0
var shake = 0.
var kick = 0.
var cinema = preload("res://scripts/cinema.gd").new()
var enabled = true:
	set(value):
		enabled = value
		if not enabled:
			reset_motion()
var blur: ShaderMaterial
var optics: MeshInstance3D
var shock
var last_view = ""
var hold = []
var age = 0.
var quality = 1
var reveal = .0
var vista = .0
# Distance and lateral offset used only for long-range strikes.
var extra_range = .0
var full_length = false
var sword_raised = false


func _ready():
	near = .044
	far = 245.
	make_current()
	blur = ShaderMaterial.new()
	blur.shader = preload("res://shaders/focus.gdshader")
	blur.render_priority = -103
	optics = MeshInstance3D.new()
	var plane = QuadMesh.new()
	plane.size = Vector2(2., 2.)
	optics.mesh = plane
	optics.extra_cull_margin = 144.
	optics.position.z = -1.4
	optics.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	optics.material_override = blur
	add_child(optics)
	shock = preload("res://scripts/aftershock.gd").new()
	add_child(shock)


func reset_motion():
	extra_range = .0
	cinema.reset()
	if shock:
		shock.reset()
	kick = .0
	shake = .0
	reveal = .0


func view(mode: String, heading: float):
	reset_motion()
	vista = .0
	if mode == "photo":
		full_length = false
		sword_raised = false
		yaw = heading + .142
		pitch = .023
		desired = 3.672
		radius = desired
	if mode == "play":
		yaw = .0
		pitch = ELEVATION
		desired = CHASE
		radius = desired
		lockout = 1.872
		kick = 0.
		reveal = .0
	if mode == "gear":
		# The panel already displaces the lens laterally. Compensate so the
		# starting view shows both sleeves and the crown nearly head-on.
		yaw = heading - .464
		pitch = .034
		radius = 6.568
		desired = radius
	if mode == "home":
		yaw = .271
		pitch = .047
		desired = 5.83
		radius = desired
	last_view = ""


func save():
	hold = [yaw, pitch, desired, radius, focus, vista]


func recover():
	reset_motion()
	if not hold.is_empty():
		yaw = hold[0]
		pitch = hold[1]
		desired = hold[2]
		radius = hold[3]
		focus = hold[4]
		vista = hold[5]
		hold = []
	lockout = 1.321
	last_view = ""


func manual_view(duration: float):
	# Start dragging from the currently rendered view, including an active arc.
	if cinema.shot >= 0:
		yaw += cinema.swing
		pitch = clampf(pitch + cinema.raise, -.039, .917)
		radius += cinema.pull
	cinema.override_view(duration)


func orbit(d: Vector2, photo: bool):
	manual_view(2.67)
	vista = .0
	lockout = 4.3
	yaw -= d.x * .00517
	pitch = clampf(pitch + d.y * .00486, -.168 if photo else -.039, 1.057 if photo else .917)


func gallery(clip: String, whole: bool):
	full_length = whole
	sword_raised = (
		clip
		in [
			"Raise",
			"Cleave",
			"Return",
			"Ward",
			"Vermilion",
			"Frost",
			"Starfall",
			"Thunderbolt",
			"Storm",
			"Judgment"
		]
	)
	if whole:
		desired = 9.521 if sword_raised else 5.702


func zoom(direction: float, photo: bool):
	manual_view(1.35)
	full_length = false
	vista = .0
	desired = clampf(
		desired * exp(direction), 1.182 if photo else NEAR_DISTANCE, 10.4 if photo else FAR_DISTANCE
	)
	lockout = 2.107


func chase():
	manual_view(1.35)
	vista = .0
	desired = CHASE
	pitch = ELEVATION
	lockout = 2.107


func relative(motion: Vector2):
	return motion.rotated(-yaw)


func cue(e: Dictionary, auto: bool):
	match e.kind:
		"sky_chase":
			if enabled and e.beat == 2:
				impact(.056 if auto else .101)
		"sky_repel":
			if enabled and not e.left:
				impact(.052 if auto else .086)
		"cast":
			if not enabled:
				if e.slot == 4:
					cinema.clear_impact()
				return
			cinema.begin(e, auto)
			if e.slot in [3, 8]:
				impact(.043)
		"hit":
			cinema.contact(e, auto, enabled)
			if shock and enabled:
				shock.contact(e, auto)
		"kill":
			if enabled and e.species == 2:
				cinema.accent(.354, .79)
				impact(.173)
		"reversal":
			impact(.129 if not auto else .053)
		"impact":
			if e.heavy:
				impact(.096)
		"wound":
			impact(.083)
		"down", "revive":
			reset_motion()


func impact(amount: float):
	if enabled:
		shake = maxf(shake, amount)
		kick = maxf(kick, amount * .879)


func frame_strike(dt: float, g, angle: float, aspect: float, danger: bool) -> Vector3:
	# Fit a distant target and the swordswoman in one shot. Preserve the
	# orientation used for movement. Dragging, close-ups and the map view
	# always take priority. Only widen as much as the separation calls for.
	var shift = Vector3.ZERO
	var extra = .0
	if g.mode in [9, 10, 12, 13] and cinema.manual <= .0:
		var right = Vector3(cos(angle), .0, -sin(angle))
		var back = Vector3(sin(angle), .0, cos(angle))
		var at = g.aim - g.pos
		var line = Vector3(at.x, .0, at.y)
		var lateral = right.dot(line)
		var rear = back.dot(line)
		var half_width = (radius - rear * .856) * .337 * minf(aspect, 1.95)
		var width_gap = absf(lateral) - half_width * .69
		var depth_gap = rear - radius * .34
		var fit = smoothstep(-.31, 1.86, maxf(width_gap, depth_gap))
		fit *= smoothstep(3.41, 6., radius) * (1. - smoothstep(13., 27., radius))
		if g.auto_hunt:
			fit *= .698
		var lead = fit * (.304 if danger else .484)
		shift = right * (lateral * lead) + back * (maxf(.0, rear) * lead)
		extra = fit * clampf(maxf(.62 * width_gap, .831 * depth_gap), .0, 5.24)
	extra_range = lerpf(extra_range, extra, 1. - exp(-dt * (12. if extra > extra_range else 4.1)))
	return shift


func aim(dt: float, mode: String, model: Node3D, g):
	var snap = last_view != mode
	last_view = mode
	age += dt
	lockout = maxf(0., lockout - dt)
	var combat = mode == "play"
	var museum = mode == "gear" or mode == "photo"
	var approach = mode == "home"
	var fast = 1. - exp(-dt * 14.)
	if combat and vista > .0:
		vista = maxf(.0, vista - dt * (2.8 if g.engaged or g.running else 1.))
		var b = smoothstep(.0, 1.53, vista)
		pitch = lerpf(.186 if g.zone == 12 else .289, .041, b)
		desired = lerpf(8.49, 10.27, b)
	var aspect = get_viewport().get_visible_rect().size.aspect()
	# The overhead view is a stable map of the fight. Do not spin after each kill.
	radius = desired if snap else lerpf(radius, desired, 1. - exp(-dt * 11.3))
	var overlook = smoothstep(10.45, FAR_DISTANCE, radius) if combat else .0
	if combat and g.wild.walking() and g.running and lockout <= .0 and overlook < .69:
		var path_angle = atan2(-g.face.x, -g.face.y)
		var delta = angle_difference(yaw, path_angle)
		yaw += clampf(delta * dt * 2.731, -dt * 1.88, dt * 1.88) * (1. - smoothstep(.08, .69, overlook))
	elif combat and g.auto_hunt and lockout <= 0. and g.selected and g.mode != 4 and overlook < .69:
		var toward = g.pos - g.selected.pos
		var ideal = atan2(toward.x, toward.y)
		var offset = angle_difference(yaw, ideal)
		if absf(offset) > .439:
			yaw += (
				clampf(offset * dt * 2.042, -dt * 1.801, dt * 1.801) * (1. - smoothstep(.08, .69, overlook))
			)
	if approach:
		yaw = .283 + .084 * sin(age * .174)
		pitch = .039 + .012 * cos(age * .193)
		desired = 5.422 + .124 * cos(age * .236)
	var blend = smoothstep(1.576, 5.61, radius)
	var goal = model.position
	var up = lerpf(2.039, 1.112, blend)
	var field = lerpf(23., 31., blend)
	var side = 0.
	if approach:
		side = -.203
		up = 1.204
		field = 31.2
	elif combat:
		up = lerpf(1.601, 1.271, blend) + minf(radius * .044, .43)
		field = lerpf(29.73, 38.9, blend)
		var amount = (
			[0., .32, .66, 1., .0, .28, .56, .58, 1., .54, .37, .68, .91, 1.28][g.mode]
			if g.mode >= 0
			else .0
		)
		reveal = lerpf(reveal, amount if enabled else .0, 1. - exp(-dt * (8.81 if amount > 0. else 4.96)))
		field = lerpf(field + reveal * 6.19, 44.8, overlook)
		up += reveal * .262
		if g.incursion.active():
			up += 1.085 * blend * (1. - overlook)
		if g.boss:
			up += .173
			# Show the mark underfoot and the taller leaders' faces in the same frame.
			field += (1.059 if g.zone == 0 else 7.846 * blend) * (1. - overlook)
	elif mode == "gear":
		# The sword crosses a much wider arc than the idle stance. Ease out
		# only at normal viewing distances so a manual close-up stays put.
		var room = ceremony * blend
		side = .223 - .044 * room
		up = lerpf(2.035, 1.196, blend) + .26 * room
		field = lerpf(23.7, 32.64, blend) + 7.85 * room
	if aspect < 1.37:
		field += clampf((1.37 - aspect) * 21., 0., 12.)
	if mode == "photo":
		up += .047 * (1. - smoothstep(1.81, 2.558, radius))
	if mode == "photo" and sword_raised:
		up += .851 * smoothstep(5.55, 9.4, radius)
	if museum and radius < 2.276:
		up -= .01
	var turn = yaw
	var tilt = lerpf(pitch, .742 + .753 * pitch, overlook)
	var travel = radius
	if combat and enabled:
		# Staggered floor marks can outlast the boss's own warning.
		var danger = not g.hazards.is_empty() or (g.boss != null and g.boss.warning > .0)
		cinema.pose(dt, radius, danger)
		turn += cinema.swing * (1. - overlook)
		tilt += cinema.raise * (1. - overlook)
		travel += cinema.pull * (1. - overlook)
		goal += cinema.lead * (1. - overlook)
		goal += frame_strike(dt, g, turn, aspect, danger)
		travel += extra_range
	var look = Vector3(sin(turn) * cos(tilt), sin(tilt), cos(turn) * cos(tilt))
	var right = Vector3(cos(turn), 0., -sin(turn))
	goal += Vector3.UP * up + right * (side * radius * aspect * 2. * tan(deg_to_rad(field) * .5))
	focus = goal if snap or not combat else focus.lerp(goal, fast)
	shake = maxf(0., shake - dt * 1.397)
	kick = lerpf(kick, 0., 1. - exp(-dt * 10.5))
	var side_shake = right * sin(age * 119.) + Vector3.UP * cos(age * 113.)
	if not combat:
		shake = 0.
		kick = 0.
	var steady = 1. - .83 * overlook
	var assist = (
		steady * smoothstep(2.12, 6.1, radius) if combat and enabled and cinema.manual <= .0 else .0
	)
	var target = focus + side_shake * shake * .211 * steady + cinema.recoil * assist
	position = target + look * (travel - kick * steady - cinema.punch * assist)
	position.y = maxf(position.y, model.position.y + .26)
	look_at(target)
	fov = field if snap or mode == "gear" else lerpf(fov, field - 5.46 * kick * steady, 1. - exp(-dt * 8.6))
	shock.compose(self, g, combat and enabled, assist)
	optics.visible = quality > 0 and not combat
	if optics.visible:
		blur.set_shader_parameter("focus", radius)
		blur.set_shader_parameter("opening", 2.41 if radius < 3. else (1.74 if approach else 1.899))
