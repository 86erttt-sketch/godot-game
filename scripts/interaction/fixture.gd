class_name Fixture
extends AnimatableBody3D

signal action(item: Fixture)
signal reading(id: String)
var id: String
var kind: String
var on := false
var locked := false
var moving := false
var player: Explorer
var panel_width := 1.1
var effect: Node3D
var sound: AudioStreamPlayer3D

func setup(key: String, type: String, body: Explorer) -> void:
	id = key
	name = key
	kind = type
	player = body
	collision_layer = 1 if type == "door" else 4
	collision_mask = 0
	sync_to_physics = false
	set_physics_process(false)

func prompt() -> String:
	match kind:
		"door":
			if locked:
				return "locked"
			return "close" if on else "open"
		"note": return "read"
		"inspect": return "inspect"
	return kind + ("_off" if on else "_on")

func activate() -> void:
	if moving:
		return
	if kind == "door" and not locked:
		if blocked():
			return
		on = not on
		moving = true
		set_physics_process(true)
	elif kind in ["inspect","note"]:
		reading.emit(id)
	elif not locked:
		restore(not on)
	action.emit(self)

func blocked() -> bool:
	# Keep the entire swept sector clear, including the player's radius.
	var p := player.position - position
	return p.x > -0.38 and p.z < 0.34 and Vector2(p.x,p.z).length() < panel_width + 0.38

func _physics_process(dt: float) -> void:
	if blocked():
		return
	var angle := PI/2 if on else 0.0
	rotation.y = move_toward(rotation.y,angle,dt*2.35)
	if is_equal_approx(rotation.y,angle):
		moving = false
		set_physics_process(false)

func restore(value: bool) -> void:
	on = value
	match kind:
		"door": rotation.y = PI/2 if on else 0.0
		"lamp": effect.visible = on
		"radio":
			effect.visible = on
			if on:
				sound.play()
			else:
				sound.stop()
