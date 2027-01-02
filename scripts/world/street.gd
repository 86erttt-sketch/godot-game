class_name Street
extends RefCounted

var k: DistrictKit

var steel := ExteriorMesh.new()
var timber := ExteriorMesh.new()
var siding := ExteriorMesh.new()

func _init(kit: DistrictKit, palette: ExteriorPalette) -> void:
	k = kit
	WinterStreet.new(k,palette)
	for side: int in [-1,1]:
		k.frame = Transform3D(Basis(Vector3.UP,-side*PI/2),Vector3(18*side,0,20))
		PanelBlock.new(k,palette,false,"East" if side==1 else "West")
		k.frame = Transform3D.IDENTITY
		for i in 5:
			tree(Vector3(side * k.rng.randf_range(7.5,16),0,3+i*8),k.rng.randf_range(4.5,8))
		for i in 52:
			var p := Vector3(side*k.rng.randf_range(6,16),0,i*0.76)
			k.rng.randf_range(0.52,1.8)
			# Consume the original radius sample to keep every branch and window in place.
			if i%2 == 0:
				for j in 5:
					var v := Vector3(rand_range(),k.rng.randf_range(0.32,0.91),rand_range())
					k.rod("bark",p,p+v,0.023)
					k.rod("bark",p+v*0.55,p+v+Vector3(rand_range()*0.43,0.09,rand_range()*0.48),0.012)
		for i in 3:
			post(Vector3(3.44*side,0,7+i*13))
	PanelBlock.new(k,palette,true,"Block17")
	k.frame = Transform3D(Basis(Vector3.UP,PI),Vector3(0,0,53))
	PanelBlock.new(k,palette,false,"North")
	k.frame = Transform3D.IDENTITY
	for x in range(-18,18,3):
		var mid := Vector3(x+1.5,1.32,40)
		k.collider(k.solids,Transform3D(Basis.IDENTITY,mid),Vector3(3,2.64,.16))
		siding.box(mid,Vector3(2.98,2.64,.16),Color(.66,.83,.80),Vector2(x*.74,.0))
		steel.box(Vector3(x,1.4,40),Vector3(.15,2.8,.27))
		k.box("snow",x+1.5,2.68,40,3,0.08,0.28)
	for x in [-6,6]:
		for z in range(13,31,2):
			steel.box(Vector3(x,.43,z),Vector3(.07,.86,.07))
			steel.box(Vector3(x,.75,z+1),Vector3(.055,.07,2))
			k.rod("green",Vector3(x,0.1,z),Vector3(x,0.76,z+2),0.035)
		k.collider(k.solids,Transform3D(Basis.IDENTITY,Vector3(x,0.41,22)),Vector3(0.1,0.82,18))
	k.box("iron",-3.45,1.15,25,0.08,2.3,0.08,true)
	k.build("red",Vector3(-3.45,2.25,25),Vector3(0.68,0.065,0.68),false,Basis(Vector3.RIGHT,PI/2),"pipe")
	k.box("note",-3.45,2.25,25.04,0.53,0.14,0.02)
	k.prop(preload("res://scenes/props/metal_trash_can.tscn"),Vector3(-6.47,0,4),-0.18)
	for i in 14:
		var a := i*1.42
		var b := a+1.42
		k.rod("dark",Vector3(a-10,7.2-1.4*sin(i*PI/14),8),Vector3(b-10,7.2-1.4*sin((i+1)*PI/14),8),0.024)
	var bench_pos := Vector3(-4.6,0.034,0.9)
	k.prop(preload("res://scenes/props/painted_wooden_bench.tscn"),bench_pos,-0.13)
	bench(Vector3(8,0,12))
	swing()
	k.prop(preload("res://scenes/props/covered_car.tscn"),Vector3(2.32,0,17),-0.045)
	car(Vector3(-2.45,0,34))
	const STICKS := preload("res://scenes/props/dry_branches_medium_01.tscn")
	k.prop(STICKS,Vector3(-5.07,0.042,14.7),0.38)
	k.prop(STICKS,Vector3(5.15,0.042,22.4),-1.08).scale = Vector3.ONE*0.81
	steel.finish(k.root,palette,"wear","Railings")
	siding.finish(k.root,palette,"sheet","Fence")
	timber.finish(k.root,palette,"boards","Seats")

func rand_range() -> float:
	return k.rng.randf_range(-0.49,0.49)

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
		timber.box(p+Vector3(0,.48,i*.17-.17),Vector3(2,.055,.15),Color.WHITE,Vector2(0,i*.15))
		timber.box(p+Vector3(0,.66+i*.15,-.2),Vector3(2,.13,.06),Color.WHITE,Vector2(0,.5+i*.15))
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
		var seat := Vector3(x,.5,5)
		k.collider(k.solids,Transform3D(Basis.IDENTITY,seat),Vector3(.7,.075,.36))
		timber.box(seat,Vector3(.7,.075,.36),Color(.82,.78,.70))
		k.box("snow",x,0.56,5,0.69,0.05,0.35)

func car(p: Vector3) -> void:
	k.frame.origin = p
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
