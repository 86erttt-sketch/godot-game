extends SceneTree
## Run with --fixed-fps 60 and NBZ_CAPTURES pointing to an empty output directory.
## Both versions use the real scene, profiles, player physics and UI.

var output := OS.get_environment("NBZ_CAPTURES").simplify_path()
var game: Node
var player: Explorer
var repeats := 1
var save_frames := true
var failed := false
var iteration := 0
var samples := 0
var shots := 0
var csv: FileAccess
var subset := OS.get_environment("NBZ_VIEWS").split(",", false)

func _initialize() -> void:
	call_deferred("run")

func require(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failed = true

func run() -> void:
	var project := ProjectSettings.globalize_path("res://").trim_suffix("/")
	if DisplayServer.get_name() == "headless" or not output.is_absolute_path() or output == project \
			or output.begins_with(project+"/") or DirAccess.make_dir_recursive_absolute(output)!=OK:
		printerr("Requires a display and an absolute NBZ_CAPTURES outside res://")
		quit(2)
		return
	csv = FileAccess.open(output.path_join("views.csv"), FileAccess.WRITE)
	if not csv:
		quit(1)
		return
	csv.store_line("version,view,repeat,profile,width,height,scale,fov,torch,draws,primitives,objects,static_bytes,renderer,backend,device,cpu_ms,gpu_ms,pss,duration")
	game = load("res://scenes/main.tscn").instantiate()
	var token := "user://part03-render-" + str(OS.get_process_id())
	game.prefs.file = token + ".prefs"
	game.slot.file = token + ".json"
	root.add_child(game)
	for trial in repeats:
		iteration = trial + 1
		if trial > 0:
			game.pause()
			game.command("menu")
		profile(1)
		var world: District = game.world
		print("DISTRICT ", Session.VERSION, " lights=", world.lights.size(), " beams=",
			world.find_children("*","SpotLight3D",true,false).size(), " nodes=",
			world.find_children("*","Node",true,false).size(), " fixtures=", world.fixtures.keys())
		require(world.lights.size() == 12 and world.menu_cam.current, "menu light budget")
		require(not world.player.beam.visible, "beam in menu")
		await record("V01-menu")
		await game.launch(false)
		player = world.player
		game.ui.deck.show_pad = true
		if root.size.x * 9 >= root.size.y * 19:
			await widescreen()
		else:
			await route(world.fixtures)
			if save_frames:
				await details()
	csv.close()
	require(samples >= repeats, "no samples")
	if failed:
		quit(1)
		return
	print("samples=",samples, " png=",shots)
	print("NBZ_PART03_VISUAL_PASS" if save_frames else "NBZ_PART03_PROFILE_PASS")
	game.shutdown()

func profile(index: int) -> void:
	game.prefs.values.fov = 75
	game.prefs.values.profile = (index + 2) % 3
	game.prefs.cycle("profile", 1)
	game.apply()

func record(id: String) -> void:
	if subset.size() and id not in subset:
		return
	var flakes: CPUParticles3D = game.world.weather.snow
	flakes.use_fixed_seed = true
	flakes.seed = 170317
	flakes.restart(true)
	# restart starts emission even on Low.
	flakes.emitting = game.prefs.values.snow > 0
	for frame in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var camera := root.get_camera_3d()
	var values: Dictionary = game.prefs.values
	var draws := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var prim := int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	var objects := int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
	require(draws > 0 and objects > 0 and prim > 0, "empty render " + id)
	csv.store_csv_line(PackedStringArray([Session.VERSION, id, str(iteration), Preferences.CHOICES.profile[values.profile],
		str(root.size.x), str(root.size.y), str(values.scale), str(camera.fov), str(game.world.player.beam.visible),
		str(draws), str(prim), str(objects), str(OS.get_static_memory_usage()), RenderingServer.get_current_rendering_method(),
		RenderingServer.get_current_rendering_driver_name(), RenderingServer.get_video_adapter_name(),"N/A","N/A","N/A","N/A"]))
	samples += 1
	if save_frames:
		var image := root.get_texture().get_image()
		require(image.get_size() == root.size and image.save_png(output.path_join(id+".png")) == OK, id)
		shots += 1

func shot(id: String, pos: Vector3, target: Vector3, beam := false) -> void:
	if subset.size() and id not in subset:
		return
	player.position = pos
	player.velocity = Vector3.ZERO
	var d := target - pos - Vector3.UP * player.cfg.eye
	player.rotation.y = atan2(-d.x,-d.z)
	player.eye.rotation.x = d.angle_to(Vector3.DOWN) - PI/2
	player.torch = beam
	player.beam.light_energy = player.cfg.beam_energy if beam else 0.0
	player.reset_physics_interpolation()
	await record(id)
	require(Vector2(player.position.x-pos.x,player.position.z-pos.z).length() < 0.03 and
			player.clear_at(player.position,player.standing,player.cfg.height), "blocked " + id)
	require(player.beam.visible == beam and player.eye.current, "camera " + id)

func widescreen() -> void:
	for angle in [60,75,95]:
		player.eye.fov = angle
		await shot("V14-wide-%d"%angle, Vector3(0,.02,5.9), Vector3(0,1.6,0), true)

func route(f: Dictionary) -> void:
	await shot("V02-spawn", Vector3(0,.06,30), Vector3(0,1.65,0))
	await shot("V03-paving", Vector3(.2,.02,23), Vector3(-.5,.02,20.4),true)
	await shot("V04-ruts", Vector3(-1.75,.02,12), Vector3(-1.42,.03,8.05))
	await shot("V04-edge", Vector3(1.28,.02,28), Vector3(3.52,.09,24.6), true)
	await shot("V05-walk", Vector3(-4.76,.02,11.75), Vector3(-4.26,.09,7.43))
	await shot("V05-apron", Vector3(.73,.02,4.25), Vector3(-.81,.16,.04),true)
	for lit in [false,true]:
		await shot("V06-side-%d"%int(lit), Vector3(1.85,.02,8), Vector3(3.55,.09,4.2),lit)
	for quality in [1,0,2]:
		profile(quality)
		await shot("V07-in-%d"%quality,Vector3(1.92,.02,13.8), Vector3(3.5,.14,13.05),true)
		await shot("V07-out-%d"%quality,Vector3(4.92,.02,13.8), Vector3(3.5,.14,13.05),true)
		await shot("V15-scene-%d"%quality,Vector3(-.55,.02,17.9),Vector3(.5,1.15,0))
	profile(1)
	await shot("V08-panels", Vector3(-3.12,.02,8.93), Vector3(-.25,6.18,0))
	await shot("V08-gable", Vector3(7.03,.02,16.63), Vector3(18,6.45,6))
	await shot("V09-drain", Vector3(5.87,.02,2.13), Vector3(6.2,1.24,.13),true)
	await shot("V09-fence",Vector3(-.74,.02,37.1),Vector3(.25,1.58,40),true)
	await shot("V10-closed", Vector3(-.75,.02,3.47), Vector3(-.16,1.83,.08))
	await shot("V10-near", Vector3(.65,.02,2), Vector3(.65,1.55,0))
	await shot("V11-yard", Vector3(2.8,.02,9.8),Vector3(6.88,1.08,4.1))
	await shot("V11-bench", Vector3(-3.45,.02,3.25),Vector3(-4.6,.63,.95))
	await shot("V11-car", Vector3(-.9,.02,20.7),Vector3(2.4,.74,17))
	await shot("V14-hud", Vector3(0,.02,5.9), Vector3(0,1.6,0),true)
	f.entry.restore(true)
	await shot("V10-open", Vector3(-.75,.02,3.47), Vector3(-.16,1.83,.08))
	await shot("V12-board", Vector3(.28,.02,-1.34),Vector3(2.08,.76,-1.54),true)
	f.flat.restore(true)
	await shot("V12-both", Vector3(.12,.02,3.1), Vector3(.05,1.58,-.2),true)
	await shot("V12-stairs", Vector3(.25,.01,-.8),Vector3(0,2,-5),true)
	await shot("V12-return",Vector3(.05,.85,-8.6),Vector3(0,2,-5))
	f.entry.restore(false)
	f.flat.restore(false)
	await shot("V13-room",Vector3(.03,.85,-7.4),Vector3(.15,1.72,-11.4))
	f.switch.restore(true)
	await shot("V13-note",Vector3(.68,.85,-9.81),Vector3(.69,1.8,-10.95))

func details() -> void:
	# Close range material checks, separate from the repeated 35-view route.
	await shot("V08-service",Vector3(15.27,.02,1.28),Vector3(18,1.64,.96),true)
	await shot("V08-end",Vector3(-15.53,.02,1.68),Vector3(-18,1.70,1.65),true)
	await shot("V08-far",Vector3(1.71,.02,31.25),Vector3(-.25,8.5,53))
	await shot("V09-seat",Vector3(8.15,.02,13.61),Vector3(8,.72,12),true)
