extends SceneTree

var game: Node
var out := OS.get_environment("NBZ_CAPTURES")

func _initialize() -> void:
	call_deferred("run")

func capture(id: String) -> void:
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var err := img.save_png(out.path_join(id+".png"))
	if err != OK:
		push_error("Cannot write capture")
		quit(1)
	print(id, " draws=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		" primitives=",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		" static_MiB=",snappedf(OS.get_static_memory_usage()/1048576.0,0.1))

func run() -> void:
	if out.is_empty() or DisplayServer.get_name()=="headless":
		quit(2)
		return
	game = load("res://scenes/main.tscn").instantiate()
	game.prefs.file = "user://visual-prefs-unset.json"
	game.slot.file = "user://visual-slot-unset.json"
	root.add_child(game)
	await capture("01-menu")
	game.ui.deck.show_pad = true
	await game.launch(false)
	var p: Explorer = game.world.player
	await capture("02-street")
	p.position = Vector3(-1,0.04,20.8)
	p.rotation.y = -0.75
	p.eye.rotation.x = -0.19
	p.reset_physics_interpolation()
	await capture("02b-car")
	p.eye.rotation.x = 0
	p.position = Vector3(1,.04,11)
	p.rotation.y = -0.42
	p.reset_physics_interpolation()
	await capture("03-yard")
	p.position = Vector3(0,0.02,3)
	p.rotation.y = 0
	p.reset_physics_interpolation()
	await capture("04-door")
	p.position = Vector3(0,0.03,-1.62)
	p.reset_physics_interpolation()
	await capture("05-hall")
	p.position = Vector3(0,0.85,-7.7)
	p.eye.rotation.x = -0.17
	p.reset_physics_interpolation()
	await capture("06-flat")
	p.position = Vector3(.55,0.85,-9.6)
	p.eye.rotation.x = -0.42
	p.reset_physics_interpolation()
	await capture("07-radio")
	game.world.fixtures.letter.activate()
	await capture("07b-letter")
	game.back()
	game.world.fixtures.switch.restore(false)
	p.torch = true
	await capture("08-beam")
	game.pause()
	await capture("09-pause")
	game.command("settings")
	await capture("10-options")
	game.shutdown()
