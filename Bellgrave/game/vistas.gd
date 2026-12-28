extends Node3D
## Static backdrop. Local origin is world centre, -Z is north.
var _v := PackedVector3Array()
var _c := PackedColorArray()
var _frame := Transform3D.IDENTITY
var _mat := ShaderMaterial.new()
var _noise := FastNoiseLite.new()
const ASH := Color("565062")
const STONE := Color("847876")
const EDGE := Color("c3ab83")
const DARK := Color("302c3b")
const FIRE := Color("ff6924")

func _ready() -> void:
	# World fog is tuned for the playable valley. Use much longer extinction
	# on these meshes only, without replacing the scene environment.
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled;
varying float veil;
void vertex(){
 float d=length((MODELVIEW_MATRIX*vec4(VERTEX,1.0)).xyz);
 veil=0.055+0.51*smoothstep(200.,1950.,d);
}
void fragment(){
 vec3 pigment=COLOR.rgb;
 if(OUTPUT_IS_SRGB==false) pigment=pow(pigment,vec3(2.2));
 vec3 mist=OUTPUT_IS_SRGB ? vec3(.64,.58,.62) : vec3(.37,.30,.35);
 ALBEDO=mix(pigment,mist,veil*COLOR.a);
}
"""
	_mat.shader=shader
	_noise.seed=947
	_noise.frequency=0.0038
	_noise.fractal_type=FastNoiseLite.FRACTAL_RIDGED
	_noise.fractal_octaves=5
	for s in 8:
		_range_sector(s)
		_aqueduct(s)
		_flush("Reach%d" % s)
	for point in [Vector3(-660,95,-445),Vector3(660,95,-445),Vector3(-420,71,675),Vector3(420,71,675)]:
		_frame=Transform3D(Basis(Vector3.UP,atan2(-point.x,-point.z)),point)
		_knight()
	_flush("Oathkeepers")
	_frame=Transform3D(Basis.IDENTITY,Vector3(0,0,1160))
	_caldera()
	_flush("CinderMaw")

func _flush(label:String) -> void:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=_v
	arrays[Mesh.ARRAY_COLOR]=_c
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var batch := MeshInstance3D.new()
	batch.name=label
	batch.mesh=mesh
	batch.material_override=_mat
	batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	batch.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	add_child(batch)
	_v=PackedVector3Array()
	_c=PackedColorArray()

func _tri(a:Vector3,b:Vector3,c:Vector3,col:Color,snow:bool=false) -> void:
	var n := (b-a).cross(c-a).normalized()
	if snow:
		if n.y<0: n=-n
		var h := (a.y+b.y+c.y)/3.0
		if h>340.0-0.11*maxf(0,-a.z)+135.0*(1.0-n.y) and n.y>0.115:
			col=Color("dfebef") if n.y>0.33 else Color("a6b9d1")
	elif n.dot(a)<0 and not _solid: n=-n
	var shade := clampf(0.72+0.42*(_frame.basis*n).dot(Vector3(-0.7,0.65,0.29)),0.36,1.12)
	var tint := Color(col.r*shade,col.g*shade,col.b*shade)
	if col==FIRE: tint=Color(1,.36,.065,.07)
	_v.append(_frame*a)
	_v.append(_frame*b)
	_v.append(_frame*c)
	_c.append(tint)
	_c.append(tint)
	_c.append(tint)

func _quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color,snow:bool=false) -> void:
	_tri(a,b,c,col,snow)
	_tri(a,c,d,col,snow)

func _rad(angle:float) -> Vector3:
	return Vector3(sin(angle),0,-cos(angle))

func _range_sector(s:int) -> void:
	_frame=Transform3D.IDENTITY
	var prev := PackedVector3Array()
	for i in 81:
		var a := (80*s+i)*TAU/640.0
		var dir := _rad(a)
		var start := 523.0/maxf(absf(dir.x),absf(dir.z))
		var row := PackedVector3Array()
		for j in 39:
			var t := j/38.0
			var p := dir*lerpf(start,1510.0,t)
			var ridge := _noise.get_noise_2d(p.x,p.z)
			var mass := _noise.get_noise_2d(p.x*.46+720,p.z*.46)
			var north := smoothstep(-0.55,0.98,-dir.z)
			var belt := smoothstep(0.29,0.84,t)*(1.0-smoothstep(.87,1.0,t))
			p.y=-60+smoothstep(0,.18,t)*(90+70*ridge+36*mass)
			p.y+=belt*(230+200*mass+120*ridge+190*north)*(0.85+0.25*cos(7*a))
			p.y-=smoothstep(.86,1,dir.z)*belt*265
			row.append(p)
			if i>0 and j>0:
				var col := DARK.lerp(Color("776b80"),t).lerp(Color("744344"),smoothstep(.3,1,dir.z)*.7)
				_quad(prev[j-1],prev[j],p,row[j-1],col,dir.z<-.21)
		prev=row

# Closed tapered polygon, with optional lateral displacement of the upper ring.
var _solid := false

func _shaft(p:Vector3,h:float,r:Vector2,end:Vector2,col:Color,lean:=Vector3.ZERO,sides:=10) -> void:
	_solid=true
	var q := p+Vector3.UP*h+lean
	for i in sides:
		var a := _rad(TAU*(i+.5)/sides)
		var b := _rad(TAU*(i+1.5)/sides)
		var u := p+a*Vector3(r.x,0,r.y)
		var v := p+b*Vector3(r.x,0,r.y)
		var w := q+b*Vector3(end.x,0,end.y)
		var x := q+a*Vector3(end.x,0,end.y)
		_quad(x,w,v,u,col)
		_tri(q,w,x,col)
		_tri(p,u,v,col)
	_solid=false

func _block(p:Vector3,size:Vector3,col:Color) -> void:
	var r := Vector2(size.x,size.z)*.707107
	_shaft(p-Vector3.UP*size.y*.5,size.y,r,r,col,Vector3.ZERO,4)

func _aqueduct(s:int) -> void:
	const R := 986.0
	var step := TAU/48
	var half := R*sin(step*.5)
	for i in range(s*6,s*6+6):
		if i in [0,1,8,9,10,16,21,22,23,24,25,26,31,37,38,46,47]: continue
		var a := (i+.5)*step
		_frame=Transform3D(Basis(Vector3.UP,-a),_rad(a)*R*cos(step*.5))
		for side: int in [-1,1]:
			var x := half*side
			_block(Vector3(x,87,0),Vector3(25,310,32),ASH)
			_block(Vector3(x,145,15),Vector3(11,204,10),STONE)
			_block(Vector3(x,235,0),Vector3(35,9,43),EDGE)
			_block(Vector3(x,307,0),Vector3(29,18,37),STONE)
			if (i+int(side>0))%4==0:
				_shaft(Vector3(x,315,0),48,Vector2(14,14),Vector2(1,1),ASH)
		_block(Vector3(0,303,0),Vector3(half*2,10,32),STONE)
		_block(Vector3(0,310,0),Vector3(half*2,4,37),EDGE)
		for j in 16:
			var t := PI*j/16
			var u := PI*(j+1)/16
			var l := Vector3(53*cos(t),238+53*sin(t),14)
			var r := Vector3(53*cos(u),238+53*sin(u),14)
			var dz := Vector3.FORWARD*28
			var cap := Vector3(l.x,300,14)
			var top := Vector3(r.x,300,14)
			_quad(l,r,top,cap,STONE)
			_quad(l+dz,r+dz,top+dz,cap+dz,ASH)
			_quad(l,r,r+dz,l+dz,DARK)
			_quad(l+Vector3.BACK,r+Vector3.BACK,Vector3(60*cos(u),238+60*sin(u),15),Vector3(60*cos(t),238+60*sin(t),15),EDGE if j%3 else STONE)

func _knight() -> void:
	_shaft(Vector3(0,-189,0),189,Vector2(128,121),Vector2(76,66),ASH)
	for i in 15:
		var dir := _rad(i*TAU/15)
		_shaft(dir*94-Vector3.UP*175,151+24*sin(i*17),Vector2(31,33),Vector2(19,18),ASH,-dir*26,6)
	_block(Vector3.ZERO,Vector3(122,22,100),STONE)
	_block(Vector3.UP*12,Vector3(130,7,108),EDGE)
	_shaft(Vector3(0,17,-24),191,Vector2(66,31),Vector2(44,19),DARK)
	for side: int in [-1,1]:
		var foot := Vector3(28*side,15,0)
		_shaft(foot,110,Vector2(16,22),Vector2(20,20),STONE,Vector3(-9*side,0,0))
		_shaft(foot+Vector3.BACK*9,16,Vector2(20,32),Vector2(15,26),ASH)
		_shaft(foot+Vector3(-4*side,56,11),27,Vector2(13,14),Vector2(18,17),EDGE)
		var elbow := Vector3(side*57,151,14)
		_shaft(elbow,56,Vector2(15,18),Vector2(20,21),ASH,Vector3(-side*7,0,-14))
		_shaft(elbow,16,Vector2(16,16),Vector2(13,14),STONE,Vector3(-side*47,0,36))
		for j in 3:
			var radius := 30.0-j*3
			_shaft(Vector3(side*54,187+j*11,0),14,Vector2(radius,32),Vector2(radius-4,28),STONE if j!=0 else EDGE)
		_shaft(Vector3(side*54,218,0),19,Vector2(21,24),Vector2(6,9),STONE)
		_shaft(Vector3(side*14,261,0),39,Vector2(7,9),Vector2(1,1),EDGE,Vector3(17*side,0,-12))
	for j in 4:
		_shaft(Vector3.UP*(94+j*12),14,Vector2(49-j*3,35-j),Vector2(43-j*3,32-j),STONE if j%2 else ASH)
	_shaft(Vector3.UP*139,68,Vector2(32,26),Vector2(54,36),STONE)
	_shaft(Vector3.UP*205,18,Vector2(53,36),Vector2(25,24),ASH)
	_shaft(Vector3.UP*220,52,Vector2(19,20),Vector2(23,24),DARK)
	_shaft(Vector3(0,222,7),26,Vector2(12,19),Vector2(24,25),STONE)
	_shaft(Vector3(0,253,3),17,Vector2(26,30),Vector2(21,22),STONE)
	_shaft(Vector3.UP*270,17,Vector2(22,23),Vector2(3,4),STONE)
	_block(Vector3(0,251,32),Vector3(5,33,5),EDGE)
	_block(Vector3(0,250,25),Vector3(36,4,5),DARK)
	# Both gauntlets rest on the pommel of a grounded greatsword.
	_shaft(Vector3(0,15,52),126,Vector2(2,3),Vector2(15,6),EDGE,Vector3.ZERO,6)
	_block(Vector3(0,140,52),Vector3(75,9,12),EDGE)
	_block(Vector3(0,160,52),Vector3(8,37,8),DARK)
	for j in 4:
		_block(Vector3(0,152+j*6,54),Vector3(29,5,20),STONE)
	_shaft(Vector3(0,175,52),15,Vector2(10,10),Vector2(5,5),EDGE)

func _caldera() -> void:
	var prev := PackedVector3Array()
	for i in 161:
		var a := TAU*i/160
		var dir := _rad(a)
		var row := PackedVector3Array()
		for j in 26:
			var t := minf(j/22.0,1)
			var r := 521-386*t-45*maxi(j-22,0)
			var p := dir*r
			var fissure := sin(7*a+1.2*t+.23*sin(t*13))
			var rough := _noise.get_noise_2d(p.x*2,p.z*2)
			p.y=-40+495*pow(t,1.54)+rough*25+11*cos(13*a)+10*sin(a*5)
			p.y-=smoothstep(.68,1,-dir.z)*145*t
			if j>22: p.y=334-21*(j-23)
			row.append(p)
			if i>0 and j>0:
				var col := Color("392731").lerp(Color("ae3920"),pow(t,6))
				if j==23: col=Color("ff5021")
				if j>=23 or (t>.38 and absf(fissure)<.19): col=FIRE
				_quad(prev[j-1],prev[j],p,row[j-1],col)
		prev=row
