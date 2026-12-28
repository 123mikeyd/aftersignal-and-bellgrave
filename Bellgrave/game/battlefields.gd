extends Node3D

var kind = 0
var rng := RandomNumberGenerator.new()
var frame := Transform3D.IDENTITY
var batches := {}
var sails: Node3D
const WOOD = Color("56352a")
const IRON = Color("282532")
const ROCK = Color("635e60")
const GOLD = Color("dba954")
const RED = Color("a32130")
const CLOTH = Color("dfcaa2")
const SNOW = Color("e1efff")
const Y = Vector3.UP
const X = Vector3.RIGHT
const Z = Vector3.BACK

# Each quadrant has one inner bastion and two outer positions.
static func solids(k:int) -> Array:
	var result := []
	for i in 4:
		for j in 3:
			var angle := deg_to_rad(90*i + [45,22,68][j] + ((k*7+i*5+j*3)%9-4))
			var dist := 14.0 if j==0 else 30.5
			var radius := 4.3 if j==0 else 3.95
			result.append(Vector3(cos(angle)*dist,radius,sin(angle)*dist))
	return result

func _ready():
	rng.seed = 831+kind
	detail.seed=18921+kind
	var obstacles := solids(kind)
	_floor_mesh(obstacles)
	if kind in [0,2]: _litter()
	for i in obstacles.size():
		var v:Vector3 = obstacles[i]
		_place(Vector3(v.x,0,v.z),v.y/4.0)
		match kind:
			0:
				if i%3==1: _stack()
				else: _house(i%2==0)
			1:
				if i%3==0: _cage()
				else: _keep(4.0+i%5)
			2: _tent(i%3==0)
			3:
				if i%3==2: _drift()
				else: _shrine(i%3==0)
	match kind:
		0: _town()
		1: _prison()
		2: _camp()
		3: _pass()
	_flush(self)
	set_process(sails!=null)

func _process(delta:float):
	sails.rotate_z(delta*0.34)

func _place(p:Vector3,s:=1.0,angle:=INF):
	frame = Transform3D(Basis(Y,atan2(-p.x,-p.z) if angle==INF else angle).scaled(Vector3.ONE*s),p)

# One draw batch per primitive; transforms are accumulated in landmark space.
func _part(shape:String,p:Vector3,size:Vector3,c:Color,b:=Basis.IDENTITY):
	if not batches.has(shape): batches[shape]=[]
	var batch:Array=batches[shape]
	batch.append(frame*Transform3D(b*Basis.from_scale(size),p))
	batch.append(c)

func _box(p:Vector3,size:Vector3,c:Color,b:=Basis.IDENTITY):
	_part("box",p,size,c,b)

func _round(p:Vector3,r:float,h:float,c:Color,shape:="drum",b:=Basis.IDENTITY):
	_part(shape,p,Vector3(r,h,r),c,b)

func _beam(a:Vector3,b:Vector3,w:float,c:Color):
	_box((a+b)*0.5,Vector3(w,a.distance_to(b),w),c,Basis(Quaternion(Y,(b-a).normalized())))

var grain:Texture2D
var weathered:ShaderMaterial
var cloth_mat:ShaderMaterial
var detail:=RandomNumberGenerator.new()

# Sample in metres, not primitive UVs: adjacent beams share the same scale of wear.
func _weather():
	if weathered: return weathered
	weathered=ShaderMaterial.new()
	weathered.shader=Shader.new()
	weathered.shader.code="""shader_type spatial;
	uniform sampler2D grain:repeat_enable,filter_linear_mipmap_anisotropic;
	varying vec3 world;
	varying vec3 axis;
	void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; axis=abs(MODEL_NORMAL_MATRIX*NORMAL);}
	float n(vec2 p){return texture(grain,p).r;}
	void fragment(){
	 vec2 p=axis.y>max(axis.x,axis.z)?world.xz:vec2(axis.x>axis.z?world.z:world.x,world.y);
	 float stain=n(p*.029), fleck=n(p*.61), streak=n(p*vec2(.39,.043));
	 float pores=n(p*1.83);
	 float patina=smoothstep(.25,.61,.46*stain+.34*streak+.2*fleck);
	 float damp=smoothstep(.05,1.15,world.y+.75*(stain-.5));
	 vec3 pigment=pow(COLOR.rgb,vec3(2.05));
	 ALBEDO=pigment*(.38+.71*patina+.39*(pores-.5)+.54*(fleck-.5))*(.4+.6*damp);
	 ROUGHNESS=.74+.22*stain;
	 NORMAL_MAP=vec3(.5+.32*(fleck-.5),.5+.28*(pores-.5),1.);
	}"""
	weathered.set_shader_parameter("grain",grain)
	return weathered

func _plume(smoke:bool):
	var m:=ShaderMaterial.new()
	m.shader=Shader.new()
	m.shader.code="""shader_type spatial;
	render_mode unshaded,cull_disabled,depth_draw_never;
	uniform sampler2D grain:repeat_enable,filter_linear_mipmap;
	uniform bool smoke;
	varying float phase;
	void vertex(){
	 vec3 origin=MODEL_MATRIX[3].xyz;
	 phase=origin.x*1.78+origin.z*3.1+origin.y;
	 vec2 scale=vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz));
	 MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],vec4(origin,1.));
	 VERTEX.xy*=scale;
	 VERTEX.x+=scale.x*(1.-UV.y)*(.12+.08*sin(phase+TIME*(smoke?.9:6.)));
	}
	void fragment(){
	 float t=TIME*(smoke?.042:.26);
	 vec2 p=UV+vec2(phase,t);
	 float a=texture(grain,p*.115).r;
	 float f=.68*a+.32*texture(grain,p*.31+vec2(0.,t*.22)).r;
	 float y=1.-UV.y;
	 float edge=length((UV-.5)*2.);
	 if(smoke){
	  ALBEDO=mix(vec3(.022,.017,.023),vec3(.143,.118,.112),f);
	  ALPHA=.83*smoothstep(.0,.51,1.-edge+1.24*(f-.52))*(1.-smoothstep(.72,1.,edge));
	 }else{
	  float heat=1.-y-abs(UV.x-.5+.23*(a-.5))*1.87+1.56*(f-.5);
	  ALBEDO=mix(vec3(1.4,.049,.004),vec3(4.,1.68,.21),smoothstep(.17,.8,heat));
	  ALPHA=smoothstep(.05,.31,heat)*smoothstep(0.,.17,UV.y)*smoothstep(0.,.25,y)*(1.-smoothstep(.37,.5,abs(UV.x-.5)));
	 }
	}"""
	m.set_shader_parameter("grain",grain)
	m.set_shader_parameter("smoke",smoke)
	return m

func _flush(parent:Node3D):
	for key in batches:
		var mesh:PrimitiveMesh
		if key=="box": mesh=BoxMesh.new()
		elif key in ["smoke","fire"]: mesh=QuadMesh.new()
		else:
			var cylinder:=CylinderMesh.new()
			cylinder.radial_segments=10 if key=="drum" else 7
			cylinder.rings=0
			cylinder.height=1
			cylinder.bottom_radius=1
			cylinder.top_radius=1 if key=="drum" else (0.67 if key=="base" else 0.01)
			mesh=cylinder
		var mat:=StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo=true
		mat.roughness=0.89
		if key=="fire" or key=="lamp":
			mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.emission_enabled=true
			mat.emission=Color(1,.17,.015)*1.1
		if key in ["fire","smoke"]: mesh.material=_plume(key=="smoke")
		elif key!="lamp" and kind in [0,2]: mesh.material=_weather()
		else: mesh.material=mat
		var data:Array=batches[key]
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_colors=true
		mm.mesh=mesh
		mm.instance_count=data.size()>>1
		for i in mm.instance_count:
			mm.set_instance_transform(i,data[2*i])
			mm.set_instance_color(i,data[2*i+1])
		var node:=MultiMeshInstance3D.new()
		node.multimesh=mm
		if key in ["fire","smoke"]: node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(node)
	batches.clear()

func _floor_mesh(obstacles:Array):
	var plane:=PlaneMesh.new()
	plane.size=Vector2(240,240)
	var shader:=Shader.new()
	shader.code="""shader_type spatial;
uniform int biome;
uniform vec3 sites[12];
uniform sampler2D grain : repeat_enable,filter_linear_mipmap_anisotropic;
varying vec2 p;
void vertex(){p=VERTEX.xz;}
float n(vec2 v){return texture(grain,v).r;}
void fragment(){
 float r=length(p); float a=n(p*.018), b=n(p*.12), grit=n(p*.8);
 float f=.5+.62*(.55*a+.32*b+.13*grit-.5);
 float path=1.-smoothstep(1.4,3.3,min(abs(p.x),abs(p.y))+1.6*(b-.5));
 float rim=smoothstep(42.7,43.2,r);
 vec3 dirt=mix(vec3(.063,.033,.025),vec3(.39,.235,.115),smoothstep(.26,.76,f));
 vec3 c=dirt; float wet=0.;
 if(biome==0){
  c=mix(dirt,vec3(.38,.245,.063),smoothstep(.49,.64,f)*(1.-path));
  c*=.7+.3*smoothstep(.34,.46,a);
 }else if(biome==1){
  vec2 q=p*vec2(.61,1.18); q.x+=.5*mod(floor(q.y),2.); vec2 edge=abs(fract(q)-.5);
  float joint=smoothstep(.433,.493,max(edge.x,edge.y)+.09*(b-.5));
  c=vec3(.15,.183,.172)*(.53+n(floor(q)*.073))*(1.-joint*.62);
  wet=max(rim,1.-smoothstep(.455,.51,.79*a+.21*b));
  float rip=n(p*vec2(.05,.65)+vec2(0.,TIME*.029));
  c=mix(c,mix(vec3(.016,.064,.093),vec3(.105,.265,.28),rip)+.22*smoothstep(.66,.78,rip),wet);
 }else if(biome==2){
  float rut=abs(min(abs(p.x),abs(p.y))-1.14+.3*(a-.5));
  c=mix(dirt*.78,vec3(.126,.145,.052),smoothstep(.31,.71,a)*(1.-path));
  c*=.54+.46*smoothstep(.035,.16,rut);
 }else{
  c=mix(vec3(.13,.175,.24),vec3(.76,.855,.95),smoothstep(.19,.47,f-.07*path));
  c+=.055*n(p*vec2(.02,.49));
 }
 float relief=0.;
 if(biome==0 || biome==2){
  vec2 road=abs(p.x)<abs(p.y)?p:p.yx;
  float bend=.31*sin(road.y*.28)+.12*sin(road.y*.83)+.09*(b-.5);
  float rut=abs(abs(road.x+bend)-.91+.084*(grit-.5));
  float groove=(1.-smoothstep(.045,.17,rut))*smoothstep(.21,.45,b);
  float lip=smoothstep(.08,.16,rut)*(1.-smoothstep(.16,.27,rut));
  float loam=n(p*.043), grit2=n(p*.28);
  float pools=1.-smoothstep(.307,.343,.53*loam+.35*b+.12*grit2-.115*groove);
  wet=max(pools,groove*.67);
  vec3 clay=mix(vec3(.042,.024,.017),vec3(.21,.122,.067),smoothstep(.29,.69,.6*loam+.4*grit2));
  c=mix(c*.56,clay,.49+.38*path)*(1.-.52*groove+.34*lip);
  c=mix(c,vec3(.047,.041,.038)+.031*loam,pools*.87);
  relief=(lip-groove)*.17;
 }
 float shade=1.;
 for(int i=0;i<12;i++){float d=distance(p,sites[i].xz)/sites[i].y; shade=min(shade,smoothstep(.52,1.45,d));}
 c*=mix(.39,1.,shade)*(.69+.39*b+.23*grit);
 c*=1.-.24*smoothstep(42.,43.,r)*(1.-smoothstep(43.,44.,r));
 ALBEDO=c; ROUGHNESS=mix(.92,.23,wet); NORMAL_MAP=vec3(.5+(.23*(b-.5)+relief)*(1.-wet),.5+.32*(grit-.5)*(1.-wet),1.);
}"""
	var noise:=FastNoiseLite.new()
	noise.frequency=.085
	noise.fractal_octaves=4
	var img:=noise.get_seamless_image(512,512)
	img.generate_mipmaps()
	var mat:=ShaderMaterial.new()
	mat.shader=shader
	grain=ImageTexture.create_from_image(img)
	mat.set_shader_parameter("grain",grain)
	mat.set_shader_parameter("sites",PackedVector3Array(obstacles))
	mat.set_shader_parameter("biome",kind)
	plane.material=mat
	var floor_node:=MeshInstance3D.new()
	floor_node.mesh=plane
	floor_node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(floor_node)

func _burn(p:Vector3,s:float):
	for i in 13:
		var h:=rng.randf_range(1.1,3.9)*s
		_round(p+Vector3(rng.randf_range(-1,1)*s,h*.37,rng.randf_range(-.7,.7)*s),s*1.41,h*1.42,Color.WHITE,"fire")
	for i in 8:
		var u:=float(i)*s
		_round(p+Vector3(u*.47+rng.randf_range(-.4,.4)*s,s*2+u,u*.23),s*(3.4+.43*i),s*(4+.38*i),Color.WHITE,"smoke")
	if frame.origin.length()<40:
		var glow:=OmniLight3D.new()
		glow.position=frame*(p+Y*s)
		glow.light_color=Color("ff6721")
		glow.light_energy=7
		glow.omni_range=6*s
		add_child(glow)

func _litter():
	for i in 390:
		var root:=Z.rotated(Y,detail.randf()*TAU)*sqrt(detail.randf())*42
		for j in 9:
			var p:=root+Z.rotated(Y,detail.randf()*TAU)*detail.randf()*1.15
			var b:=Basis(Y,detail.randf()*TAU)
			if j<3:
				_box(p,Vector3(.12,.07,.18)*detail.randf_range(.38,1.45),ROCK.darkened(detail.randf()*.55),b*Basis(X,.32))
			else:
				_box(p+Y*.012,Vector3(.021,.017,detail.randf_range(.09,.41)),Color("ad884f").darkened(detail.randf()*.53),b)

func _yard(ward:bool):
	# Split planks, discarded spade, iron-bound water butt and a low trestle.
	for j in 18:
		var p:=Vector3(detail.randf_range(-1.85,1.85),.035,detail.randf_range(2.67,3.28))
		_box(p,Vector3(.11,.059,detail.randf_range(.21,.78)),WOOD.lightened(detail.randf()*.24),Basis(Y,detail.randf()*PI))
	var b:=Basis(Y,detail.randf_range(-.55,.55))
	var hip:=Vector3(-.52,.097,3.13)
	_box(hip,Vector3(1.32,.057,.057),Color("a87948"),b)
	_box(hip-b*X*.75,Vector3(.34,.069,.26),Color("67605a"),b)
	_box(hip+b*X*.64,Vector3(.054,.059,.26),WOOD,b)
	var hand:=1. if detail.randf()>.5 else -1.
	var barrel:=Vector3(hand*1.64,0,2.96)
	_round(barrel+Y*.43,.352,.86,WOOD)
	for i in 12:
		var turn:=Basis(Y,i*TAU/12)
		_box(barrel+turn*Z*.35+Y*.43,Vector3(.18,.86,.045),Color("815436").darkened(detail.randf()*.29),turn)
	for y in [.12,.68,.84]: _round(barrel+Y*y,.397,.058,IRON)
	_round(barrel+Y*.853,.32,.018,Color("191718"))
	var table:=Vector3(-hand*1.67,.68,2.96)
	if not ward and detail.randf()<.63:
		for i in 10:
			var log_pos:=table+Vector3(0,-.57+.186*floorf(i/3.),(i%3-1)*.19)
			_round(log_pos,.102,detail.randf_range(.81,1.18),WOOD.lightened(detail.randf()*.22),"drum",Basis(Z,PI/2))
		return
	for x in [-.42,.42]:
		for z in [-.18,.18]: _box(table+Vector3(x,-.34,z),Vector3(.084,.68,.084),WOOD)
	for z in [-.17,0,.17]: _box(table+Z*z,Vector3(1.2,.089,.16),Color("835639"))
	for j in 4:
		var jar:=table+Vector3(j*.24-.38,.73-.68,.09*sin(j*4.))
		var h:=detail.randf_range(.13,.32)
		var clay:=Color("663820") if j%2 else Color("80806a")
		_round(jar+Y*h*.5,.093,h,clay,"base")
		_round(jar+Y*h,.05,.1,clay)
	if ward:
		_box(table+Vector3(.31,-.18,.277),Vector3(.38,.48,.032),CLOTH)
		_box(table+Vector3(.31,.066,.13),Vector3(.38,.033,.32),CLOTH)
		for j in 7: _box(table+Vector3(.23+detail.randf()*.15,-detail.randf()*.31,.298),Vector3(.045,.093,.009),Color("67221c"))

func _house(ruin:bool):
	var h:=rng.randf_range(2.4,3.5)
	var near:=frame.origin.length()<40
	var oak:=Color("402b20")
	_box(Y*h*.5,Vector3(4.6,h,4.5),Color("bd9e76") if not ruin else Color("887460"))
	if near: _yard(false)
	for side in [-1,1]:
		var wall:=float(side)*2.34
		for j in 4:
			var v:=Vector3(wall,0,j*1.47-2.2)
			_beam(v,v+Y*h,.164,oak)
			if j<3:
				_beam(v+Y*(.45 if j%2 else h-.15),v+Z*1.47+Y*(h-.15 if j%2 else .45),.136,oak)
		for y in [.48,h-.11]: _box(Vector3(wall,y,0),Vector3(.18,.19,4.76),oak)
		if near:
			for row in 2:
				for j in 9:
					var stone:=ROCK.lightened(detail.randf()*.27)
					var u:=j*.51-2.12+.18*row
					_box(Vector3(wall,.114+.22*row,u),Vector3(.24,.209,.49),stone,Basis(X,detail.randf_range(-.045,.045)))
					if absf(u)>.83: _box(Vector3(u,.114+.22*row,wall),Vector3(.49,.209,.22),stone)
			# Exposed woven hazel between uprights where the daub has fallen away.
			for j in 6: _box(Vector3(wall,.5+(h-.64)*.5,j*.232-.58),Vector3(.052,h-.64,.049),oak)
			for j in int((h-.61)/.092):
				for k in 5:
					var a:=Vector3(wall+(.038 if (j+k)%2 else -.018),.57+.092*j,k*.232-.58)
					_beam(a,Vector3(2*wall+.02-a.x,a.y,a.z+.232),.046,Color("ab7b44").darkened(detail.randf()*.29))
			for j in 8:
				_box(Vector3(j*.159-.556,1.08,side*2.36),Vector3(.149,2.12,.062),Color("74432a").darkened(detail.randf()*.32))
			for y in [.38,1.86]: _box(Vector3(0,y,side*2.402),Vector3(1.31,.11,.044),IRON)
			_beam(Vector3(-.56,.42,side*2.41),Vector3(.56,1.81,side*2.41),.093,oak)
		for x in [-2.23,-.77,.77,2.23]:
			_box(Vector3(x,h*.5,side*2.26),Vector3(.17,h,.19),WOOD)
		for y in [.27,h-.09]: _box(Vector3(0,y,side*2.26),Vector3(4.8,.19,.22),WOOD)
		for x in [-1.5,1.5]:
			_box(Vector3(x,1.5,side*2.27),Vector3(.86,1,.09),IRON)
			for j in [-.17,.17]:
				_box(Vector3(x+j,1.5,side*2.33),Vector3(.29,.81,.04),Color("c36b2b") if ruin else Color("191411"))
			for y in [.98,1.51,2.02]: _box(Vector3(x,y,side*2.38),Vector3(1.03,.092,.18),oak)
			for j in [-.41,0,.41]: _box(Vector3(x+j,1.5,side*2.37),Vector3(.077,1.1,.095),oak)
			if ruin: _beam(Vector3(x-.51,1.25,side*2.46),Vector3(x+.53,1.83,side*2.46),.157,WOOD)
		_box(Vector3(0,1.1,side*2.29),Vector3(1.36,2.2,.1),WOOD.darkened(.4))
		for j in 9:
			var z:float=(j-4)*.58
			if ruin and j>3 and side==1: continue
			_box(Vector3(side*1.28,h+.87,z),Vector3(3.28,.2,.59),Color("733b32").darkened(rng.randf()*.33),Basis(Z,-side*.63))
		var pitch:=Basis(Z,-side*.63)
		if near:
			for row in 12:
				for j in 18:
					var z:=j*.286-2.49+.137*(row%2)
					if ruin and side==1 and z>-.51: continue
					var p:=Vector3(side*1.28,h+.87,z)+pitch*Vector3(side*(row-5.5)*.27,.134+detail.randf()*.024,0)
					_box(p,Vector3(detail.randf_range(.32,.42),.059,.28),Color("824939").darkened(detail.randf()*.44),pitch*Basis(Z,-side*.11))
		for z in [-2.53,-1.19,0,1.19,2.53]:
			_beam(Vector3(0,h+1.83,z),Vector3(side*2.68,h-.12,z),.17,oak)
		for j in 11:
			_box(Vector3(0,h+.08+j*.158,side*2.24),Vector3(4.57-j*.42,.154,.14),WOOD.lightened(detail.randf()*.12))
		_beam(Vector3(0,h,wall),Vector3(0,h+1.81,wall),.18,oak)
		for j in [-1,1]: _beam(Vector3(j*2.3,h,wall),Vector3(0,h+1.8,wall),.14,oak)
	_box(Y*(h+1.92),Vector3(.29,.23,5.46),oak)
	_box(Vector3(-1.56,h+1,1),Vector3(.62,3.6,.72),ROCK)
	for j in 8:
		_box(Vector3(-1.56,h+1.26+j*.2,1),Vector3(.69,.18,.78),Color("695047").darkened(detail.randf()*.4))
	_box(Vector3(-1.56,h+2.84,1),Vector3(.84,.17,.92),IRON)
	if ruin: _burn(Vector3(1,h+.42,1),1.23)

func _stack():
	_round(Y*1.22,2.85,2.5,Color("95713e"),"base")
	_round(Y*3.65,2.24,2.45,Color("b78b46"),"cone")
	if frame.origin.length()<40:
		for j in 560:
			var dir:=Z.rotated(Y,j*2.4)
			var y:=detail.randf_range(.02,4.33)
			var r:=2.88-.37*y if y<2.39 else 2.27-.91*(y-2.39)
			var length:=detail.randf_range(.31,.77)
			_beam(dir*(r+detail.randf()*.16)+Y*y,dir*(r-length*(.38 if y<2.39 else .93))+Y*(y+length),.065,GOLD.darkened(detail.randf()*.52))
	for j in 3: _round(Y*(.4+j*.8),2.78-j*.3,.11,WOOD)
	for j in 65:
		var p:=Z.rotated(Y,j*2.4)*rng.randf_range(2.8,3.56)
		_beam(p,p*1.07+Y*rng.randf_range(.3,1.3),.055,GOLD)

func _town():
	_place(Vector3(0,0,-54),1.5)
	_round(Y*6,4.3,12,Color("c49b73"),"base")
	_round(Y*14,3.68,4.4,Color("672e2a"),"cone")
	for j in 6: _round(Y*(.5+j*2.25),4.32-j*.264,.26,WOOD)
	for j in 12:
		var b:=Basis(Y,j*TAU/12)
		_box(b*Z*3.61+Y*6,Vector3(.23,12,.23),WOOD,b*Basis(X,-.115))
		_box(b*Z*3.83+Y*4,Vector3(.82,1.58,.23),IRON,b)
	_flush(self)
	sails=Node3D.new()
	add_child(sails)
	sails.transform=frame*Transform3D(Basis(Z,.58),Vector3(0,10,4.42))
	frame=Transform3D.IDENTITY
	_round(Vector3.ZERO,.82,2,WOOD,"drum",Basis(X,PI/2))
	for j in 4:
		var b:=Basis(Z,j*PI/2)
		_box(b*Y*4.7,Vector3(.27,9.5,.32),WOOD,b)
		_box(b*Vector3(1,5.9,0),Vector3(1.98,6.9,.1),CLOTH,b)
		for i in 10: _box(b*Vector3(1,2.6+i*.74,.08),Vector3(2.3,.092,.17),WOOD,b)
	_flush(sails)
	for i in 40:
		_place(Z.rotated(Y,i*2.4)*rng.randf_range(64,86),rng.randf_range(1.25,2.25))
		_house(i%4==0)
	for i in 64:
		_place(Z.rotated(Y,i*TAU/64)*48)
		for j in 55:
			var p:=Vector3(rng.randf_range(-2.5,2.5),0,rng.randf_range(-3.6,3.6))
			var h:=rng.randf_range(.62,1.48)
			_box(p+Y*h*.5,Vector3(.109,h,.1),GOLD.darkened(rng.randf()*.42),Basis(Z,.2))
		if i%4==0: _stack()

func _cage():
	_round(Y*.45,3.56,.9,ROCK)
	for j in 24:
		var p:=Z.rotated(Y,j*TAU/24)*2.74
		_round(p+Y*2.55,.094,3.55,IRON)
		_beam(p+Y*4.25,Y*5.68,.1,IRON)
	for y in [1,3.78,4.25]: _round(Y*y,2.85,.16,IRON)
	_round(Y*5.63,.43,.69,GOLD,"lamp")
	for j in 5:
		_box(Vector3(j*.6-1.2,1.62,.2),Vector3(.52,1.38,2.32),WOOD,Basis(Z,.09*j))

func _keep(h:float):
	_round(Y*h*.5,3.04,h,Color("4c5359"))
	for i in 10:
		var b:=Basis(Y,i*TAU/10)
		_box(b*Z*2.97+Y*(h-.1),Vector3(1.02,rng.randf_range(.6,2.58),.92),ROCK,b)
		_box(b*Z*2.92+Y*(h-2),Vector3(.34,1.43,.16),IRON,b)
		_box(b*Z*3+Y*1.31,Vector3(.64,2.62,.96),Color("364947"),b)
	for j in 4: _round(Y*(h*j*.25+.25),3.14,.19,ROCK)
	_round(Y*(h-.44),3.56,.42,ROCK)

func _prison():
	for i in 36:
		if i in [16,17,18,19,20]: continue
		_place(Z.rotated(Y,i*TAU/36)*52)
		if i%4==0: _keep(rng.randf_range(9,21))
		var h:=rng.randf_range(2,7)
		_box(Y*h*.5,Vector3(9.4,h,2.8),Color("46545a"))
		for j in 6:
			_box(Vector3(j*1.52-3.8,h,0),Vector3(.82,rng.randf_range(.5,2.6),2.88),ROCK)
			_box(Vector3(j*1.52-3.8,1,1.45),Vector3(.76,2,.29),Color("294541"))
	for side in [-1,1]:
		_place(Vector3(side*31,0,-57),1.83)
		_keep(13)
	# Shallow draft hulk, raised ends, barred hold and a split lateen sail.
	_place(Vector3(0,0,-54),1,.13)
	for i in 9:
		_box(Y*(.19+i*.42),Vector3(32+i*1.48,.43,8+i*.57),WOOD.darkened(.28 if i%3 else .52))
	for side in [-1,1]:
		for j in 11:
			var x:float=side*(12+j*.95)
			_box(Vector3(x,4+j*.17,0),Vector3(1,.75+j*.34,11.9),WOOD)
		for j in 32:
			_box(Vector3(j*.72-11,6,side*4.9),Vector3(.19,5,.19),IRON)
		for y in [4,7.6,8.45]: _box(Vector3(0,y,side*4.9),Vector3(23,.26,.39),WOOD)
		for j in 9:
			var p:=Vector3(j*4.6-18,2.44,side*5.86)
			_box(p,Vector3(1.54,1.18,.28),IRON)
			_beam(p,p+Vector3(-2,-2.53,side*3),.18,WOOD)
		_round(Vector3(side*13,13,0),.42,20,WOOD)
		_beam(Vector3(side*13,23,0),Vector3(side*21,5,5),.115,IRON)
		_beam(Vector3(side*13,22,0),Vector3(-side*12,8,5),.08,IRON)
	_box(Y*8.53,Vector3(23,.36,10),WOOD)
	_box(Y*20,Vector3(32,.38,.4),WOOD)
	for j in 26:
		var h:=rng.randf_range(6.3,9.5)
		_box(Vector3(j-12.5,20-h*.5,1.5),Vector3(1.02,h,.12),Color("512538") if j%5 else IRON,Basis(X,-.28))
	for j in 52:
		_place(Z.rotated(Y,j*TAU/52)*44.7)
		_round(Y*.61,.32,1.7,WOOD)
		_round(Y*1.21,.37,.21,IRON)
		_beam(Y*1.14,Vector3(2.7,.45,.16),.09,IRON)
		_beam(Vector3(2.7,.45,.16),Vector3(5.39,1.14,.33),.09,IRON)

func _drape(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3,fold:Vector3,tint:Color,steps:int):
	# Ruled linen panels: tension at eyelets, deep folds between tie points.
	var last:=PackedVector3Array()
	for j in 7:
		var row:=PackedVector3Array()
		var v:=j/6.0
		for i in steps+1:
			var u:=float(i)/steps
			var p:=a.lerp(b,u).lerp(c.lerp(d,u),v)
			var wave:=sin(u*19.+v*1.8)*.044+sin(u*43.-v)*.032
			p+=fold*wave*(.32+.68*v)-Y*sin(PI*u)*(.115*sin(PI*v)+.067*v)
			row.append(p)
			if i and j:
				st.set_color(tint.darkened(.13*v+.04*sin(27*u)))
				for point in [last[i-1],last[i],row[i],last[i-1],row[i],row[i-1]]: st.add_vertex(point)
		last=row

func _tent(ward:bool):
	var canvas:Color=(Color("c3ae85") if ward else Color("988361")).darkened(detail.randf()*.18)
	var close:=frame.origin.length()<40 or frame.basis.x.length()>3
	var linen:=SurfaceTool.new()
	linen.begin(Mesh.PRIMITIVE_TRIANGLES)
	if frame.origin.length()<40: _yard(true)
	for side in [-1,1]:
		if close:
			var eave:=Vector3(side*2.36,1.55,0)
			for j in 4:
				var f:=Z*(j*1.31-2.7)
				var g:=f+Z*1.45
				var tint:=canvas.darkened(detail.randf()*.14)
				_drape(linen,f+Y*3.3,g+Y*3.3,f+eave,g+eave,Y,tint,16)
				_drape(linen,f+eave,g+eave,f+X*side*2.52,g+X*side*2.52,X,tint,16)
				_drape(linen,f+eave+Y*.066,g+eave+Y*.066,f+eave*1.06-Y*.27,g+eave*1.06-Y*.27,X,tint.darkened(.19),12)
				_beam(f+Y*3.34,f+eave+Y*.045,.043,Color("655137"))
			_drape(linen,Vector3(0,3.4,-2.84),Vector3(0,3.4,2.84),Vector3(side*.86,2.84,-2.84),Vector3(side*.86,2.84,2.84),Y,Color("89533e"),42)
			for j in [-1,1]:
				_drape(linen,Vector3(j*.03,1.8,side*2.71),Vector3(j*2.26,1.56,side*2.71),Vector3(j*.83,.03,side*2.82),Vector3(j*2.51,.03,side*2.79),Z,canvas,23)
				_beam(Vector3(j*.03,1.8,side*2.75),Vector3(j*.83,.03,side*2.86),.058,Color("74503a"))
				_beam(Vector3(0,3.31,side*2.79),Vector3(j*2.38,1.55,side*2.79),.076,Color("65402b"))
				_beam(Vector3(0,3.31,side*2.79),Vector3(j*1.64,0,side*3.32),.026,Color("cfab74"))
				_round(Vector3(j*1.64,.15,side*3.32),.055,.38,WOOD)
			_box(Vector3(0,1.03,side*1.78),Vector3(2.23,2.06,.08),Color("140f10"))
			_round(Vector3(0,1.77,side*2.8),.115,2.39,canvas.darkened(.32),"drum",Basis(Z,PI/2))
		else:
			_box(Vector3(side*2.23,.77,0),Vector3(.12,1.54,5.16),canvas)
			_box(Vector3(side*1.15,2.34,0),Vector3(2.93,.14,5.47),canvas,Basis(Z,-side*.642))
			_box(Vector3(0,1.11,side*2.52),Vector3(1.55,2.22,.12),IRON)
			for j in [-1,1]:
				_box(Vector3(j*1.53,.85,side*2.56),Vector3(1.51,1.75,.09),canvas,Basis(Z,j*-.19))
		for j in 3:
			var z:float=(j-1)*2.51
			_beam(Vector3(0,3.29,z),Vector3(side*2.36,1.54,z),.107,WOOD)
			_beam(Vector3(side*2.36,1.54,z),Vector3(side*2.86,0,z),.039,Color("b99864"))
			_round(Vector3(side*2.86,.13,z),.054,.31,WOOD)
		for j in 7: _box(Vector3(0,1.69+j*.225,side*2.53),Vector3(4.14-j*.592,.27,.15),canvas)
		if ward:
			for size in [Vector3(.29,1.04,.08),Vector3(1.03,.29,.08)]: _box(Vector3(0,2.42,side*2.67),size,RED)
	if close:
		linen.generate_normals()
		var tarp:=MeshInstance3D.new()
		tarp.mesh=linen.commit()
		tarp.transform=frame
		if not cloth_mat:
			cloth_mat=ShaderMaterial.new()
			cloth_mat.shader=Shader.new()
			cloth_mat.shader.code=_weather().shader.code.replace("shader_type spatial;","shader_type spatial; render_mode cull_disabled;")
			cloth_mat.set_shader_parameter("grain",grain)
		tarp.material_override=cloth_mat
		add_child(tarp)
	_box(Y*3.25,Vector3(.19,.19,5.7),WOOD)
	if ward:
		_round(Y*4,.08,2.4,WOOD)
		_box(Vector3(.72,4.68,0),Vector3(1.4,.92,.05),RED)

func _siege():
	for x in [-3,3]:
		for z in [-3,3]:
			_round(Vector3(x,1.44,z),1.52,.85,WOOD,"drum",Basis(Z,PI/2))
			_box(Vector3(x,10,z),Vector3(.47,18,.47),WOOD)
	for j in 5:
		var y:=2.4+j*3.28
		_box(Y*y,Vector3(7.15,.45,7.15),WOOD)
		for side in [-1,1]:
			_beam(Vector3(-3,y,side*3),Vector3(3,y+3.4,side*3),.31,WOOD)
			_beam(Vector3(3,y,side*3),Vector3(-3,y+3.4,side*3),.31,WOOD)
			_beam(Vector3(side*3,y,-3),Vector3(side*3,y+3.4,3),.32,WOOD)
	for j in 10: _box(Vector3(j*.81-3.64,17,3.53),Vector3(.75,3.55,.28),IRON)
	_burn(Y*17,3.3)

func _camp():
	_place(Vector3(0,0,-65),6,0)
	_tent(true)
	for side in [-1,1]:
		for j in 4:
			_place(Vector3(side*(22+j*9),0,-59),2.35,0)
			_tent(true)
		for j in 3:
			_place(Vector3(side*(27+j*24),0,-44+j*37),rng.randf_range(1.04,1.72))
			_siege()
	for j in 46:
		_place(Z.rotated(Y,j*TAU/46)*83)
		var h:=rng.randf_range(6,13)
		_box(Y*h*.5,Vector3(11.7,h,3.2),WOOD.darkened(.36))
		for x in 9:
			_round(Vector3(x*1.29-5.1,h,1.44),.58,2.6,WOOD,"cone")
		if j%3==0:
			_round(Y*h,.19,19,IRON)
			_box(Vector3(2.5,h+7,0),Vector3(5,4,.13),RED)
			_box(Vector3(.75,h+7,.08),Vector3(.28,4,.14),GOLD)
	for row in 3:
		for j in 25:
			_place(Z.rotated(Y,(j-12)*.202)*(49+row*9),1.22)
			_tent(j%7==1)

func _shrine(tall:bool):
	for j in 3: _round(Y*(.19+j*.38),3.79-j*.46,.39,ROCK)
	for x in [-1.56,1.56]:
		_box(Vector3(x,3,0),Vector3(.62,4.67,.79),RED)
		for y in [1.42,4.4,5.24]: _box(Vector3(x,y,0),Vector3(.77,.25,.93),GOLD)
		_round(Vector3(x,2.22,1.33),.53,2.26,IRON,"base")
		_round(Vector3(x,3.33,1.33),.39,.82,GOLD,"lamp")
		_round(Vector3(x,3.96,1.33),.75,.51,SNOW,"cone")
	_box(Y*4.75,Vector3(5.4,.29,.81),RED)
	_round(Y*2.45,.95,2.73,IRON,"base")
	_round(Y*3.8,.52,.83,ROCK,"base")
	_round(Y*4.24,.62,.19,SNOW)
	for j in (3 if tall else 1):
		var r:=3.72-j*.69
		_round(Y*(5.31+j*1.39),r,1.28,IRON,"base")
		_round(Y*(5.65+j*1.39),r*.91,1.11,SNOW,"base")
		_round(Y*(6.19+j*1.39),r*.57,.52,RED)
	_round(Y*(9.45 if tall else 6.64),.53,1.92,GOLD,"cone")

func _drift():
	for i in 12:
		var p:=Z.rotated(Y,i*2.4)*rng.randf_range(.3,2.04)
		var h:=rng.randf_range(1.1,3.57)
		var b:=Basis(Z,rng.randf_range(-.42,.42))
		_round(p+Y*h*.4,1.26,h,Color("53657a"),"base",b)
		_round(p+Y*h*.4+b*Y*h*.46,1.02,.77,SNOW,"base",b)

func _pass():
	for j in 60:
		var dir:=Z.rotated(Y,j*2.4)
		_place(dir*rng.randf_range(74,99))
		var h:=rng.randf_range(26,56)*(1+absf(dir.x)*.79)
		var r:=rng.randf_range(13,26)
		var b:=Basis(Z,rng.randf_range(-.34,.34))
		_round(b*Y*h*.44,r,h,Color("435371").lightened(rng.randf()*.2),"cone",b)
		_round(b*Y*h*.744,r*.424,h*.41,SNOW,"cone",b)
	for j in 48:
		_place(Z.rotated(Y,j*TAU/48)*53,2.35)
		_drift()
	for i in 85:
		_place(Z.rotated(Y,i*2.4)*rng.randf_range(48,68),rng.randf_range(.8,2.18))
		_round(Y*2,.34,4,WOOD)
		for j in 4:
			_round(Y*(3+j*1.53),2.12-j*.35,3.6,Color("193b45"),"cone")
			_round(Y*(3.52+j*1.53),1.92-j*.31,3.25,SNOW,"cone")
	for side in [-1,1]:
		_place(Vector3(side*12,0,-51),2.1)
		_shrine(true)
		for j in 12:
			_place(Vector3(side*rng.randf_range(0,5),j*1.85,-48-j*3),1.18+j*.25)
			_drift()