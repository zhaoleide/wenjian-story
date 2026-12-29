extends Node3D
## A pair of skinned silhouettes. Only the pose is copied when crossing a
## stride threshold. Geometry, binds and materials are reused on each dodge.
var source: Skeleton3D
var echoes: Array[Skeleton3D] = []
var dyes: Array[ShaderMaterial] = []
var ages = [1., 1.]
var phase = 0
var swords: Array[MeshInstance3D] = []
const FABRIC = ["Porcelain", "JadeSilk", "SilkTie", "Boots"]
const PARTS = ["Locks", "Face", "Porcelain", "JadeSilk", "SilkTie", "Jian", "Boots"]


func setup(rig: Skeleton3D):
	source = rig
	for k in 2:
		var ghost = Skeleton3D.new()
		add_child(ghost)
		ghost.visible = false
		for i in source.get_bone_count():
			ghost.add_bone(source.get_bone_name(i))
			ghost.set_bone_parent(i, source.get_bone_parent(i))
			ghost.set_bone_rest(i, source.get_bone_rest(i))
		var mat = ShaderMaterial.new()
		mat.shader = preload("res://shaders/echo.gdshader")
		for part in source.get_children():
			if not part is MeshInstance3D or part.name not in PARTS:
				continue
			var n = MeshInstance3D.new()
			if part.name == "Jian":
				swords.append(n)
			n.name = part.name
			n.mesh = part.mesh
			n.skin = part.skin
			n.skeleton = NodePath("..")
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.material_override = mat
			n.extra_cull_margin = 1.7
			ghost.add_child(n)
		echoes.append(ghost)
		dyes.append(mat)


func equip(blade: MeshInstance3D, outfit: Array = []):
	for copy in swords:
		copy.mesh = blade.mesh
		copy.skin = blade.skin
	for ghost in echoes:
		for i in FABRIC.size():
			var target = ghost.get_node(FABRIC[i])
			var model = (
				source.get_node(FABRIC[i])
				if outfit.is_empty()
				else outfit[i] if i < outfit.size() else null
			)
			target.visible = model != null and model.visible
			if target.visible:
				target.mesh = model.mesh
				target.skin = model.skin


func wipe():
	phase = 0
	for i in echoes.size():
		ages[i] = 1.
		echoes[i].visible = false


func step(dt: float, action: int, elapsed: float, tone: Color, simple: bool):
	if action not in [4, 11]:
		phase = 0
	elif phase < (1 if simple else 2) and elapsed > [.039, .132][phase]:
		var clone = echoes[phase]
		clone.global_transform = source.global_transform
		for b in source.get_bone_count():
			clone.set_bone_pose(b, source.get_bone_pose(b))
		ages[phase] = .0
		clone.visible = true
		dyes[phase].set_shader_parameter("silk", Vector3(tone.r, tone.g, tone.b))
		phase += 1
	for i in 2:
		if not echoes[i].visible:
			continue
		ages[i] += dt
		dyes[i].set_shader_parameter("life", 1. - smoothstep(.027, .346, ages[i]))
		echoes[i].visible = ages[i] < .346
