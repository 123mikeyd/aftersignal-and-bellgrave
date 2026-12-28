extends Node3D

# Each ward has its own culling bounds. Local +Z points out of the city square.
const NAMES := ["Marching Square","Iron Prison","Imperial Mint","Kennels","Horn Tower","Siege Yard","Chapel of Spikes","King's Court"]
const ROCK := Color("635f60")
const ASH := Color("96918a")
const DARK := Color("38363d")
const INK := Color("16141a")
const IRON := Color("46424a")
const GOLD := Color("d49849")
const PATINA := Color("39706c")
const WOOD := Color("71422e")
const BLOOD := Color("982536")
const LIT := Color("ff8337")
const ICE := Color("c2ced4")
const UP := Vector3.UP
var _rng := RandomNumberGenerator.new()
var _frame := Transform3D.IDENTITY
var _parts := {}
var _shapes := {}
var _surface: ShaderMaterial

func make(points:Array) -> void:
	for old in get_children():
		if old.has_meta(&"bastion"): old.free()
	if not _surface: _materials()
	for i in mini(points.size(),8):
		_rng.seed = 19031+i*861
		var ward := Node3D.new()
		ward.name = NAMES[i]
		ward.set_meta(&"bastion",i)
		ward.position = points[i]
		add_child(ward)
		_frame = Transform3D.IDENTITY
		_foundation(i)
		for q in 4:
			var b := Basis(UP,PI*.25+q*PI*.5)
			_frame = Transform3D(b,b.z*25.0)
			_perimeter(q,i)
			match i:
				0: _parade(q)
				1: _prison(q)
				2: _mint(q)
				3: _kennels(q)
				4: _horn(q)
				5: _engines(q)
				6: _chapel(q)
				7: _court(q)
		_flush(ward)

func _materials() -> void:
	var noise := FastNoiseLite.new()
	noise.frequency = .055
	noise.fractal_octaves = 5
	var img := noise.get_seamless_image(256,256)
	img.generate_mipmaps()
	_surface = ShaderMaterial.new()
	_surface.shader = Shader.new()
	_surface.shader.code = """
shader_type spatial;
uniform sampler2D grit : repeat_enable, filter_linear_mipmap;
varying vec3 p;
varying vec3 n;
varying float kind;
void vertex(){
 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 n=normalize(mat3(MODEL_MATRIX)*NORMAL);
 kind=INSTANCE_CUSTOM.x;
}
void fragment(){
 vec2 uv=abs(n.y)>.7 ? p.xz : vec2(dot(p.xz,normalize(vec2(n.z,-n.x)+vec2(.00001))),p.y);
 float stain=texture(grit,uv*.042).r;
 float grain=texture(grit,uv*.59).r;
 float wear=.50+.58*stain+.39*grain;
 vec3 base=COLOR.rgb;
 if(kind<.5){
  vec2 tile=(uv+.044*(grain-.5))/vec2(1.53,abs(n.y)>.7?1.06:.65);
  tile.x+=.5*mod(floor(tile.y),2.);
  vec2 edge=abs(fract(tile)-.5);
  float seam=smoothstep(.438,.495,max(edge.x,edge.y));
  float id=fract(52.982*fract(dot(floor(tile),vec2(.06711,.00584))));
  wear*=mix(.76+id*.42, .34,seam);
  base=mix(base,vec3(.43,.47,.52),smoothstep(.61,.83,stain+.12*(grain-.5))*max(n.y,0.)*.72);
 }
 if(kind>1.5 && kind<2.5){ METALLIC=.68; ROUGHNESS=.23+.39*grain; }
 else{ROUGHNESS=.73+.24*grain;}
 ALBEDO=base*wear;
 if(kind>2.5){EMISSION=base*(2.6+.24*sin(TIME*5.+p.y*4.)+grain);}
}
"""
	_surface.set_shader_parameter(&"grit",ImageTexture.create_from_image(img))
	_shapes[0] = BoxMesh.new()
	for k in [1,2,3,4]:
		var m := CylinderMesh.new()
		m.height=1
		m.radial_segments = 96 if k==3 else (16 if k==1 else 8)
		m.rings=0
		m.bottom_radius=1
		m.top_radius=0 if k==2 else (.46 if k==4 else 1.0)
		_shapes[k]=m

func _add(k:int,p:Vector3,size:Vector3,c:Color,b:=Basis.IDENTITY) -> void:
	if not _parts.has(k): _parts[k]=[]
	var kind := 1
	if c in [ROCK,ASH,DARK]: kind=0
	elif c in [IRON,GOLD,PATINA]: kind=2
	elif c==LIT: kind=3
	var tint := c.darkened(_rng.randf_range(0,.13))
	_parts[k].append([_frame*Transform3D(b.scaled_local(size),p),tint.srgb_to_linear(),kind])

func _flush(ward:Node3D) -> void:
	for k in _parts:
		var mm := MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_colors=true
		mm.use_custom_data=true
		mm.mesh=_shapes[k]
		mm.instance_count=_parts[k].size()
		for j in mm.instance_count:
			var part:Array=_parts[k][j]
			mm.set_instance_transform(j,part[0])
			mm.set_instance_color(j,part[1])
			mm.set_instance_custom_data(j,Color(part[2],0,0))
		var batch := MultiMeshInstance3D.new()
		batch.multimesh=mm
		batch.material_override=_surface
		ward.add_child(batch)
	_parts.clear()

func _box(x:float,y:float,z:float,w:float,h:float,d:float,c:Color) -> void:
	_add(0,Vector3(x,y,z),Vector3(w,h,d),c)

func _round(x:float,y:float,z:float,r:float,h:float,c:Color,k:=1) -> void:
	_add(k,Vector3(x,y,z),Vector3(r,h,r),c)

func _beam(a:Vector3,b:Vector3,w:float,c:Color,d:=0.0) -> void:
	_add(0,(a+b)*.5,Vector3(w,a.distance_to(b),d if d>0 else w),c,Basis(Quaternion(UP,a.direction_to(b))))

func _disc(p:Vector3,r:float,d:float,c:Color) -> void:
	_add(1,p,Vector3(r,d,r),c,Basis(Vector3.RIGHT,PI*.5))

func _foundation(i:int) -> void:
	_round(0,-1,0,28,2,ASH if i==7 else ROCK,3)
	_round(0,-3.4,0,27.55,3,DARK,3)
	_round(0,-4.9,0,27.9,.44,ASH,3)
	_round(0,-52,0,20,96,DARK,3)
	for j in 16:
		var rot := Basis(UP,j*TAU/16)
		var v := rot.z*23.3
		_add(0,v-UP*51,Vector3(4.3,98,6.2),ROCK,rot)
		for y in [-7,-20,-49,-79]:
			_add(0,v+UP*y,Vector3(5.2,1.1,7.4),ASH,rot)
		_beam(v-UP*18,rot.z*27.1-UP*4,1.35,DARK,2.1)
	# Flush segmented campaign seal and chipped flagstone fragments, never obstacles.
	for j in 48:
		var rot := Basis(UP,j*TAU/48)
		_add(0,rot.z*9.4+UP*.006,Vector3(1.19,.012,.22),GOLD if i in [2,7] else IRON,rot)
		if j%3==0: _add(0,rot.z*8.8+UP*.007,Vector3(.24,.014,.7),IRON,rot)
	for j in 85:
		var rot := Basis(UP,_rng.randf()*TAU)
		var v := rot.z*_rng.randf_range(10,23)
		if minf(absf(v.x),absf(v.z))>5.6:
			_add(0,v+UP*.01,Vector3(_rng.randf_range(.12,.49),.04,.16),DARK,rot)

func _perimeter(q:int,i:int) -> void:
	_box(0,-1.48,.4,23,2.94,8.3,DARK)
	for x in [-9,0,9]:
		_box(x,-50.2,1,4.4,99.6,5.3,ROCK)
		for y in [-4,-12,-26,-56]: _box(x,y,1,5.1,.8,6.2,ASH)
	for j in range(-6,7):
		var x:=j*1.76
		var h:float=_rng.randf_range(1.2,3.6) if (j+q)%5==0 else 4.1
		_box(x,h*.5,3.9,1.755,h,1.2,ROCK)
		_box(x,h,3.9,1.78,.28,1.42,ASH)
		if h>4: _box(x,h+.6,3.9,1,1.1,1.16,DARK)
	for side in [-1,1]:
		var x:float=side*10.3
		var h:float=_rng.randf_range(4,8)+(4 if i in [1,7] else 0)
		_round(x,h*.5,.2,1.72,h,ROCK)
		for y in [.4,h-1,h]: _round(x,y,.2,1.94,.44,ASH)
		_round(x,h+1.9,.2,2.04,3.7,PATINA if i==2 else IRON,2)
		_box(x,h-2.2,-1.54,.23,1.34,.13,LIT)
		_round(x,1,-3, .41,2,IRON)
		_round(x,2,-3,.73,.62,IRON,4)
		for a in 5:
			_round(x+cos(a*2.5)*.28,2.54,-3+sin(a*2.5)*.28,.26,_rng.randf_range(.75,1.55),LIT,2)
		for j in 12:
			var r:=_rng.randf_range(.1,.52)
			_add(0,Vector3(x+_rng.randf_range(-1.3,1.3),.08,-4.05),Vector3(r,.8*r,1.35*r),ASH,Basis(Vector3.ONE.normalized(),j))

func _banner(x:float,h:float,z:float,c:Color) -> void:
	_box(x,h,z,2.8,.14,.16,GOLD)
	for j in 7:
		var length:=5.6-.41*absf(j-3)-_rng.randf()*.59
		var depth:=z+.09*sin(j*1.7)
		_box(x+(j-3)*.32,h-length*.5,depth,.34,length,.15,c)
		_box(x+(j-3)*.32,h-1.35-absf(j-3)*.23,depth-.09,.33,.31,.05,GOLD)
	_box(x,h-2.28,z-.2,.14,2.24,.08,GOLD)

func _parade(q:int) -> void:
	for j in 5: _box(0,.29+j*.59,-2+j,16,.59,1.24,ROCK if j%2 else ASH)
	for x in [-7,-3.5,0,3.5,7]:
		var h:float=10.0+(4 if x==0 else 0)+q*.5
		_box(x,h*.5,2,.29,h,.29,WOOD)
		_round(x,h+.65,2,.38,1.5,GOLD,2)
		_banner(x,h-.7,1.83,BLOOD if x!=0 else INK)
	for j in 17:
		var x:=j*.93-7.44
		_disc(Vector3(x,1.6,-2.24),.57,.19,BLOOD)
		_disc(Vector3(x,1.6,-2.38),.19,.14,GOLD)
		_box(x,2.8,-1.89,.087,4,.087,WOOD)
		_round(x,5.12,-1.89,.18,.75,IRON,2)

func _prison(q:int) -> void:
	var tiers:=3+q%2
	_box(0,tiers*2,1,16,tiers*4,5.8,DARK)
	for l in tiers:
		var y:=l*4.0
		_box(0,y+3.83,.3,17,.45,7,IRON)
		for x in [-6,-2,2,6]:
			_box(x,y+1.9,-1.96,3.06,3.25,.14,INK)
			_box(x,y+2,-2.07,1.9,.15,.14,LIT if (x+l+q)%3==0 else ROCK)
			for j in 8: _box(x-1.4+j*.4,y+1.93,-2.27,.13,3.44,.17,IRON)
			_box(x,y+1.38,-2.43,3.2,.18,.14,IRON)
	for x in [-8,-4,0,4,8]:
		_box(x,tiers*2,-2.6,.81,tiers*4.2,1.1,ROCK)
		_round(x,tiers*4+1.8,-2.6,.62,3.8,IRON,2)
	for j in 25: _round(j*.64-7.68,tiers*4+.82,-2.56,.16,1.9,IRON,2)

func _mint(q:int) -> void:
	_round(0,5,0,4.35,10,ASH)
	for y in [1,7.6,9.85]: _round(0,y,0,4.53,.35,GOLD)
	for j in 6:
		_round(0,10.4+j*.69,0,4.42*sqrt(1.0-pow(j/6.0,2)),.86,PATINA)
	_round(0,15.3,0,1.07,3.8,GOLD,2)
	_disc(Vector3(0,5.12,-4.11),2.25,.36,GOLD)
	_disc(Vector3(0,5.12,-4.32),1.93,.14,PATINA)
	for j in 8:
		var b:=Basis(Vector3.BACK,j*PI/4)
		_add(0,Vector3(0,5.12,-4.45)+b.y*.86,Vector3(.23,1.45,.1),GOLD,b)
	for x in [-6.6,6.6]:
		var h:float=11.0+q+(4 if x<0 else 0)
		_round(x,h*.5,1,1.32,h,DARK)
		for y in [h,h-1.1,h-5]: _round(x,y,1,1.5,.44,GOLD)
		_round(x,h+.12,1,1.2,.28,LIT)
		_box(x,2,-1.53,4.1,4,4,ROCK)
		_box(x,1.52,-3.58,2.7,2.47,.2,INK)
		for j in 6: _box(x-1+j*.4,1.2,-3.71,.21,1.78,.1,LIT)

func _kennels(q:int) -> void:
	for j in 3:
		var x:=float(j-1)*5.75
		var h:float=4.4+(1.8 if j==1 else 0)+q*.27
		_box(x,h*.5,.7,5.5,h,5.5,WOOD)
		_box(x,1.9,-2.12,4,3.8,.21,INK)
		for side in [-1,1]:
			_box(x+2.46*side,h*.5,-2.28,.42,h,.44,WOOD)
			_beam(Vector3(x,h+2.6,.6),Vector3(x+side*2.91,h-.1,.6),.33,DARK,7.2)
			_beam(Vector3(x,h+2.6,-3.05),Vector3(x+side*2.91,h-.1,-3.05),.24,WOOD)
			_round(x+side*.47,h+.66,-2.62,.23,1.25,ICE,2)
		_disc(Vector3(x,h,-2.51),.75,.28,ICE)
		for a in [-.29,.29]: _disc(Vector3(x+a,h,-2.7),.15,.11,INK)
		for a in 9:
			var px:=x-2+a*.5
			var height:=_rng.randf_range(2.5,3.35)
			_box(px,height*.5,-4,.21,height,.24,WOOD)
			_round(px,height+.36,-4,.18,.82,IRON,2)
		for y in [.55,2.15]: _box(x,y,-4.16,4.65,.2,.18,IRON)
		for a in [-.23,.23]: _disc(Vector3(x+a,1.23,-2.26),.081,.07,LIT)

func _horn(q:int) -> void:
	var h:float=30.0 if q==2 else 12.0+q*2
	_round(0,h*.5,0,3.54,h,ROCK)
	for y in [1,h*.44,h-2,h]: _round(0,y,0,4.14,.64,IRON)
	for j in 12:
		var b:=Basis(UP,j*TAU/12)
		_add(0,b.z*3.52+UP*h*.49,Vector3(.4,h,.57),ASH,b)
		_add(0,b.z*3.92+UP*(h*.67),Vector3(.24,2.36,.12),LIT,b)
	_round(0,h+7,0,4.35,8,IRON,2)
	for x in [-2.6,2.6]:
		_box(x,h+1.5,0,.57,3.8,.57,WOOD)
		_banner(x,h-2.4,-3.66,BLOOD)
	# Flared bronze bells with recessed black throats.
	for j in [-1,0,1]:
		var x:float=j*4.66
		var y:=h+1.5 if j==0 else h*.52
		if j!=0: _beam(Vector3(0,y-5,1),Vector3(x,y,1),.68,WOOD)
		_add(4,Vector3(x,y,-.6),Vector3(1.92,5.9,1.92),GOLD,Basis(Vector3.RIGHT,PI*.5))
		_disc(Vector3(x,y,-3.54),2.03,.28,GOLD)
		_disc(Vector3(x,y,-3.71),1.76,.09,INK)
		_disc(Vector3(x,y,-3.79),.62,.11,IRON)

func _engines(q:int) -> void:
	for sign_x in [-1,1]:
		var x:float=sign_x*4.95
		var h:float=7.2+q*.9+(2 if sign_x==1 else 0)
		for z in [-2.42,2.42]:
			_box(x,1.38,z,8.8,.61,.56,WOOD)
			for a in [-3.45,3.45]:
				_beam(Vector3(x+a,1.43,z),Vector3(x,h,z),.49,WOOD)
				_disc(Vector3(x+a,1.2,z),1.19,.76,IRON)
				_disc(Vector3(x+a,1.2,z),.89,.83,WOOD)
				_disc(Vector3(x+a,1.2,z),.29,1.04,GOLD)
			_box(x,h*.47,z,5.4,.34,.4,WOOD)
		_disc(Vector3(x,h,0),.54,6.07,IRON)
		var end:=Vector3(x+sign_x*3.7,h+8,0)
		_beam(Vector3(x-sign_x*1.85,h-4,0),end,.64,WOOD)
		_box(x-sign_x*1.85,h-4,0,2.56,2.92,3.73,DARK)
		for a in [-1.5,1.5]:
			_box(x-sign_x*1.85,h-4,a,2.72,3,.26,IRON)
			_beam(end,Vector3(x,h+.3,a),.083,ASH)
		_round(end.x,end.y,0,1.21,1.13,IRON,4)

func _chapel(q:int) -> void:
	var h:float=14.0+q*2
	_box(0,h*.5,1,11,h,6,DARK)
	_round(0,h+5,0,4.43,11,IRON,2)
	for x in [-7,-4,4,7]:
		var y:=h+3 if abs(x)<6 else h*.64
		_round(x,y*.5,-1.33,1.57,y,ROCK)
		_round(x,y,-1.33,1.77,.64,ASH)
		_round(x,y+4,-1.33,1.68,8.63,IRON,2)
		_beam(Vector3(x,.3,-4.2),Vector3(x,y*.71,-2),.89,ASH)
	for j in range(-4,5):
		var x:=j*.6
		var y:=8.24-absf(x)*1.63
		_box(x,y*.5,-2.16,.55,y,.23,INK)
		_box(x,y*.5+.3,-2.31,.21,y-.8,.11,LIT)
		_round(x,y+1,-2.3,.27,2.21,ASH,2)
	var p:=Vector3(0,h-3.4,-2.4)
	_disc(p,2.75,.36,ASH)
	_disc(p+Vector3.FORWARD*.23,2.48,.21,BLOOD)
	for j in 12:
		var b:=Basis(Vector3.BACK,j*TAU/12)
		_disc(p+b.y*1.76+Vector3.FORWARD*.37,.39,.11,LIT)
		_add(0,p+b.y*1.24+Vector3.FORWARD*.47,Vector3(.15,2.47,.2),IRON,b)
	_disc(p+Vector3.FORWARD*.6,.64,.21,GOLD)

func _court(q:int) -> void:
	var h:float=17.0 if q==2 else 10.7+q
	_box(0,h*.5,2.22,16.2,h,4.4,ASH)
	for j in 4: _box(0,.2+j*.4,-2.55+j*.65,17-j,.4,3.4,ASH)
	for x in [-7,-4.3,4.3,7]:
		_round(x,h*.52,-2.7,.72,h,ASH)
		for y in [1.7,2.14,h-1,h]: _round(x,y,-2.7,.91,.42,GOLD)
		_round(x,h+2.74,-2.7,.87,4.91,IRON,2)
		_banner(x,h-1,-3.68,BLOOD)
	_box(0,h,.1,17.5,.84,8,ROCK)
	_box(0,h+.44,.1,17.7,.19,8.16,GOLD)
	_box(0,h*.5,-.12,6,h,.38,INK)
	for j in range(-4,5):
		var y:=h-1-absf(j)*.99
		_box(j*.61,y*.5,-.52,.48,y,.4,GOLD)
		_round(j*.61,y+.66,-.52,.31,1.42,GOLD,2)
		var spike:=7.6-absf(j)*1.17
		_round(j*1.39,h+.53+spike*.5,.15,.94,spike,GOLD,2)
	_round(0,h+1,.15,3.55,1.25,IRON)
	_box(0,2.54,-1.7,4.7,2,2.52,BLOOD)
	for x in [-2,2]: _box(x,3.4,-1.7,.65,2.5,2.9,GOLD)
