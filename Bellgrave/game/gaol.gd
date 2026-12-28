extends Node3D

# One instanced batch per chamber. All wall fittings use local +Z into the room.
const STONE = Color("657579")
const EDGE = Color("939891")
const IRON = Color("37383d")
const RUST = Color("995234")
const OAK = Color("71432d")
const GILT = Color("ce9952")
const DARK = Color("12171e")
const FIRE = Color("ff983f")
const NAMES = ["The Hanging Cells", "Manacle Hall", "The Oubliette", "Keymakers Refuge", "Condemned Chapel", "Executioners Court"]
const TINT = [Color("54c4bb"),Color("e69750"),Color("48b6d9"),Color("ffad47"),Color("ba83ee"),Color("f44931")]
var _frame: Transform3D
var _poses: Array[Transform3D] = []
var _inks: PackedColorArray
var _data: PackedColorArray
var _rng := RandomNumberGenerator.new()
var _id: int
var _hub: Vector3
var _unit: BoxMesh

func make(rooms:Array, heights:Array, links:Array) -> void:
	_unit = BoxMesh.new()
	_unit.material = _masonry()
	for i in range(6,12):
		_id = i-6
		_rng.seed = 9135+i
		var r: Rect2 = rooms[i]
		var c := r.get_center()
		_hub = Vector3(c.x,heights[i],c.y)
		var doors := [false,false,false,false]
		for pair: Vector2i in links:
			if i != pair.x and i != pair.y: continue
			var delta: Vector2 = rooms[pair.x+pair.y-i].get_center()-c
			if absf(delta.x)>absf(delta.y): doors[1 if delta.x>0 else 3] = true
			else: doors[2 if delta.y>0 else 0] = true
		_frame = Transform3D.IDENTITY
		_box(Vector3(0,-0.05,0),Vector3(r.size.x,0.1,r.size.y),STONE,1)
		_box(Vector3(0,11.05,0),Vector3(r.size.x,0.1,r.size.y),STONE*0.55,2)
		_crown(minf(r.size.x,r.size.y)*0.155)
		for side in 4:
			var rot := Basis(Vector3.UP,-side*PI/2)
			var half := r.size[side%2]*0.5
			var depth := r.size[1-side%2]*0.5
			_frame = Transform3D(rot,rot*Vector3(0,0,-depth))
			if doors[side]:
				_span(-half,-4.0)
				_span(4.0,half)
				for sign_x in [-1,1]:
					_pier(4.32*sign_x)
					_lantern(4.34*sign_x,3.2,0.76,FIRE)
			else:
				_span(-half,half)
			if side%2==0:
				_light(_frame*Vector3(0,4,3),FIRE if side==0 else TINT[_id],11,3.8)
		_flush()

func _flush() -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.use_custom_data = true
	batch.mesh = _unit
	batch.instance_count = _poses.size()
	for j in _poses.size():
		batch.set_instance_transform(j,_poses[j])
		batch.set_instance_color(j,_inks[j])
		batch.set_instance_custom_data(j,_data[j])
	var part := MultiMeshInstance3D.new()
	part.multimesh = batch
	part.position = _hub
	part.name = NAMES[_id]
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(part)
	_poses.clear()
	_inks.clear()
	_data.clear()

func _box(p:Vector3, size:Vector3, ink:Color, kind:int=0, rot:Basis=Basis.IDENTITY) -> void:
	_poses.append(_frame*Transform3D(rot.scaled_local(size),p))
	_inks.append(ink.srgb_to_linear())
	_data.append(Color(kind+_id*0.125,_hub.x,_hub.y,_hub.z))

func _rod(a:Vector3,b:Vector3,w:float,ink:Color,kind:int=0) -> void:
	var d := b-a
	_box((a+b)*0.5,Vector3(w,d.length()+w*0.25,w),ink,kind,Basis(Quaternion(Vector3.UP,d.normalized())))

func _ring(p:Vector3,r:float,w:float,ink:Color,flat:=false,n:=12,kind:=0) -> void:
	var prev := p+Vector3.RIGHT*r
	for i in range(1,n+1):
		var a := TAU*i/n
		var next := p+Vector3(cos(a),0 if flat else sin(a),sin(a) if flat else 0)*r
		_rod(prev,next,w,ink,kind)
		prev = next

func _light(p:Vector3,ink:Color,reach:float,power:float) -> void:
	var l := OmniLight3D.new()
	l.position = _hub+p
	l.light_color = ink
	l.omni_range = reach
	l.light_energy = power
	l.omni_attenuation = 0.65
	l.distance_fade_enabled = true
	l.distance_fade_begin = 48
	l.distance_fade_length = 12
	add_child(l)

func _lantern(x:float,y:float,z:float,col:Color) -> void:
	_box(Vector3(x,y,z),Vector3(0.25,0.57,0.25),col,3)
	for s in [-1,1]:
		_box(Vector3(x,y+s*0.32,z),Vector3(0.41,0.1,0.41),IRON)
		_box(Vector3(x+s*0.12,y,z+0.14),Vector3(0.035,0.61,0.035),GILT)

func _pier(x:float) -> void:
	_box(Vector3(x,5.5,0.31),Vector3(0.48,11,0.48),EDGE,2)
	for y in [0.35,1.0,6.7,7.1,10.6]:
		_box(Vector3(x,y,0.35),Vector3(0.63,0.26,0.62),IRON if y==1.0 else EDGE)

func _span(lo:float,hi:float) -> void:
	var length := hi-lo
	var mid := (lo+hi)/2
	_box(Vector3(mid,5.5,0.12),Vector3(length,11,0.24),STONE,2)
	for y in [0.22,6.85,10.6]:
		_box(Vector3(mid,y,0.26),Vector3(length,0.33,0.27),EDGE,2)
	var count := maxi(1,roundi((length-1.6)/5.5))
	var width := (length-1.6)/count
	for j in range(count+1):
		var x := lo+0.8+j*width
		_pier(x)
		if j==count: break
		x += width/2
		# Paired rising ribs and a corroded keystone.
		for s in [-1,1]:
			var foot := Vector3(x+s*width*0.5,7,0.45)
			var bend := Vector3(x+s*width*0.34,8.65,0.45)
			_rod(foot,bend,0.32,EDGE)
			_rod(bend,Vector3(x,9.95,0.45),0.31,EDGE)
		_box(Vector3(x,9.92,0.46),Vector3(0.46,0.7,0.47),RUST)
		_box(Vector3(x,4.1,0.26),Vector3(3.15,5.05,0.055),DARK)
		for k in range(-4,5):
			_box(Vector3(x+0.345*k,4.1,0.32),Vector3(0.075,5.1,0.08),IRON)
		for h in [1.53,3.2,6.52]:
			_box(Vector3(x,h,0.36),Vector3(3.36,0.15,0.14),RUST)
		_fixture(x)
		for k in 5:
			var chip := _rng.randf_range(0.07,0.21)
			_box(Vector3(x+_rng.randf_range(-1.7,1.7),0.038,_rng.randf_range(0.6,1.35)),Vector3(chip,0.09,chip*0.6),STONE,0,Basis(Vector3.UP,k))

func _wheel(p:Vector3,r:float) -> void:
	_ring(p,r,0.155,OAK,false,18)
	_ring(p,r*0.83,0.055,GILT)
	for i in 10:
		var d := Vector3(cos(i*TAU/10),sin(i*TAU/10),0)
		_rod(p,p+d*r*1.12,0.096,RUST)
	_box(p,Vector3(0.32,0.32,0.42),GILT)

func _fixture(x:float) -> void:
	var accent: Color = TINT[_id]
	match _id:
		0: # Suspended tapered gibbets with a padlocked iron belt.
			var y := _rng.randf_range(3.8,5.0)
			var start := _poses.size()
			var pivot := _hub + _frame*Vector3(x,11,1.6)
			_rod(Vector3(x,y+3,1.6),Vector3(x,11,1.6),0.068,IRON)
			for j in 5:
				var offset := j*0.29-0.58
				_box(Vector3(x+offset,y,1.6),Vector3(0.23,0.09,2*sqrt(0.77-offset*offset)),OAK)
			_ring(Vector3(x,y+1.29,2.49),0.125,0.046,IRON,false,8)
			_box(Vector3(x,y+1.06,2.59),Vector3(0.05,0.13,0.03),DARK)
			for h in [0,1.1,2.45]:
				_ring(Vector3(x,y+h,1.6),0.88,0.105,RUST,true)
			for k in 12:
				var p := Vector3(x,y,1.6)+Vector3(cos(k*PI/6),0,sin(k*PI/6))*0.88
				_rod(p,p+Vector3.UP*2.45,0.073,IRON)
				_rod(p+Vector3.UP*2.45,Vector3(x,y+3.1,1.6),0.07,IRON)
			_box(Vector3(x,y+1.05,2.52),Vector3(0.32,0.41,0.12),GILT)
			_lantern(x,y+0.36,1.6,accent)
			# Flag all pieces with the same world-space suspension point.
			for j in range(start,_poses.size()):
				_data[j] = Color(4+_data[j].r,pivot.x,pivot.y,pivot.z)
		1:
			for s in [-1,1]:
				_rod(Vector3(x-1.38*s,1,0.48),Vector3(x+1.38*s,5.9,0.48),0.24,OAK)
				for j in 9:
					var p := Vector3(x+s*(1.22-j*0.055),5.7-j*0.27,0.62)
					if j%2==0: _ring(p,0.157,0.049,RUST,false,7)
					else: _box(p,Vector3(0.065,0.38,0.09),GILT)
				_ring(Vector3(x+s*0.74,3.1,0.61),0.37,0.106,GILT)
				_ring(Vector3(x+s*1.12,1.5,0.61),0.22,0.09,RUST)
			_lantern(x,7.4,0.53,accent)
		2:
			_wheel(Vector3(x,5.1,0.56),1.22)
			for s in [-1,1]:
				_rod(Vector3(x+s,0.12,0.53),Vector3(x+s,5.2,0.53),0.078,GILT)
			for k in range(-2,3):
				_box(Vector3(x+k*0.34,2.17,0.294),Vector3(0.11,1.14,0.01),accent,3)
		3:
			_wheel(Vector3(x-0.48,5.1,0.6),0.96)
			_wheel(Vector3(x+0.96,4.5,0.6),0.51)
			_box(Vector3(x,1.21,0.48),Vector3(3.5,0.23,0.72),OAK)
			for j in range(-3,4):
				var u := x+j*0.42
				var y := _rng.randf_range(2.05,2.6)
				_box(Vector3(u,y,0.49),Vector3(0.074,1.03,0.08),OAK)
				_box(Vector3(u,y+0.47,0.49),Vector3(0.37 if j%2 else 0.15,0.21,0.17),EDGE)
			_lantern(x+1.4,1.66,0.58,FIRE)
		4:
			for j in range(-4,5):
				var h := 6.2-absf(j)*0.68
				_box(Vector3(x+j*0.34,1.65+h/2,0.39),Vector3(0.27,h,0.045),accent if j%2 else Color("36498f"),3)
			_ring(Vector3(x,5.5,0.51),1.22,0.13,GILT,false,20)
			_box(Vector3(x,4.66,0.54),Vector3(0.27,5.28,0.16),GILT)
			_box(Vector3(x,5.52,0.55),Vector3(2.92,0.25,0.18),GILT)
			for j in range(-5,6):
				_lantern(x+j*0.29,1.1+0.07*absf(j),0.52,FIRE)
		5:
			for s in [-1,1]:
				_box(Vector3(x+s*1.23,3.55,0.48),Vector3(0.29,7.1,0.26),OAK)
				_box(Vector3(x+s*1.23,5.82,0.62),Vector3(0.32,0.33,0.13),GILT)
			for h in [1.45,6.78]:
				_box(Vector3(x,h,0.49),Vector3(3.1,0.48,0.29),OAK)
			_box(Vector3(x,5,0.51),Vector3(2.15,1.18,0.13),IRON)
			for k in range(-6,7):
				_box(Vector3(x+k*0.165,4.5+k*0.039,0.51),Vector3(0.166,0.87-k*0.078,0.14),EDGE)
			_rod(Vector3(x-1.06,3.81,0.53),Vector3(x+1.06,4.59,0.53),0.065,accent,3)
			_ring(Vector3(x,1.52,0.65),0.41,0.11,RUST)
			_lantern(x,7.36,0.5,accent)

func _crown(r:float) -> void:
	var col: Color = TINT[_id]
	var y := 7.15 if _id!=2 else 8.6
	_ring(Vector3(0,y,0),r,0.24,IRON,true,32)
	_ring(Vector3(0,y-0.17,0),r,0.055,col,true,32,3)
	for j in 16:
		var d := Vector3(cos(j*PI/8),0,sin(j*PI/8))
		var p := d*r+Vector3.UP*y
		if j%2==0:
			_rod(p,d*r*0.46+Vector3.UP*10.9,0.098,RUST)
			_lantern(p.x,y+0.39,p.z,col)
		else:
			_rod(p,p-Vector3.UP*(0.6+_id*0.22),0.12,GILT)
	_light(Vector3(0,y-1.2,0),col,r+10,5.3)

func _masonry() -> ShaderMaterial:
	var n := FastNoiseLite.new()
	n.frequency = 0.044
	n.fractal_octaves = 5
	var im := n.get_seamless_image(256,256)
	im.generate_mipmaps()
	var mat := ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 p;
varying flat vec2 info;
varying vec3 face;
void vertex(){
 info=vec2(floor(INSTANCE_CUSTOM.x),fract(INSTANCE_CUSTOM.x)*8.);
 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz-INSTANCE_CUSTOM.yzw;
 face=normalize(mat3(MODEL_MATRIX)*NORMAL);
 if(info.x>=4.){
  info.x-=4.;
  float phase=dot(INSTANCE_CUSTOM.yw,vec2(.73,1.27));
  float angle=.031*sin(TIME*(1.24+.11*cos(phase))+phase);
  float a=cos(angle), b=sin(angle);
  mat2 swing=mat2(vec2(a,b),vec2(-b,a));
  vec3 delta=p;
  delta.xy=swing*p.xy-p.xy;
  delta.z=0.;
  VERTEX+=inverse(mat3(MODEL_MATRIX))*delta;
  face.xy=swing*face.xy;
  p.y+=11.;
 }
}
void fragment(){
 vec3 c=COLOR.rgb;
 vec2 uv=abs(face.y)>.7?p.xz:vec2(abs(face.z)>.7?p.x:p.z,p.y);
 float grit=texture(grain,uv*.52).r;
 float stain=texture(grain,uv*vec2(.12,.043)).r;
 float wet=1.-smoothstep(.35,1.95,p.y+stain*.9);
 ROUGHNESS=.78-wet*.45;
 if(info.x>2.5){
  float t=TIME*7.+dot(MODEL_MATRIX[3].xz,vec2(2.3,1.7));
  EMISSION=c*(1.35+.19*sin(t)+.12*sin(2.37*t));
 }
 else if(info.x>.5){
  bool pool=info.x<1.5;
  vec2 stone=uv/(pool?vec2(1.65,1.23):vec2(1.54,.69));
  stone.x+=.5*mod(floor(stone.y),2.);
  vec2 edge=abs(fract(stone+.023*(grit-.5))-.5);
  float seam=smoothstep(.451,.495,max(edge.x,edge.y));
  float tone=fract(sin(dot(floor(stone),vec2(43.74,13.19)))*2345.1);
  c*= (.42+.46*tone+.55*grit)*(1.-.68*seam);
  float seep=smoothstep(.49,.74,stain+grit*.09);
  c*=mix(vec3(1.),vec3(.36,.54,.46),seep);
  c*=1.-.36*wet;
  ROUGHNESS=.86-.18*seep-.24*wet;
  if(pool){
   float r=length(p.xz);
   if(abs(info.y-2.)<.1 && r<4.1){
    vec2 bars=abs(fract(p.xz*2.)-.5);
    c=r>3.75?vec3(.26,.13,.06):mix(vec3(.002,.009,.013),vec3(.09,.115,.12),smoothstep(.37,.43,max(bars.x,bars.y)));
   }
   float wave=texture(grain,uv*vec2(.067,.32)+vec2(.017,.025)*TIME).r;
   float drift=texture(grain,uv*vec2(.21,.08)-vec2(.028,.01)*TIME).r;
   float water=smoothstep(.27,.64,.65*texture(grain,uv*.038).r+.35*grit+.19*seam);
   // Staggered ceiling leaks: an expanding crest and a weaker trailing ring.
   vec2 cell=floor(uv/4.);
   float seed=fract(sin(dot(cell,vec2(37.2,81.5)))*531.7);
   vec2 d=mod(uv,4.)-vec2(1.4+seed,2.5-seed);
   float age=fract(TIME*.39+seed);
   float front=length(d)-age*1.23;
   float rip=cos(front*42.)*(1.-smoothstep(.03,.24,abs(front)))*(1.-age)*water;
   float sheen=pow(clamp(1.-dot(NORMAL,VIEW),0.,1.),3.);
   c=mix(c,vec3(.004,.027,.035),.13+.31*water);
   EMISSION=vec3(.024,.085,.105)*(sheen*(.1+wave*drift)*water+.72*max(rip,0.));
   vec2 slope=mix(.065*(vec2(grit,stain)-.5),vec2(.13,.21)*(vec2(drift,wave)-.5),water);
   slope+=.14*rip*d/max(length(d),.01);
   NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(slope.x,0.,slope.y));
   ROUGHNESS=mix(.79,.46,water)+.055*(grit-.5);
   SPECULAR=.16;
  }
 }else{c*=.53+grit*.88;}
 ALBEDO=c;
 EMISSION+=c*.105;
}
"""
	mat.shader = shader
	mat.set_shader_parameter("grain",ImageTexture.create_from_image(im))
	return mat
