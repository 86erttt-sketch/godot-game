extends SceneTree

var game: Node
var failed := 0
var checks := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		push_error(label)

func ticks(count: int) -> void:
	for i in count:
		await physics_frame

func pose(feet: Vector3, target: Vector3) -> void:
	var player: Explorer = game.world.player
	player.intent.reset()
	player.velocity = Vector3.ZERO
	player.position = feet
	var dir := (target-feet-Vector3.UP*player.cfg.eye).normalized()
	player.rotation.y = atan2(-dir.x,-dir.z)
	player.eye.rotation.x = asin(dir.y)
	await ticks(5)

func placement(world: District) -> void:
	var space := world.get_world_3d().direct_space_state
	var inventory := {}
	var collision_count := 0
	for prop in world.furniture.get_children():
		if not prop is InteriorProp:
			continue
		var id: String = prop.asset_id
		check(not inventory.has(id),id+" duplicate")
		inventory[id] = true
		var bounds := AABB()
		var tris := 0
		for part: MeshInstance3D in prop.find_children("*","MeshInstance3D",true,false):
			var box := part.global_transform*part.get_aabb()
			bounds = bounds.merge(box) if tris else box
			for i in part.mesh.get_surface_count():
				tris += part.mesh.surface_get_arrays(i)[Mesh.ARRAY_INDEX].size()/3
				var mat := part.get_active_material(i) as StandardMaterial3D
				if mat.resource_name.to_lower().ends_with("_glass"):
					check(mat.albedo_color.a<.2 and not mat.refraction_enabled,id+" dial")
				else:
					check(mat.ao_texture==mat.roughness_texture and mat.ao_enabled,id+" ARM")
		print(id," ",bounds," triangles=",tris)
		check(bounds.has_volume() and bounds.position.y>.831 and bounds.end.y<3.61,id+" height")
		check(bounds.end.z< -6.60 and bounds.position.z> -12.9 and absf(bounds.get_center().x)+bounds.size.x*.5<2.61,id+" inside walls")
		if id=="wooden_table_02":
			check(absf(bounds.size.x-2.16)<.002 and absf(bounds.end.y-1.645)<.002,"desk size")
			for key in ["letter","receiver","tape"]:
				var item: Fixture = world.fixtures[key]
				var child := item.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
				var bottom := (child.global_transform*child.get_aabb()).position.y
				check(absf(bottom-bounds.end.y)<.006,key+" tabletop contact")
		for shape: CollisionShape3D in prop.find_children("*","CollisionShape3D",true,false):
			var query := PhysicsPointQueryParameters3D.new()
			query.collision_mask = 1
			query.position = shape.global_position
			var found := false
			for hit in space.intersect_point(query):
				if hit.collider==shape.get_parent():
					found = true
			check(found and shape.global_basis.is_conformal(),id+" solid")
			collision_count += int(found)
	check(inventory.size()==9 and collision_count==9,"nine models and nine simple shapes")
	var p := world.player
	for z in [-7.4,-8.31,-9.7,-10.8,-11.6,-12.04]:
		check(p.clear_at(Vector3(-.82,.845,z),p.capsule.shape,p.cfg.height),"left passage "+str(z))
	for x in [-.8,0,.55,1.16,1.93]:
		check(p.clear_at(Vector3(x,.845,-12.0),p.capsule.shape,p.cfg.height),"window clearance "+str(x))

func doors(world: District) -> void:
	var p := world.player
	var f := world.fixtures
	await pose(Vector3(0,.85,-5.05),Vector3(0,2.44,-6.5))
	check(p.target==f.flat and not world.furniture.visible,"door stops sight")
	for i in 20:
		for opened in [true,false]:
			f.flat.activate()
			await ticks(3)
			f.flat.activate()
			await ticks(42)
			check(f.flat.on==opened and not f.flat.moving and world.furniture.visible==opened,"flat cycle "+str(i))
	for side in [-.28,.28]:
		await pose(Vector3(side,.85,-6.12),Vector3(side,2.41,-6.5))
		check(p.target==f.flat and not f.flat.blocked(),"side approach")
	await pose(Vector3(0,.85,-6.88),Vector3(0,2.44,-6.5))
	p.intent.press("use")
	await ticks(4)
	check(f.flat.waiting>0 and game.ui.prompt_key=="stand_clear","inside arc")
	p.rotation.y = 0
	await ticks(4)
	check(f.flat.waiting==0 and not f.flat.on,"cancel on turn")
	p.rotation.y = PI
	await ticks(4)
	p.intent.press("use")
	await ticks(3)
	p.intent.stick = Vector2.DOWN
	await ticks(24)
	p.intent.reset()
	await ticks(48)
	check(f.flat.on and not f.flat.moving,"step back")
	f.entry.restore(true)
	await ticks(3)
	check(world.exterior.visible and world.landing.visible and world.furniture.visible,"all zones open")
	for i in 20:
		for z in [1.7,-1.25,-5.25,-8.2]:
			p.position = Vector3(0,.85 if z< -4 else .01,z)
			await ticks(2)
			check(world.furniture.visible and world.landing.visible,"crossing")
	f.flat.restore(false)
	f.entry.restore(false)
	await ticks(4)
	check(not world.exterior.visible and world.furniture.visible,"flat isolation")

func story(world: District) -> void:
	var p := world.player
	var f := world.fixtures
	var lamp := world.furniture.get_node("desk_lamp_arm_01") as InteriorProp
	await pose(Vector3(.76,.85,-7.73),f.switch.position)
	var lights := world.find_children("*","Light3D",true,false).size()
	for i in 60:
		check(p.target==f.switch,"switch reach")
		p.intent.press("use")
		await ticks(3)
		check(f.switch.on==(i%2==1) and f.switch.effect.visible==f.switch.on and lamp.bulb.emission_enabled==f.switch.on,"lamp state")
	check(world.find_children("*","Light3D",true,false).size()==lights and lights==12,"no added light")
	for fov in [60,75,95]:
		p.eye.fov = fov
		await pose(Vector3(1.64,.85,-8.32),Vector3(2.3,2.3,-8.32))
		check(p.eye.get_node("FlashlightView").distance_factor<1,"cabinet clearance")
	p.eye.fov = 75
	for key in ["receiver","letter","tape","receiver"]:
		var item: Fixture = f[key]
		await pose(Vector3(item.position.x,.845,-9.78),item.position)
		check(p.target==item,key+" reachable by Sight")
		for locale in 2:
			game.prefs.values.locale = locale
			game.ui.context(item.prompt())
			check(game.ui.prompt.text.contains(Words.TEXT[item.prompt()][locale]),key+" locale")
		p.intent.press("use")
		await ticks(3)
		if key!="receiver":
			check(paused and game.ui.page==key,"reading "+key)
			game.back()
			await ticks(3)
	check(world.heard and world.letter_read and world.tape_seen and world.echoed and not f.receiver.on,"sequence")
	await pose(Vector3(.25,.85,-7.4),f.letter.position)
	check(p.target!=f.letter,"distance limit")

func counts() -> Array:
	return [game.world.find_children("*","Node",true,false).size(),
		game.world.find_children("*","Light3D",true,false).size(),
		game.world.find_children("*","AudioStreamPlayer3D",true,false).size(),
		game.world.find_children("*","SpotLight3D",true,false).size()]

func saves() -> void:
	var slot: Storage = game.slot
	check(slot.save(game.world),"save current")
	var raw := slot.load_slot()
	check(raw.get("version")==Session.VERSION and raw.get("format")==1,"schema")
	var start := counts()
	var memory := OS.get_static_memory_usage()
	var resources := Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)
	for i in 20:
		var data := raw.duplicate(true)
		data.version = ["0.1.0","0.1.1","0.1.2","0.1.3"][i%4]
		data.torch = i%2==0
		data.crouched = i%3==0
		data.objects.flat = i%3!=1
		data.objects.entry = i%2==1
		data.objects.switch = i%3!=0
		data.x = [.02,-.82,.55,1.02][i%4]
		data.z = [-7.56,-10.4,-9.6,-11.98][i%4]
		if data.version=="0.1.0":
			for key in ["tape","letter","echoed"]:
				data.erase(key)
		check(Storage.write_json(slot.file,data),"write migration case")
		game.pause()
		await game.launch(true)
		# Loading restores pose first. Thereafter crouching follows the held input.
		check(game.world.player.crouched==data.crouched,"restored stance")
		if data.crouched:
			game.world.player.intent.press("crouch")
		await ticks(5)
		var w: District = game.world
		var p := w.player
		check(p.position.distance_to(Vector3(data.x,data.y,data.z))<.12,"legacy pose "+str(i))
		check(w.echoed==data.get("echoed",false) and w.tape_seen==w.echoed and w.letter_read==w.echoed,"saved clues")
		check(p.torch==data.torch and p.crouched==data.crouched and w.fixtures.switch.on==data.objects.switch,"saved pose flags")
		check(w.fixtures.flat.on==data.objects.flat and w.fixtures.entry.on==data.objects.entry,"saved doors")
		p.intent.reset()
		await ticks(3)
		check(not p.crouched,"stand when released")
		check(counts()==start,"recreated district counts")
	print("20 reloads nodes/lights/audio3d/beam=",start,"/",counts()," resources=",resources,"/",Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)," static bytes=",memory,"/",OS.get_static_memory_usage())
	check(slot.save(game.world,true),"checkpoint")
	var backup := slot.resume_slot()
	game.world.fixtures.flat.activate()
	check(not slot.save(game.world,true) and slot.resume_slot()==backup,"unsafe save keeps checkpoint")

func run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	var token := "user://part02-"+str(OS.get_process_id())
	game.slot.file = token+".json"
	game.prefs.file = token+".prefs"
	root.add_child(game)
	await game.launch(false)
	await ticks(6)
	placement(game.world)
	await doors(game.world)
	await story(game.world)
	await saves()
	for suffix in [".json",".json.resume",".prefs"]:
		if FileAccess.file_exists(token+suffix):
			DirAccess.remove_absolute(token+suffix)
	game.queue_free()
	await create_timer(.4).timeout
	print("Interior checks=",checks," failed=",failed)
	if not failed:
		print("NBZ_PART02_PASS")
	quit(1 if failed else 0)
