extends SceneTree
## R10. Graphical only. Run with --fixed-fps 30 and NBZ_CAPTURES outside the project.
## The static pairs differ only by the beam light. Keep the hand, emissive lens,
## sky, frozen particles, HUD, camera and exposure identical in each pair.
const SPOT := Vector3(3.52, 0.17, 11.70)
const AZIMUTHS := [0, 65, 120]
const OFFSETS := [0.55, 1.65, 4.20]
const FOVS := [60, 75, 95]
const WALK_FRAMES := 36

var output := OS.get_environment("NBZ_CAPTURES").simplify_path()
var game: Node
var world: District
var player: Explorer
var moon: DirectionalLight3D
var csv: FileAccess
var failures := 0
var cases := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, reason: String) -> bool:
	if not ok:
		failures += 1
		push_error(reason)
	return ok

func run() -> void:
	if DisplayServer.get_name() == "headless" or RenderingServer.get_current_rendering_method() != "mobile":
		push_error("Snow probe requires graphical Godot Mobile with --fixed-fps 30")
		quit(2)
		return
	var project := ProjectSettings.globalize_path("res://").trim_suffix("/")
	if not output.is_absolute_path() or output == project or output.begins_with(project + "/") \
			or DirAccess.make_dir_recursive_absolute(output) != OK:
		push_error("Set NBZ_CAPTURES to an absolute output directory outside res://")
		quit(2)
		return
	csv = FileAccess.open(output.path_join("snow.csv"), FileAccess.WRITE)
	if not csv:
		push_error("Cannot open snow.csv in NBZ_CAPTURES")
		quit(2)
		return
	csv.store_line("id,version,profile,scale,fov,x,y,z,yaw_deg,pitch_deg,moon,sun_shadows,beam_shadows,near,far,radius_px,samples,ref_y8,lit_y8,min_y8,below_16,drop_gt_10")
	seed(170317)
	game = load("res://scenes/main.tscn").instantiate()
	var prefix := "user://part03-snow-%d" % OS.get_process_id()
	game.prefs.file = prefix + ".prefs"
	game.slot.file = prefix + ".json"
	root.add_child(game)
	await game.launch(false)
	world = game.world
	player = world.player
	moon = world.weather.moon
	game.ui.deck.show_pad = true
	game.pause()
	await process_frame
	game.back()
	player.intent.press("torch")
	for i in 16:
		await physics_frame
	player.intent.reset()
	print("Snow probe ", Session.VERSION, " ", RenderingServer.get_video_adapter_name(),
		" ", RenderingServer.get_current_rendering_driver_name(), " ", root.size)
	for profile in 3:
		select_profile(profile)
		for fov: int in FOVS:
			player.eye.fov = fov
			for angle: int in AZIMUTHS:
				var radians := deg_to_rad(angle)
				for gap: float in OFFSETS:
					var from := SPOT - Vector3(cos(radians), 0, sin(radians)) * gap
					if not await pose(from, SPOT):
						break
					for sun in [true, false]:
						var id := "p%d_f%d_a%03d_d%03d_s%d" % [profile, fov, angle, roundi(gap * 100), int(sun)]
						moon.visible = sun
						player.beam.visible = false
						var unlit := await photo()
						player.beam.visible = true
						var lit := await photo()
						var half := roundi(lit.get_height() * 0.14)
						var size := Vector2i(half, half)
						save(unlit.get_region(Rect2(lit.get_size()/2-size, size*2)), id + "_off")
						save(lit, id)
						record(id, lit, unlit, true)
						cases += 1
			print("Snow pairs ", cases)
			csv.flush()
			if failures:
				break
		if failures:
			break
	if check(cases == 162, "Expected 162 static beam pairs") and not failures:
		await isolate()
		await walk()
	csv.close()
	print("Snow probe pairs=", cases, " failures=", failures)
	if failures:
		quit(1)
	else:
		print("NBZ_PART03_SNOW_PROBE_PASS")
		game.shutdown()

func select_profile(index: int) -> void:
	game.prefs.values.profile = (index + 2) % 3
	game.prefs.cycle("profile", 1)
	game.apply()
	var flakes := world.weather.snow
	flakes.use_fixed_seed = true
	flakes.seed = 170317
	if flakes.emitting:
		flakes.restart()

func resume_world() -> void:
	moon.visible = true
	world.weather.snow.speed_scale = 1.0
	world.set_physics_process(true)
	player.set_physics_process(true)

func pose(from: Vector3, target: Vector3) -> bool:
	from.y = 0.01
	if not check(player.clear_at(from, player.standing, player.cfg.height), "Obstructed pose " + str(from)):
		return false
	resume_world()
	player.position = from
	player.velocity = Vector3.ZERO
	var d := target - from - Vector3.UP * player.cfg.eye
	player.rotation.y = atan2(-d.x, -d.z)
	player.eye.rotation.x = d.angle_to(Vector3.DOWN) - PI/2
	player.reset_physics_interpolation()
	for i in 4:
		await physics_frame
	await process_frame
	# Stop automatic weather.follow() and beam updates only while sampling.
	player.set_physics_process(false)
	world.set_physics_process(false)
	world.weather.snow.speed_scale = 0
	return check(player.position.distance_to(from) < 0.03 and player.eye.current and player.torch
		and player.beam.is_visible_in_tree() and is_equal_approx(player.beam.light_energy, player.cfg.beam_energy),
		"Unexpected camera or light at " + str(from))

func photo() -> Image:
	await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func save(frame: Image, id: String) -> void:
	check(frame.save_png(output.path_join(id + ".png")) == OK, "Cannot write " + id)

# Compare display-referred luma over a projected ~32 cm patch, excluding the reticle.
# This is a warning detector for large black spots, not a substitute for inspecting PNGs.
func record(id: String, image: Image, reference: Image, pair := false) -> void:
	var eye := player.eye
	var h := image.get_height()
	var depth := eye.global_position.distance_to(SPOT)
	var r := clampi(roundi(0.16*h / (depth*tan(deg_to_rad(eye.fov*0.5)))), 12, roundi(h*0.12))
	var centre := image.get_size()/2
	var n := 0
	var total := 0.0
	var ref := 0.0
	var minimum := 255.0
	var dark := 0
	var drop := 0
	for y in range(-r,r+1):
		for x in range(-r,r+1):
			var dist := x*x + y*y
			if dist > r*r or dist < 36:
				continue
			var pixel := centre + Vector2i(x,y)
			var luma := image.get_pixelv(pixel).get_luminance()*255.0
			var old := reference.get_pixelv(pixel).get_luminance()*255.0
			n += 1
			total += luma
			ref += old
			minimum = minf(minimum,luma)
			dark += int(luma < 16)
			drop += int(luma < old - 10)
	var pos := player.position
	csv.store_csv_line(PackedStringArray([id, Session.VERSION, game.prefs.values.profile,
		game.prefs.values.scale, eye.fov, pos.x, pos.y, pos.z, player.rotation_degrees.y,
		eye.rotation_degrees.x, int(moon.visible), int(moon.shadow_enabled), int(player.beam.shadow_enabled),
		eye.near, eye.far, r, n, ref/n, total/n, minimum, dark, drop]))
	if pair:
		check(total > ref + n, id + " light did not brighten the bank")
		check(100*dark < n and 100*drop < n, id + " inspect black patch in the central sample")

func control(label: String, baseline: Image) -> void:
	var current := await photo()
	save(current, label)
	record(label, current, baseline)

func isolate() -> void:
	# High exercises both shadow sources and the full normal-map path.
	if not await pose(Vector3(1.87,0,11.70), SPOT):
		return
	var bank: MeshInstance3D
	for node: MeshInstance3D in world.exterior.find_children("PloughedSnow*", "MeshInstance3D", true, false):
		var bounds := node.global_transform * node.get_aabb()
		if bounds.grow(0.06).has_point(SPOT):
			bank = node
			break
	if not check(bank != null and bank.is_visible_in_tree(), "Missing visible PloughedSnow at target"):
		return
	var source := bank.get_active_material(0) as StandardMaterial3D
	if not check(source != null and source.normal_enabled, "Expected mapped High snow"):
		return
	var prior := bank.material_override
	var base := await photo()
	save(base, "bank")
	record("bank", base, base)
	for mode in ["normal_off", "ao_off", "specular_off", "no_mips", "solid"]:
		var mat := source.duplicate() as StandardMaterial3D
		match mode:
			"normal_off": mat.normal_enabled = false
			"ao_off":
				if not source.ao_enabled:
					print("AO already disabled on this bank")
					continue
				mat.ao_enabled = false
			"specular_off": mat.metallic_specular = 0
			"no_mips": mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
			"solid":
				mat = StandardMaterial3D.new()
				mat.albedo_color = Color("ecf4ff")
				mat.roughness = 0.94
				mat.metallic_specular = 0.21
		bank.material_override = mat
		await control(mode, base)
	bank.material_override = prior
	for light: Light3D in [moon, player.beam]:
		var prefix := "moon" if light == moon else "spot"
		for param: String in ["shadow_enabled", "shadow_bias", "shadow_normal_bias"]:
			var value: Variant = light.get(param)
			light.set(param, false if param == "shadow_enabled" else float(value)*2.0)
			await control(prefix + "_" + param, base)
			light.set(param, value)
	var splits := moon.directional_shadow_mode
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	await control("two_cascades", base)
	moon.directional_shadow_mode = splits
	var reach := moon.directional_shadow_max_distance
	moon.directional_shadow_max_distance = 25
	await control("short_shadows", base)
	moon.directional_shadow_max_distance = reach
	var near_plane := player.eye.near
	player.eye.near = 0.09
	await control("depth_near", base)
	player.eye.near = near_plane
	await overlays(base)
	await control("restored", base)
	if await pose(Vector3(4.11,0,7.60), Vector3(5.37,0.07,7.60)):
		base = await photo()
		save(base, "drift")
		for snow in world.exterior.get_children():
			if snow is MultiMeshInstance3D and snow.multimesh.mesh is SphereMesh and snow.is_visible_in_tree():
				if (snow.global_transform * snow.get_aabb()).has_point(Vector3(5.37,0.07,7.60)):
					snow.hide()
					await control("drift_off", base)
					snow.show()
					break
	if await pose(Vector3(0.42,0,15.30), Vector3(1.32,0.02,15.30)):
		base = await photo()
		save(base, "car")
		for plane: MeshInstance3D in world.exterior.get_children().filter(func(n: Node) -> bool:
				return n is MeshInstance3D and n.mesh is PlaneMesh and n.position.distance_to(Vector3(2.32,0,17)) < 0.2):
			plane.hide()
			await control("contact_off", base)
			plane.show()

# Remove only the legacy thin asphalt/road/ice boxes under and next to the
# crest. Keep actual snow, ground, lights and colliders. A continuous road
# with no such boxes has no corresponding layer to remove.
func overlays(baseline: Image) -> void:
	var layers: Array[MultiMeshInstance3D] = []
	for n in world.exterior.get_children():
		if not n is MultiMeshInstance3D or not n.multimesh.mesh is BoxMesh:
			continue
		var mm: MultiMesh = n.multimesh
		var size := mm.get_instance_transform(0).basis.get_scale()
		if size.y < 0.02 and size.x > 2.0 and size.z > 1.9 and mm.get_instance_transform(0).origin.y < 0.04:
			layers.append(n)
			n.hide()
	if not layers.is_empty():
		await control("thin_layers_off", baseline)
		for n in layers:
			n.show()
	print("Legacy overlay batches at road ", layers.size())

func walk() -> void:
	select_profile(1)
	if not await pose(Vector3(1.25,0,11.70), SPOT):
		return
	resume_world()
	player.intent.stick = Vector2.UP
	for i in WALK_FRAMES:
		# Walk across the road edge and pitch through the grazing angle.
		var progress := float(i)/(WALK_FRAMES-1)
		var pitch := deg_to_rad(-34.0 - 48.0*sin(PI*progress))
		player.intent.view = Vector2(0.014*cos(TAU*progress), player.eye.rotation.x-pitch)
		var frame := await photo()
		var id := "walk_%02d" % i
		save(frame, id)
		record(id, frame, frame)
	player.intent.reset()
	check(player.position.x > 4.2 and player.is_on_floor(), "Walk did not cross the bank, use --fixed-fps 30")
