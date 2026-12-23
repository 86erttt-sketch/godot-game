extends SceneTree

var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failures += 1

func _initialize() -> void:
	call_deferred("run")

func ticks(n: int) -> void:
	for i in n:
		await physics_frame

func run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	game.prefs.file = "user://realism-test.prefs"
	game.slot.file = "user://realism-test.json"
	root.add_child(game)
	await game.launch(false)
	await ticks(6)
	var w = game.world
	var p = w.player
	verify_props(w)
	var door: Fixture = w.fixtures.entry
	var view = p.eye.get_node("FlashlightView")
	var mesh: Mesh = view.get_node("Grip/Instrument/Housing").mesh
	check(mesh.get_surface_count()==3 and view.get_node("Grip/Glove").mesh.get_surface_count()==2,"grip batching")
	var inventory := {}
	for group in [w.exterior,w.landing]:
		for child in group.get_children():
			if child is WinterProp:
				inventory[child.asset_id] = inventory.get(child.asset_id,0)+1
	check(inventory.size()==8 and inventory.get("dry_branches_medium_01")==2,"world instances")
	var lamp: WinterProp = w.exterior.get_node("industrial_wall_lamp")
	for active in [false,true]:
		lamp.set_lit(active)
		check(lamp.bulb.visible==active and lamp.halo.visible==active,"luminaire")
	var lights: int = w.find_children("*","Light3D",true,false).size()
	var board: Label3D
	for label in w.find_children("*","Label3D",true,false):
		if label.text == "ОБЪЯВЛЕНИЯ":
			board = label
	print("Version ",ProjectSettings.get_setting("application/config/version")," board=",is_instance_valid(board)," viewmodel_meshes=",p.eye.find_children("*","MeshInstance3D",true,false).size())
	p.position = Vector3(0,0.02,1.52)
	await ticks(8)
	var base_nodes := get_node_count()
	var resources := Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)
	var memory := OS.get_static_memory_usage()
	var open_count := 0
	var closed_count := 0
	var board_open := 0
	var board_closed := 0
	for i in 20:
		p.intent.press("use")
		await ticks(4)
		door.activate()
		await ticks(43)
		open_count += int(door.on and not door.moving)
		if board:
			board_open += int(board.is_visible_in_tree())
		door.activate()
		await ticks(4)
		door.activate()
		await ticks(43)
		closed_count += int(not door.on and not door.moving)
		if board:
			board_closed += int(board.is_visible_in_tree())
	print("door cycles opened=",open_count," closed=",closed_count," board visible cycles=",board_open,"/",board_closed," nodes before/after=",base_nodes,"/",get_node_count())
	check(open_count==20 and closed_count==20 and board_open==20 and board_closed==20,"door cycles")
	for side in [1,-1]:
		p.position = Vector3(0,0.02,side*0.52)
		p.rotation.y = 0 if side==1 else PI
		p.intent.stick = Vector2.UP
		await ticks(14)
		p.intent.reset()
		await ticks(4)
		print("near side=",side," pos=",p.position," hit=",p.target==door," blocked=",door.blocked()," prompt=",door.prompt())
		check(p.target==door and door.blocked()==(side==-1),"near door from both sides")
		p.intent.press("use")
		await ticks(48)
		if side==-1:
			check(not door.on and door.waiting>0 and door.prompt()=="stand_clear","protected arc")
			p.intent.stick = Vector2.DOWN
			await ticks(24)
			p.intent.reset()
			await ticks(48)
		check(door.on and not door.moving,"single press including step back")
		print("after input on=",door.on," moving=",door.moving," prompt=",door.prompt())
		door.restore(false)
		await ticks(5)
	p.velocity = Vector3.ZERO
	p.position = Vector3(0,0.02,-0.38)
	await ticks(8)
	p.intent.press("use")
	await ticks(2)
	p.rotation.y = 0
	await ticks(6)
	check(door.waiting==0 and not door.on,"look away cancels")
	for x in [-0.31,0.31]:
		p.position = Vector3(x,0.02,0.39)
		await ticks(8)
		check(p.target==door and not door.blocked(),"side approach")
		check(view.distance_factor<1 and view.distance_factor>=0.48,"wall clearance")
	door.restore(true)
	for i in 20:
		for z in [-1.4,1.52]:
			p.position = Vector3(0,0.02,z)
			await ticks(4)
			check(board.is_visible_in_tree() and w.landing.visible,"threshold")
	door.restore(false)
	await ticks(8)
	check(not w.landing.visible and is_equal_approx(view.distance_factor,1.0),"exterior visibility")
	var toggles := 0
	for i in 30:
		p.intent.press("torch")
		await ticks(15)
		if p.torch == (i%2 == 0) and p.beam.visible == p.torch:
			toggles += 1
		check(view.grip.is_visible_in_tree() and (view.lens.emission_energy_multiplier>0)==p.torch,"grip state")
	print("beam toggles=",toggles," spotlights=",p.eye.find_children("*","SpotLight3D",true,false).size())
	check(toggles==30 and p.eye.find_children("*","SpotLight3D",true,false).size()==1,"torch cycles")
	check(base_nodes==get_node_count() and lights==w.find_children("*","Light3D",true,false).size(),"stable nodes and lights")
	print("resources before/after=",resources,"/",Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
		" static bytes before/after=",memory,"/",OS.get_static_memory_usage())
	print("threshold round trips=20 lights=",lights," nodes=",get_node_count())
	game.pause()
	await process_frame
	check(paused,"pause")
	game.back()
	await ticks(5)
	check(not paused and view.grip.is_visible_in_tree(),"resume")
	await create_timer(.4).timeout
	game.queue_free()
	await create_timer(.4).timeout
	if not failures:
		print("NBZ_PART01_PASS")
	quit(1 if failures else 0)

func verify_props(world: District) -> void:
	var total := 0
	var phys: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	for group in [world.exterior,world.landing]:
		for child in group.get_children():
			if child is WinterProp:
				var count := 0
				var bounds := AABB()
				for element: MeshInstance3D in child.find_children("*","MeshInstance3D",true,false):
					var box := element.global_transform*element.get_aabb()
					bounds = bounds.merge(box) if count else box
					for i in element.mesh.get_surface_count():
						count += element.mesh.surface_get_arrays(i)[Mesh.ARRAY_INDEX].size()/3
				print(child.asset_id," ",count," bounds=",bounds)
				check(count>0 and bounds.has_volume() and bounds.is_finite(),child.asset_id+" bounds")
				for shape: CollisionShape3D in child.find_children("*","CollisionShape3D",true,false):
					var probe := PhysicsPointQueryParameters3D.new()
					probe.collision_mask = 1
					probe.position = shape.global_position
					var hit := false
					for item in phys.intersect_point(probe):
						if item.collider==shape.get_parent():
							hit = true
					check(hit,str(shape.get_path()))
					total += int(hit)
	for mesh: MeshInstance3D in world.player.eye.find_children("*","MeshInstance3D",true,false):
		var tris:=0
		for i in mesh.mesh.get_surface_count():
			tris+=mesh.mesh.surface_get_arrays(i)[Mesh.ARRAY_INDEX].size()/3
		check(tris>0,mesh.name)
		print(mesh.name," ",tris)
	print("active shapes=",total," in world")
	check(total==7,"active prop collisions")
