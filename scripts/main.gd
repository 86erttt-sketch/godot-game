extends Node

const MAP := preload("res://scenes/district.tscn")
var flow := Session.new()
var prefs := Preferences.new()
var slot := Storage.new()
var audio := Soundscape.new()
var ui := Interface.new()
var world: District
var background := false

func _ready() -> void:
	if OS.has_feature("android"):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	prefs.read()
	audio.process_mode = PROCESS_MODE_PAUSABLE
	add_child(audio)
	var layer := CanvasLayer.new()
	add_child(layer)
	ui.prefs = prefs
	layer.add_child(ui)
	ui.deck.show_pad = DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")
	ui.deck.pause_requested.connect(pause)
	ui.command.connect(command)
	ui.adjusted.connect(adjust)
	flow.changed.connect(transition)
	make_world()
	flow.enter(Session.State.MAIN_MENU)
	print("GUDK_BOOT_READY")
	if "--verify-boot" in OS.get_cmdline_user_args():
		for i in 60:
			await get_tree().process_frame
		shutdown()

func make_world() -> void:
	if world:
		world.free()
	world = MAP.instantiate()
	world.audio = audio
	add_child(world)
	world.reading.connect(pause)
	world.prompt_changed.connect(ui.context)
	ui.deck.intent = world.player.intent
	ui.context("")
	apply()

func transition(state: Session.State) -> void:
	get_tree().paused = state == Session.State.PAUSED
	var play := state == Session.State.PLAYING
	if not play:
		ui.deck.reset()
		for action: String in Intent.KEYS:
			Input.action_release(action)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if play and not ui.deck.show_pad else Input.MOUSE_MODE_VISIBLE
	match state:
		Session.State.MAIN_MENU: ui.display("menu",not slot.resume_slot().is_empty())
		Session.State.PLAYING: ui.display("")
		Session.State.LOADING: ui.display("loading")
		Session.State.PAUSED: ui.display("paused",not slot.load_slot().is_empty())

func apply() -> void:
	prefs.apply(get_viewport())
	ui.apply()
	world.apply(prefs.values)

func adjust(key: String, dir: int) -> void:
	prefs.cycle(key,dir)
	apply()
	audio.cue("click")
	var ok := Storage.write_json(prefs.file,prefs.values)
	ui.display("settings",false,"" if ok else "prefs_error")

func launch(saved: bool, resume := false) -> void:
	var data := (slot.resume_slot() if resume else slot.load_slot()) if saved else {}
	if saved and data.is_empty():
		ui.display(ui.page,false,"bad_slot")
		return
	if not flow.enter(Session.State.LOADING):
		return
	await get_tree().process_frame
	if not world.preview:
		make_world()
	if saved:
		slot.restore(world,data)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var p := world.player
	if saved and not p.clear_at(p.position,p.capsule.shape,p.capsule.shape.height):
		p.position = Vector3(0,0.06,30)
		print("[NBZ] Obstructed save, returning to street")
	world.start()
	flow.enter(Session.State.PLAYING)
	if background:
		pause()

func pause(page := "paused") -> void:
	if flow.state==Session.State.PLAYING and flow.enter(Session.State.PAUSED) and page!="paused":
		ui.display(page)

func back() -> void:
	if ui.page in ["settings","credits","confirm"]:
		if get_tree().paused:
			ui.display("paused",not slot.load_slot().is_empty())
		else:
			ui.display("menu",not slot.resume_slot().is_empty())
	elif flow.state==Session.State.PAUSED:
		flow.enter(Session.State.PLAYING)
	elif flow.state==Session.State.PLAYING:
		pause()

func command(key: String) -> void:
	if flow.state==Session.State.LOADING:
		return
	audio.cue("click")
	match key:
		"exit": shutdown()
		"back","resume": back()
		"new":
			if slot.resume_slot().is_empty():
				launch(false)
			else:
				ui.display("confirm")
		"restart": launch(false)
		"load","continue": launch(true,key=="continue")
		"save":
			var ok := slot.save(world)
			ui.display("paused",not slot.load_slot().is_empty(),"saved" if ok else "failed")
		"menu":
			audio.enter(false)
			make_world()
			flow.enter(Session.State.MAIN_MENU)
		"settings","credits": ui.display(key)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		back()
	elif flow.state==Session.State.PLAYING:
		if event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
			world.player.intent.view += event.relative * 0.000022 * prefs.values.mouse
		elif event.is_action_pressed("debug") and OS.is_debug_build():
			ui.diagnostic = not ui.diagnostic
		elif event is InputEventScreenTouch or event is InputEventScreenDrag:
			ui.deck.route(event)
			get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
	if not is_node_ready() or not is_instance_valid(world):
		return
	match what:
		NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT:
			if what==NOTIFICATION_APPLICATION_PAUSED and flow.state in [Session.State.PLAYING,Session.State.PAUSED]:
				if not slot.save(world,true):
					print("[NBZ] No safe suspend checkpoint, retaining previous slot")
			background = true
			pause()
			ui.deck.reset()
		NOTIFICATION_APPLICATION_RESUMED,NOTIFICATION_APPLICATION_FOCUS_IN:
			background = false
			ui.call_deferred("insets")
		NOTIFICATION_WM_GO_BACK_REQUEST: back()

func _process(dt: float) -> void:
	if flow.state==Session.State.PLAYING:
		ui.monitor(dt,world)

func shutdown() -> void:
	set_process(false)
	set_process_input(false)
	ui.hide()
	ui.process_mode = PROCESS_MODE_DISABLED
	get_tree().paused = false
	await get_tree().create_timer(0.15).timeout
	world.queue_free()
	audio.queue_free()
	await get_tree().create_timer(0.18).timeout
	get_tree().quit()
