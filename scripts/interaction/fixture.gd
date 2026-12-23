class_name Fixture
extends AnimatableBody3D

signal action(item: Fixture)
signal reading(id: String)
var id: String
var kind: String
var on := false
var locked := false
var moving := false
var waiting := 0.0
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
			if blocked():
				return "stand_clear"
			return "close" if on else "open"
		"note": return "read"
		"inspect": return "inspect"
	return kind + ("_off" if on else "_on")

func activate() -> void:
	if moving or waiting>0:
		return
	if kind == "door" and not locked:
		if blocked():
			# Allow one step back without a second tap. Don't commit a false open state.
			waiting = 2.5
			set_physics_process(true)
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
	# Closest point in the remaining swept sector, not the entire hinge circle.
	var delta := player.position-position
	var point := Vector2(delta.x,-delta.z)
	var opening := on if moving else not on
	var goal := PI/2 if opening else 0.0
	var angle := clampf(point.angle(),minf(rotation.y,goal),maxf(rotation.y,goal))
	var axis := Vector2.from_angle(angle)
	var nearest := axis*clampf(point.dot(axis),0,panel_width)
	return point.distance_to(nearest) < player.cfg.radius+0.044

func _physics_process(dt: float) -> void:
	if waiting>0:
		waiting = maxf(0,waiting-dt)
		if waiting==0 or locked or player.target!=self:
			waiting = 0
			set_physics_process(false)
		elif not blocked():
			waiting = 0
			activate()
		return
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
		"door":
			waiting = 0
			moving = false
			set_physics_process(false)
			rotation.y = PI/2 if on else 0.0
		"lamp": effect.visible = on
		"radio":
			effect.visible = on
			if on:
				sound.play()
			else:
				sound.stop()
