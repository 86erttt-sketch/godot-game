class_name Storage
extends RefCounted

const OBJECTS := ["entry","flat","switch","receiver"]
var file := "user://silence.json"

static func read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var src := FileAccess.open(path,FileAccess.READ)
	if not src or src.get_length() > 32768:
		return {}
	var json := JSON.new()
	if json.parse(src.get_as_text()) != OK:
		return {}
	var data: Variant = json.data
	return data if data is Dictionary else {}

static func write_json(path: String, data: Dictionary) -> bool:
	var tmp := path+".new"
	var dest := FileAccess.open(tmp,FileAccess.WRITE)
	if not dest:
		return false
	dest.store_string(JSON.stringify(data))
	dest.flush()
	var ok := dest.get_error() == OK
	dest.close()
	if not ok or FileAccess.get_file_as_string(tmp) != JSON.stringify(data):
		return false
	return DirAccess.rename_absolute(tmp,path) == OK

static func valid(data: Dictionary) -> bool:
	if not (data.get("format") is float or data.get("format") is int) or not data.get("scene") is String or not data.get("version") is String:
		return false
	if data.get("format") != 1 or data.version not in ["0.1.0","0.1.1","0.1.2","0.1.3",Session.VERSION] or data.get("scene") != Session.DISTRICT:
		return false
	if data.version != "0.1.0":
		for flag in ["letter","tape","echoed"]:
			if not data.get(flag) is bool:
				return false
	for key in ["torch","heard","crouched"]:
		if not data.get(key) is bool:
			return false
	if not data.get("objects") is Dictionary:
		return false
	for key in OBJECTS:
		if not data.objects.get(key) is bool:
			return false
	for key in ["x","y","z","yaw","pitch"]:
		if not (data.get(key) is float or data.get(key) is int) or not is_finite(data[key]):
			return false
	if absf(data.yaw)>PI+0.001 or absf(data.pitch)>1.51:
		return false
	var x := absf(data.x)
	var z: float = data.z
	if z < -12.72 or z > 39.65 or x > 17.7 or data.y < -0.05 or data.y > 3.35:
		return false
	if z < 0 and x > 2.31:
		return false
	if z < -4 and data.y < 0.79:
		return false
	return true

func load_slot() -> Dictionary:
	var data := read_json(file)
	return data if valid(data) else {}

func resume_slot() -> Dictionary:
	var checkpoint := read_json(file+".resume")
	return checkpoint if valid(checkpoint) else load_slot()

func save(world: District, checkpoint := false) -> bool:
	var p := world.player
	var data := {"format":1,"version":Session.VERSION,"scene":Session.DISTRICT,
		"x":p.position.x,"y":p.position.y,"z":p.position.z,"yaw":p.rotation.y,
		"pitch":p.eye.rotation.x,"torch":p.torch,"heard":world.heard,
		"letter":world.letter_read,"tape":world.tape_seen,"echoed":world.echoed,
		"crouched":p.crouched,"objects":{}}
	for key in OBJECTS:
		var obj := world.fixtures[key]
		if obj.moving:
			return false
		data.objects[key] = obj.on
	if not valid(data):
		return false
	if checkpoint:
		return p.is_on_floor() and write_json(file+".resume",data)
	if not write_json(file,data):
		return false
	if FileAccess.file_exists(file+".resume"):
		DirAccess.remove_absolute(file+".resume")
	return true

func restore(world: District, data: Dictionary) -> void:
	var p := world.player
	for key in OBJECTS:
		world.fixtures[key].restore(data.objects[key])
	world.heard = data.heard
	world.echoed = data.get("echoed",false)
	world.letter_read = data.get("letter",false)
	world.tape_seen = data.get("tape",false)
	p.position = Vector3(data.x,data.y,data.z)
	p.rotation.y = data.yaw
	p.eye.rotation.x = data.pitch
	p.torch = data.torch
	p.stance(data.crouched)
	p.eye.position.y = p.cfg.eye - (p.cfg.height-p.cfg.crouch_height if p.crouched else 0.0)
