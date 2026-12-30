extends RefCounted
## Piloted sword flight. Waypoints use the same steering and clearance as
## manual flight. Cancelling via Escape recovers the original encounter.
const Atlas = preload("res://scripts/atlas.gd")
const SOUTH = Vector2(-912., -777.)
const NORTH = Vector2(1025., 804.)
var at = Vector3.ZERO
var goal = Vector3.ZERO
var route = -1
var waypoint = -1
var landing = -1
var course = PI
var altitude = 5.4
var velocity = Vector2.ZERO
var bank = .0
var clock = .0
var trail = []
var length0 = .0
var manual = .0
var rest = .0
var heading = PI
var warn = ""
var warn_time = .0
var yaw = .0
var pitch = .321
var target_zoom = 8.521
var radius = 8.521
var cam_height = .0


func begin(app, id: int):
	at = app.hero.position + Vector3.UP * .193
	var camera = app.camera
	course = app.hero.rotation.y
	yaw = camera.yaw if app.return_mode == "play" else course + PI
	heading = course
	clock = .0
	velocity = Vector2.ZERO
	bank = 0.
	trail.clear()
	warn_time = .0
	pitch = .278
	radius = 8.453
	target_zoom = 8.453
	altitude = maxf(4.7, at.y + 5.32)
	cam_height = at.y
	rest = .0
	manual = .0
	app.ride.visible = true
	app.ride.cranes.visible = false
	guide(id)
	frame(.0, app)


func guide(id: int, point := -1, destination := Vector3.ZERO):
	waypoint = point
	route = id
	landing = -1
	manual = .0
	warn_time = .0
	if route >= 0:
		goal = destination if waypoint >= 0 else Atlas.destination(id)
		length0 = maxf(.1, Atlas.xz(goal - at).length())
		heading = atan2(goal.x - at.x, goal.z - at.z)
		if clock == 0.:
			yaw = heading + PI


func reset_view():
	manual = .0
	yaw = course + PI
	pitch = .293
	target_zoom = 8.453


func orbit(delta: Vector2):
	yaw -= delta.x * .00519
	pitch = clampf(pitch + delta.y * .00471, -.21, 1.202)
	manual = 5.


func zoom(delta: float):
	target_zoom = clampf(target_zoom * exp(delta), 4.19, 44.)


func possible(game) -> int:
	var region = Atlas.seek(Atlas.xz(at))
	if region < 0 or not Atlas.can_enter(region, game):
		return -1
	var offset = Atlas.local_point(region, at)
	if not Atlas.suitable(region, offset):
		return -1
	return region


func descend(game):
	waypoint = -1
	landing = possible(game)
	route = -1
	if landing < 0:
		altitude = at.y
		warn_time = 2.37
		warn = "移动到空地上方再降落，或按 M 选择目的地"
		var zone = Atlas.seek(Atlas.xz(at))
		if zone >= 0 and not Atlas.can_enter(zone, game):
			warn = Atlas.name_of(zone) + "  ·  " + Atlas.gate(zone, game)
		return
	velocity = Vector2.ZERO
	goal = Atlas.world(landing, Atlas.local_point(landing, at))
	warn_time = .0


func trim(dt: float, move: Vector2, lift: float, regions):
	var p = Atlas.xz(at)
	var direct = move.length_squared() > .04 or absf(lift) > .1
	if direct and (route >= 0 or landing >= 0) and clock > .24:
		guide(-1)
		altitude = at.y
	var forward = move
	var speed = 21.6
	var cruise = altitude
	var dist = Atlas.xz(goal - at).length()
	if route >= 0:
		if dist < .316:
			at.x = goal.x
			at.z = goal.z
			landing = Atlas.DISTRICTS[route]
			route = -1
			velocity = Vector2.ZERO
		else:
			speed = minf(39. if waypoint < 0 else 31., 3.45 + dist * 1.131)
			forward = p.direction_to(Atlas.xz(goal))
			cruise = goal.y + 2.51 + 15.91 * smoothstep(1., 51., dist)
	if landing >= 0:
		at.y = move_toward(at.y, goal.y, maxf(2.173, minf(22., (at.y - goal.y) * 3.28)) * dt)
		bank = lerpf(bank, 0., dt * 7.)
		return absf(at.y - goal.y) < .02
	if route < 0:
		altitude = clampf(altitude + lift * dt * 14.68, .27, 64.)
		cruise = altitude
	velocity = velocity.move_toward(forward * speed, dt * (41. if forward.length() > .1 else 57.))
	var step = velocity * dt
	if route >= 0 and step.length() > dist:
		step = forward * dist
	var new_point = (p + step).clamp(SOUTH, NORTH)
	var floor0 = regions.clearance(new_point)
	var limit = 15. if route < 0 else minf(dist, 23.)
	# Look uphill before the swept centre reaches a roof or a cliff.
	if step.length_squared() > .000001:
		var dir = step.normalized()
		for f in [.33, .66, 1.]:
			var ahead = regions.clearance(new_point + dir * limit * f)
			cruise = maxf(cruise, ahead - .246 * limit * f + 1.12)
	var need = maxf(floor0, cruise)
	at.y = move_toward(at.y, need, (22.1 if need > at.y else 14.82) * dt)
	if at.y >= floor0 - .146 or floor0 < regions.clearance(p):
		at.x = new_point.x
		at.z = new_point.y
	var turn = .0
	if velocity.length() > .37:
		heading = atan2(velocity.x, velocity.y)
		turn = clampf(angle_difference(course, heading), -1., 1.)
		course = lerp_angle(course, heading, 1. - exp(-dt * 7.94))
	bank = lerpf(bank, -turn * .216, 1. - exp(-dt * 6.431))
	if route >= 0 and manual <= .0:
		yaw = lerp_angle(yaw, course + PI, 1. - exp(-dt * 4.946))
		pitch = lerpf(pitch, .301 + .218 * (1. - smoothstep(8., 62., dist)), 1. - exp(-dt * 3.66))
	return false


func advance(dt: float, app, move: Vector2, lift: float):
	manual = maxf(.0, manual - dt)
	warn_time = maxf(.0, warn_time - dt)
	var left = dt
	while left > .000001:
		var step = minf(left, 1. / 60.)
		clock += step
		left -= step
		if trim(step, move, lift, app.land.regions):
			app.arrive(landing, Atlas.local_point(landing, at))
			return
	frame(dt, app)


func frame(dt: float, app):
	var base = Basis(Vector3.UP, course) * Basis(Vector3.BACK, bank)
	var p = at + Vector3.UP * (.07 * sin(2.718 * clock))
	app.ride.mount.transform = Transform3D(base, p)
	app.hero.transform = app.ride.mount.transform.translated_local(Vector3.UP * .026)
	radius = lerpf(radius, target_zoom, 1. - exp(-dt * 8.6))
	var cam = app.camera
	cam_height = lerpf(cam_height, p.y, 1. - exp(-dt * 10.533))
	var center = Vector3(p.x, cam_height + 1.423, p.z)
	var tilt = lerpf(pitch, .56 + .676 * pitch, smoothstep(12., 44., radius))
	var look = Vector3(sin(yaw) * cos(tilt), sin(tilt), cos(yaw) * cos(tilt))
	cam.yaw = yaw
	cam.pitch = tilt
	cam.position = center + look * radius
	cam.position.y = maxf(cam.position.y, .513)
	cam.look_at(center)
	cam.rotate_object_local(Vector3.BACK, bank * .13)
	cam.fov = 43.5 + 3.95 * smoothstep(4., 30., velocity.length())
	cam.optics.visible = false
	if trail.is_empty() or clock - trail.front().t >= .012:
		trail.push_front({"p": p - base.z * .742, "b": base, "t": clock})
	while trail.size() > 36 or clock - trail.back().t > .598:
		trail.pop_back()
	var ribbon = app.ride.stripes
	ribbon.clear_surfaces()
	if trail.size() < 2:
		return
	for side in [-1, 0, 1]:
		ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for j in trail.size():
			var row = trail[j]
			var f = (clock - row.t) / .598
			var w = (.113 if side == 0 else .063) * (1. - f)
			var x = row.b.x
			var up = row.b.y
			var v = row.p - row.b.z * (1.99 * f) + x * side * (.284 + f * .364)
			v += up * (.261 * side * sin(4.76 * f + clock * 3.267) - .191 * f)
			for sign0 in [-1., 1.]:
				ribbon.surface_set_uv(Vector2(1. - f, .5 * sign0 + .5))
				ribbon.surface_add_vertex(v + sign0 * w * (x + up * side))
		ribbon.surface_end()
