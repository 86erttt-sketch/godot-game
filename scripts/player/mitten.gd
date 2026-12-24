extends MeshInstance3D
## Right winter glove in lamp coordinates (mm). A static grip needs no skeleton.
const SEGMENTS := 16
const CLOTH := preload("res://assets/textures/cloth.png")
const WEAVE := preload("res://assets/textures/cloth_normal.png")
var tool := SurfaceTool.new()
var vertex_count := 0

func _ready() -> void:
	var model := ArrayMesh.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Palm heel, thenar pad and the arc of the metacarpals.
	loft([[-11,-9,-64,21,15],[-12,9,-52,32,23],[-15,33,-40,38,21],
		[-19,55,-32,37,18],[-22,74,-29,33,16],[-24,88,-27,24,13],
		[-25,98,-26,13,10],[-25,102,-26,1,1]],Vector3.RIGHT)
	loft([[-38,14,-24,5,5],[-40,24,-18,14,17],[-42,45,-11,15,20],
		[-43,70,-8,14,20],[-41,89,-6,12,16],[-38,98,-4,4,5]],Vector3.FORWARD)
	# Fingers curl around the side seam and across the front above the glass.
	for i in 4:
		var y := 94.0-18*i
		var r := [10.8,11.0,10.2,9.0][i] as float
		var tip := [19,23,13,-21][i] as int
		loft([[-39,y,-15,r,r],[-45,y,-4,r*1.1,r],[-46,y,9,r,r],
			[-42,y,20,r,r],[-36,y+1,26,r*0.91,r*0.9],
			[-28,y+1,30,r,r],[lerpf(-28,tip,0.42),y,31,r*0.93,r*0.92],
			[tip-3,y-2,30,r*0.91,r*0.85],[tip+2,y-2,29,r*0.74,r*0.71],
			[tip+5,y-2,28,1,1]],Vector3.UP)
	# Opposing thumb on the back of the case, with a folded knuckle and rounded tip.
	loft([[-8,14,-56,9,10],[4,25,-49,19,17],[16,39,-42,18,16],
		[25,52,-36,14,15],[30,65,-32,13,13],[32,77,-28,12,12],
		[30,87,-27,12,11],[27,93,-27,10,9],[26,97,-26,6,6],
		[25,99,-26,1,1]],Vector3.RIGHT)
	finish(model,Color("584a40"),0.84,5.0)
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	vertex_count = 0
	# Rib-knit cuff, piping and the folds of a padded coat.
	loft([[-12,21,-45,30,22],[-13,17,-49,35,27],[-14,14,-52,36,28],
		[-15,11,-55,34,27],[-16,4,-60,35,28],[-17,-5,-69,37,31],
		[-17,-6,-70,43,35],[-18,-9,-72,45,38],[-19,-14,-77,43,35],
		[-20,-21,-84,49,41],[-22,-35,-101,53,45],[-24,-42,-109,50,45],
		[-26,-53,-126,58,50],[-29,-75,-153,62,54],[-34,-140,-234,67,61]],
		Vector3.RIGHT,true)
	finish(model,Color("384449"),0.96,3.8)
	mesh = model
	tool = null

func finish(model: ArrayMesh, tint: Color, roughness: float, weave_scale: float) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.albedo_texture = CLOTH
	mat.vertex_color_use_as_albedo = true
	mat.roughness = roughness
	mat.normal_enabled = true
	mat.normal_scale = 0.45
	mat.normal_texture = WEAVE
	mat.uv1_scale = Vector3.ONE*weave_scale
	tool.generate_tangents()
	tool.set_material(mat)
	tool.commit(model)

func center(point: Array) -> Vector3:
	return Vector3(point[0],point[1],point[2])

func loft(rings: Array, guide: Vector3, sleeve := false) -> void:
	var distance := 0.0
	for i in rings.size():
		var ring: Array = rings[i]
		var prev: Array = rings[maxi(i-1,0)]
		var next: Array = rings[mini(i+1,rings.size()-1)]
		var span := center(next)-center(prev)
		var axis := span.normalized()
		var v := axis.cross(guide).normalized()
		var u := v.cross(axis)
		distance += center(ring).distance_to(center(prev))
		for j in SEGMENTS+1:
			var angle := TAU*j/SEGMENTS
			var radial: Vector3 = u*cos(angle)*ring[3] + v*sin(angle)*ring[4]
			var taper := (float(next[3])-float(prev[3]))/span.length()
			var normal: Vector3 = (u*cos(angle)/ring[3]+v*sin(angle)/ring[4]).normalized()
			var seam := j%8==0 or (sleeve and i in [2,6,8])
			var tone := 0.57 if seam else (0.78 if i%3==0 else 1.0)
			tool.set_color(Color(tone,tone,tone))
			tool.set_normal((normal-axis*taper).normalized())
			tool.set_uv(Vector2(float(j)/SEGMENTS*ring[3]*TAU,distance)*0.004)
			tool.add_vertex((center(ring)+radial*(1.025 if seam else 1.0))*0.001)
			if i and j:
				var a := vertex_count-SEGMENTS-2
				for idx in [a,vertex_count-1,a+1,a+1,vertex_count-1,vertex_count]:
					tool.add_index(idx)
			vertex_count += 1
