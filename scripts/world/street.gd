class_name Street
extends RefCounted

var k: DistrictKit

func _init(kit: DistrictKit) -> void:
	k = kit
	k.box("snow",0,-0.16,15,85,0.32,95,true)
	k.box("asphalt",0,0.001,20,6.8,0.004,40)
	k.box("road",0,0.006,20,6.72,0.006,40)
	for side in [-1,1]:
		k.box("concrete",4.55*side,0.01,20,2.1,0.03,40)
		for i in 20:
			k.box("ice",4.55*side,0.028,i*2+1,2.08,0.012,1.98)
		k.frame = Transform3D(Basis(Vector3.UP,-side*PI/2),Vector3(18*side,0,20))
		facade(false)
		k.frame = Transform3D.IDENTITY
		for i in 5:
			tree(Vector3(side * k.rng.randf_range(7.5,16),0,3+i*8),k.rng.randf_range(4.5,8))
		for i in 52:
			var p := Vector3(side*k.rng.randf_range(6,16),0,i*0.76)
			var r := k.rng.randf_range(0.52,1.8)
			# Keep a thin bed of snow under the fallen limbs at the kerb.
			var drift_height := 0.13+r*0.09
			var distance := absf(p.z-(14.7 if side<0 else 22.4))
			if absf(p.x)-r*1.35 < 5.9 and distance < 0.88+r*1.11:
				drift_height = 0.09
			k.build("snow",p,Vector3(r*2.7,drift_height,r*2.22),false,Basis.IDENTITY,"round")
			if i%2 == 0:
				for j in 5:
					var v := Vector3(rand_range(),k.rng.randf_range(0.32,0.91),rand_range())
					k.rod("bark",p,p+v,0.023)
					k.rod("bark",p+v*0.55,p+v+Vector3(rand_range()*0.43,0.09,rand_range()*0.48),0.012)
		for i in 3:
			post(Vector3(3.44*side,0,7+i*13))
	facade(true)
	k.frame = Transform3D(Basis(Vector3.UP,PI),Vector3(0,0,53))
	facade(false)
	k.frame = Transform3D.IDENTITY
	for x in range(-18,18,3):
		k.box("green",x+1.5,1.32,40,3,2.64,0.16,true)
		k.box("iron",x,1.4,40,0.15,2.8,0.27)
		k.box("snow",x+1.5,2.68,40,3,0.08,0.28)
	for x in [-6,6]:
		for z in range(13,31,2):
			k.box("iron",x,0.43,z,0.07,0.86,0.07)
			k.box("green",x,0.75,z+1,0.055,0.07,2)
			k.rod("green",Vector3(x,0.1,z),Vector3(x,0.76,z+2),0.035)
		k.collider(k.solids,Transform3D(Basis.IDENTITY,Vector3(x,0.41,22)),Vector3(0.1,0.82,18))
	k.box("iron",-3.45,1.15,25,0.08,2.3,0.08,true)
	k.build("red",Vector3(-3.45,2.25,25),Vector3(0.68,0.065,0.68),false,Basis(Vector3.RIGHT,PI/2),"pipe")
	k.box("note",-3.45,2.25,25.04,0.53,0.14,0.02)
	k.prop(preload("res://scenes/props/metal_trash_can.tscn"),Vector3(-6.47,0,4),-0.18)
	k.contact(Vector3(-6.47,0.006,4),0.98,0.96)
	for i in 14:
		var a := i*1.42
		var b := a+1.42
		k.rod("dark",Vector3(a-10,7.2-1.4*sin(i*PI/14),8),Vector3(b-10,7.2-1.4*sin((i+1)*PI/14),8),0.024)
	var bench_pos := Vector3(-4.6,0.034,0.9)
	k.prop(preload("res://scenes/props/painted_wooden_bench.tscn"),bench_pos,-0.13)
	k.contact(bench_pos+Vector3.UP*0.006,1.85,1.02)
	bench(Vector3(8,0,12))
	swing()
	k.prop(preload("res://scenes/props/covered_car.tscn"),Vector3(2.32,0,17),-0.045)
	k.contact(Vector3(2.32,0.018,17),3.25,6.65)
	car(Vector3(-2.45,0,34))
	const STICKS := preload("res://scenes/props/dry_branches_medium_01.tscn")
	k.prop(STICKS,Vector3(-5.07,0.042,14.7),0.38)
	k.prop(STICKS,Vector3(5.15,0.042,22.4),-1.08).scale = Vector3.ONE*0.81
	snowbanks()

# One continuous surface per roadside, with shared vertices and continuous normals.
# World-space positions avoid nearly flat, intersecting sphere instances under the beam.
func snowbanks() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mat := k.material("snow")
	mat.normal_scale = 0.21
	mat.roughness = 0.94
	mat.metallic_specular = 0.21
	surface.set_material(mat)
	const WIDTH := 11
	const LENGTH := 151
	for edge in 2:
		var side := 2*edge-1
		for row in LENGTH:
			var z := 0.35 + row*0.26
			var x := side*(3.52+0.07*sin(2.1*z)+0.04*sin(4*z))
			var width := 0.68+0.09*cos(1.91*z+side)
			var height := 0.21+0.055*sin(1.59*z+side)+0.032*cos(3.2*z)
			height *= smoothstep(0.35,1.7,z)*(1.0-smoothstep(38,39.35,z))
			for j in WIDTH:
				var t := j*0.2-1.0
				var y := height*pow(1.0-t*t,2.0)*(1.0+0.07*cos(j*1.3+z*2.7))-0.015
				var v := Vector3(x+t*width,y,z)
				surface.set_uv(Vector2(v.x,v.z)*0.45)
				surface.add_vertex(v)
				if j and row:
					var i := (edge*LENGTH+row)*WIDTH+j
					for idx in [i-WIDTH-1,i-WIDTH,i-1,i-1,i-WIDTH,i]:
						surface.add_index(idx)
	surface.generate_normals()
	surface.generate_tangents()
	var banks := MeshInstance3D.new()
	banks.name = "PloughedSnow"
	banks.mesh = surface.commit()
	k.root.add_child(banks)

func rand_range() -> float:
	return k.rng.randf_range(-0.49,0.49)

func facade(main: bool) -> void:
	var finish := "concrete" if main else "plaster"
	if main:
		for s in [-1,1]:
			k.box(finish,s*10.4,1.6,-0.35,15.2,3.2,0.7,true)
			k.box("green",s*10.4,0.42,0.01,15.2,0.84,0.05)
			k.box(finish,s*1.775,1.55,-0.15,2.05,3.1,0.3,true)
		k.box("concrete",0,2.76,-0.15,1.5,1.12,0.3,true)
		k.box("concrete",0,3.16,-0.15,5.6,0.28,0.3,true)
		k.label3("17",Vector3(-1.32,1.72,0.03),0.68,Color("641e14"))
		k.box("concrete",0,2.56,0.78,3.7,0.2,1.65,true)
		k.box("snow",0,2.73,0.78,3.8,0.15,1.7)
		var bracket := Vector3(-0.99,2.18,0.004)
		var fixture := k.prop(preload("res://scenes/props/industrial_wall_lamp.tscn"),bracket)
		var light := k.lamp(bracket+Vector3(0,-0.09,0.46),4.2,1.78)
		var halo := k.halo(bracket+Vector3(0,0,0.155),0.36)
		fixture.bind_light(light,halo)
		k.box("brick",0,9.3,-3.18,36,12.2,6.36,true)
	else:
		k.box(finish,0,7.7,-3.0,41,15.4,6,true)
		k.box("green",0,0.45,0.02,41,0.9,0.08)
	for floor_id in 5:
		var y := 1.88+floor_id*3.0
		k.box("iron",0,y+1.29,0.024,36,0.04,0.05)
		for i in range(-4,5):
			var x := i*4.0
			k.box("iron",x+2,y,0.02,0.035,3,0.04)
			if main and floor_id==0 and i==0:
				continue
			k.box("dark",x,y,0.04,1.81,1.64,0.12)
			var variant := k.rng.randi_range(0,31)
			var pane := "lit" if variant<4 else ("cool" if variant==4 else "glass")
			k.box(pane,x,y,0.111,1.64,1.48,0.05)
			if floor_id < 3:
				for side in [-1,1]:
					k.box(finish,x+side*0.89,y,0.14,0.12,1.68,0.29)
				k.box(finish,x,y+0.81,0.14,1.89,0.12,0.29)
				if variant%3==0:
					k.box("velvet",x+0.66,y,0.14,0.29,1.43,0.008)
				if variant%4==0:
					k.box("iron",x-0.7,y-1.0,0.038,0.095,0.37,0.014)
			k.box("frame",x-0.21 if variant%2 else x+0.27,y,0.15,0.065,1.48,0.06)
			k.box("frame",x,y+0.38,0.15,1.68,0.056,0.06)
			k.box("snow",x,y-0.76,0.17,1.87,0.075,0.32)
			if i%3==1 and floor_id>0:
				k.box("concrete",x,y-1.22,0.6,2.8,0.16,1.25)
				k.box("green",x,y-0.69,1.17,2.79,0.96,0.11)
				for s in [-1,1]:
					k.box("green",x+s*1.34,y-0.69,0.59,0.1,0.96,1.14)
				k.box("snow",x,y-0.18,1.19,2.8,0.08,0.14)
	for x in [-10.2,6.21,14.18]:
		k.rod("iron",Vector3(x,0.62,0.22),Vector3(x,15.5,0.22),0.144)
		k.rod("iron",Vector3(x,0.62,0.22),Vector3(x,0.33,0.5),0.16)
		for i in 5:
			k.box("chrome",x,i*3+1,0.2,0.19,0.052,0.17)
	k.box("snow",0,15.48,0,36,0.17,0.8)

func tree(p: Vector3,h: float) -> void:
	k.collider(k.solids,Transform3D(Basis.IDENTITY,p+Vector3.UP*h/2),Vector3(0.28,h,0.28))
	branch(p,Vector3.UP*h*0.48,0.24,4)
	# Root flare and the uneven lower scaffold of dormant deciduous trees.
	for i in 5:
		var radial := Vector3(cos(2.4*i+p.z),0,sin(2.4*i+p.z))
		k.rod("bark",p+radial*0.32,p+Vector3.UP*(0.3+i*.06),0.105)
		var fork := p+Vector3.UP*h*(0.26+0.039*i)
		var end := fork+radial*h*0.19+Vector3.UP*h*0.13
		k.rod("bark",fork,end,0.072)
		k.rod("bark",end,end+radial*0.52+Vector3.UP*0.82,0.035)
		k.rod("bark",end,end+radial.rotated(Vector3.UP,0.73)*0.73+Vector3.UP*0.31,0.023)

func branch(p: Vector3,v: Vector3,r: float,n: int) -> void:
	k.rod("bark",p,p+v,r)
	if n>0:
		for j in 3:
			var d := Vector3(rand_range(),k.rng.randf_range(0.15,0.7),rand_range()).normalized()
			var growth := (v.normalized()*0.55+d).normalized()
			branch(p+v*k.rng.randf_range(0.76,1.0),growth*v.length()*k.rng.randf_range(0.54,0.78),r*0.56,n-1)

func post(p: Vector3) -> void:
	var x := p.x-signf(p.x)
	k.build("iron",p+Vector3.UP*2.7,Vector3(0.17,5.4,0.17),true,Basis.IDENTITY,"pipe")
	k.rod("iron",p+Vector3.UP*5.2,Vector3(x,5.52,p.z),0.105)
	k.box("iron",x,5.45,p.z,0.61,0.16,0.38)
	k.box("bulb",x,5.34,p.z,0.49,0.085,0.31)
	k.halo(Vector3(x,5.22,p.z),1.08)
	k.lamp(Vector3(x,5.02,p.z),8.1,2.7)

func bench(p: Vector3) -> void:
	k.frame.origin = p
	for s in [-1,1]:
		k.box("iron",s*0.79,0.24,0,0.075,0.48,0.51)
		k.box("iron",s*0.79,0.56,-0.24,0.067,0.85,0.067)
	for i in 3:
		k.box("wood",0,0.48,i*0.17-0.17,2,0.055,0.15)
		k.box("wood",0,0.66+i*0.15,-0.2,2,0.13,0.06)
	k.box("snow",0,0.53,0,2,0.05,0.48)
	k.box("snow",0,1.04,-0.21,2.02,0.055,0.12)
	k.collider(k.solids,Transform3D(Basis.IDENTITY,p+Vector3.UP*0.5),Vector3(2,1,0.55))
	k.frame = Transform3D.IDENTITY

func swing() -> void:
	for x in [5,8]:
		for s in [-1,1]:
			k.rod("red",Vector3(x,0,5+s),Vector3(x,2.6,5),0.09)
		k.collider(k.solids,Transform3D(Basis.IDENTITY,Vector3(x,1.3,5)),Vector3(0.12,2.6,1.7))
	k.box("iron",6.5,2.6,5,3.25,0.12,0.12,true)
	for x in [5.78,7.22]:
		for s in [-1,1]:
			k.box("iron",x+0.29*s,1.54,5,0.025,2.08,0.025)
		k.box("wood",x,0.5,5,0.7,0.075,0.36,true)
		k.box("snow",x,0.56,5,0.69,0.05,0.35)

func car(p: Vector3) -> void:
	k.frame.origin = p
	k.contact(Vector3(0,0.013,0),3.7,6.6)
	var paint := "enamel" if p.x>0 else "green"
	k.build(paint,Vector3(0,0.64,0),Vector3(1.77,0.58,4.32),true,Basis.IDENTITY,"bevel")
	k.build("glass",Vector3(0,1.16,0.12),Vector3(1.68,0.55,2.77),true,Basis.IDENTITY,"cabin")
	k.build("snow",Vector3(0,1.46,0.12),Vector3(1.52,0.13,1.99),false,Basis.IDENTITY,"cushion")
	for s in [-1,1]:
		k.build("snow",Vector3(0,0.936,s*1.74),Vector3(1.68,0.088,0.79),false,Basis.IDENTITY,"bevel")
		k.build("iron",Vector3(0,0.39,s*2.14),Vector3(1.81,0.14,0.16),false,Basis.IDENTITY,"bevel")
		k.box("chrome",0,0.48,s*2.205,1.69,0.033,0.042)
		k.box("frame",0,0.61,s*2.17,0.5,0.13,0.04)
		k.box("iron",s*0.89,0.49,0,0.02,0.045,1.92)
		k.box("dark",s*0.887,0.68,0.12,0.01,0.44,0.018)
		k.rod(paint,Vector3(s*0.84,0.9,0.12),Vector3(s*0.72,1.43,0.12),0.094)
		k.build(paint,Vector3(s*0.94,1.02,-0.94),Vector3(0.23,0.12,0.15),false,Basis.IDENTITY,"bevel")
		for j in [-1,1]:
			k.box("chrome",s*0.89,0.802,j*0.51+0.25,0.038,0.038,0.17)
			k.rod(paint,Vector3(s*0.81,0.91,j*1.33+0.12),Vector3(s*0.69,1.435,j*0.85+0.12),0.085)
			var axle := Basis(Vector3.FORWARD,PI/2)
			k.build("dark",Vector3(j*0.84,0.36,s*1.33),Vector3(0.72,0.21,0.72),false,axle,"pipe")
			k.build("chrome",Vector3(j*0.95,0.36,s*1.33),Vector3(0.41,0.02,0.41),false,axle,"pipe")
			k.build("iron",Vector3(j*0.969,0.36,s*1.33),Vector3(0.22,0.02,0.22),false,axle,"pipe")
			for i in 10:
				var a := i*PI/10
				var b := a+PI/10
				k.rod(paint,Vector3(j*0.894,0.36+0.4*sin(a),s*1.33+0.4*cos(a)),Vector3(j*0.894,0.36+0.4*sin(b),s*1.33+0.4*cos(b)),0.067)
			k.build("snow",Vector3(j*0.94,0,s*1.33),Vector3(0.63,0.19,1.13),false,Basis.IDENTITY,"round")
			k.box("red" if s>0 else "frame",j*0.59,0.68,s*2.156,0.42,0.16,0.038)
	k.frame = Transform3D.IDENTITY
