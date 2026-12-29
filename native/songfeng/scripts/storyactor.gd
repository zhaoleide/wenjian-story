extends Node3D
## A separate, non-combat performance on the same skeleton. No clocks,
## animation tracks or shader parameters are borrowed from the live actor.
const Painting = preload("res://scripts/painting.gd")
const Pack = preload("res://art/jianxian.glb")
var rig: Skeleton3D
var wardrobe = preload("res://scripts/wardrobe.gd").new()
var player: AnimationPlayer
var senior = false
var dyes = []
var offset = 0.
var head: int
var chin = .0
var smiling = .0
var home = Vector3.ZERO
var mark = Vector3.ZERO
var step = .0


func setup(app, clips, is_senior):
	senior = is_senior
	var actor = Pack.instantiate()
	add_child(actor)
	rig = actor.find_children("*", "Skeleton3D", true, false)[0]
	player = actor.find_child("AnimationPlayer", true, false)
	Painting.adorn(rig, player)
	Painting.paint(actor)
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	player.add_animation_library("Town", clips)
	player.get_animation("Town/Rest").loop_mode = Animation.LOOP_LINEAR
	player.get_animation("Town/Walk").loop_mode = Animation.LOOP_LINEAR
	wardrobe.dress(rig, player)
	head = rig.find_bone("Head")
	app.blades.contact(self, 1.32, 1.04)
	for piece in wardrobe.originals.values():
		dyes.append(piece.material_override)
	if senior:
		wardrobe.fit(0, [-1, -1, -1, -1])
		wardrobe.costume(app.game.fashion, 4, [5, 12, 2, 1])
		for part in ["Locks", "Wisps", "Frostlocks", "Hairline"]:
			wardrobe.originals[part].material_override.set_shader_parameter("silver", true)
		wardrobe.originals["Eyes"].material_override.set_shader_parameter("tint", Vector3(1.61, .81, .617))
		wardrobe.originals["Face"].material_override.set_shader_parameter("tint", Vector3(.984, .954, .958))
		scale = Vector3.ONE * 1.042
		offset = 1.91
	else:
		wardrobe.sync(app.game)
		# Hang up the large ascension regalia together with the weapon.
		for rank in range(1, 5):
			wardrobe.items["Realm" + str(rank)].hide()
	wardrobe.weapon().hide()
	player.play("Town/Rest")
	player.advance(.737 + offset)


func emote(clip: String):
	var next = "Town/" + clip
	if player.current_animation == next and clip in ["Walk", "Rest"]:
		return
	player.play(next, .198, 1.04 if senior else .914)
	player.advance(.0)


func hour(amount):
	wardrobe.hour(amount)
	for dye in dyes:
		dye.set_shader_parameter("dusk", amount)


func pose(t: float, dt: float, light: Vector4, smile: float, acting: bool, turn: float):
	if not player.is_playing():
		emote("Rest")
	player.advance(dt)
	var age = t + offset
	var blink = 1. - smoothstep(.005, .104, absf(fposmod(age - 1.952, 4.127) - .114))
	for piece in [wardrobe.originals.Face, wardrobe.originals.Lashes]:
		piece.set_blend_shape_value(piece.find_blend_shape_by_name("Blink"), blink)
	var lips = wardrobe.originals.Face
	var shape = lips.find_blend_shape_by_name("Soft")
	smiling = lerpf(smiling, smile, 1. - exp(-dt * 5.253))
	if shape >= 0:
		lips.set_blend_shape_value(shape, smiling)
	var nod = (.029 * cos(age * 5.041) + .018 * sin(age * 9.027)) if acting else .026 * sin(age * 1.041)
	var base = rig.get_bone_pose_rotation(head)
	var motion = (
		Quaternion(Vector3.UP, turn + .029 * sin(age * 1.621)) * Quaternion(Vector3.RIGHT, nod + chin)
	)
	rig.set_bone_pose_rotation(head, base * motion)
	wardrobe.tick(t, Vector3.ZERO, light)
	for dye in dyes:
		dye.set_shader_parameter("lantern", light)
