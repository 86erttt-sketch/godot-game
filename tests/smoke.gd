extends SceneTree

var game: Node
var failures := 0
var checks := 0

func _initialize() -> void:
	call_deferred("run")

func expect(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		printerr("SMOKE FAIL: ",message)
		failures += 1

func ticks(n: int) -> void:
	for i in n:
		await physics_frame

func touch(id: int, pos: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = id
	e.position = pos
	e.pressed = down
	game.ui.deck.route(e)

func run() -> void:
	var scene := load("res://scenes/main.tscn") as PackedScene
	if not scene:
		quit(1)
		return
	game = scene.instantiate()
	for resource in ["res://scenes/main.tscn","res://scenes/player.tscn","res://scenes/district.tscn"]:
		expect(ResourceLoader.exists(resource) and load(resource) is PackedScene,"scene "+resource)
	var path := "user://test-"+str(Time.get_ticks_usec())
	game.slot.file = path+".json"
	game.prefs.file = path+".prefs"
	root.add_child(game)
	await process_frame
	expect(game.ui.page=="menu" and game.flow.state==Session.State.MAIN_MENU,"main menu")
	expect(game.slot.load_slot().is_empty(),"missing slot")
	expect(game.prefs.values==Preferences.DEFAULTS,"defaults")
	var pressed := false
	for btn: Button in game.ui.overlay.find_children("*","Button",true,false):
		if btn.text==game.ui.word("settings"):
			btn.pressed.emit()
			pressed = true
			break
	expect(pressed and game.ui.page=="settings","main menu settings button")
	game.adjust("brightness",1)
	expect(is_equal_approx(game.world.weather.env.tonemap_exposure,1.05),"exposure applied")
	game.adjust("profile",-1)
	expect(Engine.max_fps==30,"low profile frame cap")
	expect(not game.world.weather.snow.emitting and not game.world.weather.moon.shadow_enabled,"low profile disables snow and shadows")
	game.adjust("profile",-1)
	expect(root.msaa_3d==Viewport.MSAA_2X and game.world.player.beam.shadow_enabled,"high profile")
	game.adjust("locale",1)
	var copy := Preferences.new()
	copy.file = game.prefs.file
	copy.read()
	expect(copy.values.locale==1 and copy.values.scale==100,"options reload")
	Storage.write_json(copy.file,{"scale":420,"bob":1,"touch":-1})
	copy.read()
	expect(copy.values==Preferences.DEFAULTS,"out of range")
	game.adjust("reset",1)
	game.back()
	await game.launch(false)
	expect(game.flow.state==Session.State.PLAYING and not game.flow.enter(Session.State.LOADING),"play and reject second load")
	var p: Explorer = game.world.player
	var f: Dictionary = game.world.fixtures
	var deck: TouchDeck = game.ui.deck
	expect(p.cfg.walk==3.5 and p.cfg.run>p.cfg.walk and p.cfg.eye<p.cfg.height and p.eye.current and p.sight.target_position.length()>2.0,"player contract")
	expect(Intent.KEYS.values().count(KEY_E)==1 and InputMap.has_action("use"),"input map")
	p.turn(Vector2(0,200))
	expect(is_equal_approx(p.eye.rotation.x,-deg_to_rad(p.cfg.max_pitch)),"pitch clamp")
	p.eye.rotation.x = 0
	var stick: Vector2 = deck.centers.stick-Vector2(0,65)
	touch(1,stick,true)
	touch(2,Vector2(890,290),true)
	var drag := InputEventScreenDrag.new()
	drag.index = 2
	drag.relative = Vector2(32,-12)
	deck.route(drag)
	touch(3,deck.centers.sprint,true)
	expect(p.intent.view.x>0 and p.intent.stick.y < -0.8 and p.intent.down("sprint"),"simultaneous movement, aim, run")
	touch(2,Vector2.ZERO,false)
	expect(p.intent.stick.y<0 and deck.fingers.size()==2,"independent release")
	game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	expect(paused and game.ui.page=="paused" and p.intent.stick==Vector2.ZERO and deck.fingers.is_empty() and not p.intent.down("sprint"),"pause resets input")
	game.back()
	await ticks(6)
	expect(not paused and p.is_on_floor(),"resume")
	p.intent.press("crouch")
	await ticks(2)
	expect(p.crouched and is_equal_approx(p.capsule.shape.height,p.cfg.crouch_height),"crouch")
	var beam := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(1,.1,1)
	beam.add_child(shape)
	beam.position = p.position+Vector3.UP*1.35
	root.add_child(beam)
	await ticks(2)
	p.intent.reset()
	await ticks(3)
	expect(p.crouched,"cannot stand through ceiling")
	beam.queue_free()
	await ticks(4)
	p.intent.press("jump")
	p.intent.press("torch")
	await ticks(9)
	expect(not p.crouched and p.position.y>0.3 and p.beam.light_energy>0,"jump and lamp")
	await ticks(55)
	expect(p.is_on_floor() and p.target==null,"land and distance")
	Input.action_press("forward")
	await ticks(18)
	expect(is_equal_approx(p.velocity.z,-p.cfg.walk),"desktop walk")
	Input.action_release("forward")
	p.intent.stick = Vector2.UP
	p.intent.press("sprint")
	await ticks(28)
	expect(p.velocity.length()>4.5,"acceleration and sprint")
	for i in 380:
		if p.position.z<2.25:
			break
		await physics_frame
	p.intent.reset()
	await ticks(26)
	expect(not game.world.landing.visible and not game.world.furniture.visible,"no hidden rooms outside")
	expect(p.target==f.entry,"walk street and target entry at "+str(p.position))
	f.entry.locked = true
	f.entry.activate()
	expect(not f.entry.on,"locked door")
	f.entry.locked = false
	p.intent.press("use")
	await ticks(6)
	var swinging: Fixture = f.entry if f.entry.moving else f.flat
	swinging.activate()
	expect(swinging.on and swinging.moving and not game.slot.save(game.world),"mid-swing input and unsafe save")
	await ticks(42)
	expect(f.entry.on and not f.entry.moving and p.target==null,"open entry")
	f.entry.activate()
	await ticks(48)
	expect(not f.entry.on and p.target==f.entry,"closed door blocks ray")
	f.entry.activate()
	await ticks(48)
	p.intent.stick = Vector2.UP
	await ticks(110)
	p.intent.reset()
	await ticks(20)
	expect(game.world.landing.visible and not game.world.furniture.visible,"closed flat hides furniture")
	expect(p.position.y>0.79 and p.target==f.flat,"stairs and second door at "+str(p.position))
	p.intent.press("use")
	await ticks(6)
	swinging = f.entry if f.entry.moving else f.flat
	swinging.activate()
	expect(swinging.on and swinging.moving and not game.slot.save(game.world),"mid-swing input and unsafe save")
	await ticks(42)
	p.intent.stick = Vector2.UP
	await ticks(52)
	p.intent.reset()
	await ticks(16)
	expect(game.world.furniture.visible,"flat furniture visible after entering")
	expect(game.world.heard and p.position.z < -7,"enter flat and trigger radio once at "+str(p.position))
	var original_yaw := p.rotation.y
	var towards: Vector3 = f.switch.global_position - p.eye.global_position
	p.rotation.y = atan2(-towards.x,-towards.z)
	p.eye.rotation.x = asin(towards.normalized().y)
	await ticks(2)
	expect(p.target==f.switch,"light switch accessible")
	p.rotation.y = original_yaw
	p.eye.rotation.x = 0
	f.switch.activate()
	expect(not f.switch.effect.visible,"switch off")
	expect(game.audio.apartment and game.audio.inside,"apartment acoustics")
	f.receiver.activate()
	await ticks(3)
	expect(not game.world.echoed,"no radio drift before clues")
	expect(f.receiver.on and f.receiver.sound.playing,"radio on")
	f.receiver.activate()
	expect(not f.receiver.sound.playing,"radio off")
	p.eye.look_at(f.letter.global_position)
	await ticks(2)
	expect(p.target==null,"out of range")
	p.intent.stick = Vector2.UP
	await ticks(24)
	p.intent.reset()
	await ticks(16)
	p.eye.look_at(f.letter.global_position)
	await ticks(3)
	expect(p.target==f.letter,"ray pick letter")
	p.intent.press("use")
	await ticks(2)
	expect(game.ui.page=="letter" and paused,"reading blocks movement")
	game.back()
	expect(not paused,"close note")
	f.tape.activate()
	expect(game.ui.page=="tape","inspect tape")
	game.back()
	expect(game.world.letter_read and game.world.tape_seen,"both items recorded")
	await ticks(3)
	expect(not game.world.echoed,"no drift with receiver off")
	f.receiver.activate()
	await ticks(14)
	expect(game.world.echoed and f.receiver.sound.pitch_scale<1.0,"quiet signal after both clues")
	game.pause()
	game.command("save")
	game.command("save")
	expect(game.ui.message.text==game.ui.word("saved"),"replace slot")
	var data: Dictionary = game.slot.load_slot()
	expect(not data.is_empty(),"save")
	if not data.is_empty():
		var old := p.position
		await game.launch(true)
		await ticks(3)
		expect(old.distance_to(game.world.player.position)<0.12 and game.world.player.torch,"restore player")
		expect(game.world.heard and game.world.fixtures.entry.on and not game.world.fixtures.switch.on,"restore objects and event")
		expect(game.world.letter_read and game.world.tape_seen and game.world.fixtures.receiver.on,"restore clues and radio")
		await ticks(12)
		expect(game.world.echoed and game.world.fixtures.receiver.sound.pitch_scale==1.0,"do not replay after loading")
		var legacy := data.duplicate(true)
		legacy.version = "0.1.1"
		expect(Storage.valid(legacy),"accept 0.1.1 slot with progress")
		legacy.version = "0.1.0"
		legacy.erase("letter")
		legacy.erase("tape")
		legacy.erase("echoed")
		expect(Storage.valid(legacy),"accept 0.1.0 slot")
		game.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
		game.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
		expect(paused and FileAccess.file_exists(game.slot.file+".resume"),"suspend checkpoint")
		game.back()
		var returning: Explorer = game.world.player
		returning.rotation.y = PI
		returning.eye.rotation.x = 0
		returning.intent.stick = Vector2.UP
		await ticks(210)
		returning.intent.reset()
		expect(not game.audio.inside and not game.audio.apartment,"back to snow footsteps")
		expect(returning.position.z>1 and returning.position.y<0.1,"return downstairs to street")
		game.pause()
		game.command("menu")
		game.command("new")
		expect(game.ui.page=="confirm","new game confirmation")
		game.back()
		await game.launch(true,true)
		await ticks(5)
		expect(game.world.player.position.z < -7,"continue from suspended position")
		DirAccess.remove_absolute(game.slot.file+".resume")
		Storage.write_json(game.slot.file,legacy)
		game.pause()
		await game.launch(true)
		await ticks(4)
		expect(not game.world.echoed and not game.world.tape_seen and not game.world.letter_read,"migrate previous slot")
		game.world.fixtures.tape.activate()
		game.back()
		await ticks(4)
		expect(not game.world.echoed,"tape alone does not trigger")
		game.world.fixtures.letter.activate()
		expect(paused and not game.world.echoed,"defer event during reading")
		game.back()
		await ticks(12)
		expect(game.world.echoed,"receiver first and reverse clue order")
		await ticks(140)
		game.world.fixtures.letter.activate()
		game.back()
		await ticks(12)
		expect(game.world.fixtures.receiver.sound.pitch_scale==1.0,"reading twice does not trigger again")
		data.scene = "res://untrusted"
		expect(not Storage.valid(data),"unknown scene")
		data.scene = Session.DISTRICT
		data.format = []
		expect(not Storage.valid(data),"bad format type")
		data.format = 99
		Storage.write_json(game.slot.file,data)
		expect(game.slot.load_slot().is_empty(),"wrong version")
		data.format = 1
		data.z = -200
		expect(not Storage.valid(data),"bad position")
	var bad := FileAccess.open(game.slot.file,FileAccess.WRITE)
	bad.store_string("{bad")
	bad.close()
	expect(game.slot.load_slot().is_empty(),"corruption")
	game.pause()
	game.command("menu")
	expect(game.ui.page=="menu" and not paused and game.world.preview,"return to menu")
	DirAccess.remove_absolute(game.slot.file)
	DirAccess.remove_absolute(game.prefs.file)
	await create_timer(.32).timeout
	game.queue_free()
	await create_timer(.2).timeout
	print(checks," checks / ",failures," failures")
	if failures==0:
		print("GUDK_SMOKE_PASS")
	quit(1 if failures else 0)
