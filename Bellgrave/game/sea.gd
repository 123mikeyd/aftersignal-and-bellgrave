extends Node3D
## The outer sound. Local origin coincides with the city; lighting belongs to sky.gd.

var rng := RandomNumberGenerator.new()
var batch := SurfaceTool.new()
const UP := Vector3.UP
const INK := Color("15212d")

const WATER := """
shader_type spatial;
varying vec2 sea;
varying float swell;
vec3 wave(vec2 p,vec2 k,float speed,float amplitude){
 float a=dot(p,k)-TIME*speed;
 return amplitude*vec3(k*cos(a),sin(a));
}
void vertex(){
 sea=VERTEX.xz;
 vec2 q=sea+vec2(11.*sin(sea.y*.042+TIME*.31),8.*cos(sea.x*.054-TIME*.34));
 vec3 w=wave(q,vec2(.084,.13),1.23,.97)+wave(sea,vec2(-.16,.21),1.6,.68)+wave(q,vec2(.32,.14),1.86,.32)+wave(sea,vec2(-.036,.067),.86,.32);
 VERTEX.y+=w.z;
 VERTEX.xz-=w.xy*1.6;
 NORMAL=normalize(vec3(-w.x,1.,-w.y));
 swell=w.z;
}
void fragment(){
 vec2 p=sea+vec2(1.2*sin(sea.y*.36+TIME),.74*cos(sea.x*.51-TIME));
 vec3 r=wave(p,vec2(.72,.51),2.94,.17)+wave(p,vec2(-1.1,1.3),4.1,.078)+wave(p,vec2(2.6,1.2),5.2,.047)+wave(p,vec2(4.1,-3.7),7.2,.021);
 NORMAL=normalize(NORMAL-(VIEW_MATRIX*vec4(r.x,0.,r.y,0.)).xyz);
 float rim=pow(1.-clamp(dot(VIEW,NORMAL),0.,1.),3.);
 float foam=smoothstep(1.32,1.87,swell+r.z*2.9+.14*sin(p.x*7.+p.y*4.));
 vec3 water=mix(vec3(.005,.022,.042),vec3(.024,.112,.143),smoothstep(-1.,1.9,swell));
 ALBEDO=mix(water,vec3(.67,.82,.84),foam);
 EMISSION=vec3(.095,.165,.215)*rim+ALBEDO*.16;
 ROUGHNESS=.24+foam*.51;
}
"""

const STONE := """
shader_type spatial;
// The film's whiteout otherwise saturates to solid fog before the first ridge.
render_mode cull_disabled,unshaded,fog_disabled;
varying vec3 p;
varying vec3 slope;
float hash(vec2 x){
 vec3 h=fract(x.xyx*vec3(.1031,.1030,.0973));
 h+=dot(h,h.yzx+33.33);
 return fract((h.x+h.y)*h.z);
}
float noise2(vec2 q){
 vec2 a=floor(q),b=fract(q);b=b*b*(3.-2.*b);
 return mix(mix(hash(a),hash(a+vec2(1,0)),b.x),mix(hash(a+vec2(0,1)),hash(a+1.),b.x),b.y);
}
void vertex(){p=VERTEX; slope=NORMAL;}
void fragment(){
 vec3 n=normalize(slope);
 vec2 q=vec2(p.x+.72*p.z,p.y+.21*p.x-.29*p.z);
 float drift=noise2(p.xz*.022);
 q+=vec2(11.*drift,7.*noise2(q*.063))+3.*vec2(noise2(q*.13),noise2(p.xz*.17));
 float seam=noise2(q*vec2(.045,.32));
 float flutes=noise2(vec2(q.x*.36,p.y*.035));
 float detail=.4*seam+.34*flutes+.26*noise2(q*1.18);
 float snow=smoothstep(.47,.7,n.y+.63*(drift-.5)+.96*(detail-.5)+.23*smoothstep(60.,330.,p.y));
 float light=clamp(dot(n,normalize(vec3(-.8,.53,-.23)))+.08,0.,1.);
 vec3 shale=vec3(.013,.032,.061)*(.42+detail*1.6+light);
 vec3 glacier=mix(vec3(.018,.077,.134),vec3(.25,.56,.68),flutes*flutes);
 float ice=smoothstep(.48,.69,drift+.17*seam)*(1.-smoothstep(110.,200.,p.y));
 vec3 powder=mix(vec3(.116,.204,.316),vec3(.83,1.04,1.27),light)*(.58+.8*detail);
 vec3 c=mix(mix(shale,glacier,ice),powder,snow);
 float distance_haze=smoothstep(330.,2110.,length(VERTEX));
 float bank=1.-smoothstep(14.,244.,p.y+74.*noise2(q*vec2(.008,.025))-32.);
 float fog=.09+.39*distance_haze+.54*bank;
 ALBEDO=mix(c,mix(vec3(.152,.264,.41),vec3(.325,.472,.63),bank),min(.95,fog));
}
"""

const SPINDRIFT := """
shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
void vertex(){
 float t=TIME*(.76+COLOR.r*.56);
 VERTEX.y+=mod(UV.x+22.-t*17.,416.)-22.-UV.x;
 VERTEX.x+=23.*sin(t*.81+COLOR.g*6.28)+6.*sin(t*2.3+COLOR.r*23.);
 VERTEX.z+=9.*sin(t*1.41+COLOR.b*19.);
}
void fragment(){ALBEDO=vec3(.76,.89,1.); ALPHA=.52*smoothstep(30.,150.,length(VERTEX))*(1.-smoothstep(400.,750.,length(VERTEX)));}
"""

func _ready() -> void:
	rng.seed = 578103
	var water := PlaneMesh.new()
	water.size = Vector2(3200,3200)
	water.subdivide_width = 639
	water.subdivide_depth = 639
	var ocean := _place("Ocean",water,WATER)
	ocean.position.y = -26
	ocean.extra_cull_margin = 4
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	_ranges()
	_finish("Fjords",STONE)
	# Keep the original fleet and snow placements after retiring the basalt rods.
	for i in 76: rng.randf()
	_falls()
	_finish("Icefalls")
	for side in [-1,1]:
		for i in 12:
			_ship(Vector3(-435+i*79+rng.randf_range(-14,14),-26,side*rng.randf_range(263,435)),rng.randf_range(-.63,.63),rng.randf_range(.73,1.48))
		for i in 5:
			_ship(Vector3(side*rng.randf_range(489,545),-26,-175+i*83),1.23,rng.randf_range(.69,1.15))
	_finish("Fleet")
	_dragon()
	_finish("Wyrm","""
shader_type spatial;
render_mode cull_disabled,unshaded;
void vertex(){
 float wing=smoothstep(209.,269.,VERTEX.y);
 VERTEX.y+=wing*20.*sin(TIME*1.24)+6.*sin(TIME*1.9-VERTEX.x*.041);
 VERTEX.x+=64.*sin(TIME*.105);
 VERTEX.z+=23.*cos(TIME*.21);
}
void fragment(){ALBEDO=vec3(.008,.016,.027);}
""")
	for i in 17500:
		var p := Vector3(rng.randf_range(-610,610),rng.randf_range(-19,390),rng.randf_range(-510,510))
		if absf(p.x)<435 and absf(p.z)<225: continue
		var size := rng.randf_range(.2,1.05)
		batch.set_uv(Vector2(p.y,0))
		_tri(p,p+Vector3(.88,-1.4,.32)*size,p+Vector3(.31,.02,-.24)*size,Color(rng.randf(),rng.randf(),rng.randf()))
	_finish("Blizzard",SPINDRIFT)

func _place(label:String, mesh:Mesh, code:String) -> MeshInstance3D:
	var obj := MeshInstance3D.new()
	obj.name = label
	obj.mesh = mesh
	obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if code.is_empty():
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.roughness = .69
		obj.material_override = mat
	else:
		var mat := ShaderMaterial.new()
		mat.shader = Shader.new()
		mat.shader.code = code
		obj.material_override = mat
	add_child(obj)
	return obj

func _finish(label:String,code:String="") -> void:
	if code.is_empty(): batch.generate_normals()
	var obj := _place(label,batch.commit(),code)
	if label=="Blizzard": obj.extra_cull_margin=40
	if label=="Wyrm": obj.extra_cull_margin=70
	batch.clear()
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)

func _tri(a:Vector3,b:Vector3,c:Vector3,tint:Color) -> void:
	batch.set_color(tint)
	batch.add_vertex(a)
	batch.add_vertex(b)
	batch.add_vertex(c)

func _quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,tint:Color) -> void:
	_tri(a,b,c,tint)
	_tri(a,c,d,tint)

func _ranges() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 177
	noise.frequency = .0031
	noise.fractal_gain = .46
	noise.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	noise.fractal_octaves = 6
	var mass := FastNoiseLite.new()
	mass.frequency = .0019
	mass.seed = 411
	mass.fractal_octaves = 4
	# Three offset watersheds, separated by low, mist-filled saddles.
	const N := 1536
	for j in 145:
		var r := 572.+6.4*j
		for i in N:
			var a := TAU*i/N
			var p := Vector3(cos(a),0,sin(a))*r
			var f := noise.get_noise_2d(p.x,p.z)
			var fold := mass.get_noise_2d(p.x,p.z)
			var shelf := r-653.+27.*sin(7.*a)+18.*sin(14.*a)+23.*fold
			var d := r+61.*sin(6.*a)+41.*fold
			var height := 121.+103.*exp(-pow((d-797.)/93.,2.))+213.*exp(-pow((d-1082.)/121.,2.))+318.*exp(-pow((d-1370.)/115.,2.))
			p.y=-48.+smoothstep(-19.,68.,shelf)*height*(.68+.48*fold+.24*f)+17.*f
			batch.add_vertex(p)
			if j>0:
				var k := j*N+i
				var h := j*N+(i+1)%N
				batch.add_index(k-N)
				batch.add_index(k)
				batch.add_index(h)
				batch.add_index(k-N)
				batch.add_index(h)
				batch.add_index(h-N)
	batch.generate_normals()

func _rod(a:Vector3,b:Vector3,start:float,end:float,tint:Color,sides:int=5) -> void:
	var axis := (b-a).normalized()
	var u := axis.cross(Vector3.RIGHT if absf(axis.y)>.9 else UP).normalized()
	var v := axis.cross(u)
	var last := u
	for i in range(1,sides+1):
		var t := TAU*i/sides
		var next := u*cos(t)+v*sin(t)
		_quad(a+last*start,b+last*end,b+next*end,a+next*start,tint)
		last=next

func _falls() -> void:
	for angle in [-2.22,-1.09,.69,2.63]:
		var radial := Vector3(cos(angle),0,sin(angle))
		for i in range(-23,24):
			if i in [-13,-12,7,8,9]: continue
			var lip := radial*rng.randf_range(606,616)+radial.cross(UP)*i*1.94+UP*(87.-absi(i)*1.6+rng.randf_range(-4,4))
			var ice := Color("5896af").lerp(Color("e4fcff"),rng.randf())
			var base := lip-UP*(lip.y+33.)
			_quad(base,lip,lip+radial*155-UP*19,base+radial*155,Color("315578"))
			_quad(base,base+radial.cross(UP)*3.,lip+radial.cross(UP)*3.,lip,Color("407095"))
			_rod(lip+radial*155-UP*19,lip,4,3.4,ice)
			var foot := lip-radial*15-UP*rng.randf_range(64,147)
			if i%4!=0: foot.y=-32
			_rod(lip+UP*2,foot,3.6,.18 if foot.y>0 else 2.3,ice)
			_rod(foot-UP*(foot.y+31),foot-UP*(foot.y+7)+radial*rng.randf_range(-12,12),9,.1,ice)

func _ship(pos:Vector3,yaw:float,s:float) -> void:
	var x := Vector3.RIGHT.rotated(UP,yaw)*s
	var z := x.cross(UP)
	var y := UP*s
	var gold := Color("bb8951")
	var canvas := Color("c4bba6") if rng.randf()>.32 else Color("883b39")
	for side in [-1,1]:
		var edge := pos-x*20+y*6
		for i in range(1,13):
			var t := i/6.-1.
			var rim:Vector3 = pos+x*20*t+z*side*4.6*(1.-t*t)+y*(3.1+2.9*pow(t,4))
			_quad(edge,rim,pos+x*t*17-y*4,pos+x*(t-1./6.)*17-y*4,Color("362a28"))
			_tri(edge,rim,pos+y*3,Color("54453c"))
			_rod(edge,rim,.21,.21,gold,4)
			edge=rim
	_rod(pos+x*17+y*4,pos+x*26+y*9,.34,.12,INK)
	for mast:int in [-1,1]:
		var root := pos+x*mast*7
		var top := root+y*(25-mast*3)
		_rod(root,top,.43,.18,INK)
		_tri(top,top-y*2,top-x*9-y,Color("a8312e"))
		for side in [-1,1]:
			_rod(top-y*2,pos+x*19*side+y*6,.074,.074,INK,3)
		var yard := x*.76+z*.65
		for tier in 2:
			var h := (top-root).length()/s-3.
			var low := 6.+tier*(h-6.)*.5
			var w := 6.6-tier*1.4
			var tip := root+y*(low+(h-6.)*.5)
			_rod(tip-yard*w,tip+yard*w,.17,.17,INK)
			for j in 5:
				var a := j*.2
				var b := a+.2
				var l := root+y*(low+.57+a*((h-6.)*.5-.57))+x*sin(a*PI)*2
				var r := root+y*(low+.57+b*((h-6.)*.5-.57))+x*sin(b*PI)*2
				_quad(l-yard*(w+1-a),r-yard*(w+1-b),r+yard*(w+1-b),l+yard*(w+1-a),canvas)

func _coil(t:float) -> Vector3:
	var tail := (1.-smoothstep(.31,.66,t))*sin(15.*t-.6)
	var neck := smoothstep(.76,.965,t)
	return Vector3(-214.+289.*t,165.+39.*t+20.*tail+32.*neck-7.*smoothstep(.96,1.,t),-455.+14.*sin(9.*t))

func _dragon() -> void:
	# Continuous rings avoid daylight between vertebrae in the film's vertex warp.
	var prev := PackedVector3Array()
	for i in 161:
		var t := i/160.
		var p := _coil(t)
		var w := .34+3.*smoothstep(0.,.56,t)+4.*exp(-pow((t-.694)/.093,2.))
		var normal := Vector3.BACK.cross(_coil(t+.002)-_coil(t-.002)).normalized()
		var ring := PackedVector3Array()
		for j in 13:
			var a := TAU*j/12.
			ring.append(p+w*(normal*cos(a)+Vector3.BACK*sin(a)))
			if i and j: _quad(prev[j-1],prev[j],ring[j],ring[j-1],INK)
		prev=ring
		if i>62 and i%4==0:
			_tri(p,p+Vector3(4,1,0),p+normal*w*1.8-Vector3.RIGHT*w,INK)
	var head := _coil(1.)
	_rod(head-Vector3(3,0,0),head+Vector3(6,-1,0),3.7,5.3,INK,10)
	_rod(head+Vector3(5,0,0),head+Vector3(20,-5,0),4,1.35,INK,8)
	_rod(head+Vector3(3,-3,0),head+Vector3(18,-10,0),2,.55,INK)
	for side:int in [-1,1]:
		var horn := head+Vector3(-6,5,side*6)
		_rod(head+Vector3(4,2,side*2),horn,2.1,1.1,INK)
		_rod(horn,horn+Vector3(-13,9+side*4,side*4),1.5,0,INK)
		var hip := _coil(.59+side*.018)
		var knee := hip+Vector3(6,-10,side*6)
		var heel := knee+Vector3(-16,-6,side*4)
		_rod(hip,knee,3,2,INK)
		_rod(knee,heel,2,1.1,INK)
		for toe in 3: _rod(heel,heel+Vector3(-6+toe*3,-3-toe,side*toe),1,.1,INK)
		_wing(_coil(.72),side)

func _wing(root:Vector3,side:int) -> void:
	# Bank across the lens. Leave windows of sky between the long finger bones.
	var elbow := root+Vector3(-8,14*side,side*17)
	var wrist := root+Vector3(14,33*side,side*37)
	_rod(root,elbow,3.5,2.5,INK)
	_rod(elbow,wrist,2.6,1.8,INK)
	_rod(wrist,wrist+Vector3(5,9*side,side*4),1.7,0,INK)
	var last := wrist
	for point:Vector3 in [Vector3(-83,51,78),Vector3(-101,36,63),Vector3(-84,22,48),Vector3(-61,13,32),Vector3(-39,6,16),Vector3(-24,0,0)]:
		var tip := root+point*Vector3(1 if side>0 else .68,side,side)
		var joint := wrist.lerp(tip,.51)+UP*side*4.
		_rod(wrist,joint,1.6,1.,INK)
		_rod(joint,tip,1.,.05,INK)
		if last==wrist:
			_tri(wrist,joint,tip,INK)
		else:
			var a := last
			for k in range(1,13):
				var t := k/12.
				var b := last.lerp(tip,t).lerp(wrist,.27*sin(PI*t))
				# Torn sail between spars; keep a continuous web at the wrist.
				if k==2 or k==3:
					_tri(wrist,wrist.lerp(a,.29),wrist.lerp(b,.29),INK)
				else:
					_tri(wrist,a,b,INK)
				a=b
		last=tip
	_tri(elbow,wrist,last,INK)
	_tri(elbow,root,last,INK)
