class_name DistrictKit
extends RefCounted

# Tile, tint, repeat per metre, roughness, metallic.
const SURFACES := {
	"road":["tracks","e1e8f0",1,0.72,0],
	"cloth":["cloth","887864",1.3,0.99,0],
	"velvet":["cloth","755044",1.5,0.97,0],
	"enamel":["lime","496857",0.7,0.63,0.18],
	"veneer":["grain","97613d",0.85,0.58,0],
	"chrome":["","91877b",1,0.42,0.54],
	"bark":["grain","453d38",0.65,0.94,0],
	"frost":["snow","9cb6cf",1,0.82,0],
	"cool":["","7892af",1,0.6,0],
	"snow":["snow","ecf4ff",0.26,0.89,0],
	"asphalt":["stone","444955",0.5,0.81,0],
	"concrete":["stone","b9b6b1",0.29,0.94,0],
	"green":["lime","577264",0.5,0.78,0],
	"plaster":["lime","f1dcbc",0.4,0.9,0],
	"brick":["brick","995e50",0.7,0.95,0],
	"wood":["timber","995d39",0.6,0.73,0],
	"iron":["paint","504946",0.7,0.72,0.34],
	"glass":["lime","33485e",0.38,0.54,0.04],
	"ice":["snow","a9bfd2",0.4,0.35,0],
	"wallpaper":["paper","e3bc99",0.41,0.89,0],
	"frame":["lime","c5bdb1",0.7,0.76,0],
	"dark":["","221f20",1,0.8,0],
	"red":["","8a3525",1,0.75,0],
	"rug":["paper","933621",0.86,0.93,0],
	"bulb":["","ffe2a5",1,0.3,0],
	"lit":["","ffbb72",1,0.6,0],
	"note":["","fff1cd",1,0.8,0]}
var root: Node3D
var solids := StaticBody3D.new()
var parts := {}
var batches := {}
var detail := {}
var rng := RandomNumberGenerator.new()
var frame := Transform3D.IDENTITY
var fixtures: Dictionary[String,Fixture] = {}
var player: Explorer

func _init(parent: Node3D, explorer: Explorer) -> void:
	root = parent
	player = explorer
	rng.seed = 170317
	root.add_child(solids)
	solids.collision_mask = 0

# Flush before changing parent so no MultiMesh straddles a closed door.
func zone(parent: Node3D) -> void:
	flush()
	root = parent

func material(key: String) -> StandardMaterial3D:
	var p: Array = SURFACES[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(p[1])
	m.roughness = p[3]
	m.metallic = p[4]
	if p[0]:
		var path := "res://assets/textures/" + str(p[0])
		m.albedo_texture = load(path+".png")
		m.normal_enabled = true
		m.normal_texture = load(path+"_normal.png")
		m.normal_scale = 0.72 if key=="road" else 0.34
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE * p[2]
	if key=="road":
		m.uv1_scale = Vector3(1.0/6.72,1,1.0/9.3)
	if key in ["bulb","lit","cool"]:
		m.emission_enabled = true
		m.emission = m.albedo_color
		m.emission_energy_multiplier = 2.4 if key == "bulb" else 0.54
	return m

# Round a subdivided unit box once per material, keeping a broad flat centre.
# Cabin sections taper towards the roof like a pressed-steel saloon.
func bevel(mat: Material, kind: String) -> ArrayMesh:
	var source := BoxMesh.new()
	source.subdivide_width = 5
	source.subdivide_height = 5
	source.subdivide_depth = 5
	var arrays := source.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var radius := 0.19 if kind=="cushion" else 0.078
	for i in points.size():
		var v := points[i]
		var core := v.sign() * (0.5-radius)
		var d := v - v.clamp(-Vector3.ONE/6,Vector3.ONE/6)
		for axis in 3:
			if absf(v[axis])<0.24:
				core[axis] = v[axis]
			elif absf(v[axis])<0.45:
				d[axis] *= 0.52
		var n := d.normalized()
		v = core + n*radius
		if kind=="cabin":
			v.x *= 1.0 - (v.y+0.5)*0.16
			v.z *= 1.0 - (v.y+0.5)*0.36
			n.y += absf(n.z)*0.21 + absf(n.x)*0.08
		points[i] = v
		normals[i] = n.normalized()
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	var model := ArrayMesh.new()
	model.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	model.surface_set_material(0,mat)
	return model

func part(key: String, kind: String) -> Mesh:
	var id := key + kind
	if not parts.has(id):
		if kind in ["bevel","cushion","cabin"]:
			parts[id] = bevel(material(key),kind)
			return parts[id]
		var mesh: PrimitiveMesh
		match kind:
			"round":
				mesh = SphereMesh.new()
				mesh.radial_segments = 10
				mesh.rings = 4
				mesh.height = 1.0
			"pipe","twig","shade":
				mesh = CylinderMesh.new()
				mesh.rings = 0
				mesh.radial_segments = 5 if kind=="twig" else 16
				mesh.cap_top = kind!="twig"
				mesh.cap_bottom = kind!="twig"
				mesh.top_radius = 0.23 if key=="bark" or kind=="shade" else 0.5
				mesh.bottom_radius = 0.5
				mesh.height = 1
			_: mesh = BoxMesh.new()
		mesh.material = material(key)
		parts[id] = mesh
	return parts[id]

func collider(owner: CollisionObject3D, xf: Transform3D, size: Vector3) -> void:
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	owner.add_child(shape)
	shape.transform = xf

func build(key: String, pos: Vector3, size: Vector3, solid := false, rot := Basis.IDENTITY, kind := "box", owner: Node3D = null) -> Node3D:
	var xf := frame * Transform3D(rot,pos)
	if owner:
		xf = Transform3D(rot,pos)
	if solid:
		collider(owner if owner else solids, xf, size)
	xf.basis = xf.basis.scaled_local(size)
	var mesh := part(key,kind)
	if owner:
		var obj := MeshInstance3D.new()
		obj.mesh = mesh
		owner.add_child(obj)
		obj.transform = xf
		return obj
	# Separate twigs into neighbourhoods. Trunks remain at distance.
	if kind=="twig" and key in ["iron","bark"] and size.x<0.03:
		var cell := Vector3i(floori(pos.x/14),floori(pos.z/14),int(key=="bark"))
		if not detail.has(cell):
			detail[cell] = []
		detail[cell].append(xf)
		return null
	if not batches.has(mesh):
		batches[mesh] = []
	batches[mesh].append(xf)
	return null

func box(key: String, x: float,y: float,z: float,w: float,h: float,d: float,solid := false) -> void:
	build(key,Vector3(x,y,z),Vector3(w,h,d),solid)

func rod(key: String,a: Vector3,b: Vector3,d: float) -> void:
	var dir := b-a
	build(key,(a+b)/2,Vector3(d,dir.length(),d),false,Basis(Quaternion(Vector3.UP,dir.normalized())),"twig" if d<0.09 else "pipe")

func label3(text: String,pos: Vector3,scale: float, color := Color("291e18")) -> Label3D:
	var sign := Label3D.new()
	sign.text = text
	sign.font = preload("res://assets/fonts/Oswald.ttf")
	sign.font_size = 64
	sign.pixel_size = scale/64
	sign.modulate = color
	sign.outline_size = 0
	root.add_child(sign)
	sign.transform = frame * Transform3D(Basis.IDENTITY,pos)
	return sign

func contact(pos: Vector3, width: float, depth: float) -> void:
	var shadow := Sprite3D.new()
	var ramp := GradientTexture2D.new()
	ramp.fill = GradientTexture2D.FILL_RADIAL
	ramp.fill_from = Vector2(0.5,0.5)
	ramp.fill_to = Vector2(1,0.5)
	ramp.gradient = Gradient.new()
	ramp.gradient.colors = PackedColorArray([Color(0.018,0.012,0.01,0.76),Color(0.018,0.012,0.01,0)])
	shadow.texture = ramp
	shadow.pixel_size = 1.0/ramp.width
	shadow.rotation.x = -PI/2
	shadow.scale = Vector3(width,depth,1)
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow.position = frame * pos
	root.add_child(shadow)

func lamp(pos: Vector3, reach: float, energy: float, color := Color("ffbf7e")) -> OmniLight3D:
	var light := OmniLight3D.new()
	root.add_child(light)
	light.position = frame * pos
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.omni_attenuation = 0.82
	light.distance_fade_enabled = true
	light.distance_fade_begin = 27.0
	return light

func halo(pos: Vector3, radius: float) -> Sprite3D:
	var glow := Sprite3D.new()
	var gradient := GradientTexture2D.new()
	gradient.fill = GradientTexture2D.FILL_RADIAL
	gradient.fill_from = Vector2(0.5,0.5)
	gradient.fill_to = Vector2(1,0.5)
	gradient.gradient = Gradient.new()
	gradient.gradient.offsets = PackedFloat32Array([0,0.2,0.5,1])
	gradient.gradient.colors = PackedColorArray([Color("fff2ccbc"),Color("ffc17a55"),Color("ffb26319"),Color("ffaf6000")])
	glow.texture = gradient
	glow.pixel_size = radius * 2 / gradient.width
	glow.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glow.position = pos
	root.add_child(glow)
	return glow

func item(id: String, type: String, pos: Vector3) -> Fixture:
	var f := Fixture.new()
	f.setup(id,type,player)
	root.add_child(f)
	f.position = pos
	fixtures[id] = f
	return f

func flush() -> void:
	for mesh: Mesh in batches:
		batch(mesh,batches[mesh])
	for cell: Vector3i in detail:
		var node := batch(part("bark" if cell.z else "iron","twig"),detail[cell])
		node.visibility_range_end = 29
		node.visibility_range_end_margin = 2
	batches.clear()
	detail.clear()

func batch(mesh: Mesh, transforms: Array) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i in mm.instance_count:
		mm.set_instance_transform(i,transforms[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	if mesh is SphereMesh or (mesh is CylinderMesh and not mesh.cap_top):
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(node)
	return node

func prop(scene: PackedScene, pos: Vector3, yaw := 0.0) -> Node3D:
	var obj := scene.instantiate() as Node3D
	obj.position = pos
	obj.rotation.y = yaw
	root.add_child(obj)
	return obj
