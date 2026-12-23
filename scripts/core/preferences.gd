class_name Preferences
extends RefCounted

const CATEGORIES := {
	"graphics":["profile","scale","brightness","shadows","snow","aa","limit","fps"],
	"controls":["touch","mouse","invert","fov","bob","size","opacity"],
	"audio":["Master","Ambience","SFX","UI","Music","Voice"],
	"language":["locale"]}
const CHOICES := {
	"profile":["low","medium","high"],"shadows":["off","sun","beam"],
	"snow":["off","low","medium","high"],"limit":[30,45,60,90,120],
	"locale":["Русский","English"]}
const RANGES := {"brightness":[75,125,5],"scale":[55,100,5],"touch":[20,250,10],"mouse":[20,250,10],
	"fov":[60,95,5],"size":[75,120,5],"opacity":[25,100,5]}
const DEFAULTS := {"brightness":100,"profile":1,"scale":85,"shadows":1,"snow":2,"aa":false,
	"limit":2,"fps":false,"touch":100,"mouse":100,"invert":false,"fov":75,
	"bob":true,"size":100,"opacity":75,"Master":85,"Ambience":85,"SFX":85,
	"Music":60,"UI":80,"Voice":90,"locale":0}
var values := DEFAULTS.duplicate()
var file := "user://preferences.json"

func bounds(key: String) -> Array:
	if key in CHOICES:
		return [0,CHOICES[key].size()-1,1]
	return RANGES.get(key,[0,100,5])

func read() -> void:
	values = DEFAULTS.duplicate()
	var raw := Storage.read_json(file)
	for key: String in values:
		var v: Variant = raw.get(key)
		if values[key] is bool:
			if v is bool:
				values[key] = v
		elif v is float and is_finite(v):
			var b := bounds(key)
			if v>=b[0] and v<=b[1] and v==floor(v):
				values[key] = int(v)

func cycle(key: String, direction: int) -> void:
	if key == "reset":
		values = DEFAULTS.duplicate()
	elif values[key] is bool:
		values[key] = not values[key]
	else:
		var b := bounds(key)
		var v: int = values[key]+direction*b[2]
		values[key] = b[0] if v>b[1] else (b[1] if v<b[0] else v)
	if key=="profile":
		var idx: int = values.profile
		values.scale = [65,85,100][idx]
		values.limit = 0 if idx == 0 else 2
		values.shadows = idx
		values.snow = [0,2,3][idx]
		values.aa = idx==2

func apply(viewport: Viewport) -> void:
	Engine.max_fps = CHOICES.limit[values.limit]
	viewport.scaling_3d_scale = values.scale/100.0
	viewport.msaa_3d = Viewport.MSAA_2X if values.aa else Viewport.MSAA_DISABLED
	for bus: String in Soundscape.BUSES:
		var idx := AudioServer.get_bus_index(bus)
		AudioServer.set_bus_mute(idx,values[bus]==0)
		AudioServer.set_bus_volume_db(idx,linear_to_db(maxf(0.001,values[bus]/100.0)))
