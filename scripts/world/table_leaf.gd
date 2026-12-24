extends RefCounted
## Extend the 1.134 x 0.706 m table without stretching its UV atlas or the legs.
## Each cut runs through solid wood. Repeat a reflected centre strip on each axis.
static var tabletop: ArrayMesh

static func extend(source: ArrayMesh) -> ArrayMesh:
	if tabletop:
		return tabletop
	var data := source.surface_get_arrays(0)
	var index: PackedInt32Array = data[Mesh.ARRAY_INDEX]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0,index.size(),3):
		var triangle := []
		for j in 3:
			var v := index[i+j]
			triangle.append([data[Mesh.ARRAY_VERTEX][v],data[Mesh.ARRAY_NORMAL][v],data[Mesh.ARRAY_TEX_UV][v]])
		for strip in repeat_strip(triangle,Vector3.AXIS_X,0.5128):
			for face in repeat_strip(strip,Vector3.AXIS_Z,0.142):
				for j in range(1,face.size()-1):
					for vert in [face[0],face[j],face[j+1]]:
						tool.set_normal(vert[1])
						tool.set_uv(vert[2])
						tool.add_vertex(vert[0])
	tool.index()
	tool.generate_tangents()
	tool.set_material(source.surface_get_material(0))
	tabletop = tool.commit()
	return tabletop

static func repeat_strip(face: Array, axis: int, offset: float) -> Array:
	var output := []
	for side in [-1,0,1]:
		var piece := face
		if side<=0:
			piece = clip(piece,axis,offset/2,1)
		if side>=0:
			piece = clip(piece,axis,-offset/2,-1)
		if piece.size()<3:
			continue
		var moved := []
		for v in piece:
			var pos: Vector3 = v[0]
			var normal: Vector3 = v[1]
			if side==0:
				pos[axis] *= -1
				normal[axis] *= -1
			else:
				pos[axis] += offset*side
			moved.append([pos,normal,v[2]])
		if side==0:
			moved.reverse()
		output.append(moved)
	return output

static func clip(face: Array, axis: int, plane: float, signum: int) -> Array:
	var result := []
	for i in face.size():
		var a: Array = face[i-1]
		var b: Array = face[i]
		var da: float = (a[0][axis]-plane)*signum
		var db: float = (b[0][axis]-plane)*signum
		if da*db<0:
			var t := da/(da-db)
			result.append([a[0].lerp(b[0],t),a[1].lerp(b[1],t).normalized(),a[2].lerp(b[2],t)])
		if db<=0:
			result.append(b)
	return result
