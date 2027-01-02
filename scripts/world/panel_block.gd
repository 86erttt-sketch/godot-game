class_name PanelBlock
extends RefCounted

## A facade is a spatial batch per visible finish. Window reveals, frames and
## drips are geometry or opaque texels. No local lights except the original lamp.
var k: DistrictKit
var panels := ExteriorMesh.new()
var paint := ExteriorMesh.new()
var panes := ExteriorMesh.new()
var base := ExteriorMesh.new()
var cement := ExteriorMesh.new()
var rust := ExteriorMesh.new()
var red := ExteriorMesh.new()
var wall := ExteriorMesh.new()
var metal := ExteriorMesh.new()
var snow := ExteriorMesh.new()
var main: bool
var distant: bool

func _init(kit: DistrictKit, palette: ExteriorPalette, entrance: bool, label: String) -> void:
	k = kit
	main = entrance
	distant = label == "North"
	var extent := 18.0 if main else 20.5
	if main:
		porch()
	else:
		solid(Vector3(0,7.7,-3.),Vector3(41,15.4,6))
		# End bays differ from the main nine. Break long blank walls with
		# painted service brick, not another twenty mock windows.
		for side: int in [-1,1]:
			var x := 18. if side > 0 else -extent
			if distant:
				cement.rectangle(Vector3(x,15.4,0),Vector3.RIGHT*2.5,Vector3.DOWN*15.4)
				continue
			var patched := x < 0
			wall.rectangle(Vector3(x,15.4,0),Vector3.RIGHT*2.5,Vector3.DOWN*(12. if patched else 14.56))
			if patched:
				red.rectangle(Vector3(x,3.4,0),Vector3.RIGHT*2.5,Vector3.DOWN*2.56,Color(.84,.80,.77))
	for floor_id in 5:
		for i in range(-4,5):
			if main and floor_id == 0 and i == 0:
				continue
			# Preserve RNG consumption and the arrangement of illuminated rooms.
			window(i,floor_id,k.rng.randi_range(0,31))
	for side: int in [-1,1]:
		var inner := .75 if main else .0
		var left := inner if side>0 else -extent
		if not distant:
			plinth(left,extent-inner)
			if not main:
				var direction := Vector3.FORWARD if side>0 else Vector3.BACK
				var pos := Vector3(side*extent,15.4,0. if side>0 else -6.)
				red.rectangle(pos,direction*6,Vector3.DOWN*15.4)
	if distant:
		# The far block starts 13 m beyond the closed fence. Use its existing
		# cement and painted frames instead of three hidden ground-floor finishes.
		cement.rectangle(Vector3(-18,.84,0),Vector3.RIGHT*36,Vector3.DOWN*.84)
	else:
		for x: float in [-10.2,6.21,14.18]:
			drain(x)
	cap(Vector3(-extent,15.4,-.54),extent*2,.72,.135,9)
	var parent := Node3D.new()
	parent.name = label
	k.root.add_child(parent)
	parent.transform = k.frame
	if main:
		# The unchanged stairwell walls end at z=0. Offset only the cladding
		# so opening the door cannot expose coplanar interior end caps.
		parent.position.z = .018
	elif not distant:
		palette.side_wings.append(parent)
	panels.finish(parent,palette,"panels","Bays",true)
	paint.finish(parent,palette,"render","Reveals")
	panes.finish(parent,palette,"glazing","Panes")
	base.finish(parent,palette,"base","Plinth")
	cement.finish(parent,palette,"cement","Slabs",main)
	rust.finish(parent,palette,"wear","Downpipes")
	red.finish(parent,palette,"redbrick","Returns")
	wall.finish(parent,palette,"paintbrick","ServiceBrick")
	metal.finish(parent,palette,"sheet","Balconies")
	snow.finish(parent,palette,"powder","Sills")
	if main:
		for node: MeshInstance3D in parent.get_children():
			# Keep the rear of the vestibule, lintel and canopy.
			if palette.bindings[node] not in ["render", "cement"]:
				palette.side_wings.append(node)

func solid(pos: Vector3,size: Vector3) -> void:
	k.collider(k.solids,k.frame*Transform3D(Basis.IDENTITY,pos),size)

func plinth(x: float, width: float) -> void:
	var slices := ceili(width/3.6)
	var length := width/slices
	for i in slices:
		var edge := x+i*length
		var distance := minf(absf(edge-6.21),absf(edge+10.2))
		var v := .76+.18*smoothstep(0.,2.8,distance)
		base.rectangle(Vector3(edge,.84,0),Vector3.RIGHT*length,Vector3.DOWN*.84,
			Color(v,v,v),Vector2(.628*i,.0))
	cement.box(Vector3(x+width/2,.84,.025), Vector3(width,.055,.09),Color(.82,.81,.76))

func porch() -> void:
	for s: int in [-1,1]:
		solid(Vector3(s*10.4,1.6,-.35),Vector3(15.2,3.2,.7))
		solid(Vector3(s*1.775,1.55,-.15),Vector3(2.05,3.1,.3))
		# Preserve the rear closure of the vestibule and jambs.
		var start := 2.8 if s>0 else -.75
		paint.rectangle(Vector3(start,3.1,-.30),Vector3.LEFT*2.05,Vector3.DOWN*3.1)
		paint.rectangle(Vector3(.75 if s>0 else -2,2.20,0),
			Vector3.RIGHT*1.25,Vector3.DOWN*1.36,Color(.89,.94,.87),Vector2(.4,.3))
		# Inner edge of the doorway behind the original steel jamb.
		var return_edge := Vector3(.75*s,2.2,-.30 if s>0 else 0.)
		paint.rectangle(return_edge,Vector3.BACK*(.3*s),Vector3.DOWN*2.2)
		cement.box(Vector3(s*1.58,2.369,.48),Vector3(.126,.18,.94))
	solid(Vector3(0,2.76,-.15),Vector3(1.5,1.12,.3))
	solid(Vector3(0,3.16,-.15),Vector3(5.6,.28,.3))
	solid(Vector3(0,2.56,.78),Vector3(3.7,.2,1.65))
	solid(Vector3(0,9.3,-3.18),Vector3(36,12.2,6.36))
	cement.rectangle(Vector3(.75,2.2,-.30),Vector3.LEFT*1.5,Vector3.BACK*.3)
	cement.rectangle(Vector3(.75,3.12,-.3),Vector3.LEFT*1.5,Vector3.DOWN*.92)
	paint.rectangle(Vector3(-2,3.4,0),Vector3.RIGHT*4,Vector3.DOWN*1.2,Color(.90,.95,.89))
	cement.box(Vector3(0,2.56,.78),Vector3(3.7,.2,1.65))
	rust.box(Vector3(0,2.635,1.61),Vector3(3.72,.066,.037))
	cap(Vector3(-1.88,2.66,-.045),3.76,1.69,.176,12)
	k.label3("17",Vector3(-1.32,1.72,.040),.68,Color("641e14"))
	var bracket := Vector3(-.99,2.18,.022)
	var fixture := k.prop(preload("res://scenes/props/industrial_wall_lamp.tscn"),bracket)
	var light := k.lamp(bracket+Vector3(0,-.09,.46),4.2,1.78)
	fixture.bind_light(light,k.halo(bracket+Vector3(0,0,.155),.36))

func window(i: int, level: int, variant: int) -> void:
	var x := 4.*i
	var y := 1.88+3.*level
	var lower := .84 if level == 0 else y-1.48
	var upper := y+1.52
	var sill := y-.82
	var lintel := y+.82
	var a := Vector2(4.*(variant%2),3.*((variant>>1)%2))
	var luminance := .80+.045*(variant%5)
	var tint := Color(luminance,luminance,luminance)
	if not main:
		tint *= Color(.92,.97,.99) if k.frame.origin.x>0 else Color(.99,.93,.87)
	# Four non-overlapping pieces sampled from one bay, actual recessed opening.
	panels.rectangle(Vector3(x-2,upper,0),Vector3.RIGHT*4,Vector3.DOWN*(upper-lintel),tint,a)
	panels.rectangle(Vector3(x-2,sill,0),Vector3.RIGHT*4,Vector3.DOWN*(sill-lower),tint,a+Vector2(0,upper-sill))
	for s: int in [-1,1]:
		var off := 2.92 if s>0 else 0.
		panels.rectangle(Vector3(x-2+off,lintel,0),Vector3.RIGHT*1.08,Vector3.DOWN*1.64,tint,a+Vector2(off,upper-lintel))
		var edge := Vector3(x+.92*s,lintel,-.16 if s>0 else 0.)
		paint.rectangle(edge,Vector3.BACK*(.16*s),Vector3.DOWN*1.64,Color(.60,.62,.63))
	paint.rectangle(Vector3(x-.92,lintel,0),Vector3.RIGHT*1.84,Vector3.FORWARD*.16,Color(.58,.58,.55))
	var cell: int = (variant%3+4 if variant<4 else (7 if variant==4 else variant%4))
	var tile := Vector2(.25,.5)
	panes.quad(Vector3(x-.92,lintel,-.16),Vector3(x+.92,lintel,-.16),
		Vector3(x+.92,sill,-.16),Vector3(x-.92,sill,-.16),
		Vector2(cell%4,cell>>2)*tile+Vector2(.003,.005),tile-Vector2(.006,.010))
	var frame := Color(.87,.86,.81) if variant%3 else Color(.57,.60,.59)
	for s: int in [-1,1]:
		trim(x+.879*s,y,.081,1.64,frame)
		trim(x,y+.778*s,1.678,.084,frame)
	var dx := .276 if variant%2 else -.215
	trim(x+dx,y,.068,1.472,frame)
	var span := .805-absf(dx)
	trim(x+signf(dx)*(.839-.5*span),y+.38,span,.057,frame)
	cement.box(Vector3(x,sill-.022,.022),Vector3(1.952,.064,.37),Color(.67,.69,.70))
	cap(Vector3(x-.962,sill+.01,-.08),1.924,.29,.043+.013*(variant%3),2)
	if i%3==1 and level>0:
		balcony(x,y,variant)

func trim(x: float, y: float, w: float, h: float, color: Color) -> void:
	# The back is against opaque glass. The shorter ends meet the reveals
	# or another strip. Keep the two long sides only on accessible buildings.
	var at := Vector3(x-w*.5,y+h*.5,-.086)
	var right := Vector3.RIGHT*w
	var down := Vector3.DOWN*h
	var depth := Vector3.FORWARD*.074
	paint.rectangle(at,right,down,color)
	if distant:
		return
	if h>w:
		paint.rectangle(at+right,depth,down,color)
		paint.rectangle(at+depth,-depth,down,color)
	else:
		paint.rectangle(at+depth,right,-depth,color)
		paint.rectangle(at+down,right,depth,color)

func cap(origin: Vector3, width: float, depth: float, h: float, cuts: int) -> void:
	# Two sloped sides with a wind-scoured edge. Base meets its support.
	var first := snow.count
	for row in 4:
		var v: float = [0.,.26,.81,1.][row]
		for i in cuts+1:
			var u := float(i)/cuts
			var offset := 0. if row==0 or row==3 else h*(.75+.17*cos(10*u+origin.x)+.08*sin(i*8.2))
			var lip := .023*sin(origin.x*2.1+i*3.57)*v
			var p := origin+Vector3(width*u,offset,depth*v+lip)
			snow.point(p,Vector2(p.x,p.z),Color(.91,.935,.96))
			if i and row:
				var p0 := first+row*(cuts+1)+i
				snow.indices(p0-cuts-2,p0-cuts-1,p0,p0-1)

	# End cheeks close the two visible side openings of the drift.
	for end: int in [0,cuts]:
		var start := origin+Vector3.RIGHT*(width if end else 0.0)
		var edge := depth+.023*sin(origin.x*2.1+end*3.57)
		var high := h*(.75+.17*cos(10.*end/cuts+origin.x)+.08*sin(end*8.2))
		var p := start+Vector3.UP*high+Vector3.BACK*(.26*edge)
		var q := start+Vector3.UP*high+Vector3.BACK*(.81*edge)
		var r := start+Vector3.BACK*edge
		if end:
			snow.quad(q,p,start,r,Vector2.ZERO,Vector2(edge,high))
		else:
			snow.quad(p,q,r,start,Vector2.ZERO,Vector2(edge,high))

func balcony(x: float,y: float,variant: int) -> void:
	cement.box(Vector3(x,y-1.22,.6),Vector3(2.8,.16,1.25))
	var tint := Color(.58,.87,.79) if variant%3 else Color(.97,.73,.60)
	metal.box(Vector3(x,y-.69,1.17),Vector3(2.79,.96,.11),tint)
	for s: int in [-1,1]:
		metal.box(Vector3(x+s*1.34,y-.69,.56),Vector3(.10,.96,1.11),tint)
		if not distant:
			rust.box(Vector3(x+s*1.365,y-.68,1.24),Vector3(.056,1.,.04))
	if distant:
		metal.box(Vector3(x,y-.18,1.17),Vector3(2.82,.063,.17),Color(.52,.54,.51))
	else:
		rust.box(Vector3(x,y-.18,1.17),Vector3(2.82,.063,.17))
	cap(Vector3(x-1.41,y-.148,1.08),2.82,.2,.086,3)

func drain(x: float) -> void:
	var joint := Vector3(x,.62,.15)
	var mouth := Vector3(x,.31,.49)
	var paint_tint := Color(.79,.86,.93)
	rust.tube(joint,Vector3(x,15.47,.15),.079,paint_tint,10)
	rust.tube(mouth,joint,.083,paint_tint,10)
	for i in 5:
		var h := 1.02+3*i
		rust.tube(Vector3(x,h,.15),Vector3(x,h+.064,.15),.087,Color(.42,.4,.39),10)
		rust.box(Vector3(x,h,.046),Vector3(.20,.053,.094))
