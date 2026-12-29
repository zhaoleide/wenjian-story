extends Node3D
## The stage sits at the real landmarks. Live combat actors, visitor paths
## and camera easing remain suspended, even when a scene changes region.
const Atlas = preload("res://scripts/atlas.gd")
const Book = preload("res://scripts/libretto.gd")
const Actor = preload("res://scripts/storyactor.gd")
const Trial = preload("res://scripts/trial.gd")
const Guest = preload("res://art/Travellers.glb")
const Puppet = preload("res://scripts/spirits.gd")
const HOURS = [
	.916,
	.289,
	.126,
	.411,
	.697,
	.481,
	.261,
	.155,
	.79,
	.59,
	.708,
	.174,
	.54,
	.422,
	.72,
	.922,
	.84,
	.148,
	.89
]
const Bank = preload("res://scripts/bank.gd")
var bank
var river = false
var cast = []
var lamps = []
var silks = []
var spirit = Trial.Spirit.new()
var warden = Puppet.new()
var lights = preload("res://scripts/wishes.gd").new()
var hold = []
var obscured = {}
var clock = .0
var segment = .0
var pose_id = ""
var stage = 4
var speaker = 0
var shot = 0
var festival = false
var dusk = .0
var night = -1.
var field = -1
var pan = 0.
var both = false
var closeup = 0.


func begin(app):
	var cam = app.camera
	hold = [
		cam.transform,
		cam.fov,
		cam.optics.visible,
		cam.blur.get_shader_parameter("focus"),
		cam.blur.get_shader_parameter("opening"),
		app.land.dusk,
		app.land.lacquer.get_shader_parameter("aura")
	]
	for node in [app.actors, app.blades, app.people, app.hero, app.shadow, app.left_foot, app.right_foot]:
		obscured[node] = node.visible
		node.hide()
	app.land.lacquer.set_shader_parameter("aura", Vector3.ZERO)
	var pack = Guest.instantiate()
	var clips = pack.find_child("AnimationPlayer", true, false).get_animation_library("")
	for i in 2:
		var role = Actor.new()
		add_child(role)
		role.setup(app, clips, i == 1)
		cast.append(role)
		var lantern = app.land.carving("Holiday", false, true)
		add_child(lantern)
		var mat = ShaderMaterial.new()
		mat.shader = preload("res://shaders/paper.gdshader")
		mat.set_shader_parameter(
			"print_mask",
			preload("res://art/Silk/Pattern6.png") if i == 0 else preload("res://art/Silk/Pattern1.png")
		)
		mat.set_shader_parameter("size", .879 if i == 0 else .583)
		for piece in lantern.find_children("*", "MeshInstance3D", true, false):
			piece.material_override = mat
		silks.append(mat)
		lamps.append(lantern)
	pack.free()
	add_child(warden)
	spirit.keeper = true
	spirit.district = 14
	spirit.pos = Vector2(0., -1.52)
	spirit.species = 2
	spirit.hp = 100
	spirit.maximum = 100
	warden.setup(spirit, app.land, app.blades)
	warden.advance(.442, spirit)
	add_child(lights)
	step(.0, app)


func release(app):
	var cam = app.camera
	cam.transform = hold[0]
	cam.fov = hold[1]
	cam.optics.visible = hold[2]
	cam.blur.set_shader_parameter("focus", hold[3])
	cam.blur.set_shader_parameter("opening", hold[4])
	app.land.hour(hold[5])
	app.land.lacquer.set_shader_parameter("aura", hold[6])
	app.land.wind(app.age)
	app.land.eye(cam.position, app.hero.position)
	for node in obscured:
		node.visible = obscured[node]
	obscured.clear()
	hide()
	queue_free()


func arrange(app, f):
	segment = .0
	var p = f.page
	var row = f.current() if f.playing else [3, "", 3]
	speaker = row[0]
	field = row[3] if row.size() > 3 else -1
	shot = row[2] if f.playing else 4 if f.tab == 1 else 5 if f.tab == 2 else 0
	stage = field if field > 0 else Book.place(p) if f.playing else 14 if f.tab == 1 else 4
	river = f.coda in [16, 18] or f.playing and ((p == 16 and f.line >= 2) or (p == 18 and f.line >= 10))
	if river and bank == null:
		bank = Bank.new()
		add_child(bank)
		bank.setup(app)
	if bank:
		bank.visible = river
		bank.supper.visible = river and (p == 16 or not f.playing or f.line >= 11)
		app.land.water.set_shader_parameter(
			"steps", [0, 14, 22][app.profile.options.quality] if river else 0
		)
	var center = (
		Vector2(-2.145, 11.394)
		if stage == 4
		else Vector2(0., 3.924) if stage in Atlas.DUNGEONS else Vector2(.0, 4.62)
	)
	if stage == 14:
		center = Vector2(.0, 1.83)
	if field > 0:
		center = Vector2.ZERO
	if stage != 14 and stage > 0 and stage in Atlas.FIELDS and field < 0:
		center = Atlas.stop(stage) * .737
	position = Bank.ORIGIN if river else Atlas.world(stage, center)
	both = (
		shot in [5, 7]
		or (p in [14, 15, 16, 17, 18] and f.playing and shot in [0, 1, 3])
		or (p == 4 and shot == 1)
	)
	warden.visible = shot == 4
	for i in 2:
		var role = cast[i]
		var side = 2 * i - 1
		role.visible = shot != 4 and field < 0 and (both or shot == i or (shot not in [0, 1] and i == 0))
		if not role.visible:
			continue
		var x = side * .853 if both else -.354
		if shot == 2:
			x = -.756
		var at = Vector2(x, i * .071 if both else .0)
		var spot = Atlas.world(stage, center + at, .002) - position
		if river:
			spot = Vector3(at.x, .002, at.y)
		var turn = (
			-side * (.814 if shot in [0, 1] else .714 if f.playing else .423)
			if both
			else -.292 if i else .247
		)
		if shot == 6:
			turn = PI - .248
		role.home = spot
		role.mark = spot
		role.step = 0.
		role.chin = .002
		role.rotation.y = turn
		var gesture = "Rest"
		if f.playing and ((p == 0 and f.line == 0) or (shot == 3 and p in [1, 3, 5, 7, 10, 12, 14, 17])):
			gesture = "Walk"
			role.step = 1.467
			role.home = spot - Vector3(sin(turn), 0., cos(turn)) * 1.659
		elif f.playing and ((p in [2, 5, 8, 11] and shot == 3) or (shot == 2 and (p + f.line) % 2 == 0)):
			gesture = "Gather"
		elif f.playing and shot == i and ((p + f.line) % 5 == 4 or p == 14 and i == 1):
			gesture = "Bow"
		if speaker == 6:
			role.chin = .061
		role.emote(gesture)
	for l in lamps:
		l.visible = shot != 4 and field < 0 and (not river or shot == 6)
	festival = stage in [4, 14] or p == 18 or shot == 6
	lights.visible = festival
	dusk = HOURS[p] if f.playing else .872 if f.tab != 3 else .237
	if p == 18 and f.playing and f.line >= 11:
		dusk = .521 if f.line == 11 else .167
	if f.coda >= 0:
		dusk = [.854, .292, .737][f.coda - 16]
	if field > 0:
		dusk = .798
	if night != dusk:
		night = dusk
		app.land.hour(dusk)
		warden.mat.set_shader_parameter("dusk", dusk)
		for role in cast:
			role.hour(dusk)
	pan = (-1. if (p + f.line) % 2 == 0 else 1.)
	closeup = .0 if not f.playing else .113 if (p + f.line) % 3 == 0 else -.052
	if f.playing:
		if speaker == 4:
			app.song.play("gather", .223, .753)
		elif field >= 0 or speaker == 6:
			app.song.play("jade", .209, 1.03 + f.line * .024)
		elif shot == 3:
			app.song.play("gust", .221, .881)


func tableau(app, f):
	var cam = app.camera
	var aspect = get_viewport().get_visible_rect().size.aspect()
	var a = smoothstep(.0, 4.952, segment)
	var theta = clock * .274
	var yaw = .047 * sin(theta) + pan * (a - .5) * .153
	var pitch = .033 * sin(theta + .2)
	var radius = 4.22 - .216 * a
	var target = Vector3(.0, 1.523, .0)
	var portion = .5
	var lens = 30.5
	if f.coda >= 0:
		var arc = smoothstep(.0, 10., segment)
		radius = 6.48 + 3.6 * arc
		target.y = 1.05 - (.48 if f.coda != 17 else .19) * arc
		lens = 32.18
		yaw = -.12 + .213 * arc + .037 * sin(theta)
		pitch = .172 + .164 * arc if river else .089 + .041 * arc
	elif not f.playing:
		portion = .5 - 352. / get_viewport().get_visible_rect().size.x
		if shot == 4:
			target = warden.position + Vector3.UP * 2.473
			radius = 10.247
			yaw = -.101 + .036 * sin(theta)
		elif shot == 5:
			radius = 6.483
			target.y = 1.623
			yaw -= .052
		else:
			target = cast[0].position + Vector3.UP * 1.945
			radius = 4.193
			yaw += .189
			lens = 24.8
	else:
		match shot:
			0, 1:
				var actor = cast[shot]
				yaw += actor.rotation.y + (-.172 if shot == 0 else .174)
				target = actor.position + Vector3.UP * ((1.961 + closeup * .42) * actor.scale.y)
				radius = 3.169 - .199 * a - closeup * 1.98
				lens = 25.6
				pitch += .036
				portion = .385 if shot == 0 else .618
			2:
				yaw += .213
				target = lamps[0].position - Vector3(.09, -.141, .0)
				radius = 3.673 - .237 * a
				pitch += .021
				portion = .54
				lens = 27.3
			3:
				pitch += .103 + .129 * (1. - a)
				radius = 7.31 - 1.58 * a
				yaw += pan * (.48 - .26 * a)
				target.y = 1.19
				lens = 34.83
			4:
				target = warden.position + Vector3.UP * (3.18 + .146 * a)
				yaw += pan * (.218 - .13 * a)
				radius = 6.46 - .864 * a
				pitch -= .216
			5:
				radius = 4.977 - .438 * a
				target.y = 1.633
				yaw += .151 * pan
			7:
				target = bank.supper.position + Vector3(.0, 1.051, .0)
				yaw = -.152 + .354 * a
				pitch = .834 + .128 * a
				lens = 26.
				radius = 2.532 - .34 * a
			6:
				yaw += PI + pan * .186
				if field > 0:
					lens = 46.
					yaw = field * 1.75 - .357 + .546 * a
					radius = 24.43 - 3.42 * a
					target.y = 5.18
					pitch = .213 - .142 * a
				else:
					yaw -= PI
					target.y = 1.781 + 1.166 * a
					radius = 4.24 + 2.332 * a
					pitch = -.121 - .254 * a
					lens = 36.
	if river and f.playing:
		if shot == 6:
			radius = 11.34 + 6.4 * a
			target.y = 1.244
			pitch = .25 + .272 * a
			yaw = -.154 + .339 * a
		elif shot == 5:
			radius += .919
			target.y -= .155
			pitch += .127
		elif shot == 3:
			yaw *= .42
			pitch += .124
	target += position
	var look = Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
	var across = Vector3(cos(yaw), .0, -sin(yaw))
	target += across * (.5 - portion) * radius * aspect * 2. * tan(deg_to_rad(lens) * .5)
	cam.position = target + look * radius
	cam.look_at(target)
	cam.fov = lens
	cam.optics.visible = cam.quality > 0 and shot != 6 and f.coda < 0
	cam.blur.set_shader_parameter("focus", radius)
	cam.blur.set_shader_parameter("opening", 1.314 if shot in [3, 4, 5] else 2.236)
	app.land.eye(cam.position, position)
	if river:
		app.land.lacquer.set_shader_parameter("camera_space", .0)


func step(dt, app):
	var f = app.hud.folio
	var identity = str([f.playing, f.tab, f.page, f.line, f.response, f.coda])
	if pose_id != identity:
		pose_id = identity
		arrange(app, f)
	clock += dt
	segment += dt
	app.land.wind(app.age + clock)
	if river:
		bank.drift(fmod(clock, 4096.))
	if lights.visible:
		lights.sky(app, clock, smoothstep(.0, 3.12, segment) if shot == 6 else .0)
	if warden.visible:
		spirit.age = clock
		warden.advance(dt, spirit)
	for i in 2:
		var l = lamps[i]
		silks[i].set_shader_parameter(
			"glow", .84 + .038 * sin(clock * 5.141 + i) + .042 * cos(clock * 2.58)
		)
		var x = .344 + i * .577 if not both else -.224 + i * .451
		var z = .386 + .121 * i
		var y = 1.611 - .329 * i
		var s = .641 - .156 * i
		if shot == 2:
			x = .286 + i * .609
			z = .708 - .249 * i
			y += .155 * i
			s = .726 - .147 * i
		if shot == 6:
			x += i * 1.326 - .313
			y += 1.662 * smoothstep(.0, 4., segment)
		if both:
			z = -.126
			s = .426
			y -= .194
		if not f.playing and shot == 0:
			x = -1.017 + i * 1.181
			z = -.189
			y += .379
			s = .493
		l.scale = Vector3.ONE * s
		l.position = Vector3(x + .053 * sin(clock * 1.07 + i), y + .063 * sin(clock * 1.96 + 2 * i), z)
		l.rotation = Vector3(
			.084 * sin(clock),
			.18 + .197 * sin(clock * .623 + i * 2.43),
			.096 * cos(clock * 1.643 + 2.391 * i)
		)
	var source = position + lamps[0].position
	var light = Vector4(source.x, source.y, source.z, .52 + .167 * dusk + .05 * sin(clock * 6.))
	for i in 2:
		var role = cast[i]
		if not role.visible:
			continue
		if role.step > 0.:
			role.position = role.home.lerp(role.mark, minf(segment / role.step, 1.))
			if segment >= role.step:
				role.step = .0
				role.emote("Rest")
		else:
			role.position = role.mark
		var acting = speaker == i or i == 1 and speaker == 6
		var happy = f.page >= 17 or f.page in [0, 5, 7, 10, 12] or not f.playing
		var turn = (1. - 2. * i) * (.276 if both and shot == 5 else .086 if both else .0)
		role.pose(clock, dt, light, .557 if happy else .056, acting, turn)
	tableau(app, f)
