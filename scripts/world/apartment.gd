class_name Apartment
extends RefCounted

var k: DistrictKit

func _init(kit: DistrictKit) -> void:
	k = kit
	door("entry",0,0,"green")
	door("flat",0.84,-6.5,"wood")
	for s in [-1,1]:
		k.box("plaster",s*2.7,1.9,-3.3,0.2,3.8,6.6,true)
		k.box("green",s*2.58,0.83,-3.2,0.06,1.66,6.4)
		k.box("plaster",s*1.775,2.1,-6.5,2.05,3,0.24,true)
		k.box("green",s*1.775,1.47,-6.36,2.05,1.28,0.06)
		k.box("wallpaper",s*2.7,2.34,-9.85,0.2,3,6.7,true)
	k.box("concrete",0,3.13,-3.31,5.4,0.14,6.38,true)
	k.box("plaster",0,3.25,-6.5,5.6,0.5,0.28,true)
	k.box("wood",0,0.72,-9.85,5.6,0.24,6.8,true)
	k.box("plaster",0,3.71,-9.85,5.6,0.23,6.8,true)
	k.box("wallpaper",0,2.18,-13.1,5.6,3.1,0.2,true)
	k.box("concrete",0,0.42,-5.27,5.34,0.84,2.5,true)
	k.box("concrete",0,-0.05,-1,5.32,0.11,2,true)
	# Six risers and one smooth collision ramp. The rail keeps players on the flight.
	for i in 6:
		k.box("concrete",0,(i+1)*0.07,-2.17-i*0.34,5.21,(i+1)*0.14,0.34)
		k.box("frame",0,(i+1)*0.14,-2.02-i*0.34,5.2,0.016,0.036)
		k.box("iron",-1.27,0.57+i*0.14,-2.17-i*0.34,0.046,0.98,0.046)
	var slope := atan2(0.84,2.04)
	var ramp := Transform3D(Basis(Vector3.RIGHT,slope),Vector3(0,0.42,-3.02))
	k.collider(k.solids,ramp.translated_local(Vector3.DOWN*0.06),Vector3(5.2,0.12,2.21))
	k.collider(k.solids,ramp.translated_local(Vector3(-1.27,0.48,0)),Vector3(0.09,1,2.16))
	k.rod("wood",Vector3(-1.27,1,-2),Vector3(-1.27,1.84,-4.04),0.09)
	for i in 4:
		for j in 3:
			k.box("green",-2.47,1.15+j*0.27,-0.56-i*0.36,0.17,0.25,0.34,true)
			k.box("dark",-2.38,1.22+j*0.27,-0.56-i*0.36,0.01,0.035,0.25)
	k.halo(Vector3(0,2.88,-4.5),0.4)
	k.box("bulb",0,3,-4.5,0.37,0.09,0.36)
	k.lamp(Vector3(0,2.86,-4.5),4.6,2.1)
	k.label3("41",Vector3(1.13,2.51,-6.34),0.25)
	furnish()

func door(id: String, floor_y: float,z: float,key: String) -> void:
	var f := k.item(id,"door",Vector3(-0.55,floor_y,z))
	k.build(key,Vector3(0.55,1.09,0),Vector3(1.09,2.18,0.09),true,Basis.IDENTITY,"box",f)
	for s in [-1,1]:
		k.box("iron",s*0.65,1.1+floor_y,z,0.2,2.2,0.37,true)
		k.build("iron",Vector3(0.92,1,0.093*s),Vector3(0.22,0.052,0.09),false,Basis.IDENTITY,"box",f)
		for y in [0.19,1.95]:
			k.build("iron",Vector3(0.55,y,0.05*s),Vector3(1.04,0.04,0.02),false,Basis.IDENTITY,"box",f)

func furnish() -> void:
	k.box("glass",0,2.46,-12.96,2.25,1.69,0.085)
	for x in [-1.12,-0.36,0.36,1.12]:
		k.box("frame",x,2.46,-12.89,0.08,1.76,0.09)
	for y in [1.61,2.87,3.31]:
		k.box("frame",0,y,-12.89,2.32,0.08,0.09)
	for i in 16:
		k.box("frame",-0.88+i*0.115,1.22,-12.82,0.09,0.63,0.21,true)
	for s in [-1,1]:
		for i in 8:
			k.box("red",s*(1.17+0.07*i),2.18,-12.77+0.05*(i%2),0.074,2.44,0.07)
	k.lamp(Vector3(0,2.34,-12.44),4,0.95,Color("79aaff"))
	k.box("rug",-0.44,0.844,-9.88,3.32,0.008,4.52)
	for x in [-2,1.12]:
		k.box("wood",x,0.85,-9.88,0.047,0.006,4.42)
	k.box("green",-2.01,1.1,-10.13,1.12,0.53,2.52,true)
	k.box("green",-2.41,1.55,-10.13,0.32,0.85,2.53,true)
	for z in [-9.03,-11.23]:
		k.box("green",-1.94,1.42,z,1.07,0.41,0.29,true)
	for i in 3:
		k.box("green",-1.85,1.38,-9.5-i*0.64,0.93,0.15,0.62)
	k.box("wood",2.3,1.81,-8.32,0.57,1.94,1.93,true)
	for i in 19:
		k.box(["red","iron","green","wood"][i%4],2.16,1.93,-7.51-i*0.09,0.38,0.29+0.045*(i%3),0.079)
	for y in [1.71,2.14,2.7]:
		k.box("wood",2.16,y,-8.32,0.48,0.09,1.96)
	k.box("wood",0.85,1.6,-10.94,2.16,0.09,0.99,true)
	for x in [-0.12,1.82]:
		for z in [-10.54,-11.34]:
			k.box("wood",x,1.21,z,0.09,0.74,0.09,true)
	var lamp := k.item("switch","lamp",Vector3(1.03,2.17,-6.65))
	k.build("frame",Vector3.ZERO,Vector3(0.16,0.23,0.08),false,Basis.IDENTITY,"box",lamp)
	k.collider(lamp,Transform3D.IDENTITY,Vector3(0.32,0.4,0.15))
	k.box("dark",1.03,2.17,-6.7,0.08,0.14,0.04)
	k.rod("iron",Vector3(1.67,1.66,-11),Vector3(1.67,2.37,-11),0.047)
	k.build("wood",Vector3(1.67,2.39,-11),Vector3(0.54,0.29,0.54),false,Basis.IDENTITY,"pipe")
	lamp.effect = k.lamp(Vector3(1.56,2.12,-10.91),5.8,2.55)
	k.build("bulb",Vector3(0.11,0.12,-0.09),Vector3(0.31,0.09,0.31),false,Basis.IDENTITY,"pipe",lamp.effect)
	lamp.restore(true)
	var radio := k.item("receiver","radio",Vector3(0.42,1.906,-11.01))
	k.build("wood",Vector3.ZERO,Vector3(0.92,0.52,0.38),true,Basis.IDENTITY,"box",radio)
	k.box("dark",0.42,1.91,-10.809,0.85,0.45,0.03)
	for i in 18:
		k.box("wood",0.238,1.71+i*0.023,-10.785,0.44,0.009,0.019)
	k.box("glass",0.65,2,-10.785,0.32,0.14,0.02)
	for i in 17:
		k.box("note",0.51+i*0.017,2,-10.77,0.004,0.026 if i%4 else 0.06,0.008)
	for x in [0.548,0.73]:
		k.build("iron",Vector3(x,1.82,-10.77),Vector3(0.115,0.08,0.115),false,Basis(Vector3.RIGHT,PI/2),"pipe")
	radio.effect = k.build("bulb",Vector3(0.25,0.09,0.25),Vector3(0.009,0.116,0.01),false,Basis.IDENTITY,"box",radio)
	radio.effect.hide()
	var note := k.item("letter","note",Vector3(1.14,1.652,-10.71))
	k.build("note",Vector3.ZERO,Vector3(0.34,0.009,0.44),false,Basis.IDENTITY,"box",note)
	k.collider(note,Transform3D.IDENTITY,Vector3(0.41,0.085,0.49))
	for i in 9:
		k.box("iron",1.13,1.658,-10.86+i*0.028,0.25-0.017*(i%4),0.002,0.005)
	var tape := k.item("tape","inspect",Vector3(0.16,1.67,-10.62))
	k.build("dark",Vector3.ZERO,Vector3(0.21,0.04,0.13),true,Basis.IDENTITY,"box",tape)
	k.box("frame",0.16,1.693,-10.62,0.18,0.008,0.081)
	for x in [0.115,0.205]:
		k.build("dark",Vector3(x,1.7,-10.62),Vector3(0.04,0.008,0.04),false,Basis.IDENTITY,"pipe")
