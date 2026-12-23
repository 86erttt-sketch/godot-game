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

func _ready() -> void:
	var kit := DistrictKit.new(self,player)
	Street.new(kit)
	Apartment.new(kit)
	kit.flush()
	fixtures = kit.fixtures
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

func start() -> void:
	preview = false
	player.set_physics_process(true)
	player.eye.make_current()
	player.reset_physics_interpolation()

func focus(obj: Fixture) -> void:
	prompt_changed.emit(obj.prompt() if obj else "")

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
	var p := player.position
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
	player.eye.fov = p.fov
	player.eye.far = [42,60,82][p.profile]
	player.beam.shadow_enabled = p.shadows == 2
	player.invert = p.invert
	player.bob_enabled = p.bob
