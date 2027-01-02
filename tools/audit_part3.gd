extends SceneTree
## Inspect source assets in audit_part3.py's disposable project, never in game.


func _initialize() -> void:
	call_deferred("run")


func inspect_surface(mesh: ArrayMesh, surface: int, stats: Dictionary) -> bool:
	var arrays := mesh.surface_get_arrays(surface)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var tangents: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var count := vertices.size()
	if count == 0 or count != normals.size() or count != uv.size() or 4 * count != tangents.size():
		return false
	if indices.is_empty() or indices.size() % 3 != 0:
		return false
	stats.surfaces += 1
	stats.triangles += indices.size() / 3
	stats.vertices += count
	# Report art defects separately from integrity. Staged models are not ready for play.
	var suspect: Dictionary = {}
	for i in count:
		var t := Vector3(tangents[i * 4], tangents[i * 4 + 1], tangents[i * 4 + 2])
		var n := normals[i]
		if (not vertices[i].is_finite() or not uv[i].is_finite() or not n.is_normalized()
				or not t.is_normalized() or absf(tangents[i * 4 + 3]) != 1.0):
			return false
		if absf(n.dot(t)) > 0.015:
			suspect[i] = true
			stats.nonorthogonal += 1
	for i in range(0, indices.size(), 3):
		var a := indices[i]
		var b := indices[i + 1]
		var c := indices[i + 2]
		if mini(a, mini(b, c)) < 0 or maxi(a, maxi(b, c)) >= count:
			return false
		if absf((uv[b] - uv[a]).cross(uv[c] - uv[a])) < 1e-12:
			stats.flat_uv_faces += 1
		if a in suspect or b in suspect or c in suspect:
			stats.affected_faces += 1
	return true


func inspect_scene(scene: Node3D) -> Dictionary:
	var bounds := AABB()
	var meshes := scene.find_children("*", "MeshInstance3D", true, false)
	var materials: Dictionary = {}
	var stats := {"meshes": meshes.size(), "vertices": 0, "triangles": 0, "surfaces": 0,
			"nonorthogonal": 0, "flat_uv_faces": 0, "affected_faces": 0}
	for instance: MeshInstance3D in meshes:
		var mesh := instance.mesh as ArrayMesh
		var xf := instance.global_transform
		if not mesh or not xf.is_finite() or xf.basis.determinant() <= 0 or not instance.visible:
			return {}
		var box := xf * instance.get_aabb()
		bounds = bounds.merge(box) if stats.surfaces else box
		for surface in mesh.get_surface_count():
			var mat := instance.get_active_material(surface) as StandardMaterial3D
			if (not mat or not mat.albedo_texture or not mat.normal_enabled or not mat.normal_texture
					or not mat.roughness_texture or mat.roughness_texture_channel != BaseMaterial3D.TEXTURE_CHANNEL_GREEN
					or mat.metallic_texture_channel != BaseMaterial3D.TEXTURE_CHANNEL_BLUE):
				return {}
			materials[mat.resource_name] = true
			if not inspect_surface(mesh, surface, stats):
				push_error("%s surface %d" % [instance.name, surface])
				return {}
	if not bounds.has_volume() or not bounds.is_finite():
		return {}
	stats.materials = materials.keys()
	stats.aabb_origin = [bounds.position.x, bounds.position.y, bounds.position.z]
	stats.aabb_size = [bounds.size.x, bounds.size.y, bounds.size.z]
	return stats


func inspect_hdri(texture: Texture2D) -> Dictionary:
	if not texture or texture.get_size() != Vector2(2048, 1024):
		return {}
	var image := texture.get_image()
	if not image or image.is_empty() or (image.is_compressed() and image.decompress() != OK):
		return {}
	var peak := 0.0
	for y in range(0, image.get_height(), 16):
		for x in range(0, image.get_width(), 16):
			var c := image.get_pixel(x, y)
			if not Vector3(c.r, c.g, c.b).is_finite():
				return {}
			peak = maxf(peak, c.v)
	if peak <= 0:
		return {}
	return {"width": texture.get_width(), "height": texture.get_height(), "sampled_max": peak}


func run() -> void:
	var result: Dictionary = {}
	for path in OS.get_cmdline_user_args():
		var stats: Dictionary = {}
		if path.ends_with(".hdr"):
			stats = inspect_hdri(load(path) as Texture2D)
		else:
			var packed := load(path) as PackedScene
			var scene := packed.instantiate() as Node3D if packed else null
			if scene:
				root.add_child(scene)
				stats = inspect_scene(scene)
				scene.free()
		if stats.is_empty():
			push_error("Import failed for " + path)
			quit(1)
			return
		result[path] = stats
	if result.size() != 6:
		push_error("Expected four scenes and two HDR textures")
		quit(1)
		return
	print("NBZ_SOURCE_RESULT ", JSON.stringify(result))
	print("NBZ_PART03_SOURCE_IMPORT_PASS")
	quit()
