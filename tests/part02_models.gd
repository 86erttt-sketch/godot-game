extends SceneTree
## Run also in an independent Mobile project containing the 12 source folders.
var errors := 0

func require(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		errors += 1

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var manifest := OS.get_environment("NBZ_SOURCE_MANIFEST")
	var all_sources := not manifest.is_empty()
	if not all_sources:
		manifest = "res://docs/part02/manifest.json"
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(manifest))
	var count := 0
	for asset: Dictionary in data.assets:
		var id: String = asset.id
		if not all_sources and id in ["cassette_player","sofa_02","vintage_radio_transceiver"]:
			continue
		var path := "res://assets/third_party/polyhaven/%s/%s.gltf" % [id,id]
		var packed := load(path) as PackedScene
		require(packed!=null,path)
		if not packed:
			continue
		var node := packed.instantiate() as Node3D
		root.add_child(node)
		for type in ["Camera3D","Light3D","Skeleton3D","AnimationPlayer"]:
			require(node.find_children("*",type,true,false).is_empty(),id+" "+type)
		var box := AABB()
		var totals := Vector3i.ZERO
		var surfaces := 0
		for part: MeshInstance3D in node.find_children("*","MeshInstance3D",true,false):
			var mesh := part.mesh as ArrayMesh
			var xf := part.global_transform
			require(xf.is_finite() and xf.basis.determinant()>0 and part.visible,id+" transform")
			var bounds := xf*part.get_aabb()
			box = box.merge(bounds) if surfaces else bounds
			var buffers: Array = mesh.get("_surfaces")
			for i in mesh.get_surface_count():
				surfaces += 1
				var mat := part.get_active_material(i) as StandardMaterial3D
				require(mat!=null and mat.albedo_texture!=null and mat.normal_texture!=null and mat.roughness_texture!=null,id+" maps")
				require("_nor_gl_" in mat.normal_texture.resource_path and "_arm_" in mat.roughness_texture.resource_path,id+" paths")
				require(mat.roughness_texture_channel==BaseMaterial3D.TEXTURE_CHANNEL_GREEN and mat.metallic_texture_channel==BaseMaterial3D.TEXTURE_CHANNEL_BLUE,id+" ARM")
				var a := mesh.surface_get_arrays(i)
				var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				var t: PackedFloat32Array = a[Mesh.ARRAY_TANGENT]
				var normals: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
				var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
				require(v.size()==uv.size() and v.size()==normals.size() and t.size()==4*v.size(),id+" attributes")
				for j in v.size():
					require(v[j].is_finite() and uv[j].is_finite() and normals[j].is_normalized(),id+" vertex")
				for value in t:
					require(is_finite(value),id+" tangent")
				var sizes := [a[Mesh.ARRAY_INDEX].size()/3]
				var lods: Array = buffers[i].get("lods",[])
				for j in range(1,lods.size(),2):
					sizes.append(lods[j].size()/(6 if v.size()<65536 else 12))
				for level in 3:
					totals[level] += sizes[mini(level,sizes.size()-1)]
		print(id," ",box," ",totals," surfaces=",surfaces)
		require(box.has_volume() and box.is_finite() and totals.x==int(asset.mesh_triangle_count),id+" geometry")
		node.free()
		count += 1
	require(count==(12 if all_sources else 9),"inventory")
	if not errors:
		print("NBZ_PART02_MODELS_PASS")
	quit(1 if errors else 0)
