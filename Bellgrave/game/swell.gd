extends Node3D

var water: float = -0.4:
	set(value):
		water = value
		if is_instance_valid(_sea):
			_sea.position.y = value
			_wet.set_shader_parameter(&"level",value)
			_dive.set_shader_parameter(&"level",value)

var _root: Node3D
var _sea: MeshInstance3D
var _wet: ShaderMaterial
var _dive: ShaderMaterial
var _mist: MeshInstance3D
var _rng := RandomNumberGenerator.new()
var _parts: Array[Mesh] = []
var _groups := {}
var _frame: Transform3D
var _body: StaticBody3D
const ROCK := Color("475560")
const SALT := Color("949487")
const TAR := Color("24232b")
const BRASS := Color("ba8045")
const LIGHT := Color("ffbb62")

func make(points: Array, links: Array) -> void:
	if is_instance_valid(_root):
		_root.free()
	_root = Node3D.new()
	add_child(_root)
	_rng.seed = 9821
	if points.is_empty(): return
	_prepare()
	var centers: Array[Vector3] = []
	for p in points:
		centers.append(Vector3(p.x,0,p.z if p is Vector3 else p.y))
	var bounds := AABB(centers[0],Vector3.ZERO)
	var roads := {}
	for edge: Vector2i in links:
		var a := centers[edge.x]
		var b := centers[edge.y]
		var d := (b-a).normalized()
		if roads.has(a+d): continue
		roads[a+d] = true
		roads[b-d] = true
		_begin((a+b)*0.5,d)
		_bridge()
		_flush(_root,200)
	for p in centers:
		bounds = bounds.expand(p)
		for d: Vector3 in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
			if not roads.has(p+d):
				_begin(p+d*33,d)
				_gate()
				_flush(_root,190)
	_coast(bounds)
	_ocean(bounds)
	water = water

func _shader(code: String) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = code
	return mat

func _prepare() -> void:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.044
	noise.fractal_octaves = 4
	var image := noise.get_seamless_image(384,384)
	image.generate_mipmaps()
	var tex := ImageTexture.create_from_image(image)
	_wet = _shader(STONE)
	_dive = _shader(DIVE)
	var waves := _shader(SEA)
	for m: ShaderMaterial in [_wet,_dive,waves]:
		m.set_shader_parameter(&"grain",tex)
	_sea = MeshInstance3D.new()
	_sea.material_override = waves
	var pillar := CylinderMesh.new()
	pillar.radial_segments = 7
	pillar.rings = 0
	pillar.bottom_radius = 0.5
	pillar.top_radius = 0.31
	pillar.height = 1
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE
	var lamp := StandardMaterial3D.new()
	lamp.emission_enabled = true
	lamp.emission = LIGHT
	lamp.emission_energy_multiplier = 2.5
	var glass := BoxMesh.new()
	glass.size = Vector3.ONE
	glass.material = lamp
	cube.material = _wet
	pillar.material = _wet
	var crag := pillar.duplicate() as CylinderMesh
	crag.radial_segments = 17
	crag.rings = 15
	crag.top_radius = .022
	var stone := _shader(CLIFF)
	stone.set_shader_parameter(&"grain",tex)
	crag.material = stone
	_parts = [cube,pillar,glass,crag]

func _begin(p: Vector3,d: Vector3) -> void:
	_frame = Transform3D(Basis(Vector3.UP.cross(d),Vector3.UP,d),p)
	_body = StaticBody3D.new()
	_root.add_child(_body)
	_body.transform = _frame

func _solid(p: Vector3,size: Vector3) -> void:
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	col.shape = box
	_body.add_child(col)
	col.position = p

func _piece(p: Vector3,size: Vector3,c: Color,kind := 0,rot := Vector3.ZERO) -> void:
	if not _groups.has(kind): _groups[kind] = []
	_groups[kind].append([Transform3D(Basis.from_euler(rot).scaled_local(size),p),c])

func _flush(parent: Node3D,limit: float) -> void:
	for k in _groups:
		var entries: Array = _groups[k]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = _parts[k]
		mm.instance_count = entries.size()
		for i in entries.size():
			mm.set_instance_transform(i,entries[i][0])
			mm.set_instance_color(i,entries[i][1])
		var batch := MultiMeshInstance3D.new()
		batch.multimesh = mm
		batch.visibility_range_end = limit
		batch.visibility_range_end_margin = 12
		if limit == 0 or k == 2: batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(batch)
		batch.transform = _frame
	_groups.clear()

func _bridge() -> void:
	_solid(Vector3(0,-1,0),Vector3(10,2,44))
	_piece(Vector3(0,-1.63,0),Vector3(10,2.96,44),TAR)
	for i in 22:
		for j in 5:
			_piece(Vector3(j*2-4,-0.13,i*2-21),Vector3(1.986,0.26,1.985),ROCK.lerp(SALT,_rng.randf_range(0.15,0.48)))
	for side in [-1,1]:
		var x: float = side*5.35
		_solid(Vector3(x,1,0),Vector3(0.7,3,44))
		_piece(Vector3(x,-0.85,0),Vector3(0.7,2.8,44),ROCK)
		for y in [0.64,1.35]:
			_piece(Vector3(x,y,0),Vector3(0.2,0.16,44),BRASS)
		for i in 9:
			var z := i*5.4-21.6
			_piece(Vector3(x,0.7,z),Vector3(0.66,1.6,0.68),SALT)
			if i%2 == 0:
				_piece(Vector3(side*5.8,0,z),Vector3(1.6,7.8,1.55),ROCK,1)
				_piece(Vector3(x,2.65,z),Vector3(0.3,2.65,0.3),TAR)
				_piece(Vector3(x,3.55,z),Vector3(0.44,0.86,0.44),LIGHT,2)
				_piece(Vector3(x,4.05,z),Vector3(0.7,0.19,0.7),BRASS)
		for z in [-20,20]:
			_piece(Vector3(side*4.4,0.013,z),Vector3(0.12,0.027,3.9),BRASS)

func _gate() -> void:
	_solid(Vector3(0,4,0.8),Vector3(14,10,1.6))
	_piece(Vector3(0,3,1),Vector3(11,8,0.9),TAR)
	for i in 16:
		_piece(Vector3((i-7.5)*0.66,3.4,0.48),Vector3(0.62,7.2,0.23),Color("513731").lerp(TAR,_rng.randf()*0.65))
	for y in [0.6,2.7,5.4,6.8]:
		_piece(Vector3(0,y,0.3),Vector3(11,0.32,0.2),ROCK)
		for i in 11: _piece(Vector3(i-5,y,0.165),Vector3(0.12,0.12,0.1),BRASS)
	for side in [-1,1]:
		var x: float = side*5.97
		_piece(Vector3(x,4,1.3),Vector3(2,11,2.6),ROCK)
		for y in [0.8,6.9,9.4]: _piece(Vector3(x,y,1.3),Vector3(2.5,0.55,3),SALT)
		_piece(Vector3(x,10.9,1.3),Vector3(2.15,2.8,2.15),TAR,1)
		_piece(Vector3(x,4.6,-0.13),Vector3(0.32,2.1,0.28),LIGHT,2)
		_piece(Vector3(side*0.2,3.4,0.16),Vector3(0.24,7,0.22),BRASS)
		_piece(Vector3(0,3.45,0),Vector3(11.4,0.35,0.19),TAR,0,Vector3(0,0,side*0.47))
	_piece(Vector3(0,7.65,1),Vector3(12,1.45,2.4),ROCK)
	_piece(Vector3(0,8.45,1),Vector3(13,0.28,2.7),SALT)
	_piece(Vector3(0,3.5,-0.16),Vector3(1.7,1.7,0.23),BRASS,0,Vector3(0,0,PI/4))
	_piece(Vector3(0,3.5,-0.31),Vector3(1.3,1.3,0.15),TAR,0,Vector3(0,0,PI/4))
	_piece(Vector3(0,3.5,-0.43),Vector3(0.16,1.14,0.17),LIGHT,2)

func _coast(bounds: AABB) -> void:
	for d: Vector3 in [Vector3.RIGHT,Vector3.LEFT,Vector3.BACK,Vector3.FORWARD]:
		var span := absf(bounds.size.dot(Vector3.UP.cross(d)))*0.5+135
		var rim := bounds.get_center()+d*absf(bounds.size.dot(d))*0.5
		_frame = Transform3D(Basis(Vector3.UP.cross(d),Vector3.UP,d),rim)
		var phase := _rng.randf()*TAU
		for i in range(-int(span)-115,int(span)+115,32):
			var mass := .59+.34*sin(i*.032+phase)+.16*cos(i*.059)
			var z := _rng.randf_range(136,182)
			for n in 7:
				var height := 22+mass*_rng.randf_range(80,174)*(1.-n*.13)
				var width := _rng.randf_range(32,69)*(1.-n*.107)
				if n==0:
					height = _rng.randf_range(70,170)
					width = 106
				_piece(Vector3(i+_rng.randf_range(-20,20),height*.5-9,z-n*9+(78 if n==0 else 0)),Vector3(width,height,width*1.28),ROCK.darkened(_rng.randf()*.48),3,Vector3(.12*sin(phase),_rng.randf()*TAU,.19*cos(i*.036)))
		_flush(_root,0)
		for i in 5:
			var ship := Node3D.new()
			_root.add_child(ship)
			ship.position = rim+d*_rng.randf_range(65,91)+Vector3.UP.cross(d)*(i-2)*(span-146)*.5
			ship.rotation.y = atan2(d.x,d.z)+_rng.randf_range(-.44,.44)
			_frame = Transform3D.IDENTITY
			for j in 26:
				_piece(Vector3(_rng.randf_range(-21,21),-2,_rng.randf_range(-6,7)),Vector3(11,_rng.randf_range(4,9),9),ROCK,3,Vector3(0,j,.32))
			_flush(ship,340)
			_frame = Transform3D(Basis.from_euler(Vector3(_rng.randf_range(.18,.49),0,_rng.randf_range(-.2,.21))),Vector3.UP*2)
			_wreck(i)
			_flush(ship,340)

func _spar(a: Vector3,b: Vector3,r: float,c := TAR) -> void:
	var rot := Basis(Quaternion(Vector3.UP,(b-a).normalized()))
	_piece((a+b)*.5,Vector3(r,a.distance_to(b),r),c,0,rot.get_euler())

func _wreck(index: int) -> void:
	var oak := Color("633e30")
	for j in range(-14,15):
		var u := j/15.0
		var beam := 4.6*(1.-.87*u*u)
		var deck := 2.+2.4*pow(u,4)
		_piece(Vector3(j,deck-2.9,0),Vector3(1.05,4.8,beam*1.48),TAR)
		for side in [-1,1]:
			var rib := Vector3(j,deck-1.,beam*side)
			_piece(rib,Vector3(.31,4.+_rng.randf(),.31),oak,0,Vector3(-side*.26,0,0))
			if j>6 and j<11 and side<0: continue
			for k in 6:
				_piece(rib+Vector3(0,1.-k*.64,side*(.1-k*.12)),Vector3(1.24,.61,.4),BRASS if k==1 else oak.lerp(TAR,_rng.randf()),0,Vector3(0,side*u*.47,u*u*u*.56))
	_piece(Vector3(-11,4,0),Vector3(6,3.2,5.3),TAR)
	for j in 5: _piece(Vector3(-13+j,4.4,-2.7),Vector3(.5,.8,.12),LIGHT,2)
	_spar(Vector3(12,3,0),Vector3(23,8,0),.43)
	for j in 3:
		var x := j*9.-9.
		var h := 26. if j==1 else (7. if j==index%3 else 18.)
		var tip := Vector3(x-1,h,0)
		_spar(Vector3(x,1,0),tip,.47)
		for end in [Vector3(-14,4,0),Vector3(22,7,0),Vector3(x-3,2,-4),Vector3(x+2,2,-4)]: _spar(tip,end,.085)
		if h<10: continue
		for k in 2:
			var yard := tip-Vector3(0,3+k*6,0)
			var tilt := Vector3(4+k,_rng.randf_range(-1.9,1.9),1.4)
			_spar(yard-tilt,yard+tilt,.26)
			for strip in 18:
				var f := strip/17.
				var a := yard+tilt*(2.*f-1.)
				var length := _rng.randf_range(.5,2.7)+3.*absf(cos(f*4.+j))
				var b := a+Vector3(-.7,-length*.52,-.86)
				_spar(a,b,.55,Color("854537") if index%2 else Color("857968"))
				if strip%4: _spar(b,a+Vector3(-1,-length,-.56),.51,Color("674238"))

func _ocean(bounds: AABB) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(bounds.size.x,bounds.size.z)+Vector2.ONE*620
	plane.subdivide_width = int(plane.size.x/3)
	plane.subdivide_depth = int(plane.size.y/3)
	_sea.mesh = plane
	_sea.position = bounds.get_center()
	_sea.extra_cull_margin = 2
	_sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(_sea)
	_sea.material_override.set_shader_parameter(&"rim",Vector4(_sea.position.x,_sea.position.z,bounds.size.x*0.5,bounds.size.z*0.5))
	_mist = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(2,2)
	_mist.mesh = quad
	_dive.render_priority = 6
	_mist.material_override = _dive
	_mist.extra_cull_margin = 16000
	_mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(_mist)

func _process(_delta: float) -> void:
	if not is_instance_valid(_sea): return
	var camera := get_viewport().get_camera_3d()
	if camera == null: return
	# Storm banks sit behind the transparent waves; dive haze covers them.
	var order := 6 if camera.global_position.y < water+.1 else -1
	if _dive.render_priority != order: _dive.render_priority = order

const COMMON := """
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
uniform float level;
float field(vec2 p) {return texture(grain,p).r;}
float lace(vec2 p) {
 vec2 uv=p*0.095;
 float a=field(uv+TIME*vec2(.021,.034));
 float b=field(uv.yx*1.31+vec2(-.026,.018)*TIME+a*.056);
 return pow(max(0.,1.-abs(a+b-1.)*3.8),3.);
}
"""
const CLIFF := """shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled;
varying vec3 w;
"""+COMMON+"""
void vertex(){
 vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 float r=textureLod(grain,p.xz*.009+p.y*.002,0.).r;
 float t=VERTEX.y+.5;
 float fault=textureLod(grain,VERTEX.xz*.24+MODEL_MATRIX[3].xz*.03,0.).r;
 VERTEX.xz*=(.31+r*.72+fault*.78)*(1.+1.75*t*t);
 VERTEX.x+=.19*t*t;
 VERTEX.y+=(r-.5)*.18;
 w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
 vec3 n=normalize(cross(dFdy(w),dFdx(w)));
 vec2 q=vec2(w.x+w.z,w.y+.073*w.x+.55*sin(w.z*.15));
 float cracks=field(q*vec2(.018,.002));
 float layers=field(q*vec2(.002,.038)+cracks*.033);
 float cut=field(q*vec2(.058,.009)+layers*.016);
 float light=.17+.8*max(0.,dot(n,vec3(.69,.62,-.37)));
 float grit=smoothstep(.24,.67,cracks*.46+layers*.23+cut*.31);
 vec3 rock=COLOR.rgb*vec3(.12,.17,.23)*light*(.13+grit*1.35);
 float dist=distance(w,CAMERA_POSITION_WORLD);
 float drift=field(w.xz*.002+TIME*.001);
 float fog=.12+.64*smoothstep(46.,295.,dist)+.46*exp(-max(w.y,0.)*.048)*drift;
 ALBEDO=mix(rock,vec3(.042,.082,.134)*(.61+drift*.54),fog);
}
"""
const STONE := """shader_type spatial;
varying vec3 w;
"""+COMMON+"""
void vertex(){w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 vec2 q=w.xz+vec2(.31,1.)*w.y;
 float patina=field(q*.073)+field(q*.49)*.41;
 float wet=1.-smoothstep(level-.1,level+.48,w.y+patina*.28-.22);
 float seam=field(q*vec2(.027,.18));
 ALBEDO=COLOR.rgb*COLOR.rgb*(.31+patina*.38+seam*.18)*mix(vec3(1.),vec3(.36,.58,.62),wet);
 ROUGHNESS=mix(.88,.25,wet);
 if(wet>.01) EMISSION=vec3(.022,.089,.082)*lace(q)*wet;
}
"""
const DEPTH := """
uniform sampler2D depth_map : hint_depth_texture,filter_nearest,repeat_disable;
vec3 scene_pos(vec2 uv,mat4 inv,mat4 cam){
 float z=texture(depth_map,uv).r;
 vec4 p=inv*vec4(uv*2.-1.,mix(z,z*2.-1.,-CLIP_SPACE_FAR),1.);
 return (cam*vec4(p.xyz/p.w,1.)).xyz;
}
"""
const SEA := """shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,fog_disabled;
uniform vec4 rim;
varying vec3 w;
varying float crest;
"""+COMMON+DEPTH+"""
void vertex(){
 w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 vec2 edge=abs(w.xz-rim.xy)-rim.zw;
 float offshore=smoothstep(35.,100.,max(edge.x,edge.y));
 crest=sin(dot(w.xz,vec2(.31,.16))+TIME*1.52)*.61+sin(dot(w.xz,vec2(-.12,.49))-TIME*1.84)*.39;
 float wave=crest*(.082+offshore*1.48)+sin(dot(w.xz,vec2(.11,-.14))+TIME*.91)*(.028+offshore*.72);
 VERTEX.y+=wave; w.y+=wave;
}
void fragment(){
 vec3 hit=scene_pos(SCREEN_UV,INV_PROJECTION_MATRIX,INV_VIEW_MATRIX);
 vec3 eye=CAMERA_POSITION_WORLD-w;
 vec3 v=normalize(eye);
 float dist=length(eye);
 vec2 q=w.xz;
 float a=field(q*vec2(.041,.097)+TIME*vec2(.023,-.014));
 float b=field(q.yx*vec2(.16,.057)+TIME*vec2(.031,.012)+a*.066);
 float c=field(q*vec2(.19,.48)-TIME*.047+b*.051);
 vec3 n=normalize(vec3((a-.5)*.58+(c-.5)*.23,1.,(b-.5)*.64+(c-.5)*.16));
 float f=pow(1.-clamp(abs(dot(n,v)),0.,1.),3.);
 float shine=pow(max(dot(reflect(-v,n),normalize(vec3(.4,.52,-.76))),0.),180.);
 float depth=max(0.,w.y-hit.y);
 float band=1.-smoothstep(.035,.52+(.5-b)*.48,length(w-hit));
 float swell=field(q*vec2(.008,.019)+vec2(.004,-.009)*TIME+b*.017);
 float foam=band*smoothstep(.4,.8,c+.23*a)+smoothstep(.71,1.05,crest+swell*.16)*smoothstep(.55,.81,b+c*.19);
 float shallow=1.-smoothstep(1.7,6.,depth);
 float near_wave=1.-smoothstep(12.,63.,dist);
 float caustic=lace(hit.xz+hit.y*.4)*shallow*near_wave;
 float bloom=smoothstep(.54,.81,swell*.73+a*.27)*near_wave;
 float spark=smoothstep(.62,.81,c)*smoothstep(.52,.74,b);
 float plankton=bloom*(.09+.63*lace(q*.65)+4.1*spark)+.23*band;
 vec3 sea=mix(vec3(.002,.009,.023),vec3(.004,.034,.042),shallow)*(.44+swell);
 sea+=vec3(.026,.053,.095)*f*(.23+b)+vec3(.019,.15,.16)*caustic+shine*vec3(.54,.71,.91);
 sea+=vec3(.03,.9,.72)*plankton+vec3(.01,.029,.039)*(a+b+c-1.4);
 ALBEDO=mix(sea,vec3(.32,.52,.61),clamp(foam,0.,1.));
 ALPHA=clamp(.31+.33*f+.54*(1.-shallow)+foam*.54+shine*.47+plankton*.27,.16,.98);
 if(eye.y<0.) ALPHA=.22+.25*f;
}
"""
const DIVE := """shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,depth_test_disabled,fog_disabled;
"""+COMMON+DEPTH+"""
void vertex(){POSITION=vec4(VERTEX.xy,1.,1.);}
void fragment(){
 vec3 p=scene_pos(SCREEN_UV,INV_PROJECTION_MATRIX,INV_VIEW_MATRIX);
 vec3 dir=p-CAMERA_POSITION_WORLD;
 float h=level-CAMERA_POSITION_WORLD.y;
 if(h<-.07){
  float dist=length(dir);
  float bank=field(p.xz*.004+vec2(.003,0.)*TIME+p.y*.002);
  float air=smoothstep(26.,92.,dist)*(1.-smoothstep(115.,205.,dist));
  ALBEDO=vec3(.012,.029,.061)*(.42+bank);
  ALPHA=air*(.58+.37*bank)*smoothstep(.1,.48,-h);
 }else{
 float travel=length(dir)*clamp(max(h,.0)/max(dir.y,.0001),0.,1.);
 float glow=lace(p.xz+p.y*.44)*(1.-smoothstep(4.,22.,travel));
 ALBEDO=vec3(.005,.062,.101)+vec3(.055,.32,.29)*glow;
 ALPHA=smoothstep(-.07,.09,h)*(.16+.56*(1.-exp(-travel*.046)));
 }
}
"""
