extends SceneTree

var game: Node
var player: Explorer
var output := OS.get_environment("NBZ_CAPTURES")

func _initialize() -> void:
	call_deferred("run")

func capture(id: String, pos: Vector3, target: Vector3, torch := false) -> void:
	player.position = pos
	var direction := target - pos - Vector3.UP*player.cfg.eye
	player.rotation.y = atan2(-direction.x,-direction.z)
	player.eye.rotation.x = direction.angle_to(Vector3.DOWN) - PI/2
	player.torch = torch
	player.reset_physics_interpolation()
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image.save_png(output.path_join(id+".png")) != OK:
		quit(1)
	print(id, " draws=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		" primitives=",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		" static_MiB=",snappedf(OS.get_static_memory_usage()/1048576.0,0.1))

func run() -> void:
	if output.is_empty() or DisplayServer.get_name()=="headless":
		quit(2)
		return
	game = load("res://scenes/main.tscn").instantiate()
	game.prefs.file = "user://inbox-probe.prefs"
	game.slot.file = "user://inbox-probe.json"
	root.add_child(game)
	await game.launch(false)
	player = game.world.player
	game.ui.deck.show_pad = true
	if OS.get_environment("NBZ_EXTRAS") == "1":
		await extra_angles()
		return
	if OS.get_environment("NBZ_WIDE") == "1":
		player.eye.fov = 60
		await capture("11-narrow",Vector3(0,.01,30),Vector3(0,1.65,0))
		player.eye.fov = 95
		await capture("12-wide",Vector3(.05,.01,.46),Vector3(.05,1.34,0),true)
		player.eye.fov = 75
		var lamp = game.world.exterior.get_node("industrial_wall_lamp")
		for active in [false,true]:
			lamp.set_lit(active)
			await capture("13-lamp-"+str(active),Vector3(-.84,.02,1.28),Vector3(-.98,2.1,0))
		game.shutdown()
		return
	await capture("01-yard",Vector3(0,.01,30),Vector3(0,1.65,0))
	await capture("02-car",Vector3(-.9,.01,20.7),Vector3(2.4,.74,17))
	for i in 3:
		var z := [13.8,23.5,8.0][i] as float
		var point := Vector3(1.85,.02,z)
		var aim := Vector3(3.55,.09,z-[1.0,0.0,3.8][i])
		await capture("03-snow%d-off"%i,point,aim)
		await capture("03-snow%d-on"%i,point,aim,true)
	await capture("04-door",Vector3(.65,.02,2),Vector3(.65,1.55,0))
	await capture("05-wall",Vector3(.05,.01,.46),Vector3(.05,1.34,0),true)
	await capture("06-bench",Vector3(-3.45,.02,3.25),Vector3(-4.6,.63,.95))
	await capture("07-can",Vector3(-5.3,.02,5.6),Vector3(-6.48,.5,4),true)
	await capture("08-branches",Vector3(-4.35,.04,15.9),Vector3(-5.55,.04,14.7))
	game.world.fixtures.entry.restore(true)
	await capture("09-stairs",Vector3(.28,.02,-1.34),Vector3(2.08,.76,-1.54),true)
	await capture("10-return",Vector3(.12,.02,3.1),Vector3(.05,1.58,-.2),true)
	game.shutdown()

func extra_angles() -> void:
	game.pause()
	await process_frame
	game.back()
	for i in 4:
		await physics_frame
	player.beam.shadow_enabled = true
	for i in 3:
		var z := [13.8,23.5,8.0][i] as float
		await capture("14-resume-"+str(i),Vector3([3.52,1.9,1.0][i],.01,z),Vector3(3.55,.09,z-[.12,1.,9.2][i]),true)
	for i in 4:
		var focus := Vector3(-5.07,.04,14.7)
		await capture("15-branches-"+str(i),focus+Vector3(.80,-.02,0).rotated(Vector3.UP,i*PI/2),focus)
	game.world.fixtures.entry.restore(true)
	await capture("16-broom",Vector3(.74,.02,-1.92),Vector3(2.21,.65,-.66))
	await capture("17-inside",Vector3(.15,.02,-.40),Vector3(.1,1.4,.15),true)
	game.world.fixtures.entry.restore(false)
	await capture("18-blocked",Vector3(.15,.02,-.40),Vector3(.1,1.4,.15),true)
	game.shutdown()
