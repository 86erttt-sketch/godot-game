class_name InteriorProp
extends Node3D

@export var asset_id: String
@export var detail := 1.0
@export var reach := 14.0
var bulb: StandardMaterial3D

func _ready() -> void:
	var finishes := {}
	for part: MeshInstance3D in $Visual.find_children("*","MeshInstance3D",true,false):
		if asset_id=="wooden_table_02":
			part.mesh = preload("res://scripts/world/table_leaf.gd").extend(part.mesh)
		part.lod_bias = detail
		part.visibility_range_end = reach
		part.visibility_range_end_margin = 1.2
		if not has_node("Body"):
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in part.mesh.get_surface_count():
			var source := part.get_active_material(i) as StandardMaterial3D
			if not finishes.has(source):
				finishes[source] = finish(source)
			part.set_surface_override_material(i,finishes[source])

func finish(source: StandardMaterial3D) -> StandardMaterial3D:
	var mat := source.duplicate() as StandardMaterial3D
	var key := source.resource_name.to_lower()
	mat.emission_enabled = false
	mat.refraction_enabled = false
	mat.clearcoat_enabled = false
	if key.ends_with("_glass"):
		# BLEND with a black RGB JPEG has no source alpha. Leave the original
		# face and hands visible through a single lightly tinted front surface.
		mat.albedo_texture = null
		mat.albedo_color = Color(0.58,0.74,0.81,0.105)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_BACK
		mat.roughness_texture = null
		mat.roughness = 0.37
		mat.metallic = 0
		mat.normal_enabled = false
		return mat
	mat.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mat.ao_enabled = true
	mat.ao_texture = mat.roughness_texture
	mat.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	mat.ao_light_affect = 0
	mat.normal_scale = 0.8
	if key.ends_with("_light"):
		bulb = mat
		mat.emission = Color("ffdda2")
		mat.emission_energy_multiplier = 1.85
		mat.metallic = 0
	elif key=="desk_lamp_arm_01":
		mat.albedo_color = Color("c9b9ab")
	elif key=="alarm_clock_01":
		mat.albedo_color = Color("c2c0b6")
		mat.metallic_specular = 0.24
	elif key=="ceramic_pot":
		mat.metallic = 0
		mat.metallic_specular = 0.32
	elif key=="wooden_bookshelf_worn":
		mat.albedo_color = Color("bca88f")
		mat.metallic = 0
	elif key=="wooden_table_02" or key=="wooden_cutting_board":
		mat.albedo_color = Color("cbbfac")
		mat.metallic = 0
	elif key=="vintage_electric_kettle":
		mat.metallic_specular = 0.32
	return mat

func bind_switch(light: OmniLight3D) -> void:
	# Visibility of the whole room is independent of the saved switch state.
	var sync := func() -> void: bulb.emission_enabled = light.visible
	light.visibility_changed.connect(sync)
	sync.call()
