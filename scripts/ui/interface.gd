class_name Interface
extends Control

signal command(key: String)
signal adjusted(key: String, direction: int)
const IVORY := Color("efe7d6")
const MUTED := Color("aebac4")
const FONT := preload("res://assets/fonts/Oswald.ttf")
var prefs: Preferences
var deck := TouchDeck.new()
var safe := Control.new()
var overlay := Control.new()
var shade := TextureRect.new()
var prompt: Label
var stats: Label
var message: Label
var page := ""
var tab := "graphics"
var diagnostic := false
var elapsed := 0.0
var prompt_key := ""

func full(node: Control, parent: Control) -> void:
	parent.add_child(node)
	node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	full(shade,self)
	full(safe,self)
	safe.mouse_filter = MOUSE_FILTER_IGNORE
	full(deck,safe)
	prompt = label("",25,safe)
	prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	prompt.offset_top = 54
	stats = label("",19,safe)
	stats.position = Vector2(26,16)
	full(overlay,safe)
	resized.connect(insets)
	insets()

func insets() -> void:
	if not OS.has_feature("mobile"):
		return
	var rect := Rect2(DisplayServer.get_display_safe_area())
	if rect.has_area():
		var scale_factor := size / Vector2(DisplayServer.screen_get_size())
		# Keep the crosshair centred even with an asymmetric cutout.
		var padding := (rect.position*scale_factor).max(size - rect.end*scale_factor)
		safe.position = padding
		safe.size = size - padding*2
		deck.layout()

func word(key: String) -> String:
	return Words.TEXT[key][prefs.values.locale] if Words.TEXT.has(key) else key

func label(text: String, px: int, parent: Node, color := IVORY) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font",FONT)
	l.add_theme_font_size_override("font_size",px)
	l.add_theme_color_override("font_color",color)
	l.add_theme_color_override("font_shadow_color",Color(0,0,0,0.64))
	l.add_theme_constant_override("shadow_offset_y",2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

func button(text: String, parent: Node, cb: Callable, width: float, px := 28, selected := false) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(width,51)
	btn.add_theme_font_override("font",FONT)
	btn.add_theme_font_size_override("font_size",px)
	for mode in ["normal","hover","pressed","disabled","focus"]:
		var panel := StyleBoxFlat.new()
		panel.bg_color = Color(0.69,0.77,0.82,0.18) if mode in ["hover","pressed"] else Color.TRANSPARENT
		if mode=="focus":
			panel.border_width_left = 2
			panel.border_color = IVORY
		if selected and mode=="normal":
			panel.bg_color = IVORY
		panel.content_margin_left = 12
		panel.content_margin_right = 12
		btn.add_theme_stylebox_override(mode,panel)
	btn.add_theme_color_override("font_color",Color("171d23") if selected else IVORY)
	btn.add_theme_color_override("font_disabled_color",Color("777f88"))
	btn.add_theme_color_override("font_hover_color",Color.WHITE)
	btn.pressed.connect(cb)
	parent.add_child(btn)
	return btn

func stack(parent: Node, gap := 2) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation",gap)
	parent.add_child(box)
	return box

func display(id: String, available := false, feedback := "") -> void:
	page = id
	for node in overlay.get_children():
		overlay.remove_child(node)
		node.queue_free()
	var playing := id==""
	deck.enabled = playing
	deck.visible = playing
	prompt.visible = playing
	overlay.visible = not playing
	shade.visible = not playing
	stats.visible = playing
	if playing:
		return
	var texture := GradientTexture2D.new()
	texture.gradient = Gradient.new()
	texture.gradient.colors = PackedColorArray([Color("080e16ee"),Color("08142614") if id=="menu" else Color("0d1724bc")])
	shade.texture = texture
	var center := CenterContainer.new()
	full(center,overlay)
	if id in ["menu","paused"]:
		center.anchor_right = 0.41
		var col := stack(center)
		if id=="menu":
			var title := label("NOWHERE:",78,col)
			title.add_theme_constant_override("line_spacing",0)
			label("B E L O W   Z E R O",39,col)
			col.add_child(Control.new())
			col.get_child(-1).custom_minimum_size.y = 42
		else:
			label(word("paused"),57,col)
			col.add_child(HSeparator.new())
		var items := ["new","continue","settings","credits"] if id=="menu" else ["resume","settings","save","load","menu"]
		if id=="menu" and not OS.has_feature("mobile"):
			items.append("exit")
		for key: String in items:
			var btn := button(word(key),col,command.emit.bind(key),320,30)
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.disabled = key in ["continue","load"] and not available
		message = label(word(feedback),20,col,MUTED)
		message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		message.custom_minimum_size = Vector2(316,62)
		if id=="menu":
			var version := label("v"+Session.VERSION,18,overlay,MUTED)
			version.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT,Control.PRESET_MODE_MINSIZE,28)
	elif id=="confirm":
		var col := stack(center,14)
		label(word("confirm"),26,col)
		button(word("back"),col,command.emit.bind("back"),300)
		button(word("new"),col,command.emit.bind("restart"),300)
	elif id=="loading":
		label(word("loading"),36,center)
	elif id=="settings":
		options(center,feedback)
	else:
		var col := stack(center,18)
		label(word(id),40,col)
		col.add_child(HSeparator.new())
		var scroll := ScrollContainer.new()
		scroll.custom_minimum_size = Vector2(740,354)
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		col.add_child(scroll)
		var body := label(word(id+"_body"),26,scroll)
		body.size_flags_horizontal = SIZE_EXPAND_FILL
		body.add_theme_constant_override("line_spacing",5)
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button(word("back"),col,command.emit.bind("back"),280).custom_minimum_size.y = 64
	overlay.modulate.a = 0.48
	create_tween().tween_property(overlay,"modulate:a",1.0,0.14)

func options(center: Control, feedback: String) -> void:
	var col := stack(center,2)
	label(word("settings").to_upper(),42,col)
	var tabs := HBoxContainer.new()
	col.add_child(tabs)
	for key: String in Preferences.CATEGORIES:
		button(word(key),tabs,select_tab.bind(key),215,24,key==tab)
	col.add_child(HSeparator.new())
	for key: String in Preferences.CATEGORIES[tab]:
		var row := HBoxContainer.new()
		col.add_child(row)
		var heading := label(word(key),25,row)
		heading.size_flags_horizontal = SIZE_EXPAND_FILL
		heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		button("‹",row,adjusted.emit.bind(key,-1),75,29)
		var value: Variant = prefs.values[key]
		var output: String
		if value is bool:
			output = word("on" if value else "off")
		elif key in Preferences.CHOICES:
			output = word(str(Preferences.CHOICES[key][value]))
		else:
			output = str(value)+("°" if key=="fov" else "%")
		var v := label(output,24,row)
		v.custom_minimum_size.x = 218
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		button("›",row,adjusted.emit.bind(key,1),75,29)
	col.add_child(HSeparator.new())
	var footer := HBoxContainer.new()
	col.add_child(footer)
	button(word("back"),footer,command.emit.bind("back"),212,24)
	button(word("reset"),footer,adjusted.emit.bind("reset",1),212,24)
	if feedback:
		label(word(feedback),18,footer)

func select_tab(key: String) -> void:
	tab = key
	display("settings")

func context(key: String) -> void:
	prompt_key = key
	deck.can_use = not key.is_empty()
	deck.queue_redraw()
	prompt.text = ("" if deck.show_pad or key=="" else "[ E ]   ")+word(key)

func apply() -> void:
	deck.radius = prefs.values.size * 0.42
	deck.modulate.a = prefs.values.opacity * 0.01
	deck.sensitivity = prefs.values.touch * 0.01
	deck.layout()
	context(prompt_key)

func monitor(dt: float, world: District) -> void:
	elapsed += dt
	if elapsed < 0.35:
		return
	elapsed = 0
	stats.text = ""
	if prefs.values.fps or diagnostic:
		stats.text = "%d FPS" % Engine.get_frames_per_second()
	if (diagnostic or (prefs.values.fps and OS.has_feature("mobile"))) and OS.is_debug_build():
		var count := 0
		for light: Light3D in world.lights:
			if light.is_visible_in_tree():
				count += 1
		stats.text += "    %.1f ms    %d draws    %d objects    %d lights    %.1f MiB static\n%s    /    %s" % [
			dt*1000,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),count,
			OS.get_static_memory_usage()/1048576.0,Preferences.CHOICES.profile[prefs.values.profile],Session.DISTRICT]
