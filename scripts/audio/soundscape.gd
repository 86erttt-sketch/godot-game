class_name Soundscape
extends Node

const BUSES := ["Master","Ambience","SFX","UI","Music","Voice"]
var clips := {}
var wind: AudioStreamPlayer
var room: AudioStreamPlayer
var fx: AudioStreamPlayer
var ui: AudioStreamPlayer
var inside := false

func _ready() -> void:
	for bus: String in BUSES:
		if AudioServer.get_bus_index(bus)<0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count-1,bus)
	for id: String in ["wind","room","drone","snow","floor","radio","signal","switch","torch","click","door"]:
		var clip: AudioStreamWAV = load("res://assets/audio/"+id+".wav")
		if id in ["wind","room","drone","radio"]:
			clip.loop_mode = AudioStreamWAV.LOOP_FORWARD
			clip.loop_end = clip.get_length() * clip.mix_rate
		clips[id] = clip
	wind = channel("Ambience",-14,"wind")
	room = channel("Ambience",-46,"room")
	channel("Music",-31,"drone")
	fx = channel("SFX",-10)
	ui = channel("UI",-16)
	ui.process_mode = Node.PROCESS_MODE_ALWAYS

func channel(bus: String, db: float, clip := "") -> AudioStreamPlayer:
	var out := AudioStreamPlayer.new()
	out.bus = bus
	out.volume_db = db
	add_child(out)
	if clip:
		out.stream = clips[clip]
		out.play()
	return out

func spatial(owner: Node3D, id: String, bus := "SFX") -> AudioStreamPlayer3D:
	var out := AudioStreamPlayer3D.new()
	out.stream = clips[id]
	out.max_distance = 13
	out.unit_size = 2.7
	out.volume_db = -9
	out.bus = bus
	owner.add_child(out)
	return out

func enter(value: bool) -> void:
	if value == inside:
		return
	inside = value
	var mix := create_tween().set_parallel()
	mix.tween_property(wind,"volume_db",-38 if inside else -14,0.65)
	mix.tween_property(room,"volume_db",-18 if inside else -46,0.65)

func cue(id: String) -> void:
	var out := ui if id=="click" else fx
	out.stream = clips[id]
	out.pitch_scale = randf_range(0.9,1.1)
	out.play()

func footstep() -> void:
	fx.volume_db = randf_range(-13,-9)
	cue("floor" if inside else "snow")
