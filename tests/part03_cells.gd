extends "res://tests/part03_visual.gd"

## Optional A/B run. Repartition the same ground triangles into 14 m cells.
## Preserve the original basis and UV at cell boundaries. Never loaded in play.
func run() -> void:
	save_frames = false
	await super.run()

func record(id: String) -> void:
	if id == "V01-menu":
		var w: District = game.world
		for label: String in ["WornRoad","Paths","ExposedKerbs","CourtyardSnow","PloughedSnow"]:
			split(w.exterior.get_node(label),w.surfaces)
	await super.record(id)

func split(source: MeshInstance3D, palette: ExteriorPalette) -> void:
	var cells: Dictionary[Vector2i,SurfaceTool] = {}
	var arrays := source.mesh.surface_get_arrays(0)
	var pos: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var tan: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT]
	if idx.is_empty():
		for i in pos.size():
			idx.append(i)
	for start in range(0,idx.size(),3):
		var mid := (pos[idx[start]]+pos[idx[start+1]]+pos[idx[start+2]])/3.
		var cell := Vector2i(roundi(mid.x/14.),floori(mid.z/14.))
		if not cells.has(cell):
			var builder := SurfaceTool.new()
			builder.begin(Mesh.PRIMITIVE_TRIANGLES)
			cells[cell] = builder
		var st: SurfaceTool = cells[cell]
		for corner in 3:
			var v := idx[start+corner]
			st.set_normal(arrays[Mesh.ARRAY_NORMAL][v])
			st.set_tangent(Plane(tan[4*v],tan[4*v+1],tan[4*v+2],tan[4*v+3]))
			st.set_uv(arrays[Mesh.ARRAY_TEX_UV][v])
			st.set_color(arrays[Mesh.ARRAY_COLOR][v])
			st.add_vertex(pos[v])
	var indices := 0
	for st: SurfaceTool in cells.values():
		st.index()
		var node := MeshInstance3D.new()
		node.mesh = st.commit()
		indices += node.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()
		node.cast_shadow = source.cast_shadow
		source.get_parent().add_child(node)
		node.transform = source.transform
		palette.bind(node,palette.bindings[source])
	require(indices==idx.size(),"lost triangles in "+source.name)
	print(source.name," -> ",cells.size()," cells, ",indices/3," triangles")
	source.hide()
