class_name WinterProp
extends Node3D

const FROST := preload("res://assets/materials/frost.gdshader")
const POWDER := preload("res://assets/textures/snow.png")
@export var asset_id: String
@export var reach := 32.0
@export var detail := 1.0

var bulb: OmniLight3D
var halo: Sprite3D

func bind_light(light: OmniLight3D, glow: Sprite3D) -> void:
	bulb = light
	halo = glow

func set_lit(active: bool) -> void:
	bulb.visible = active
	halo.visible = active
	for part: MeshInstance3D in $Visual.find_children("*","MeshInstance3D",true,false):
		for i in part.mesh.get_surface_count():
			var mat := part.get_active_material(i) as StandardMaterial3D
			mat.emission_enabled = active

func _ready() -> void:
	var variants := {}
	for part: MeshInstance3D in $Visual.find_children("*","MeshInstance3D",true,false):
		if asset_id == "metal_trash_can":
			if not part.name.begins_with("metal_trash_can_rust"):
				part.free()
				continue
			if part.name.ends_with("_lid"):
				part.transform = Transform3D(Basis.IDENTITY, Vector3(-0.5,0.916,0))
		part.visibility_range_end = reach
		part.visibility_range_end_margin = 1.8
		part.lod_bias = detail
		if asset_id in ["dry_branches_medium_01","industrial_wall_lamp","wooden_broom"]:
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in part.mesh.get_surface_count():
			var source := part.get_active_material(i) as StandardMaterial3D
			var slot := str(source.get_instance_id()) + str(part.name.ends_with("_lid") or part.name=="covered_car")
			if not variants.has(slot):
				variants[slot] = finish(source,part.name)
			part.set_surface_override_material(i,variants[slot])

func finish(source: StandardMaterial3D, part: String) -> Material:
	var kind := source.resource_name
	# Restrict frost to the fabric shell, exposed bench and the assembled lid.
	if part == "covered_car" or part == "painted_wooden_bench" or part.ends_with("_lid"):
		var layer := ShaderMaterial.new()
		layer.shader = FROST
		layer.set_shader_parameter("diffuse_map",source.albedo_texture)
		layer.set_shader_parameter("packed_map",source.roughness_texture)
		layer.set_shader_parameter("detail_map",source.normal_texture)
		layer.set_shader_parameter("snow_map",POWDER)
		layer.set_shader_parameter("snow_line",0.48 if part=="covered_car" else 0.24)
		layer.set_shader_parameter("deposition",0.5 if part=="painted_wooden_bench" else 0.94)
		layer.set_shader_parameter("metal_factor",1.0 if part.ends_with("_lid") else 0.0)
		return layer
	var mat := source.duplicate() as StandardMaterial3D
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mat.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	mat.clearcoat_enabled = false
	mat.refraction_enabled = false
	if mat.roughness_texture:
		mat.ao_enabled = true
		mat.ao_texture = mat.roughness_texture
		mat.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		mat.ao_light_affect = 0.0
	if kind.begins_with("industrial_wall_lamp"):
		mat.emission_enabled = true
		mat.emission_energy_multiplier = 1.3
		mat.emission = Color("ffc47a")
		if kind.ends_with("_glass"):
			mat.emission_texture = mat.albedo_texture
			mat.emission_energy_multiplier = 1.65
	elif kind == "wooden_broom_bristles":
		# RGB JPEG with no alpha. The mesh itself supplies the silhouette.
		mat.roughness = 0.94
	elif asset_id == "covered_car":
		mat.metallic = 0.0
	return mat
