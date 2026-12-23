class_name Apartment
extends RefCounted

var k: DistrictKit

func _init(kit: DistrictKit, landing: Node3D, furniture: Node3D) -> void:
	k = kit
	door("entry",0,0,"enamel")
	# Keep the wall board in the exterior batch, even when the landing is hidden.
	k.box("wood",1.43,1.56,0.089,0.72,0.9,0.08)
	for i in 3:
		k.build("note",Vector3(1.26+i*0.16,1.5+sin(i*4)*0.16,0.14+i*0.008),Vector3(0.245,0.32,0.006),false,Basis(Vector3.FORWARD,i*0.12-0.1))
	k.label3("ОБЪЯВЛЕНИЯ",Vector3(1.43,1.93,0.14),0.072,Color("d8cbb2"))
	k.zone(landing)
	k.prop(preload("res://scenes/props/cardboard_box_01.tscn"),Vector3(2.18,0.005,-1.62),0.26)
	k.prop(preload("res://scenes/props/metal_stool_02.tscn"),Vector3(1.96,0.005,-0.87),-0.4)
	var broom := k.prop(preload("res://scenes/props/wooden_broom.tscn"),Vector3(2.29,0.016,-0.46),PI/2)
	broom.rotate_z(-0.116)
	k.contact(Vector3(1.96,0.009,-0.87),0.93,0.81)
	k.contact(Vector3(2.18,0.009,-1.62),0.84,0.95)
	door("flat",0.84,-6.5,"veneer")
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
	k.build("iron",Vector3(0,3,-4.5),Vector3(0.42,0.1,0.42),false,Basis.IDENTITY,"pipe")
	k.build("bulb",Vector3(0,2.95,-4.5),Vector3(0.35,0.17,0.35),false,Basis.IDENTITY,"round")
	k.box("iron",0,3.027,-2.62,0.036,0.034,3.74)
	for x in [-2.4,-2.24]:
		k.rod("frame",Vector3(x,0.86,-6.24),Vector3(x,3,-6.24),0.105)
		for y in [1.32,2.58]:
			k.box("iron",x,y,-6.24,0.14,0.046,0.14)
	k.box("iron",1.94,2.23,-6.27,0.77,0.91,0.14,true)
	k.box("green",1.94,2.23,-6.188,0.72,0.86,0.04)
	for i in 5:
		k.box("dark",1.94,2.45+i*0.033,-6.16,0.4,0.014,0.01)
	k.rod("iron",Vector3(1.94,2.54,-6.24),Vector3(1.94,3.05,-6.24),0.053)
	k.lamp(Vector3(0,2.86,-4.5),4.6,2.1)
	k.label3("41",Vector3(1.13,2.51,-6.34),0.25)
	k.zone(furniture)
	furnish()

func door(id: String, floor_y: float,z: float,key: String) -> void:
	var f := k.item(id,"door",Vector3(-0.55,floor_y,z))
	k.build(key,Vector3(0.55,1.09,0),Vector3(1.09,2.18,0.09),true,Basis.IDENTITY,"box",f)
	for s in [-1,1]:
		k.box("iron",s*0.65,1.1+floor_y,z,0.2,2.2,0.37,true)
		k.box("veneer" if id=="flat" else "enamel",s*0.639,1.1+floor_y,z+0.192,0.153,2.2,0.036)
		k.build("chrome",Vector3(0.98,0.97,0.06*s),Vector3(0.088,0.25,0.03),false,Basis.IDENTITY,"bevel",f)
		k.build("dark",Vector3(0.98,0.919,0.079*s),Vector3(0.024,0.04,0.01),false,Basis.IDENTITY,"box",f)
		k.build("chrome",Vector3(0.92,1,0.093*s),Vector3(0.22,0.052,0.09),false,Basis.IDENTITY,"box",f)
		for y in [0.19,1.95]:
			k.build("iron",Vector3(0.016,y,0.053*s),Vector3(0.052,0.2,0.052),false,Basis.IDENTITY,"pipe",f)
			k.build("iron",Vector3(0.55,y,0.05*s),Vector3(1.04,0.04,0.02),false,Basis.IDENTITY,"box",f)

	k.box("iron",0,2.164+floor_y,z+0.179,1.47,0.075,0.055)
	if id=="flat":
		k.build("chrome",Vector3(0.55,1.51,0.05),Vector3(0.047,0.047,0.02),false,Basis.IDENTITY,"round",f)
		for y in [0.54,1.49]:
			k.build("veneer",Vector3(0.53,y,0.051),Vector3(0.77,0.74,0.025),false,Basis.IDENTITY,"bevel",f)

func furnish() -> void:
	k.box("cool",0,2.46,-12.96,2.25,1.69,0.085)
	for x in [-1.12,-0.36,0.36,1.12]:
		k.box("frame",x,2.46,-12.89,0.08,1.76,0.09)
	for y in [1.61,2.87,3.31]:
		k.box("frame",0,y,-12.89,2.32,0.08,0.09)
	for i in 16:
		k.box("frame",-0.88+i*0.115,1.22,-12.82,0.09,0.63,0.21,true)
	for s in [-1,1]:
		for i in 9:
			k.build("velvet",Vector3(s*(1.12+0.079*i),2.19,-12.61+0.06*cos(i*2.7)),Vector3(0.136,2.48,0.15),false,Basis.IDENTITY,"pipe")
		k.box("wood",s*2.571,0.92,-9.82,0.049,0.16,6.36)
		k.box("frame",s*0.43,2.36,-12.813,0.033,0.17,0.072)
		for i in 12:
			var h := 0.12+0.085*sin(i*7.14)
			k.build("frost",Vector3(0.086+i*0.087*s,1.62+h/2,-12.91),Vector3(0.14,h,0.02),false,Basis.IDENTITY,"round")
	k.box("frame",0,1.605,-12.76,2.43,0.084,0.43,true)
	k.rod("wood",Vector3(-1.85,3.42,-12.58),Vector3(1.85,3.42,-12.58),0.047)
	k.lamp(Vector3(0,2.34,-12.44),4,0.95,Color("79aaff"))
	k.box("rug",-0.44,0.844,-9.88,3.32,0.008,4.52)
	for x in [-2,1.12]:
		k.box("wood",x,0.85,-9.88,0.047,0.006,4.42)
	k.contact(Vector3(-2,0.858,-10.13),1.88,3.44)
	k.build("cloth",Vector3(-2.01,1.06,-10.13),Vector3(1.12,0.42,2.52),true,Basis.IDENTITY,"bevel")
	for z in [-9.03,-11.23]:
		k.build("cloth",Vector3(-1.94,1.37,z),Vector3(1.07,0.56,0.33),true,Basis.IDENTITY,"cushion")
	for i in 3:
		var z := -9.48-i*0.65
		k.build("cloth",Vector3(-1.86,1.342,z),Vector3(0.94,0.24,0.66),false,Basis.IDENTITY,"cushion")
		k.build("cloth",Vector3(-2.37,1.59,z),Vector3(0.32,0.86,0.68),true,Basis(Vector3.FORWARD,-0.13),"cushion")
		k.rod("velvet",Vector3(-1.39,1.35,z-0.26),Vector3(-1.39,1.35,z+0.26),0.012)
	k.build("velvet",Vector3(-2.02,1.65,-9.52),Vector3(0.24,0.51,0.49),false,Basis(Vector3.FORWARD,-0.44),"cushion")
	k.contact(Vector3(0.85,0.86,-10.94),3.1,1.95)
	k.box("wood",2.3,1.81,-8.32,0.57,1.94,1.93,true)
	for i in 19:
		k.box(["red","iron","green","wood"][i%4],2.16,1.93,-7.51-i*0.09,0.38,0.29+0.045*(i%3),0.079)
	for y in [1.71,2.14,2.7]:
		k.box("wood",2.16,y,-8.32,0.48,0.09,1.96)
	k.build("wood",Vector3(0.85,1.6,-10.94),Vector3(2.16,0.09,0.99),true,Basis.IDENTITY,"bevel")
	k.box("veneer",0.85,1.497,-10.54,2.03,0.134,0.056)
	k.contact(Vector3(0.42,1.646,-11),1.45,0.84)
	for x in [-0.12,1.82]:
		for z in [-10.54,-11.34]:
			k.box("wood",x,1.21,z,0.09,0.74,0.09,true)
	var lamp := k.item("switch","lamp",Vector3(1.03,2.17,-6.65))
	k.build("frame",Vector3.ZERO,Vector3(0.16,0.23,0.08),false,Basis.IDENTITY,"box",lamp)
	k.collider(lamp,Transform3D.IDENTITY,Vector3(0.32,0.4,0.15))
	k.box("dark",1.03,2.17,-6.7,0.08,0.14,0.04)
	k.rod("iron",Vector3(1.67,1.66,-11),Vector3(1.67,2.37,-11),0.047)
	k.build("iron",Vector3(1.67,1.68,-11),Vector3(0.34,0.07,0.34),false,Basis.IDENTITY,"pipe")
	k.build("velvet",Vector3(1.67,2.39,-11),Vector3(0.54,0.29,0.54),false,Basis.IDENTITY,"shade")
	k.build("chrome",Vector3(1.67,2.25,-11),Vector3(0.545,0.023,0.545),false,Basis.IDENTITY,"pipe")
	lamp.effect = k.lamp(Vector3(1.46,2.21,-10.49),5.25,1.52)
	k.build("bulb",Vector3(0.21,0.03,-0.51),Vector3(0.31,0.09,0.31),false,Basis.IDENTITY,"pipe",lamp.effect)
	lamp.restore(true)
	var radio := k.item("receiver","radio",Vector3(0.42,1.906,-11.01))
	k.build("veneer",Vector3.ZERO,Vector3(0.92,0.52,0.38),true,Basis.IDENTITY,"bevel",radio)
	k.label3("ВОЛНА   •   3",Vector3(0.65,2.111,-10.768),0.032,Color("d6c598"))
	k.label3("65    68    71    74",Vector3(0.65,1.957,-10.756),0.019,Color("cdbdaa"))
	k.rod("dark",Vector3(0.13,1.69,-11.14),Vector3(-0.15,1.668,-11.42),0.014)
	k.rod("dark",Vector3(-0.15,1.668,-11.42),Vector3(-0.19,0.91,-11.59),0.014)
	for x in [0.54,0.73]:
		k.build("chrome",Vector3(x,1.82,-10.72),Vector3(0.088,0.018,0.088),false,Basis(Vector3.RIGHT,PI/2),"pipe")
	k.box("dark",0.42,1.91,-10.809,0.85,0.45,0.03)
	for i in 18:
		k.box("veneer",0.238,1.71+i*0.023,-10.785,0.44,0.009,0.019)
	k.box("glass",0.65,2,-10.785,0.32,0.14,0.02)
	for i in 17:
		k.box("note",0.51+i*0.017,2,-10.77,0.004,0.026 if i%4 else 0.06,0.008)
	for x in [0.548,0.73]:
		k.build("iron",Vector3(x,1.82,-10.77),Vector3(0.115,0.08,0.115),false,Basis(Vector3.RIGHT,PI/2),"pipe")
	radio.effect = k.build("bulb",Vector3(0.25,0.09,0.25),Vector3(0.009,0.116,0.01),false,Basis.IDENTITY,"box",radio)
	radio.effect.hide()
	var note := k.item("letter","note",Vector3(1.14,1.652,-10.71))
	k.build("note",Vector3.ZERO,Vector3(0.294,0.009,0.416),false,Basis.IDENTITY,"box",note)
	k.collider(note,Transform3D.IDENTITY,Vector3(0.41,0.085,0.49))
	var heading := k.label3("23.11.04",Vector3(1.205,1.659,-10.872),0.023)
	heading.rotation.x = -PI/2
	for i in 9:
		for j in 4:
			k.box("iron",1.045+j*0.059,1.658,-10.81+i*0.028,0.05-0.008*((i+j)%3),0.002,0.003)
	var tape := k.item("tape","inspect",Vector3(0.16,1.67,-10.62))
	k.build("dark",Vector3.ZERO,Vector3(0.21,0.04,0.13),true,Basis.IDENTITY,"box",tape)
	k.box("frame",0.16,1.693,-10.62,0.18,0.008,0.081)
	for x in [0.115,0.205]:
		k.build("dark",Vector3(x,1.7,-10.62),Vector3(0.04,0.008,0.04),false,Basis.IDENTITY,"pipe")
	var inscription := k.label3("Горизонт, 1986",Vector3(0.16,1.701,-10.65),0.014)
	inscription.rotation.x = -PI/2
	k.rod("dark",Vector3(0.14,1.66,-10.56),Vector3(0.21,1.65,-10.502),0.008)
	k.rod("dark",Vector3(0.21,1.65,-10.502),Vector3(0.345,1.652,-10.54),0.008)
	# Cup, two dog-eared books and a family snapshot on the sill.
	k.build("frame",Vector3(1.73,1.722,-10.68),Vector3(0.137,0.15,0.137),false,Basis.IDENTITY,"pipe")
	k.build("dark",Vector3(1.73,1.798,-10.68),Vector3(0.116,0.006,0.116),false,Basis.IDENTITY,"pipe")
	k.rod("frame",Vector3(1.79,1.757,-10.68),Vector3(1.84,1.72,-10.68),0.02)
	k.rod("frame",Vector3(1.84,1.72,-10.68),Vector3(1.79,1.68,-10.68),0.02)
	for i in 2:
		k.box("green" if i else "red",0.73,1.681+i*0.066,-12.72,0.36,0.064,0.25)
	k.box("wood",-0.65,1.817,-12.73,0.31,0.34,0.047)
	k.box("frame",-0.65,1.817,-12.7,0.27,0.295,0.016)
	for i in 3:
		var x := -0.738+i*0.089
		var h := 1.82 if i==1 else 1.89
		k.build("iron",Vector3(x,h,-12.687),Vector3(0.06,0.07,0.01),false,Basis.IDENTITY,"round")
		k.build("iron",Vector3(x,h-0.092,-12.687),Vector3(0.088,0.127,0.01),false,Basis.IDENTITY,"round")
