extends "res://tests/part02_visual.gd"

func readout(id: String, pos: Vector3, target: Vector3, beam := false) -> void:
	player.position = pos
	var d := target-pos-Vector3.UP*player.cfg.eye
	player.rotation.y = atan2(-d.x,-d.z)
	player.eye.rotation.x = d.angle_to(Vector3.DOWN)-PI/2
	player.torch = beam
	player.reset_physics_interpolation()
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	print("CSV,",Session.VERSION,",",id,",",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),",",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),",",Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),",",OS.get_static_memory_usage())

func run() -> void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	game = load("res://scenes/main.tscn").instantiate()
	game.prefs.file = "user://part02-probe.prefs"
	game.slot.file = "user://part02-probe.json"
	root.add_child(game)
	for run_id in 3:
		if run_id:
			game.pause()
		await game.launch(false)
		player = game.world.player
		game.ui.deck.show_pad = true
		var f: Dictionary = game.world.fixtures
		await readout("I01",Vector3(.65,.02,2),Vector3(.65,1.55,0))
		f.entry.restore(true)
		await readout("I02",Vector3(.25,.01,-.8),Vector3(0,2,-5),true)
		f.flat.restore(true)
		await readout("I03",Vector3(.12,.02,3.1),Vector3(.05,1.58,-.2),true)
		f.entry.restore(false)
		f.flat.restore(false)
		await readout("I04",Vector3(.03,.85,-7.4),Vector3(.15,1.72,-11.4))
		await readout("I05",Vector3(.68,.85,-9.81),Vector3(.69,1.8,-10.95))
		await readout("I06",Vector3(.42,.85,-8.81),Vector3(2.23,1.82,-8.3),true)
		await readout("I07",Vector3(-.96,.85,-8.59),Vector3(-1.85,1.88,-7.03),true)
		for active in [false,true]:
			f.switch.restore(active)
			for beam in [false,true]:
				await readout("I08-%d%d"%[int(active),int(beam)],Vector3(.66,.85,-9.48),Vector3(.94,1.89,-10.95),beam)
	game.shutdown()
