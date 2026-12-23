class_name TouchDeck
extends Control

signal pause_requested
var intent: Intent
var fingers := {}
var centers := {}
var radius := 42.0
var sensitivity := 1.0
var enabled := false
var show_pad := false

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	resized.connect(layout)

func layout() -> void:
	var r := radius
	var base := size - Vector2(1.65, 1.65) * r
	centers = {
		"stick": Vector2(3.35*r, size.y-3.35*r),
		"pause": Vector2(base.x, 1.45*r),
		"torch": base - Vector2(0,5.25*r),
		"use": base - Vector2(0,2.7*r),
		"sprint": base, "jump": base - Vector2(2.55*r,0),
		"crouch": base - Vector2(5.1*r,0)}
	queue_redraw()

func reset() -> void:
	fingers.clear()
	intent.reset()
	queue_redraw()

func region(pos: Vector2) -> String:
	for key: String in centers:
		if pos.distance_to(centers[key]) <= radius * (2.35 if key == "stick" else 1.21):
			return key
	return "look" if pos.x > size.x * 0.39 else ""

func route(event: InputEvent) -> void:
	if not enabled:
		return
	if event is InputEventScreenTouch:
		var id: int = event.index
		if not event.pressed or event.canceled:
			var key: String = fingers.get(id,"")
			fingers.erase(id)
			if key == "stick":
				intent.stick = Vector2.ZERO
			intent.held.erase(key)
		else:
			var pos: Vector2 = event.position - global_position
			var key := region(pos)
			if key == "pause":
				pause_requested.emit()
				return
			if key.is_empty() or key in fingers.values():
				return
			fingers[id] = key
			if key == "stick":
				intent.stick = ((pos - centers.stick) / (radius * 1.55)).limit_length()
			elif key != "look":
				intent.press(key)
		queue_redraw()
	elif event is InputEventScreenDrag:
		match fingers.get(event.index,""):
			"stick":
				intent.stick = ((event.position - global_position - centers.stick) / (radius*1.55)).limit_length()
				queue_redraw()
			"look":
				intent.view += event.relative * 0.004 * sensitivity

func _draw() -> void:
	draw_circle(size / 2, 4, Color(0,0,0,0.5))
	draw_circle(size / 2, 2.6, Color("fff7df"))
	if not show_pad:
		return
	for key: String in centers:
		var p: Vector2 = centers[key]
		var r := radius * (2.15 if key == "stick" else 1.0)
		draw_circle(p,r,Color(0.06,0.07,0.08,0.75) if not key in fingers.values() else Color(0.6,0.65,0.7,0.55))
		draw_arc(p,r,0,TAU,64,Color.WHITE,1.6,true)
		draw_set_transform(p,0,Vector2.ONE * radius / 40.0)
		match key:
			"stick":
				draw_circle(intent.stick*58,33,Color(1,1,1,0.6))
				for i in 4:
					draw_set_transform(p,i*PI/2,Vector2.ONE * radius / 40)
					line([-6,-70,0,-76,6,-70])
			"pause":
				for x in [-7,7]:
					line([x,-14,x,14],6)
			"jump":
				line([-16,7,0,-9,16,7],6)
			"use":
				for i in 4:
					line([-10+i*7,6,-10+i*7,-17+abs(i-1)*3],5)
				draw_circle(Vector2(0,7),13,Color.WHITE)
				line([-18,-1,-10,11,0,18],6)
			"torch":
				line([-13,15,7,-5],10)
				line([-1,-11,11,1],7)
				line([3,-16,16,-3],3)
			"sprint","crouch":
				var run := key == "sprint"
				draw_circle(Vector2(9,-16 if run else -10),6,Color.WHITE)
				if run:
					line([-18,13,-8,14,3,-7,14,1,20,-6])
					line([-16,-3,-9,-10,4,-7,-4,4,9,10,7,21])
				else:
					line([-12,17,-4,17,-10,6,9,8,2,20])
					line([-9,7,0,-3,7,3,18,3])
		draw_set_transform(Vector2.ZERO)

func line(points: Array, width := 5.0) -> void:
	var path := PackedVector2Array()
	for i in range(0,points.size(),2):
		path.append(Vector2(points[i],points[i+1]))
	draw_polyline(path,Color.WHITE,width,true)
