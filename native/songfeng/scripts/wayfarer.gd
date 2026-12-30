extends Node3D
## One local figure. The four town clips and the player's sword forms
## target the same 57 bones. The detachable sword has its origin at the grip.
const PACK = preload("res://art/Travellers.glb")
const INK = preload("res://shaders/ink.gdshader")
const Atlas = preload("res://scripts/atlas.gd")
const HEIGHTS = [1.024, .966, 1.04, .902, 1.068, .977, .988, .989]
var identity: int
var rig: Skeleton3D
var anim: AnimationPlayer
var body: MeshInstance3D
var blade: MeshInstance3D
var pad: MeshInstance3D
var glint: MeshInstance3D
var grip: int
var chest: int
var tint: Color
var action = ""
var speech = ""
var talk_time = .0
var rate = 1.
var draw_sword = false
var speed = .0
var address = 0
var lane = PackedVector2Array()
var neighbourhood = Vector2.INF
var wait = .0
var heading = Vector2.DOWN
var talk_cooldown = .0


func paint(steel: bool) -> ShaderMaterial:
	var mat = ShaderMaterial.new()
	mat.shader = INK
	mat.set_shader_parameter("textured", false)
	mat.set_shader_parameter("family", 6 if steel else 5)
	if steel:
		mat.set_shader_parameter("steel", true)
		mat.set_shader_parameter("accent", Vector3(tint.r, tint.g, tint.b))
		mat.set_shader_parameter("luminosity", .3)
	return mat


func setup(app, id: int, color: Color):
	identity = id
	tint = color
	scale = Vector3.ONE * HEIGHTS[id]
	var cast = PACK.instantiate()
	rig = cast.find_children("*", "Skeleton3D", true, false)[0]
	anim = cast.find_child("AnimationPlayer", true, false)
	grip = rig.find_bone("Blade")
	chest = rig.find_bone("Chest")
	body = cast.find_child("Guest%d" % id, true, false)
	body.material_override = paint(false)
	var quality = app.profile.options.quality
	body.lod_bias = [.367, .695, 1.][quality]
	if quality == 0:
		body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	blade = MeshInstance3D.new()
	blade.mesh = cast.find_child("Edge%d" % id, true, false).mesh
	blade.material_override = paint(true)
	blade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for model in cast.find_children("*", "MeshInstance3D", true, false):
		if model != body:
			model.free()
	add_child(cast)
	add_child(blade)
	pad = app.blades.contact(self, 1.28, 1.)
	pad.set_instance_shader_parameter("density", .57)
	glint = app.blades.object(self, app.blades.spark, app.blades.trace)
	glint.scale = Vector3(.35, .35, 4.74)
	glint.position = Vector3(.0, -.078, -2.083)
	glint.set_instance_shader_parameter("style", 2.)
	glint.set_instance_shader_parameter("tint", Color(tint, .846))
	glint.hide()
	anim.add_animation_library("Main", app.anim.get_animation_library(""))
	anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for clip in ["Walk", "Rest"]:
		anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	perform("Rest")
	anim.advance(.213 + .413 * id)
	pose(.0, app)


func perform(clip: String, factor = 1., fresh = false):
	rate = factor
	if clip == action and not fresh:
		return
	var title = clip if clip in ["Walk", "Bow", "Gather", "Rest"] else "Main/" + clip
	anim.play(title, .117 if action else 0.)
	action = clip
	if fresh:
		anim.seek(.0, true)


func at(zone: int, p: Vector2):
	position = Vector3(p.x, Atlas.level(zone, p) + .002, p.y)


func face(direction: Vector2, dt: float):
	if direction.length_squared() > .0001:
		heading = direction.normalized()
	rotation.y = lerp_angle(rotation.y, atan2(heading.x, heading.y), 1. - exp(-dt * 12.6))


func say(text: String, span = 3.):
	speech = text
	talk_time = span
	talk_cooldown = span + 7.9


func pose(dt: float, app):
	talk_time = maxf(.0, talk_time - dt)
	talk_cooldown = maxf(.0, talk_cooldown - dt)
	if talk_time <= .0:
		speech = ""
	anim.advance(dt * rate)
	var flying = action == "Fly"
	pad.visible = not flying
	glint.visible = flying
	if flying:
		blade.transform = Transform3D(Basis.from_scale(Vector3(2., 1.644, 1.56)), Vector3(0., -.062, -.836))
	elif draw_sword:
		blade.global_transform = (
			rig.global_transform
			* rig.get_bone_global_pose(grip)
			* Transform3D(Basis(Vector3.RIGHT, -PI * .5), Vector3.ZERO)
		)
	else:
		var mount = Transform3D(
			Basis.looking_at(Vector3(.635, -1., -.11), Vector3.BACK, true), Vector3(-.318, 1.937, -.244)
		)
		if identity in [3, 6]:
			mount = Transform3D(
				Basis.looking_at(Vector3(-.136, -1., -.181), Vector3.BACK, true),
				Vector3(-.258, 1.881, -.223)
			)
		var movement = rig.get_bone_global_pose(chest) * rig.get_bone_global_rest(chest).affine_inverse()
		blade.transform = movement * mount
	var lamp = app.land.air.nearby(global_position + Vector3.UP * 1.41)
	for model in [body, blade]:
		model.material_override.set_shader_parameter("dusk", app.land.dusk)
		model.material_override.set_shader_parameter("lantern", lamp)
	blade.material_override.set_shader_parameter("age", app.age)
