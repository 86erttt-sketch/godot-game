class_name ExteriorMesh
extends RefCounted

## One static surface per finish and spatial batch. Each quad uses clockwise
## winding from outside. UV coordinates are metres unless this is an atlas.
var st := SurfaceTool.new()
var count := 0

func _init() -> void:
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

func point(p: Vector3, uv: Vector2, tint: Color) -> void:
	st.set_uv(uv)
	st.set_color(tint)
	st.add_vertex(p)
	count += 1

func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, uv: Vector2,
		span: Vector2, tint := Color.WHITE) -> void:
	# Do not average the opposite UV axes of the two faces at a sharp corner.
	st.set_smooth_group(-1)
	var first := count
	point(a,uv,tint)
	point(b,uv+Vector2(span.x,0),tint)
	point(c,uv+span,tint)
	point(d,uv+Vector2(0,span.y),tint)
	indices(first,first+1,first+2,first+3)
	st.set_smooth_group(0)

func indices(a: int,b: int,c: int,d: int) -> void:
	st.add_index(a)
	st.add_index(b)
	st.add_index(c)
	st.add_index(a)
	st.add_index(c)
	st.add_index(d)

func rectangle(start: Vector3, along: Vector3, down: Vector3, tint := Color.WHITE,
		uv := Vector2.ZERO) -> void:
	quad(start,start+along,start+along+down,start+down,uv,
		Vector2(along.length(),down.length()),tint)

func box(pos: Vector3, size: Vector3, tint := Color.WHITE, uv := Vector2.ZERO) -> void:
	var x := Vector3.RIGHT*size.x
	var z := Vector3.BACK*size.z
	var y := Vector3.DOWN*size.y
	var edge := pos-(x+y+z)*.5
	rectangle(edge+z,x,y,tint,uv)
	rectangle(edge+x,-x,y,tint,uv)
	rectangle(edge,z,y,tint,uv)
	rectangle(edge+x+z,-z,y,tint,uv)
	rectangle(edge,x,z,tint,uv)
	rectangle(edge+y+z,x,-z,tint,uv)

func tube(a: Vector3, b: Vector3, radius: float, tint: Color, sides := 8) -> void:
	# Round profile in metres, shared longitudinal UV across every joint.
	var axis := (b-a).normalized()
	var radial := Vector3.RIGHT if absf(axis.x)<.9 else Vector3.BACK
	radial = radial.slide(axis).normalized()*radius
	var stride := TAU*radius/sides
	for i in sides:
		var r := radial.rotated(axis,i*TAU/sides)
		var next := radial.rotated(axis,(i+1)*TAU/sides)
		quad(b+r,b+next,a+next,a+r,Vector2(i*stride,-b.y),Vector2(stride,a.distance_to(b)),tint)

func finish(parent: Node3D, palette: ExteriorPalette, key: String, label: String,
		shadows := false) -> void:
	if count == 0:
		return
	st.generate_normals()
	st.generate_tangents()
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = st.commit()
	if not shadows:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	palette.bind(node,key)
	parent.add_child(node)
