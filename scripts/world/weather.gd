class_name PolarNight
extends Node3D

var snow := CPUParticles3D.new()
var moon := DirectionalLight3D.new()
var env := Environment.new()

func _ready() -> void:
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color("101829")
	sky.sky_horizon_color = Color("687d9b")
	sky.ground_horizon_color = sky.sky_horizon_color
	env.sky.sky_material = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("9bb3da")
	env.ambient_light_energy = 0.37
	env.ambient_light_sky_contribution = 0
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.fog_enabled = true
	env.fog_density = 0.026
	env.fog_light_color = Color("617693")
	env.fog_sky_affect = 0.36
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	moon.rotation_degrees = Vector3(-54,-37,0)
	moon.light_color = Color("b4cdfc")
	moon.light_energy = 0.41
	moon.directional_shadow_max_distance = 38
	add_child(moon)
	snow.lifetime = 5
	snow.preprocess = 4
	snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	snow.emission_box_extents = Vector3(9,1,9)
	snow.gravity = Vector3(0.23,-0.38,0.13)
	snow.direction = Vector3(0.4,-1,0)
	snow.spread = 27
	snow.initial_velocity_min = 1.15
	snow.initial_velocity_max = 2.12
	snow.scale_amount_min = 0.32
	snow.scale_amount_max = 1.1
	snow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var flake := QuadMesh.new()
	flake.size = Vector2(0.034,0.046)
	var mat := StandardMaterial3D.new()
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("c4d2e2")
	flake.material = mat
	snow.mesh = flake
	add_child(snow)

func apply(settings: Dictionary) -> void:
	moon.shadow_enabled = settings.shadows > 0
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if settings.shadows==1 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	moon.directional_shadow_max_distance = 25 if settings.shadows == 1 else 48
	snow.emitting = settings.snow > 0
	var count: int = [1,570,1250,2050][settings.snow]
	if snow.amount != count:
		snow.amount = count

func follow(p: Vector3) -> void:
	snow.global_position = Vector3(p.x,8,maxf(p.z,9.1))
	snow.visible = snow.emitting and p.z > -1.2
	moon.visible = p.z > -0.5
