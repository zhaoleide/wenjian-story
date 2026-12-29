extends RefCounted

const INK = preload("res://shaders/ink.gdshader")
const FINERY = preload("res://art/Finery.glb")
const SURFACES = {
	"Frostlocks": 3,
	"Kingfisher": 4,
	"CloudYoke": 7,
	"SilkVeil": 7,
	"Face": 0,
	"Skin": 0,
	"Ear": 0,
	"Hairline": 1,
	"Collar": 1,
	"JadeDrop": 1,
	"Eyes": 2,
	"Lashes": 2,
	"Locks": 3,
	"Wisps": 3,
	"Ornaments": 4,
	"Jian": 4,
	"Trim": 4
}
const TINTS = {
	"Porcelain": Vector3(1.235, 1.255, 1.28),
	"SilkTie": Vector3(2.5, 1.39, 1.23),
	"JadeSilk": Vector3(1.1, 1.54, 1.59),
	"Crane": Vector3(1.1, 1.54, 1.59)
}


static func adorn(rig: Skeleton3D, player: AnimationPlayer):
	var set0 = FINERY.instantiate()
	preload("res://scripts/forms.gd").bind(player, set0.find_child("AnimationPlayer", true, false))
	for part in set0.find_children("*", "MeshInstance3D", true, false):
		part.owner = null
		part.get_parent().remove_child(part)
		rig.add_child(part)
		part.skeleton = NodePath("..")
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	set0.free()


static func paint(model: Node3D):
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var surface = part.mesh.surface_get_material(0)
		var mat = ShaderMaterial.new()
		mat.shader = INK
		var key = String(part.name)
		mat.set_shader_parameter("family", SURFACES.get(key, 5))
		mat.set_shader_parameter("tint", TINTS.get(key, Vector3.ONE))
		mat.set_shader_parameter("textured", surface.albedo_texture != null)
		if surface.albedo_texture:
			mat.set_shader_parameter("atlas", surface.albedo_texture)
		mat.set_shader_parameter("flyaway", key == "Wisps")
		# The body, hair mass and outer garment already cast this silhouette.
		if (
			key
			in [
				"Wisps",
				"Ornaments",
				"Eyes",
				"Lashes",
				"JadeDrop",
				"Hairline",
				"Trim",
				"SilkTie",
				"Belt",
				"Collar",
				"Floral",
				"Ear",
				"Crane"
			]
		):
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.material_override = mat
		part.extra_cull_margin = 1.4
