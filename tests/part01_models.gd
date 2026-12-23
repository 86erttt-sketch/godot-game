extends SceneTree

var failures := 0

func check(ok: bool, subject: String) -> void:
	if not ok:
		push_error(subject)
		failures += 1

func _initialize() -> void:
	var source := FileAccess.get_file_as_string("res://docs/part01/manifest.json")
	var records: Array = JSON.parse_string(source).assets
	check(records.size()==9,"inventory")
	for record: Dictionary in records:
		var id: String = record.id
		var packed := load("res://assets/third_party/polyhaven/%s/%s.gltf" % [id,id]) as PackedScene
		check(packed != null,id)
		if not packed:
			continue
		var instance := packed.instantiate() as Node3D
		var bounds := AABB()
		var surfaces := 0
		var counts := Vector3i.ZERO
		for node: MeshInstance3D in instance.find_children("*","MeshInstance3D",true,false):
			var mesh := node.mesh as ArrayMesh
			check(node.transform.is_finite() and node.basis.determinant()>0,id)
			var box := node.transform*node.get_aabb()
			bounds = box if not surfaces else bounds.merge(box)
			for i in mesh.get_surface_count():
				surfaces += 1
				var mat := node.get_active_material(i) as StandardMaterial3D
				check(mat != null and mat.albedo_texture != null,id+" diffuse")
				if not mat.resource_name.ends_with("_bristles"):
					check(mat.normal_enabled and mat.normal_texture != null,id+" normals")
					check(mat.roughness_texture != null and mat.roughness_texture_channel==BaseMaterial3D.TEXTURE_CHANNEL_GREEN,id+" roughness")
					if mat.metallic > 0:
						check(mat.metallic_texture_channel==BaseMaterial3D.TEXTURE_CHANNEL_BLUE,id+" metallic")
				var arrays := mesh.surface_get_arrays(i)
				var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
				var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
				var tangents: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT]
				check(verts.size()==normals.size() and uv.size()==verts.size() and tangents.size()==4*verts.size(),id+" data")
				for j in verts.size():
					check(verts[j].is_finite() and normals[j].is_finite() and uv[j].is_finite() and is_finite(tangents[4*j]),id)
				var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
				var front := 0
				for f in range(0,idx.size(),3):
					var a := idx[f]
					var b := idx[f+1]
					var c := idx[f+2]
					var n := (verts[c]-verts[a]).cross(verts[b]-verts[a])
					if n.dot(normals[a]+normals[b]+normals[c])>0:
						front += 1
				check(front*6 > idx.size(),id+" winding")
				# Godot 4.8 serializes index buffers from fine to coarse.
				var lods: Array = mesh.get("_surfaces")[i].get("lods",[])
				var sizes := [idx.size()/3]
				for l in range(1,lods.size(),2):
					sizes.append(lods[l].size() / (6 if verts.size()<65536 else 12))
				for level in 3:
					counts[level] += sizes[mini(level,sizes.size()-1)]
		print(id," ",bounds," ",counts," surfaces=",surfaces)
		check(counts.x==int(record.mesh_triangle_count) and bounds.has_volume(),id+" shape")
		instance.free()
	quit(1 if failures else 0)
