class_name Intent
extends RefCounted

const KEYS := {"left":KEY_A, "right":KEY_D, "forward":KEY_W, "back":KEY_S,
	"sprint":KEY_SHIFT, "crouch":KEY_CTRL, "jump":KEY_SPACE, "use":KEY_E,
	"torch":KEY_F, "pause":KEY_ESCAPE, "debug":KEY_F3}

var stick := Vector2.ZERO
var view := Vector2.ZERO
var held := {}
var taps := {}

func _init() -> void:
	for action: String in KEYS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		var event := InputEventKey.new()
		event.physical_keycode = KEYS[action]
		InputMap.action_add_event(action, event)

func reset() -> void:
	stick = Vector2.ZERO
	view = Vector2.ZERO
	held.clear()
	taps.clear()

func move() -> Vector2:
	return (stick + Input.get_vector("left","right","forward","back")).limit_length()

func press(action: String) -> void:
	taps[action] = true
	held[action] = true

func down(action: String) -> bool:
	return held.has(action) or Input.is_action_pressed(action)

func consume(action: String) -> bool:
	return taps.erase(action) or Input.is_action_just_pressed(action)
