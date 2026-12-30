extends Node3D
## A mirror is another skinned sword cultivator. It can wind up a different
## action from the live heroine and play its own breakthrough at half health.
const Pack = preload("res://art/jianxian.glb")
const Painting = preload("res://scripts/painting.gd")
const Atlas = preload("res://scripts/atlas.gd")
const Ascent = preload("res://scripts/ascension.gd")
const STRIKES = ["Flash", "Vermilion", "Starfall", "Judgment"]
const TURNS = ["Beyond/Mist", "Beyond/Ember", "Beyond/Crane", "Beyond/Ascension"]
const IMPACT = [.502, .448, .41, .352]
var kind = "mirror"
var rig: Skeleton3D
var player: AnimationPlayer
var wardrobe = preload("res://scripts/wardrobe.gd").new()
var recoil = preload("res://scripts/reactions.gd").new()
var body: Node3D
var shadow: MeshInstance3D
var seal: MeshInstance3D
var ink = []
var visible_parts = []
var age = .0
var fall = .0
var flash = .0
var flare = Vector3.ZERO
var tone: Color
var last = ""


func setup(s, land, art):
	tone = Ascent.TONES[s.mirror]
	add_child(recoil)
	body = Pack.instantiate()
	recoil.add_child(body)
	body.scale = Vector3.ONE * s.size()
	rig = body.find_children("*", "Skeleton3D", true, false)[0]
	player = body.find_child("AnimationPlayer", true, false)
	Painting.adorn(rig, player)
	Painting.paint(body)
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for name0 in ["Idle", "Run"]:
		player.get_animation(name0).loop_mode = Animation.LOOP_LINEAR
	wardrobe.dress(rig, player)
	wardrobe.fit(s.mirror + 5, [4, -1, -1, -1], [[6, 4, 8, 9][s.mirror], 0, 0, 0])
	wardrobe.originals.Eyes.material_override.set_shader_parameter("tint", wardrobe.vec(tone) * 1.72)
	for item in wardrobe.originals.values():
		ink.append(item.material_override)
	for piece in body.find_children("*", "MeshInstance3D", true, false):
		if piece.visible:
			visible_parts.append(piece)
	hour(land.dusk)
	shadow = art.contact(self, 1.49, 1.24)
	seal = art.object(self, art.quad, art.charge)
	rotation.y = atan2(s.face.x, s.face.y)
	advance(.0, s)


func hour(amount):
	wardrobe.hour(amount)
	for dye in ink:
		dye.set_shader_parameter("dusk", amount)


func struck(e):
	recoil.strike(e, 2, kind)
	flash = .145
	flare = Vector3(.53, 1.317, 2.421) if e.slot >= 9 else Vector3(1.63, 1.05, .546)


func shatter(art):
	var p = art.to_local(to_global(Vector3.UP * 1.26))
	art.arts.flecks(p, tone, .0, 2.232, 1.217, 1.34, .632)
	art.arts.flare(p, tone, 1.832, 1.02, .276)


func play(clip: String, speed: float):
	if last == clip:
		return
	last = clip
	player.play(clip, .114, speed)
	player.advance(.0)


func greet(dt):
	age += dt
	play("Idle", .872)
	player.advance(dt)
	var eyelids = 1. - smoothstep(.006, .089, absf(age - 1.547))
	for part in [wardrobe.originals.Face, wardrobe.originals.Lashes]:
		var blink = part.find_blend_shape_by_name("Blink")
		if blink >= 0:
			part.set_blend_shape_value(blink, eyelids)
	wardrobe.tick(age, wardrobe.vec(tone) * (.235 + .077 * sin(4. * age)))


func advance(dt: float, s):
	age += dt
	if s.age <= .0:
		for part in [wardrobe.originals.Face, wardrobe.originals.Lashes]:
			var blink = part.find_blend_shape_by_name("Blink")
			if blink >= 0:
				part.set_blend_shape_value(blink, .0)
	flash = maxf(.0, flash - dt)
	recoil.step(dt, s.warning > .0 or s.frost > .0)
	position = Vector3(s.pos.x, Atlas.level(s.district, s.pos) + .002, s.pos.y)
	rotation.y = lerp_angle(rotation.y, atan2(s.face.x, s.face.y), 1. - exp(-dt * 19.))
	seal.visible = s.conductive > .0 and s.warning <= .0 and not s.veiled
	if seal.visible:
		seal.position = Vector3(.0, s.label_height() + .12, .0)
		seal.set_instance_shader_parameter("charge", s.conductive)
	var glow = wardrobe.vec(tone) * (.187 + .126 * sin(2.9 * age))
	glow += flare * flash / .145
	if s.frost > 0.:
		glow += Vector3(.111, .68, 1.713)
	elif s.veiled:
		glow += wardrobe.vec(tone) * 1.55
		play(TURNS[s.mirror], 1.861)
	elif s.warning > .0 or s.lunge > .0:
		# Sync the blade contact with the red telegraph. Speed up the
		# follow-through after that instant so the run blends back smoothly.
		var action = STRIKES[s.mirror]
		var duration = player.get_animation(action).length
		var hit_at = IMPACT[s.mirror]
		var factor = duration * hit_at / maxf(.01, s.duration)
		play(action, factor)
		if s.lunge > .0:
			player.speed_scale = duration * (1. - hit_at) / (.274 * factor)
		glow += wardrobe.vec(tone) * (.419 + .902 * (1. - s.warning / s.duration))
	elif s.broken > 0.:
		play("Idle", .54)
	elif s.moving:
		play("Run", 1.19)
	else:
		play("Idle", .93)
	if s.lunge <= .0:
		player.speed_scale = 1.
	body.rotation.x = lerpf(body.rotation.x, .368 if s.broken > .0 else .0, 1. - exp(-dt * 14.))
	if s.frost <= 0.:
		player.advance(dt)
	for dye in ink:
		dye.set_shader_parameter("aura", glow)
	wardrobe.tick(age, glow)


func retire(vanished = false):
	fall = .28 if vanished else .0
	seal.hide()


func fade(dt):
	fall = minf(1., fall + dt * 1.92)
	var t = smoothstep(.013, 1., fall)
	recoil.position.y = t * .517
	shadow.set_instance_shader_parameter("density", 1. - t)
	for part in visible_parts:
		part.transparency = t
	wardrobe.tick(age + fall, wardrobe.vec(tone) * (1. + 2.6 * t))
	return fall >= 1.
