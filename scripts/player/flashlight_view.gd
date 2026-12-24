extends Node3D
## Presentation only. Explorer owns input, the switch, sound and saved state.
@onready var player: Explorer = get_parent().get_parent()
@onready var grip: Node3D = $Grip
@onready var clearance: ShapeCast3D = $Clearance
@onready var emitter: Marker3D = $Grip/Lens
var lens: StandardMaterial3D
var distance_factor := 1.0
var sway := Vector2.ZERO
var last_angles := Vector2.ZERO
var initialized := false

func _ready() -> void:
	# The clip, selectors and switch are fixed in the grip. Batch by finish once.
	var finishes := {}
	var groups := {}
	var joined := ArrayMesh.new()
	for part: MeshInstance3D in $Grip/Instrument.find_children("*","MeshInstance3D",true,false):
		for i in part.mesh.get_surface_count():
			var source := part.get_active_material(i) as StandardMaterial3D
			if not finishes.has(source):
				var mat := source.duplicate() as StandardMaterial3D
				mat.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
				mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
				if source.resource_name.ends_with("_glass"):
					mat.metallic = 0
					mat.roughness = 0.45
					mat.emission_enabled = true
					mat.emission = Color("ffdfa3")
					mat.emission_energy_multiplier = 0
					lens = mat
				else:
					mat.ao_enabled = true
					mat.ao_texture = mat.roughness_texture
					mat.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
				finishes[source] = mat
			if not groups.has(source):
				groups[source] = SurfaceTool.new()
			groups[source].append_from(part.mesh,i,part.transform)
		part.free()
	for source in groups:
		groups[source].set_material(finishes[source])
		groups[source].commit(joined)
	var body := MeshInstance3D.new()
	body.name = "Housing"
	body.mesh = joined
	body.layers = 2
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	$Grip/Instrument.add_child(body)

func _physics_process(dt: float) -> void:
	if not player.is_physics_processing():
		return
	var angles := Vector2(player.rotation.y,player.eye.rotation.x)
	var change := angles-last_angles
	change.x = wrapf(change.x,-PI,PI)
	last_angles = angles
	var goal := Vector2.ZERO
	if initialized and player.bob_enabled:
		goal = (change/maxf(0.001,dt)).limit_length(3)*0.002
		var amount := clampf(player.velocity.length()/5.0,0,1)
		goal += Vector2(cos(player.stride*PI),sin(player.stride*TAU))*amount*0.004
	sway = sway.lerp(goal,1-exp(-10*dt))
	initialized = true
	clearance.force_shapecast_update()
	var limit := clampf(clearance.get_closest_collision_safe_fraction(),0.48,1.0)
	# Retract immediately at contact, ease out only when the swept sphere clears.
	distance_factor = minf(limit,lerpf(distance_factor,limit,1-exp(-11*dt)))
	var beam := player.beam
	var strength := beam.light_energy/player.cfg.beam_energy
	lens.emission_energy_multiplier = strength*1.35
	grip.visible = true
	var f := tan(deg_to_rad(player.eye.fov*0.5))/tan(deg_to_rad(37.5))
	var offset := Vector3(0.185+sway.x,-0.196+sway.y+strength*0.005,-0.37)
	offset.x *= minf(f,1.12)
	offset.y = (offset.y+0.07)*f-0.07
	grip.position = offset*distance_factor
	grip.scale = Vector3.ONE*distance_factor*clampf(f,0.82,1.12)
	grip.rotation = Vector3(0.05+strength*0.045,-2.77,-0.14+sway.x*3)
	# Keep the source behind nearby walls. The centre of the cone meets the reticle.
	beam.position = player.eye.to_local(emitter.global_position)*0.28
	beam.basis = Basis.looking_at(Vector3(0,0,-3.6)-beam.position)
	beam.spot_range = player.cfg.beam_range
	if not beam.shadow_enabled and player.sight.is_colliding():
		var reach := player.eye.global_position.distance_to(player.sight.get_collision_point())
		beam.spot_range = minf(player.cfg.beam_range,reach*1.6+0.35)
