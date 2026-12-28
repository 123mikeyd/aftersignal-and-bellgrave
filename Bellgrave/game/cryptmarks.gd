extends Node3D
## Set before add_child. Local floor is y=0. Visuals only.
var kind := 0

const ASH := Color("635e68")
const SLATE := Color("393745")
const IRON := Color("24212b")
const BRASS := Color("b37741")
const GOLD := Color("ffd173")
const OAK := Color("63342b")
const BLOOD := Color("ff1835")
const FIRE := Color("ff771b")
const SUN := Color("fff49b")
const U := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
static var _cache := {}
var _solid: SurfaceTool
var _glow: SurfaceTool

func _ready() -> void:
	if not _cache.has(kind):
		_solid = SurfaceTool.new()
		_glow = SurfaceTool.new()
		for surface in [_solid, _glow]:
			surface.begin(Mesh.PRIMITIVE_TRIANGLES)
			surface.set_smooth_group(-1)
		match kind:
			0: _well()
			1: _exit_arch()
			2: _key()
			3: _seal()
			4: _relic()
			_: return
		var mesh := ArrayMesh.new()
		for surface in [_solid, _glow]:
			var mat := StandardMaterial3D.new()
			mat.vertex_color_use_as_albedo = true
			mat.vertex_color_is_srgb = true
			if surface == _glow:
				mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			else:
				mat.roughness = 0.76
			surface.set_material(mat)
			surface.generate_normals()
			surface.index()
			surface.commit(mesh)
		_cache[kind] = mesh
		_solid = null
		_glow = null
	var art := MeshInstance3D.new()
	art.mesh = _cache[kind]
	add_child(art)
	var light := OmniLight3D.new()
	light.position = [Vector3(-0.52,1.54,-0.3), U*2.6+Z*0.45, U*0.85, U*2.5+Z*0.85, U*1.98][kind]
	light.light_color = [BLOOD, FIRE, FIRE, BLOOD, GOLD][kind]
	light.omni_range = [3.0,4.3,2.4,4.0,3.4][kind]
	light.light_energy = [1.4,2.3,0.85,1.9,1.8][kind]
	add_child(light)

func _rad(a: float) -> Vector3:
	return X*cos(a) + Z*sin(a)

# Extrude convex outlines; wind every face away from the interior.
func _face(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, center: Vector3) -> void:
	if (b-a).cross(c-a).dot(a-center) > 0:
		st.add_vertex(c)
		st.add_vertex(b)
		st.add_vertex(a)
	else:
		st.add_vertex(a)
		st.add_vertex(b)
		st.add_vertex(c)

func _prism(points: Array, offset: Vector3, color: Color, lit := false) -> void:
	var st := _glow if lit else _solid
	st.set_color(color)
	var center := Vector3.ZERO
	for p in points: center += p
	center = center / points.size() + offset*0.5
	for i in points.size():
		var a: Vector3 = points[i-1]
		var b: Vector3 = points[i]
		_face(st,a,b,b+offset,center)
		_face(st,a,b+offset,a+offset,center)
		if i >= 2:
			_face(st,points[0],a,b,center)
			_face(st,points[0]+offset,a+offset,b+offset,center)

func _bar(a: Vector3, b: Vector3, w: float, c: Color, lit := false, depth := 0.0) -> void:
	var axis := (b-a).normalized()
	var side := axis.cross(Z if absf(axis.z)<0.999 else U).normalized()*w*0.5
	var back := axis.cross(side).normalized()*(depth if depth>0 else w)*0.5
	var p := a-back
	_prism([p-side,p+side,p+side+back*2,p-side+back*2],b-a,c,lit)

func _disc(p: Vector3, r: float, h: float, c: Color, sides := 12, lit := false) -> void:
	var pts := []
	for i in sides: pts.append(p+_rad(TAU*i/sides)*r)
	_prism(pts,U*h,c,lit)

func _ring(p: Vector3, r: float, w: float, c: Color, n := 24, lit := false, axis := U) -> void:
	var prev := p+X*r
	for i in range(1,n+1):
		var a := TAU*i/n
		var point := p+(X*cos(a)+axis*sin(a))*r
		_bar(prev,point,w,c,lit)
		prev = point

func _gem(p: Vector3, r: float, h: float, c: Color, lit := false) -> void:
	var st := _glow if lit else _solid
	for i in 6:
		var a := p+_rad(i*PI/3)*r
		var b := p+_rad((i+1)*PI/3)*r
		for d: int in [-1,1]:
			st.set_color(c.darkened(0.11*(i%3)+(0.21 if d<0 else 0.0)))
			_face(st,a,b,p+U*h*d,p)

func _block(a: float, b: float, inner: float, outer: float, y: float, h: float, c: Color, lit := false) -> void:
	var v := U*y
	_prism([v+_rad(a)*inner,v+_rad(b)*inner,v+_rad(b)*outer,v+_rad(a)*outer],U*h,c,lit)

func _well() -> void:
	# A raised optical shaft stays legible over an uncut terrain mesh.
	_disc(U*0.025,1.18,0.025,Color.BLACK,48,true)
	for row in 3:
		for i in 22:
			var a := (i+row*0.5)*TAU/22
			var cap := row==2
			_block(a,a+0.278,1.1,1.48 if cap else 1.42,row*0.206,0.198,(ASH if cap else SLATE).darkened(0.08*((i*7+row)%4)))
	for i in 15:
		var a := 1.35+i*0.34
		var r := 1.12-i*0.036
		var y := 0.61-i*0.036
		_block(a,a+0.338,0.2,r,y-0.055,0.055,ASH.lerp(Color.BLACK,i/15.0),true)
		_block(a+0.308,a+0.338,0.21,r,y,0.006,GOLD.lerp(Color.BLACK,i/15.0),true)
	for i in 8:
		var a := 1.36+i*0.34
		var p := _rad(a)*0.215+U*(0.6-i*0.036)
		_bar(p,p+U*0.4,0.043,IRON)
		_bar(p+U*0.4,_rad(a+0.34)*0.215+U*(p.y+0.364),0.052,BRASS)
	var post := Vector3(-1.18,0,-0.41)
	_bar(post+U*0.6,post+U*2.76,0.15,OAK)
	_bar(post+U*2.54-X*0.14,post+U*2.54+X*1.02,0.13,OAK)
	_bar(post+U*2,post+U*2.54+X*0.48,0.086,IRON)
	for y in [0.7,2.03,2.51,2.7]: _disc(post+U*y,0.135,0.07,BRASS,8)
	var lamp := post+X*0.82
	for i in 5: _ring(lamp+U*(2.45-i*0.093),0.06,0.021,BRASS,8)
	_disc(lamp+U*1.51,0.162,0.4,BLOOD,6,true)
	for y in [1.46,1.9]: _disc(lamp+U*y,0.217,0.065,BRASS,6)
	for i in 6:
		var p := lamp+_rad(i*PI/3)*0.166
		_bar(p+U*1.48,p+U*1.93,0.037,IRON)
	_gem(lamp+U*1.92,0.225,0.16,IRON)
	_gem(lamp+U*1.43,0.115,0.18,BRASS)

func _exit_arch() -> void:
	var base := -Z*0.46
	_prism([base-X,base+X,base+X+U*3,base+U*4.14,base-X+U*3],Z*0.18,Color("13080b"),true)
	for d: int in [-1,1]:
		var foot := X*d*1.05-Z*0.31
		for i in 9:
			var p := foot+U*i*0.34
			_bar(p,p+U*0.328,0.56 if i%4==0 else 0.45,ASH.darkened((i%4)*0.09),false,0.65)
		for i in 5:
			var a := foot+U*3.06
			var step := (U*1.18-X*d*1.05)/5
			_bar(a+i*step,a+(i+0.97)*step,0.41,ASH.darkened(0.11*(i%2)),false,0.61)
		var edge := X*d*0.79-Z*0.24
		_bar(edge,edge+U*3,0.045,FIRE,true)
		_bar(edge+U*3,U*3.91-Z*0.24,0.045,FIRE,true)
		var rail := X*0.395*d+Z*0.66
		_bar(rail,rail+U*3.68-Z*0.82,0.118,OAK)
		for i in 5: _disc(rail+U*(0.1+i*0.85)-Z*(i*0.19),0.099,0.08,BRASS,8)
		var torch := X*d*1.05+U*2.12+Z*0.42
		_bar(foot+U*1.58,torch,0.1,IRON)
		_disc(torch,0.185,0.12,BRASS,8)
		for i in range(-1,2): _gem(torch+X*i*0.096+U*0.27,0.09,0.42-absf(i)*0.21,FIRE if i else SUN,true)
	for i in 10:
		var rung := U*(0.26+i*0.342)+Z*(0.6-i*0.076)
		_bar(rung-X*0.49,rung+X*0.49,0.086,BRASS)
	_gem(U*4.13,0.24,0.36,GOLD)

func _key() -> void:
	var bow := -X*0.44+U*1.13
	var shaft := Vector3(0.76,-0.65,0).normalized()
	var bit := Vector3(-shaft.y,shaft.x,0)
	_ring(bow,0.32,0.088,GOLD,8)
	_ring(bow,0.252,0.023,FIRE,16,true)
	for d: int in [-1,1]: _ring(bow+bit*d*0.32,0.106,0.045,BRASS,8)
	_gem(bow,0.118,0.204,FIRE,true)
	_bar(bow+shaft*0.28,bow+shaft*1.5,0.105,GOLD)
	for i: float in [0.38,0.47,1.04,1.44]:
		var p := bow+shaft*i
		_bar(p,p+shaft*0.055,0.165,BRASS)
	for i: float in [1.15,1.34]:
		var p := bow+shaft*i
		_bar(p,p+bit*(0.21 if i<1.3 else 0.33),0.107,GOLD)
	_ring(U*0.035,0.69,0.018,FIRE,32,true,Z)
	for i in 18: _gem(_rad(i*2.4)*(0.46+0.1*(i%5))+U*(0.12+fmod(i*0.61,1.32)),0.019,0.05,SUN,true)

func _seal() -> void:
	_bar(U*0.03,U*4.98,7.35,IRON,false,0.36)
	for i in 18:
		var p := X*(i-8.5)*0.35
		_bar(p,p+U*4.8,0.335,OAK.darkened((i*3%5)*0.075),false,0.48)
	for d: int in [-1,1]:
		for i in 10:
			var p := X*d*3.43+U*i*0.5
			_bar(p,p+U*0.49,0.74,ASH.darkened((i%3)*0.12),false,0.93)
	for i in 10:
		var p := X*(i-4.5)*0.76+U*4.56
		_bar(p,p+U*0.44,0.751,SLATE,false,0.97)
	for d: int in [-1,1]:
		var front := Z*d
		for y: float in [0.42,1.04,3.6,4.24]:
			var p := U*y+front*0.29
			_bar(p-X*3.09,p+X*3.09,0.19,IRON)
			for i in range(-8,9): _gem(p+X*i*0.35+front*0.102,0.048,0.055,BRASS)
		var center := U*2.34+front*0.53
		for sign_x: int in [-1,1]:
			var v := X*sign_x*3.06+U*1.84
			_bar(center-v,center+v,0.125,BRASS)
			_bar(center-v+front*0.07,center+v+front*0.07,0.03,BLOOD,true)
		center += front*0.18
		_ring(center,1.55,0.142,IRON,48)
		_ring(center+front*0.08,1.55,0.036,BLOOD,48,true)
		_ring(center,1.14,0.074,BRASS,32)
		for i in 24:
			var a := i*TAU/24
			var dir := X*cos(a)+U*sin(a)
			var p := center+dir*1.24
			_bar(p,p+dir*0.21,0.033,BLOOD,true)
			_bar(p+dir*0.06,p+dir*0.17+dir.cross(Z)*0.083,0.033,BLOOD,true)
		_ring(center,0.94,0.064,BLOOD,4,true)
		_prism([center-X*0.86,center+U*0.86,center+X*0.86,center-U*0.86],front*0.035,IRON)
		center += front*0.055
		_ring(center+U*0.21,0.253,0.079,FIRE,12,true)
		_bar(center-U*0.06,center-U*0.53,0.114,FIRE,true)

func _relic() -> void:
	for tier in [[0,1.1,0.15,SLATE],[0.15,0.95,0.09,BRASS],[0.24,0.84,0.19,ASH],[0.43,0.63,0.75,SLATE],[1.18,0.74,0.09,BRASS],[1.27,0.84,0.16,IRON],[1.43,0.77,0.054,GOLD]]:
		_disc(U*tier[0],tier[1],tier[2],tier[3],8)
	for i in 8:
		var p := _rad(i*PI/4)*0.61
		_bar(p+U*0.43,p+U*1.18,0.092,BRASS)
		_gem(p+U*0.81,0.094,0.205,GOLD)
		_gem(p+U*1.57,0.087,0.21,BRASS)
	_ring(U*0.041,1.29,0.022,GOLD,32,true,Z)
	var heart := U*2.22
	_ring(heart,0.58,0.061,GOLD,32)
	_ring(heart,0.48,0.022,SUN,24,true)
	for i in 16:
		var a := TAU*i/16
		var ray := X*cos(a)+U*sin(a)
		_bar(heart+ray*0.58,heart+ray*(0.69 if i%2 else 0.83),0.046,GOLD)
		_gem(heart+ray*0.58,0.052,0.057,SUN,true)
	_gem(heart,0.237,0.421,GOLD,true)
	for d: int in [-1,1]:
		_gem(heart+Z*d*0.2,0.086,0.185,SUN,true)
		for i in 5:
			var p := heart+X*d*0.58*sin(0.48+i*0.21)-U*0.58*cos(0.48+i*0.21)
			_bar(p,p+X*d*(0.51+i*0.035)+U*(0.09+i*0.101),0.091,GOLD if i%2==0 else BRASS)
