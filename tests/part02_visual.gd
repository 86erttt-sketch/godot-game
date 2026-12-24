extends "res://tests/part01_visual.gd"

func shot(id: String, pos: Vector3, target: Vector3, torch := false) -> void:
	await capture(id,pos,target,torch)
	print(id," objects=",Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))

func run() -> void:
	if output.is_empty() or DisplayServer.get_name()=="headless":
		quit(2)
		return
	game = load("res://scenes/main.tscn").instantiate()
	game.prefs.file = "user://part02-visual.prefs"
	game.slot.file = "user://part02-visual.json"
	root.add_child(game)
	await game.launch(false)
	player = game.world.player
	game.ui.deck.show_pad = true
	var f: Dictionary = game.world.fixtures
	var mode := OS.get_environment("NBZ_MODE")
	if mode=="snow":
		await snow()
		game.shutdown()
		return
	if mode=="wide":
		player.eye.fov = 60
		await shot("fov60",Vector3(0,.85,-8),Vector3(.7,1.7,-11))
		player.eye.fov = 95
		await shot("fov95",Vector3(1.63,.85,-8.4),Vector3(2.35,2,-8.4),true)
		game.shutdown()
		return
	if mode!="room":
		for on in [false,true]:
			await shot("01-door-"+str(on),Vector3(.65,.02,2),Vector3(.65,1.55,0),on)
		f.entry.restore(true)
		await shot("02-stairs",Vector3(.25,.01,-.8),Vector3(0,2,-5),true)
		await shot("03-closed",Vector3(.15,.85,-5.2),Vector3(0,2,-6.5))
		f.flat.restore(true)
		await shot("03-open",Vector3(.15,.85,-5.2),Vector3(0,2,-6.5))
		await shot("03-both",Vector3(.12,.02,3.1),Vector3(.05,1.58,-.2),true)
		await shot("03-exit",Vector3(.05,.85,-8.6),Vector3(0,2,-5))
		f.entry.restore(false)
		f.flat.restore(false)
	await shot("04-room",Vector3(.03,.85,-7.4),Vector3(.15,1.72,-11.4))
	await shot("04-reverse",Vector3(-.69,.85,-11.86),Vector3(.2,1.82,-7.6))
	await shot("05-story",Vector3(.68,.85,-9.81),Vector3(.69,1.8,-10.95))
	await shot("06-sofa",Vector3(.03,.85,-9.42),Vector3(-2,1.42,-10.07))
	await shot("06-books",Vector3(.42,.85,-8.81),Vector3(2.23,1.82,-8.3),true)
	await shot("06-window",Vector3(-.93,.85,-10.1),Vector3(-.12,2,-12.8))
	await shot("07-cabinet",Vector3(-.96,.85,-8.59),Vector3(-1.85,1.88,-7.03),true)
	await shot("07-chair",Vector3(.45,.85,-9.35),Vector3(1.92,1.53,-10.3))
	await shot("07-clock",Vector3(1.35,.85,-8.21),Vector3(2.21,2.02,-8.22),true)
	await shot("07-close",Vector3(1.65,.85,-8.52),Vector3(2.4,2.19,-8.52),true)
	for active in [false,true]:
		f.switch.restore(active)
		for beam in [false,true]:
			await shot("08-lamp-%d-%d"%[int(active),int(beam)],Vector3(.66,.85,-9.48),Vector3(.94,1.89,-10.95),beam)
	if mode=="details":
		await shot("09-watch",Vector3(1.58,.85,-8.21),Vector3(2.1,2.2,-8.21))
		await shot("09-dial",Vector3(1.58,.85,-8.21),Vector3(2.1,2.2,-8.21),true)
		await shot("09-clamp",Vector3(1.8,.85,-11.94),Vector3(1.96,1.72,-11.05))
		await shot("09-kettle",Vector3(-1.82,.85,-7.97),Vector3(-1.88,2.09,-7.03),true)
		await shot("09-letter",Vector3(1.14,.85,-10.04),f.letter.position)
		await shot("09-tape",Vector3(.16,.85,-10.04),f.tape.position,true)
	game.shutdown()

func snow() -> void:
	game.pause()
	await process_frame
	game.back()
	for profile in 3:
		game.prefs.values.profile = (profile+2)%3
		game.prefs.cycle("profile",1)
		game.apply()
		for i in 3:
			var z := [13.8,23.5,8.0][i] as float
			for on in [false,true]:
				await shot("snow-%d-%d-%d"%[profile,i,int(on)],Vector3(1.85,.02,z),Vector3(3.55,.09,z-[1.0,0.0,3.8][i]),on)
