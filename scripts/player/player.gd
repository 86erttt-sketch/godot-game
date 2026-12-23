class_name Explorer
extends CharacterBody3D

signal step
signal switched
signal used(target: Object)
signal focused(target: Object)

@export var cfg: MotorConfig
@onready var capsule: CollisionShape3D = $Capsule
@onready var eye: Camera3D = $Eye
@onready var beam: SpotLight3D = $Eye/Beam
@onready var sight: RayCast3D = $Eye/Sight
var intent := Intent.new()
var torch := false
var crouched := false
var bob_enabled := true
var invert := false
var stride := 0.0
var standing := CapsuleShape3D.new()
var target: Object

func _ready() -> void:
	standing.radius = cfg.radius
	standing.height = cfg.height
	capsule.shape = standing.duplicate()
	capsule.position.y = cfg.height / 2
	eye.position.y = cfg.eye
	beam.spot_range = cfg.beam_range
	beam.spot_angle = cfg.beam_angle
	sight.target_position = Vector3.FORWARD * cfg.reach
	# Query explicitly after moving, once per physics tick.
	sight.enabled = false

func clear_at(feet: Vector3, shape: Shape3D, height: float) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.collision_mask = 1
	q.transform = Transform3D(Basis.IDENTITY, feet + Vector3.UP * (height / 2 + 0.03))
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()

func stance(low: bool) -> void:
	if low == crouched or (not low and not clear_at(position, standing, cfg.height)):
		return
	crouched = low
	var h := cfg.crouch_height if low else cfg.height
	capsule.shape.height = h
	capsule.position.y = h / 2

func turn(delta_view: Vector2) -> void:
	rotation.y = wrapf(rotation.y - delta_view.x, -PI, PI)
	var limit := deg_to_rad(cfg.max_pitch)
	eye.rotation.x = clampf(eye.rotation.x + delta_view.y * (1 if invert else -1), -limit, limit)

func _physics_process(dt: float) -> void:
	turn(intent.view)
	intent.view = Vector2.ZERO
	stance(intent.down("crouch"))
	var speed := cfg.sneak if crouched else (cfg.run if intent.down("sprint") else cfg.walk)
	var axis := intent.move()
	var wish := basis * Vector3(axis.x, 0, axis.y) * speed
	var horizontal := Vector3(velocity.x,0,velocity.z).move_toward(wish, cfg.accel * dt)
	velocity = horizontal + Vector3.UP * maxf(-28, velocity.y - cfg.gravity * dt)
	if intent.consume("jump") and is_on_floor() and not crouched:
		velocity.y = cfg.jump
	move_and_slide()
	var dist := Vector2(get_position_delta().x, get_position_delta().z).length()
	var moving := is_on_floor() and dist > dt * 0.15
	if moving:
		var old := floori(stride)
		stride += dist / (0.66 if crouched else 0.93)
		if floori(stride) > old:
			step.emit()
	var head := cfg.eye - (cfg.height - cfg.crouch_height if crouched else 0.0)
	if bob_enabled and moving:
		head += sin(stride * TAU) * cfg.bob
	eye.position.y = lerpf(eye.position.y, head, 1 - exp(-14 * dt))
	if intent.consume("torch"):
		torch = not torch
		switched.emit()
	beam.light_energy = move_toward(beam.light_energy, cfg.beam_energy if torch else 0.0, dt * 21)
	beam.visible = beam.light_energy > 0
	sight.force_raycast_update()
	var hit := sight.get_collider()
	if not (hit is Node and hit.has_method("activate")):
		hit = null
	if hit != target:
		target = hit
		focused.emit(target)
	if intent.consume("use") and target:
		used.emit(target)
