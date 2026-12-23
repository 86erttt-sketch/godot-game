class_name DistrictKit
extends RefCounted

# Tile, tint, repeat per metre, roughness, metallic.
const SURFACES := {
	"snow":["snow","ecf4ff",0.26,0.89,0],
	"asphalt":["stone","444955",0.5,0.81,0],
	"concrete":["stone","b9b6b1",0.29,0.94,0],
	"green":["paint","577264",0.5,0.78,0],
	"plaster":["stone","f1dcbc",0.4,0.9,0],
	"brick":["brick","995e50",0.7,0.95,0],
	"wood":["timber","995d39",0.6,0.73,0],
	"iron":["paint","504946",0.7,0.72,0.34],
	"glass":["stone","44526a",0.38,0.24,0.15],
	"ice":["snow","a9bfd2",0.4,0.35,0],
	"wallpaper":["paper","e3bc99",0.41,0.89,0],
	"frame":["paint","c5bdb1",0.7,0.76,0],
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
		m.normal_scale = 0.74
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE * p[2]
	if key in ["bulb","lit"]:
		m.emission_enabled = true
		m.emission = m.albedo_color
		m.emission_energy_multiplier = 2.4 if key == "bulb" else 0.54
	return m

func part(key: String, kind: String) -> PrimitiveMesh:
	var id := key + kind
	if not parts.has(id):
		var mesh: PrimitiveMesh
		match kind:
			"round":
				mesh = SphereMesh.new()
				mesh.radial_segments = 10
				mesh.rings = 4
				mesh.height = 1.0
			"pipe","twig":
				mesh = CylinderMesh.new()
				mesh.rings = 0
				mesh.radial_segments = 5 if kind=="twig" else 10
				mesh.cap_top = kind!="twig"
				mesh.cap_bottom = kind!="twig"
				mesh.top_radius = 0.5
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
	if kind=="twig" and key=="iron" and size.x<0.03:
		var cell := Vector2i(floori(pos.x/12),floori(pos.z/12))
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

func label3(text: String,pos: Vector3,scale: float, color := Color("291e18")) -> void:
	var sign := Label3D.new()
	sign.text = text
	sign.font = preload("res://assets/fonts/Oswald.ttf")
	sign.font_size = 64
	sign.pixel_size = scale/64
	sign.modulate = color
	sign.outline_size = 0
	root.add_child(sign)
	sign.transform = frame * Transform3D(Basis.IDENTITY,pos)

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

func halo(pos: Vector3, radius: float) -> void:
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

func item(id: String, type: String, pos: Vector3) -> Fixture:
	var f := Fixture.new()
	f.setup(id,type,player)
	root.add_child(f)
	f.position = pos
	fixtures[id] = f
	return f

func flush() -> void:
	for mesh: PrimitiveMesh in batches:
		batch(mesh,batches[mesh])
	for cell: Vector2i in detail:
		var node := batch(part("iron","twig"),detail[cell])
		node.visibility_range_end = 29
		node.visibility_range_end_margin = 2
	batches.clear()
	detail.clear()

func batch(mesh: PrimitiveMesh, transforms: Array) -> MultiMeshInstance3D:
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
