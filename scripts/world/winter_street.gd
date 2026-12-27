class_name WinterStreet
extends RefCounted

## All strips share the same row positions. There is no hidden top plane under
## the carriageway. The character still walks on the original flat solid.
const ROWS := 120
const LENGTH := 40.0
const OUTER := 5.60
const APRON_ROWS := 6
const BED := .034
const LANE := .008
const CREST: Array[float] = [0.0, .05, .24, .52, .78, .95, 1., .90, .64, .34, .10, 0.]
const STONE_X: Array[float] = [0., .14, .29, .45, .56, .59, .62, .77, .80, .86, .94, 1.]
const STONE_H: Array[float] = [0., .002, .004, .011, .018, .021, .112, .121, .051, .022, .006, 0.]

var road := ExteriorMesh.new()
var foot := ExteriorMesh.new()
var snow := ExteriorMesh.new()
var curb := ExteriorMesh.new()
var field := ExteriorMesh.new()

func _init(k: DistrictKit, palette: ExteriorPalette) -> void:
	k.collider(k.solids,Transform3D(Basis.IDENTITY, Vector3(0,-.16,15)),Vector3(85,.32,95))
	for side: int in [-1,1]:
		bank(side)
		walkway(side)
		yard(side)
	carriageway()
	# The landing starts at Z=0, with its bottom landing at y=.005. Only
	# the six-metre centre needs a connecting pad, not another road layer.
	road.finish(k.root,palette,"ruts","WornRoad")
	foot.finish(k.root,palette,"pavement","Paths")
	curb.finish(k.root,palette,"cement","ExposedKerbs")
	snow.finish(k.root,palette,"powder","PloughedSnow")
	field.finish(k.root,palette,"powder","CourtyardSnow")

func inner(side: int, z: float) -> float:
	var a := 2.82+.107*sin(1.47*z+side)+.033*sin(4.23*z)
	# Keep the crest out from under the vehicles and threshold.
	var clearance := absf(z-(17. if side==1 else 34.))
	return lerpf(3.28,a,smoothstep(1.86,3.54,clearance)*smoothstep(.2,2.1,z))

func outer(side: int, z: float) -> float:
	return 3.97+.084*sin(1.52*z+side)+.052*cos(.53*z)

func pavement_edge(side: int, z: float) -> float:
	return OUTER + .086*sin(2.1*z + side*.8) + .038*cos(5.2*z)

func exposure(side: int, z: float) -> float:
	var patch := minf(absf(z-(9.0 if side==1 else 5.2)), absf(z-(26.9 if side==1 else 19.8)))
	return 1.0-smoothstep(1.1,2.1,patch)

func bank(side: int) -> void:
	var start := snow.count
	var width := CREST.size()
	var prev := PackedVector3Array()
	for row in ROWS+1:
		var z := LENGTH*row/ROWS
		var cut := exposure(side,z)
		var taper := smoothstep(.10,2.25,z)*(1.-smoothstep(37.8,40.,z))
		var drift := (.251+.046*sin(z*1.63+side)+.045*cos(z*.65+side)+.025*sin(z*3.71))*taper
		var points := PackedVector3Array()
		for col in width:
			var u := float(col)/(width-1)
			var t := lerpf(u,STONE_X[col],cut)
			var x := lerpf(inner(side,z),outer(side,z),t)*side
			var height := drift*CREST[col]*(1.+.08*cos(4.1*z+col*1.96))
			var y := lerpf(LANE,BED,t)+lerpf(height,STONE_H[col],cut)
			var p := Vector3(x,y,z)
			points.append(p)
			var shade := .846+.066*sin(.57*z+side)+.033*cos(z*5.6+u*7)
			snow.point(p,Vector2(x,z),Color(shade,shade,shade))
			if row and col:
				var i := start+row*width+col
				# Replace, never cover, the exposed stone faces. The coordinates
				# along all four cut edges match their snow neighbours exactly.
				if col >= 6 and col <= 8 and exposure(side,z-.5*LENGTH/ROWS) > .91:
					var hue := .78 if row%4 else .61
					var a := col-1 if side>0 else col
					var b := col if side>0 else col-1
					curb.quad(prev[a],prev[b],points[b],points[a],Vector2(col*.16,z),
						Vector2(prev[a].distance_to(prev[b]),LENGTH/ROWS),Color(hue,hue,hue))
				elif side>0:
					snow.indices(i-width-1,i-width,i,i-1)
				else:
					snow.indices(i-width,i-width-1,i-1,i)
		prev = points

func patch(x: float,z: float,cx: float,cz: float,w: float,d: float) -> float:
	var u := (x-cx)/w
	var v := (z-cz)/d
	return 1.-smoothstep(.14,1.3,u*u*u*u+v*v*v*v)

func join_row(m: ExteriorMesh, width: int, row: int, col: int, side := 1) -> void:
	if row and col:
		var i := m.count-1
		if side > 0:
			m.indices(i-width-1,i-width,i,i-1)
		else:
			m.indices(i-width,i-width-1,i-1,i)

func carriageway() -> void:
	const WIDTH := 21
	for row in ROWS+1:
		var z := LENGTH*row/ROWS
		var left := -inner(-1,z)
		var right := inner(1,z)
		for col in WIDTH:
			var t := float(col)/(WIDTH-1)
			var x := lerpf(left,right,t)
			var rim := sin(PI*t)
			var lane := smoothstep(2.,3.85,z)
			var sway := (.19*cos(z*.4)+.04*sin(1.43*z))*lane
			var u := x+3.6+sway*rim
			var v := z+(.27*cos(.47*z)+.045*sin(.97*x+.15*z))*lane
			var depression := 1.-smoothstep(.03,.35,absf(absf(u-3.6)-.765))
			var y := LANE+(.012-.014*depression+.004*sin(3.*x+z))*rim
			# Contact occlusion is part of the ground, not a transparent plane.
			var ao := 1.-.75*patch(x,z,2.32,17.,1.24,2.68)-.75*patch(x,z,-2.45,34.,1.19,2.63)
			var tint := ao*(.87+.074*sin(z*.56+x*.73)+.038*sin(x*1.3-z*3.56))
			if row <= APRON_ROWS:
				# The apron occupies the second half of the path atlas. Its
				# upper edge meets the ruts at exactly (x+3.6,2) in road UVs.
				var apron := Vector2(2.15+z,6.15*(.5-x/6.8))
				foot.point(Vector3(x,y,z),apron,Color(tint,tint,tint))
				join_row(foot,WIDTH,row,col)
			# Shared row only, never a shared triangle.
			if row >= APRON_ROWS:
				road.point(Vector3(x,y,z),Vector2(u,v),Color(tint,tint,tint))
				join_row(road,WIDTH,row-APRON_ROWS,col)

func walkway(side: int) -> void:
	const WIDTH := 6
	for row in ROWS+1:
		var z := LENGTH*row/ROWS
		for col in WIDTH:
			var t := float(col)/(WIDTH-1)
			var x := side*lerpf(outer(side,z),pavement_edge(side,z),t)
			var shade := .89-.66*patch(x,z,-4.6,.9,1.13,.49)-.034*absf(t*2.-1.)
			var uv := Vector2(1.05+side*(t-.5)*1.8,z+.12*cos(z*.73+x)+side*1.452)
			foot.point(Vector3(x,BED,z),uv,Color(shade,shade,shade))
			join_row(foot,WIDTH,row,col,side)

func yard(side: int) -> void:
	# A continuous wind-deformed mantle replaces intersecting low spheres.
	const WIDTH := 18
	for row in ROWS+1:
		var z := LENGTH*row/ROWS
		for col in WIDTH:
			var t := float(col)/(WIDTH-1)
			var x := side*lerpf(pavement_edge(side,z),18.,t)
			var wave := sin(z*1.5+1.6*x)*.043+sin(z*2.7-x)*.031+cos(x*.9-z*.36)*.074
			var wall := smoothstep(16.1,18.,absf(x))+.65*smoothstep(38.,40.,z)
			var height := .105+wave+.22*wall+.13*(1.-smoothstep(.0,1.44,z))
			var clearance := patch(x,z,-6.47,4.,1.04,1.19)+patch(x,z,8.,12.,1.61,.78)
			clearance += patch(x,z,side*5.52,14.7 if side<0 else 22.4,1.23,1.65)
			var h := lerpf(BED,maxf(.012,height),smoothstep(.0,.11,t)*(1.-minf(1.,clearance)))
			var shade := (.86+wave*.64-.23*wall)*(1.-.58*minf(1.,clearance))
			field.point(Vector3(x,h,z),Vector2(x+.08*sin(z),z+.11*sin(x)),Color(shade,shade,shade))
			join_row(field,WIDTH,row,col,side)
