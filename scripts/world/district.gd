class_name District
extends Node3D

signal reading(id: String)
signal prompt_changed(key: String)
@onready var player: Explorer = $Player
@onready var weather: PolarNight = $Night
@onready var menu_cam: Camera3D = $Courtyard
var fixtures: Dictionary[String,Fixture]
var audio: Soundscape
var heard := false
var echoed := false
var letter_read := false
var tape_seen := false
var transmission: AudioStreamPlayer3D
var lights: Array[Node]
var preview := true
var last_prompt := ""
var surfaces := ExteriorPalette.new()
var exterior := Node3D.new()
var landing := Node3D.new()
var furniture := Node3D.new()

func _ready() -> void:
	add_child(exterior)
	add_child(landing)
	add_child(furniture)
	var kit := DistrictKit.new(exterior,player)
	Street.new(kit,surfaces)
	Apartment.new(kit,landing,furniture)
	kit.flush()
	fixtures = kit.fixtures
	update_visibility(menu_cam.position.z)
	for f: Fixture in fixtures.values():
		f.action.connect(did_use)
		f.reading.connect(reading.emit)
		f.sound = audio.spatial(f,{"door":"door","lamp":"switch","radio":"radio"}.get(f.kind,"click"))
	transmission = audio.spatial(fixtures.receiver,"signal","Voice")
	player.step.connect(audio.footstep)
	player.switched.connect(audio.cue.bind("torch"))
	player.used.connect(func(obj: Fixture) -> void: obj.activate())
	player.focused.connect(focus)
	lights = find_children("*","Light3D",true,false)
	player.set_physics_process(false)
	player.beam.hide()
	menu_cam.make_current()
	weather.follow(menu_cam.position)

func update_visibility(z: float) -> void:
	# Leave shared walls and the two moving door leaves visible from either side.
	var entry_open := fixtures.entry.on or fixtures.entry.moving
	var flat_open := fixtures.flat.on or fixtures.flat.moving
	surfaces.view_from_flat(z < -6.94)
	exterior.visible = z > -6.5 or (flat_open and entry_open)
	landing.visible = z < 0.1 or entry_open
	furniture.visible = z < -6.4 or (landing.visible and flat_open)

func start() -> void:
	preview = false
	update_visibility(player.position.z)
	player.set_physics_process(true)
	player.eye.make_current()
	player.reset_physics_interpolation()

func focus(obj: Fixture) -> void:
	var key := obj.prompt() if obj else ""
	if last_prompt != key:
		last_prompt = key
		prompt_changed.emit(key)

func did_use(f: Fixture) -> void:
	if f.id == "letter":
		letter_read = true
	if f.id == "tape":
		tape_seen = true
	if f.kind != "radio":
		f.sound.play()
	else:
		audio.cue("click")
	if f==player.target:
		focus(f)

func _physics_process(_dt: float) -> void:
	if preview:
		return
	if player.target is Fixture and player.target.kind=="door":
		focus(player.target)
	var p := player.position
	update_visibility(p.z)
	weather.follow(p)
	audio.enter(p.z < 0,p.z < -6.94)
	if not heard and p.z < -6.94:
		heard = true
		if not fixtures.receiver.on:
			transmission.play()
		print("[NBZ] 03:17 / ECHO")
	# Only while playing, after leaving the reading overlay. No flash or input lock.
	if not echoed and letter_read and tape_seen and fixtures.receiver.on and p.z < -6.94:
		echoed = true
		var radio := fixtures.receiver.sound
		var drift := create_tween().set_trans(Tween.TRANS_SINE)
		drift.tween_property(radio,"pitch_scale",0.76,0.64)
		drift.parallel().tween_property(radio,"volume_db",-23.0,0.82)
		drift.tween_interval(0.27)
		drift.tween_property(radio,"pitch_scale",1.0,0.53)
		drift.parallel().tween_property(radio,"volume_db",-9.0,0.86)

func apply(p: Dictionary) -> void:
	weather.apply(p)
	surfaces.apply(p.profile)
	player.eye.fov = p.fov
	player.eye.far = [42,60,82][p.profile]
	player.beam.shadow_enabled = p.shadows == 2
	player.invert = p.invert
	player.bob_enabled = p.bob
