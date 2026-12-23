class_name Street
extends RefCounted

var k: DistrictKit

func _init(kit: DistrictKit) -> void:
	k = kit
	k.box("snow",0,-0.16,15,85,0.32,95,true)
	k.box("asphalt",0,0.001,20,6.8,0.004,40)
	k.box("snow",0,0.006,20,6.72,0.006,40)
	for side in [-1,1]:
		k.box("ice",1.01*side,0.012,20,0.38,0.005,40)
		for j in 3:
			k.box("concrete",(1.01+j*0.11)*side,0.016,20,0.028,0.004,40)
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
			k.build("snow",p,Vector3(r*1.6,0.23+r*0.12,r),false,Basis.IDENTITY,"round")
			if i%2 == 0:
				for j in 9:
					k.rod("iron",p,p+Vector3(rand_range(),k.rng.randf_range(0.32,0.91),rand_range()),0.017)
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
	bench(Vector3(-5,0,4))
	bench(Vector3(8,0,12))
	swing()
	car(Vector3(2.45,0,17))
	car(Vector3(-2.45,0,34))

	# Shallow windblown banks break the straight edge of the road.
	for j in 96:
		var side := 1 if j%2==0 else -1
		var point := Vector3((3.5+rand_range()*0.43)*side,-0.05,0.41*j)
		k.build("snow",point,Vector3(0.57+rand_range(),0.18+absf(rand_range())*0.28,1.3+rand_range()),false,Basis.IDENTITY,"round")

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
		k.box("bulb",0,2.36,0.38,0.34,0.11,0.2)
		k.halo(Vector3(0,2.3,0.49),0.52)
		k.lamp(Vector3(0,2.19,0.65),4.8,2.35)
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
			k.box("lit" if k.rng.randf()<0.105 else "glass",x,y,0.111,1.64,1.48,0.05)
			k.box("frame",x-0.21,y,0.15,0.065,1.48,0.06)
			k.box("frame",x,y+0.38,0.15,1.68,0.056,0.06)
			k.box("snow",x,y-0.76,0.17,1.87,0.075,0.32)
			if i%3==1 and floor_id>0:
				k.box("concrete",x,y-1.22,0.6,2.8,0.16,1.25)
				k.box("green",x,y-0.69,1.17,2.79,0.96,0.11)
				for s in [-1,1]:
					k.box("green",x+s*1.34,y-0.69,0.59,0.1,0.96,1.14)
				k.box("snow",x,y-0.18,1.19,2.8,0.08,0.14)
	k.box("snow",0,15.48,0,36,0.17,0.8)

func tree(p: Vector3,h: float) -> void:
	k.collider(k.solids,Transform3D(Basis.IDENTITY,p+Vector3.UP*h/2),Vector3(0.28,h,0.28))
	branch(p,Vector3.UP*h*0.48,0.24,4)

func branch(p: Vector3,v: Vector3,r: float,n: int) -> void:
	k.rod("iron",p,p+v,r)
	if n>0:
		for j in 3:
			var d := Vector3(rand_range(),k.rng.randf_range(0.15,0.7),rand_range()).normalized()
			branch(p+v,d*v.length()*0.66,r*0.55,n-1)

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
	k.box("green",0,0.64,0,1.72,0.66,4.2,true)
	k.box("snow",0,0.99,0,1.74,0.1,4.16)
	k.box("glass",0,1.27,0,1.52,0.53,2.3,true)
	k.box("snow",0,1.57,0,1.56,0.12,2.34)
	for s in [-1,1]:
		k.box("iron",s*0.76,1.27,0,0.06,0.48,0.09)
		k.box("iron",0,0.39,s*2.12,1.79,0.12,0.13)
		k.box("frame",0,0.61,s*2.11,0.56,0.16,0.04)
		for j in [-1,1]:
			k.build("dark",Vector3(j*0.79,0.35,s*1.29),Vector3(0.67,0.24,0.67),false,Basis(Vector3.FORWARD,PI/2),"pipe")
			k.box("red" if s>0 else "frame",j*0.61,0.71,s*2.11,0.44,0.21,0.07)
	k.frame = Transform3D.IDENTITY
