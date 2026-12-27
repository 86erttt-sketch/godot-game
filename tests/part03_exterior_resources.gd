extends SceneTree
## R03–05. Validate the game render meshes, not a second model of the street.
var failures := 0
var checks := 0
var triangles := 0
var seen: Dictionary[String,int] = {}
var edges := {}
var area_xz := 0.
var peak := 0.0
var far_peak := 0.0
var kerb_height := 0.0

# Match the directed edges of neighbouring surfaces to a tenth of a millimetre.
# Only the outer border of the entire courtyard may have an unpaired edge.
func edge(a: Vector3,b: Vector3) -> void:
	var start := Vector3i((a*10000.).round())
	var end := Vector3i((b*10000.).round())
	var key := [start,end]
	if edges.has(key):
		require(false,"duplicate surface at "+str(a))
	if not edges.erase([end,start]):
		edges[key] = true

func validate_ground() -> void:
	var length := 0.0
	var gaps := 0
	for pair: Array in edges:
		var a: Vector3i = pair[0]
		var b: Vector3i = pair[1]
		if not ((a.x==b.x and absi(a.x)==180000) or (a.z==b.z and a.z in [0,400000])):
			gaps += 1
			if gaps < 4:
				print("Open edge ",pair)
		length += Vector2(a.x-b.x,a.z-b.z).length()*.0001
	require(gaps==0 and absf(length-152.) < .001,"unpaired internal edges")
	require(absf(area_xz-1440.) < .005,"no gaps or overlapping snow layers")
	require(peak>=.20 and peak<.5 and kerb_height>=.10 and kerb_height<.18,"bank and kerb height")
	require(far_peak<.60,"far drifts at the walls")
	print("Ground area=",area_xz," perimeter=",length," gaps=",gaps," bank=",peak," kerb=",kerb_height," yard=",far_peak)

func signature(palette: ExteriorPalette) -> Array[int]:
	var result: Array[int] = []
	for obj: MeshInstance3D in palette.bindings:
		result.append(hash([obj.mesh.surface_get_arrays(0),obj.global_transform,palette.bindings[obj]]))
	return result

func _initialize() -> void:
	call_deferred("run")

func require(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		if failures < 20:
			push_error(label)
		failures += 1

func validate_mesh(node: MeshInstance3D, key: String) -> void:
	var mesh := node.mesh
	var bounds := mesh.get_aabb()
	require(bounds.is_finite() and bounds.get_longest_axis_size() > .001,node.name+" bounds")
	require(mesh.get_surface_count()==1 and mesh.surface_get_primitive_type(0)==Mesh.PRIMITIVE_TRIANGLES,
		node.name+" triangle surface")
	var arrays := mesh.surface_get_arrays(0)
	var pos: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var norm: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var tan: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	if uv.size()!=pos.size() or norm.size()!=pos.size() or tan.size()!=4*pos.size():
		require(false,node.name+" basis arrays")
		return
	var good := true
	for i in pos.size():
		var tangent := Vector3(tan[i*4],tan[i*4+1],tan[i*4+2])
		good = good and pos[i].is_finite() and uv[i].is_finite() and norm[i].is_finite()
		good = good and tangent.is_finite() and absf(tangent.length()-1.)<.02 and absf(norm[i].length()-1.)<.02
		good = good and absf(tangent.dot(norm[i]))<.03 and absf(absf(tan[4*i+3])-1.)<.02
	require(good,node.name+" finite positions and orthogonal tangent basis")
	var top := key in ["pavement","ruts"] or node.name in ["PloughedSnow","CourtyardSnow","ExposedKerbs"]
	if idx.is_empty():
		for j in pos.size():
			idx.append(j)
	require(idx.size()%3==0 and idx.size()>0,node.name+" index count")
	for i in range(0,idx.size(),3):
		var a := idx[i]
		var b := idx[i+1]
		var c := idx[i+2]
		if mini(mini(a,b),c)<0 or maxi(maxi(a,b),c)>=pos.size():
			require(false,node.name+" index range")
			return
		var cross := (pos[c]-pos[a]).cross(pos[b]-pos[a])
		var area := (uv[b]-uv[a]).cross(uv[c]-uv[a])
		if cross.length_squared() < 1e-14 or absf(area)<1e-9 or (top and cross.y<=0.):
			require(false,"%s degenerate or reversed at triangle %d"%[node.name,i/3])
			return
		if top:
			area_xz += .5*cross.y
			edge(pos[a],pos[b])
			edge(pos[b],pos[c])
			edge(pos[c],pos[a])
			var height := maxf(pos[a].y,maxf(pos[b].y,pos[c].y))
			if node.name=="CourtyardSnow":
				far_peak = maxf(far_peak,height)
			else:
				peak = maxf(peak,height)
			if node.name=="ExposedKerbs":
				kerb_height = maxf(kerb_height,height)
		triangles += 1

func check_materials(palette: ExteriorPalette) -> void:
	for key: String in ExteriorPalette.PBR:
		var mat := palette.surface(key,1)
		require(seen.get(key,0)>0,key+" in street")
		require(mat.resource_path=="res://assets/materials/exterior/"+key+".tres",key+" path")
		require(mat.albedo_texture!=null and not mat.uv1_triplanar,key+" planar")
		require(mat.transparency==BaseMaterial3D.TRANSPARENCY_DISABLED,key+" opaque")
		if key=="glazing":
			require(mat.emission_enabled and mat.emission_texture!=null,"emissive atlas")
			continue
		require(mat.normal_enabled and mat.normal_texture!=null and mat.normal_scale>0.,key+" GL normal")
		require(not mat.emission_enabled and mat.ao_enabled and mat.ao_texture!=null,key+" light response")
		require(mat.ao_texture==mat.roughness_texture and mat.ao_texture_channel==0 and mat.roughness_texture_channel==1,key+" ARM")
		require(mat.roughness>0. and mat.roughness<=1.,key+" roughness multiplier")
		if key in ["wear","sheet"]:
			require(mat.metallic_texture==mat.ao_texture and mat.metallic_texture_channel==2 and mat.metallic==1.,key+" metal")
		else:
			require(mat.metallic==0.,key+" dielectric")
		for tex: Texture2D in [mat.albedo_texture,mat.normal_texture,mat.ao_texture]:
			require(tex.get_size()==mat.albedo_texture.get_size() and tex.get_width()<=2048 and tex.get_height()<=2048,key+" dimensions")
		require(mat.uv1_scale.x>0. and mat.uv1_scale.y>0.,key+" UV")
		for q in 3:
			var variant := palette.surface(key,q)
			require(variant == palette.surface(key,q) and variant.albedo_texture==mat.albedo_texture,key+" cache")

func run() -> void:
	var game: Node = load("res://scenes/main.tscn").instantiate()
	var token := "user://part03-resources-"+str(OS.get_process_id())
	game.prefs.file = token+".prefs"
	game.slot.file = token+".json"
	root.add_child(game)
	await game.launch(false)
	var w: District = game.world
	var palette := w.surfaces
	for obj: MeshInstance3D in palette.bindings:
		var key: String = palette.bindings[obj]
		seen[key] = seen.get(key,0)+1
		require(w.exterior.is_ancestor_of(obj) and obj.is_visible_in_tree() and obj.global_basis.determinant()>0.,key+" active exterior")
		require(obj.get_active_material(0)==palette.surface(key,1),key+" bound")
		validate_mesh(obj,key)
	validate_ground()
	check_materials(palette)
	require(not palette.side_wings.is_empty(),"wing batches present")
	w.fixtures.entry.restore(true)
	w.fixtures.flat.restore(true)
	for z in [-6.91,-8.6,-7.21,-6.42,-3.,.5]:
		w.update_visibility(z)
		for group: Node3D in palette.side_wings:
			require(group.is_visible_in_tree() == (z>=-6.94),"wing occlusion and restoration")
		require(w.exterior.get_node("North").is_visible_in_tree() and
			w.exterior.get_node("WornRoad").is_visible_in_tree(),"sightline through doors")
	for parent: Node in [w.landing,w.furniture]:
		for child: MeshInstance3D in parent.find_children("*","MeshInstance3D",true,false):
			if child.mesh:
				for i in child.mesh.get_surface_count():
					check_isolated(child.get_active_material(i))
		for batch: MultiMeshInstance3D in parent.find_children("*","MultiMeshInstance3D",true,false):
			check_isolated(batch.material_override)
			for i in batch.multimesh.mesh.get_surface_count():
				check_isolated(batch.multimesh.mesh.surface_get_material(i))
	for q in [2,0,1]:
		palette.apply(q)
		for obj: MeshInstance3D in palette.bindings:
			require(obj.get_active_material(0)==palette.surface(palette.bindings[obj],q),"active quality")
		await physics_frame
		for x in [-4.6,-3.47,-.76,.76,3.47,4.6]:
			var p := Vector3(x,1,11.7)
			var query := PhysicsRayQueryParameters3D.create(p,p-Vector3.UP*2,1)
			var hit := w.get_world_3d().direct_space_state.intersect_ray(query)
			require(not hit.is_empty() and absf(hit.position.y)<.001 and hit.normal.y>.999,"unchanged floor")
	var geometry := signature(palette)
	game.pause()
	game.command("menu")
	await process_frame
	require(signature(game.world.surfaces)==geometry,"stable mesh arrays and transforms across sessions")
	print("Exterior checks=",checks," triangles=",triangles," failures=",failures," appearances=",seen)
	if failures:
		quit(1)
		return
	print("NBZ_PART03_RESOURCES_PASS")
	game.shutdown()

func check_isolated(mat: Material) -> void:
	if mat:
		require(not mat.resource_name.begins_with("ext_") and not mat.resource_path.contains("/materials/exterior/"),"no exterior override indoors")
