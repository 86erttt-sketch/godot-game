extends SceneTree
## Standalone texture check. Only the twelve exterior materials and two achromatic
## references, no PolarNight, auto-exposure or post-processing. Real Mobile renderer.

const NAMES := ["powder","ruts","pavement","panels","base","render","redbrick",
	"paintbrick","cement","sheet","wear","boards"]

func _initialize() -> void:
	call_deferred("run")

func sample(geometry: PrimitiveMesh, pos: Vector3, mat: StandardMaterial3D) -> void:
	var obj := MeshInstance3D.new()
	obj.mesh = geometry
	obj.material_override = mat
	obj.position = pos
	root.add_child(obj)

func run() -> void:
	var output := OS.get_environment("NBZ_CAPTURES")
	if output.is_empty() or DisplayServer.get_name() == "headless":
		quit(2)
		return
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.22,0.22,0.22)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.36
	world.environment = env
	root.add_child(world)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 5.45
	camera.position.z = 6
	root.add_child(camera)
	var light := DirectionalLight3D.new()
	light.light_energy = .84
	root.add_child(light)
	for i in NAMES.size()+1:
		var mat := StandardMaterial3D.new()
		if i < NAMES.size():
			var source: StandardMaterial3D = load("res://assets/materials/exterior/"+NAMES[i]+".tres")
			if not source or not source.normal_texture or not source.roughness_texture or not source.albedo_texture:
				quit(1)
				return
			mat = source.duplicate()
			# Equal 1.5 m patch on all swatches. Centre the apron separately
			# from the pavement's second UV island.
			mat.uv1_scale *= 1.5
			mat.uv1_offset = Vector3(.25 if i==2 else .5,.5,0)-mat.uv1_scale*.5
		var center := Vector3(-3.31+(i%4)*2.21,1.99-floori(i/4.0)*1.32,0)
		var quad := QuadMesh.new()
		quad.size = Vector2(1.12,1.14)
		sample(quad,center+Vector3.LEFT*.49,mat)
		var sphere := SphereMesh.new()
		sphere.radius = .465
		sphere.height = .93
		sample(sphere,center+Vector3.RIGHT*.59,mat)
	for angle in [-1,1]:
		light.rotation_degrees = Vector3(angle*39,30,0)
		for i in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		if image.is_empty() or image.save_png(output.path_join("neutral-%d.png"%angle)) != OK:
			quit(1)
			return
	print("NBZ_PART03_NEUTRAL_PASS")
	quit()
