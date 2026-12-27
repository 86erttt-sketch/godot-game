extends SceneTree
## Exercise the production controller, fixtures and session across the new street.
## Run with --headless --fixed-fps 60 to advance physics without a wall-clock cap.

var game: Node
var checks := 0
var failed := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, subject: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		push_error(subject)

func ticks(count: int) -> void:
	for i in count:
		await physics_frame

# End each leg by releasing the stick and letting Explorer brake. Never assign
# the body transform: a missed curb or a blocked path must fail the route.
func walk(goal: Vector2, action := "", jump := false) -> void:
	var p: Explorer = game.world.player
	var from := Vector2(p.position.x, p.position.z)
	var length := from.distance_to(goal)
	var speed := p.cfg.run if action=="sprint" else (p.cfg.sneak if action=="crouch" else p.cfg.walk)
	var brake := speed * speed / (2.0 * p.cfg.accel)
	var axis := from.direction_to(goal)
	var highest := p.position.y
	var peak_speed := 0.0
	var stride := p.stride
	var previous := p.position
	var jumped := false
	var continuous := true
	var label := "route %s to %s %s" % [from, goal, action]
	if action!="":
		p.intent.press(action)
	p.intent.stick = axis
	for i in ceili((length / speed + 1.5) * Engine.physics_ticks_per_second):
		await physics_frame
		var delta := p.position - previous
		previous = p.position
		var distance := (Vector2(p.position.x, p.position.z)-from).dot(axis)
		highest = maxf(highest, p.position.y)
		peak_speed = maxf(peak_speed, Vector2(p.velocity.x, p.velocity.z).length())
		if delta.length() > 0.15 or p.position.y < -0.04 or not p.position.is_finite():
			continuous = false
			break
		if action=="crouch" and not p.crouched:
			continuous = false
			break
		if jump and not jumped and distance > 1.25:
			p.intent.press("jump")
			jumped = true
		if distance >= length - brake:
			p.intent.stick = Vector2.ZERO
			if p.is_on_floor() and p.velocity.length() < 0.01:
				break
	p.intent.reset()
	check(continuous and p.is_on_floor(), label+" ground and stance")
	check(goal.distance_to(Vector2(p.position.x, p.position.z)) < 0.14, label+" ended at "+str(p.position))
	check(absf(peak_speed-speed) < 0.01 and p.stride > stride+1.0, label+" speed and steps")
	if jump:
		check(jumped and highest > 0.65 and p.position.y < 0.2, label+" jumped and landed")

func pass_door(door: Fixture) -> void:
	var p: Explorer = game.world.player
	check(p.target==door and game.ui.prompt_key=="open", door.id+" use")
	p.intent.press("use")
	await ticks(3)
	check(door.sound.stream==game.audio.clips.door and door.sound.playing, door.id+" cue")
	await ticks(43)
	check(door.on and not door.moving, door.id+" opened")

func street() -> void:
	var w: District = game.world
	var p := w.player
	var audio: Soundscape = game.audio
	check(p.cfg.walk==3.5 and p.cfg.run==5.5 and p.cfg.sneak==1.7, "unchanged speeds")
	check(p.step.get_connections().size()==1 and p.step.is_connected(audio.footstep), "single step listener")
	# From spawn, jump the west curb, pass the sign and return via the rut.
	await walk(Vector2(0,26.8))
	await walk(Vector2(-4.55,26.8), "sprint", true)
	await walk(Vector2(-4.55,21.7))
	await walk(Vector2(-0.75,21.7), "crouch")
	await walk(Vector2(-0.75,10.8), "sprint")
	# Cross both ways east of the road, clear of the car, poles and swing.
	await walk(Vector2(4.55,10.8))
	await walk(Vector2(4.55,8.3), "sprint")
	await walk(Vector2(0,8.3), "crouch")
	await walk(Vector2(0,1.6))
	check(audio.steps.stream==audio.clips.snow and not audio.inside, "outdoor footsteps")
	await pass_door(w.fixtures.entry)
	await walk(Vector2(0,-1.8))
	check(audio.steps.stream==audio.clips.floor and audio.inside and not audio.apartment, "landing footsteps")
	await walk(Vector2(0,-5.05))
	await pass_door(w.fixtures.flat)
	await walk(Vector2(0,-8.5))
	check(audio.steps.stream==audio.clips.wood and audio.apartment, "apartment footsteps")
	check(w.heard and w.transmission.stream==audio.clips.signal and w.transmission.playing, "03:17 entrance")
	w.fixtures.switch.activate()
	check(w.fixtures.switch.sound.stream==audio.clips.switch and w.fixtures.switch.sound.playing, "switch cue")
	w.fixtures.receiver.activate()
	check(w.fixtures.receiver.sound.stream==audio.clips.radio and w.fixtures.receiver.sound.playing, "radio cue")
	print("Street to room: ",p.position," strides=",p.stride)

func touch(index: int, point: Vector2) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = point + game.ui.deck.global_position
	event.pressed = true
	game._input(event)

func mobile() -> void:
	var ui: Interface = game.ui
	var deck := ui.deck
	var p: Explorer = game.world.player
	var audio: Soundscape = game.audio
	var radio: AudioStreamPlayer3D = game.world.fixtures.receiver.sound
	var original := ui.safe.get_rect()
	deck.show_pad = true
	for width in [1280,1600]:
		# Synthetic safe bounds exercise input routing, not Android display APIs.
		ui.safe.position = Vector2(34,12)
		ui.safe.size = Vector2(width-68,696)
		deck.layout()
		var safe := Rect2(Vector2.ZERO,deck.size).grow(-deck.radius)
		check(deck.size==ui.safe.size and deck.global_position==ui.safe.global_position, "HUD safe bounds")
		for id: String in deck.centers:
			var center: Vector2 = deck.centers[id]
			check(safe.has_point(center) and deck.region(center)==id, id+" hit region")
		var old_yaw := p.rotation.y
		var old_z := p.position.z
		touch(1,deck.centers.stick-Vector2(0,65))
		touch(2,deck.size*0.55)
		touch(3,deck.centers.torch)
		var drag := InputEventScreenDrag.new()
		drag.index = 2
		drag.relative = Vector2(42,-12)
		game._input(drag)
		await ticks(4)
		check(deck.fingers.size()==3 and p.rotation.y<old_yaw and p.position.z<old_z, "move and look "+str(width))
		check(audio.fx.stream==audio.clips.torch and p.torch==(width==1280), "touch torch and cue")
		game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
		check(paused and ui.page=="paused" and deck.fingers.is_empty() and not deck.enabled, "Back resets touches")
		check(p.intent.stick.is_zero_approx() and not p.intent.down("torch"), "cleared intent")
		check(audio.wind.stream_paused and radio.stream_paused and audio.ui.can_process(), "pause audio except UI")
		game.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
		game.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
		check(paused and not game.background and not game.slot.resume_slot().is_empty(), "resume stays paused")
		game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
		await ticks(6)
		check(not paused and deck.enabled and not radio.stream_paused and radio.playing, "Back resumes radio")
	ui.safe.position = original.position
	ui.safe.size = original.size

func profiles(index: int) -> void:
	var w: District = game.world
	var p := w.player
	var before := p.position
	var deck_size: Vector2 = game.ui.deck.size
	var profile: int = (game.prefs.values.profile+1)%3
	game.pause()
	game.command("settings")
	if index==0:
		game.adjust("fps",1)
	game.adjust("profile",1)
	await process_frame
	check(paused and p.position==before and game.ui.deck.size==deck_size, "profile preserves world and HUD")
	check(Engine.max_fps==[30,60,60][profile], "profile frame cap")
	check(is_equal_approx(root.scaling_3d_scale,[0.65,0.85,1.0][profile]), "3D resolution scale")
	check(p.beam.shadow_enabled==(profile==2) and w.weather.moon.shadow_enabled==(profile>0), "profile shadows")
	var prefs := Preferences.new()
	prefs.file = game.prefs.file
	prefs.read()
	check(prefs.values.profile==profile and prefs.values.fps, "profile and FPS toggle persisted")
	game.back()
	game.command("menu")
	check(not is_instance_valid(w) and game.world.preview and game.world.menu_cam.current, "recreated preview")
	p = game.world.player
	var grip := p.eye.get_node("FlashlightView/Grip") as Node3D
	check(not p.beam.visible and not grip.is_visible_in_tree(), "menu hides beam and hand")

func saved_case(sample: Dictionary, index: int) -> Dictionary:
	var data := sample.duplicate(true)
	var feet: Vector3 = [Vector3(-4.55,.02,23),Vector3(.1,.02,1.5),Vector3(0,.02,-1.2),
		Vector3(.1,.85,-5),Vector3(-.7,.85,-8.15)][index%5]
	if index==10:
		feet = Vector3(-3.45,.02,25) # Old pose inside the sign post.
	data.version = "0.1.3" if index<5 or index==10 else Session.VERSION
	data.x = feet.x
	data.y = feet.y
	data.z = feet.z
	data.torch = index%2==0
	data.letter = index%3!=0
	data.tape = index%4!=0
	data.echoed = data.letter and data.tape
	data.objects.entry = index%2==1
	data.objects.flat = index%4>=2
	data.objects.receiver = index%2==0
	return data

func check_restore(data: Dictionary, blocked: bool) -> void:
	var w: District = game.world
	var p := w.player
	var expected := Vector3(0,.06,30) if blocked else Vector3(data.x,data.y,data.z)
	check(p.position.distance_to(expected)<.1,
		"saved pose %s expected %s got %s" % [data.version,expected,p.position])
	check(p.torch==data.torch and p.beam.visible==data.torch, "saved torch")
	check(w.heard==data.heard and w.letter_read==data.letter
		and w.tape_seen==data.tape and w.echoed==data.echoed, "saved progress")
	for id: String in Storage.OBJECTS:
		check(w.fixtures[id].on==data.objects[id], "saved "+id)
	check(not w.transmission.playing and is_equal_approx(w.fixtures.receiver.sound.pitch_scale,1.0),
		"no repeated radio event")
	var board: Label3D
	for label: Label3D in w.find_children("*","Label3D",true,false):
		if label.text=="ОБЪЯВЛЕНИЯ":
			board = label
	check(is_instance_valid(board) and board.is_visible_in_tree()==w.exterior.visible
		and not w.fixtures.entry.is_ancestor_of(board), "independent board")

# Check the held light in a crouch above the bank on each preset.
# Occlusion by visual-only snow still needs V06/V07 render evidence.
func bank(profile: int) -> void:
	var p: Explorer = game.world.player
	await walk(Vector2(3.42,30), "crouch")
	game.prefs.values.fov = [60,75,95][profile]
	game.apply()
	p.eye.rotation_degrees.x = -72
	p.intent.press("crouch")
	p.intent.press("torch")
	await ticks(15)
	var grip := p.eye.get_node("FlashlightView/Grip") as Node3D
	var lens := grip.get_node("Lens") as Marker3D
	check(p.crouched and p.beam.visible and p.eye.fov==[60,75,95][profile], "torch over bank "+str(profile))
	check(grip.get_node("Glove").is_visible_in_tree()
		and grip.get_node("Instrument/Housing").is_visible_in_tree(), "glove and housing")
	check(p.eye.is_position_in_frustum(lens.global_position) and lens.global_position.y>0.25,
		"lens above curb and in view")
	p.intent.reset()

func cycles() -> void:
	var slot: Storage = game.slot
	check(slot.save(game.world), "save at apartment")
	var original := slot.load_slot()
	check(original.get("version")==Session.VERSION and original.get("format")==1, "current schema")
	var counts: Dictionary[int,int]
	var resources: Dictionary[int,Array]
	for i in 20:
		await profiles(i)
		if i<=10:
			check(Storage.write_json(slot.file,saved_case(original,i)), "write fixture")
		var before := slot.load_slot()
		check(not before.is_empty(), "supported slot "+str(i))
		await game.launch(false)
		await ticks(12)
		var w: District = game.world
		check(not w.preview and w.player.eye.current and not paused, "active after menu")
		check(not w.heard and w.player.position.z==30, "new session")
		check(slot.load_slot()==before, "new session preserves saved game")
		game.ui.monitor(.36,w)
		check(game.ui.stats.text.contains("FPS"), "HUD counter")
		check(w.lights.size()==12 and w.find_children("*","SpotLight3D",true,false).size()==1, "lights")
		check(w.find_children("*","AudioStreamPlayer3D",true,false).size()==7
			and game.audio.find_children("*","AudioStreamPlayer",true,false).size()==7, "audio channels")
		check(w.find_children("*","CharacterBody3D",true,false).size()==1
			and w.find_children("*","NavigationAgent3D",true,false).is_empty(), "single explorer")
		var profile: int = game.prefs.values.profile
		if not counts.has(profile):
			counts[profile] = get_node_count()
			resources[profile] = []
		check(get_node_count()==counts[profile], "stable node count")
		resources[profile].append(int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)))
		if i<=10 and not before.is_empty():
			game.pause()
			await game.launch(true)
			await ticks(12)
			check_restore(before,i==10)
			check(slot.load_slot()==before, "loading preserves original slot")
		elif i>=17:
			await bank(profile)
	for profile: int in resources:
		var series: Array = resources[profile]
		check(series.back() <= series[1], "no accumulated resources for profile "+str(profile))
	print("20 menu cycles: nodes=",counts," resources=",resources)

func run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	var token := "user://part03-"+str(OS.get_process_id())+"-"+str(Time.get_ticks_usec())
	game.slot.file = token+".json"
	game.prefs.file = token+".prefs"
	root.add_child(game)
	await game.launch(false)
	await ticks(8)
	await street()
	await mobile()
	await cycles()
	for suffix in [".json",".json.resume",".prefs"]:
		if FileAccess.file_exists(token+suffix):
			DirAccess.remove_absolute(token+suffix)
	game.queue_free()
	# Audio runs on wall time even in fixed-step mode. Let the mixer drain
	# the final UI click and queued stop requests before checking shutdown.
	await process_frame
	OS.delay_msec(250)
	await process_frame
	print("Street checks=",checks," failed=",failed)
	if failed==0:
		print("NBZ_PART03_REGRESSION_PASS")
	quit(1 if failed else 0)
