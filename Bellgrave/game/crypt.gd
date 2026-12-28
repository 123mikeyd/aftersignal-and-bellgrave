extends Node3D
## The Tithe Below. Static scenery; the host supplies chapter 1 sky and camera.
const U = Vector3.UP
const X = Vector3.RIGHT
const Z = Vector3.BACK
const ROCK = Color("47414a")
const SHALE = Color("292632")
const SALT = Color("8e9da4")
const OAK = Color("684333")
const IRON = Color("332529")
const GOLD = Color("bb783b")
const BONE = Color("cbb18b")
const WAX = Color("d99c57")
const FIRE = Color("ff8629")
const PIT = Color("100c12")
enum { BLOCK, ROUND, DRUM, SPIRE, FEMUR }
enum { STONE, TIMBER, GLOW, PAVING, MELT, METAL }
var rng := RandomNumberGenerator.new()
var shapes: Array[Mesh] = []
var batches := {}
var skin := ShaderMaterial.new()

# One mipmapped fractal field drives chipped joints, mineral bands and wetness.
const SURFACE = """
shader_type spatial;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 p;
varying vec3 local_pos;
varying flat vec4 tint;
varying flat vec3 scale_m;
void vertex(){
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	local_pos=VERTEX;
	scale_m=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	tint=INSTANCE_CUSTOM;
}
float noise_at(vec2 uv){return texture(grain,uv).r;}
void fragment(){
	int k=int(tint.a+.5);
	vec2 uv=p.xz+p.y*vec2(.61,.87);
	if(k==1) uv=vec2(local_pos.x*scale_m.x+local_pos.z*scale_m.z,local_pos.y*scale_m.y*.065)+.03*p.xz;
	float cloud=noise_at(uv*.076);
	float grit=noise_at(uv*.84+cloud*.06);
	float dust=noise_at(uv*3.8);
	float v=.30+cloud*.8+grit*.54+dust*.25;
	vec3 base=tint.rgb;
	float wet=smoothstep(.56,.82,cloud+.18*grit);
	float relief=grit*.021+dust*.005;
	ROUGHNESS=.94-.48*wet;
	if(k==0){
		float salt=smoothstep(.78,.93,noise_at(vec2(uv.x*.04,p.y*.43+cloud*.21))+.24*cloud);
		v+=salt*.64;
		v*=.56+.44*smoothstep(.0,1.25,p.y);
	}else if(k==1){v*=smoothstep(.09,.76,grit)+.22;}
	else if(k==2){EMISSION=base*(4.2+cloud*2.);}
	else if(k==3){
		vec2 tile=(p.xz+.028*grit+.067*cloud)/vec2(1.82,1.14);
		tile.x+=mod(floor(tile.y),2.)*.5;
		vec2 border=abs(fract(tile)-.5);
		float edge=max(border.x,border.y);
		float joint=smoothstep(.454,.5,edge);
		v*=1.-.85*joint;
		v*=.53+.9*noise_at(floor(tile)*.153);
		relief-=.026*joint;
		base=mix(base,vec3(.14,.14,.13),smoothstep(.56,.84,cloud+.13*grit+.24*noise_at(uv*.017)-.15));
		vec2 q=p.xz+vec2(0.,95.);
		float r=length(q);
		float a=atan(q.y,q.x);
		float ray=abs(sin(a*24.));
		float trace=min(min(abs(r-10.),abs(r-9.2)),min(abs(r-3.6),abs(r-3.3)));
		trace=min(trace,abs(r-6.4-2.65*cos(a*8.)));
		if(r>9.2 && r<10.) trace=min(trace,ray*.43);
		float brass=(1.-smoothstep(.018,.065,trace))*smoothstep(.18,.52,grit);
		base=mix(base,vec3(.54,.23,.052),brass);
		EMISSION=brass*vec3(.18,.038,.003);
		v*=1.-.69*smoothstep(12.,17.,abs(p.x));
		vec2 pier=abs(vec2(abs(p.x)-7.,min(abs(p.z+22.),abs(p.z+55.))));
		v*=.24+.76*smoothstep(.86,2.55,length(pier));
		ROUGHNESS=.85-.58*wet;
	}else if(k==4){ROUGHNESS=.29; relief*=.15;}
	else {METALLIC=.62; ROUGHNESS=.49;}
	vec3 a=dFdx(VERTEX), b=dFdy(VERTEX);
	vec3 u=cross(b,NORMAL), w=cross(NORMAL,a);
	float det=dot(a,u);
	NORMAL=normalize(max(abs(det),.0000001)*NORMAL-sign(det)*(dFdx(relief)*u+dFdy(relief)*w));
	ALBEDO=base*v;
}
"""

func _ready() -> void:
	rng.seed=290381
	var noise:=FastNoiseLite.new()
	noise.frequency=.032
	noise.fractal_octaves=6
	var img:=noise.get_seamless_image(512,512)
	img.generate_mipmaps()
	skin.shader=Shader.new()
	skin.shader.code=SURFACE
	skin.set_shader_parameter("grain",ImageTexture.create_from_image(img))
	var orb:=SphereMesh.new()
	orb.radial_segments=8
	orb.rings=4
	var drum:=CylinderMesh.new()
	drum.radial_segments=10
	drum.rings=0
	drum.height=1
	var spike:=drum.duplicate() as CylinderMesh
	spike.top_radius=0
	shapes=[BoxMesh.new(),orb,drum,spike,_bone_mesh()]
	_put(BLOCK,Vector3(0,11,-51),Vector3(39,1,132),SHALE)
	_put(BLOCK,Vector3(0,5,13),Vector3(39,12,2),SHALE)
	for i in 8:
		var z:=10.-16.*i
		_put(BLOCK,Vector3(0,-.25,z-6),Vector3(38,.5,16),ROCK,Basis.IDENTITY,PAVING)
		for s in [-1,1]:
			_gallery(s,z-6,i)
		_vault(17.3,z,5.,5.6)
		_flush("Drift")
	for z in [-22.,-55.]:
		for s in [-1,1]: _pillar(Vector3(s*7,0,z))
		_vault(7,z,5.,5.6)
	_flush("Choir")
	_apse()
	_flush("Reliquary")

func _r(a:float,b:float)->float:
	return rng.randf_range(a,b)

# Flared epiphyses in a single 40-triangle silhouette, not three objects per bone.
func _bone_mesh()->Mesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ys:=[-.5,-.43,-.32,.32,.43,.5]
	var radii:=[.042,.087,.037,.032,.079,.038]
	for j in 5:
		for i in 4:
			var a:=X.rotated(U,i*PI/2)
			var b:=X.rotated(U,(i+1)*PI/2)
			var v:=[U*ys[j]+a*radii[j],U*ys[j+1]+a*radii[j+1],U*ys[j]+b*radii[j],U*ys[j+1]+b*radii[j+1]]
			for k in [0,1,2,2,1,3]: st.add_vertex(v[k])
	st.generate_normals()
	return st.commit()

func _put(id:int,p:Vector3,size:Vector3,col:Color,rot:=Basis.IDENTITY,kind:=STONE)->void:
	if not batches.has(id): batches[id]=[[],[]]
	var c:=col.srgb_to_linear()
	c.a=kind
	batches[id][0].append(Transform3D(rot.scaled_local(size),p))
	batches[id][1].append(c)

func _flush(label:String)->void:
	for id in batches:
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_custom_data=true
		mm.mesh=shapes[id]
		mm.instance_count=batches[id][0].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i,batches[id][0][i])
			mm.set_instance_custom_data(i,batches[id][1][i])
		var node:=MultiMeshInstance3D.new()
		node.name=label
		node.multimesh=mm
		node.material_override=skin
		if id==FEMUR or id==ROUND:
			node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if id==FEMUR: node.visibility_range_end=45
		add_child(node,true)
	batches.clear()

func _beam(a:Vector3,b:Vector3,w:float,c:Color,k:=STONE)->void:
	var axis:=(b-a).normalized()
	_put(BLOCK,(a+b)*.5,Vector3(w,a.distance_to(b)+w*.07,w),c,Basis(Quaternion(U,axis)),k)

func _light(p:Vector3,c:Color,e:float,r:float)->void:
	var l:=OmniLight3D.new()
	l.position=p
	l.light_color=c
	l.light_energy=e
	l.omni_range=r
	l.distance_fade_enabled=true
	l.distance_fade_begin=34
	l.distance_fade_length=14
	add_child(l)

func _skull(p:Vector3,yaw:float,h:float)->void:
	var f:=Basis(U,yaw)
	_put(ROUND,p,Vector3(.91,.91,.93)*h,BONE,f)
	_put(BLOCK,p+f*Vector3(0,-.3,.21)*h,Vector3(.52,.24,.36)*h,BONE,f)
	for s in [-1,1]:
		_put(ROUND,p+f*Vector3(.183*s,-.06,.372)*h,Vector3(.299,.32,.18)*h,PIT,f)
	_put(SPIRE,p+f*Vector3(0,-.24,.415)*h,Vector3(.15,.22,.11)*h,PIT,f)
	_put(BLOCK,p+f*Vector3(0,-.456,.264)*h,Vector3(.5,.11,.23)*h,PIT,f)
	for i in 5:
		_put(BLOCK,p+f*Vector3((i-2)*.098,-.45,.402)*h,Vector3(.076,.116,.063)*h,BONE,f)

func _votive(p:Vector3,count:int)->void:
	for i in count:
		var q:=p+Vector3(_r(-.44,.44),0,_r(-.46,.46))
		var h:=_r(.12,.61)
		_put(ROUND,q,Vector3(_r(.32,.86),_r(.037,.089),_r(.27,.77)),WAX,Basis(U,_r(0,6)),MELT)
		_put(DRUM,q+U*h*.5,Vector3(.128,h,.128),Color("f4c680"),Basis.IDENTITY,MELT)
		_put(SPIRE,q+U*(h+.084),Vector3(.078,.18,.078),FIRE,Basis(Z,_r(-.18,.18)),GLOW)
	_light(p+U*.86,FIRE,3.15,6.5)

func _vault(span:float,z:float,y:float,h:float)->void:
	for s in [-1,1]:
		var last:=Vector3(span*s,y,z)
		for i in range(1,13):
			var a:=i*PI/24
			var q:=Vector3(s*span*cos(a),y+h*sin(a)*.64+h*(1.-cos(a))*.36,z)
			_beam(last,q,.56,ROCK.lightened(_r(.02,.13)))
			_beam(last+Z*.32,q+Z*.32,.13,GOLD,METAL)
			last=q

func _pillar(p:Vector3)->void:
	_put(DRUM,p+U*5.3,Vector3(1.7,10.6,1.7),SHALE)
	for i in 10:
		var off:=Z.rotated(U,TAU*i/10.)
		_put(DRUM,p+off*.79+U*5.3,Vector3(.36,10.6,.36),ROCK)
		_skull(p+off*.99+U*1.78,TAU*i/10.,.42)
	for y in [.15,.41,1.45,2.1,4.9,5.27,9.9]:
		_put(DRUM,p+U*y,Vector3(2.28,.23,2.28),ROCK)
		_put(DRUM,p+U*(y+.12),Vector3(2.32,.045,2.32),GOLD,Basis.IDENTITY,METAL)
	_votive(p+Z*1.37,10)
	_votive(p-Z*1.33,6)

func _gallery(s:int,z:float,index:int)->void:
	var wall:=Vector3(18.45*s,0,z)
	# Salt teeth collect at fractures in the overhead seam.
	for i in 9:
		var seam:=Vector3(s*_r(4,16),10.65,z+_r(-8,8))
		var depth:=_r(.34,2.42)
		for j in 7:
			var h:=depth*_r(.23,1.)
			var q:=seam+X*_r(-.48,.48)+Z*_r(-.29,.29)-U*h*.5
			_put(SPIRE,q,Vector3(.31,h,.32),ROCK.lightened(_r(0,.25)),Basis(X,PI))
	_put(BLOCK,wall+U*5,Vector3(1,12,16),SHALE)
	for i in 48:
		var q:=wall+Vector3(-s*.21,_r(.4,10.),_r(-8,8))
		_put(BLOCK,q,Vector3(_r(1,2.4),_r(.7,3.6),_r(1.,3.)),ROCK.lightened(_r(0,.14)),Basis(X,_r(-.42,.42))*Basis(U,_r(-.3,.3)))
	# Cribbed mine galleries: cross braces, split planks and a rail.
	for i in 4:
		var a:Vector3=wall-X*s*1.42+Z*(i*4.-8.)
		_beam(a,a+U*7,.38,OAK,TIMBER)
		_beam(a+U*2.5,a+U*4.88-X*s*2.32,.26,OAK,TIMBER)
		_beam(a+U*4.88+X*s,a+U*4.88-X*s*2.5,.34,OAK,TIMBER)
		_beam(a+U*5-X*s*2.31,a+U*6.3-X*s*2.31,.125,OAK,TIMBER)
		_beam(a+U*6.1-X*s*2.31,a+U*6.1-X*s*2.31+Z*4,.14,OAK,TIMBER)
	for i in 40:
		if rng.randf()<.08: continue
		var a:Vector3=wall-X*s*2.41+Z*(i*.4-7.8)+U*5.12
		_beam(a-X*1.54,a+X*1.54,.36,OAK.lightened(_r(0,.08)),TIMBER)
	for dz in [-6.,2.]:
		var a:Vector3=wall-X*s*1.28+Z*dz
		_put(BLOCK,a+U*1.75,Vector3(.44,3.5,3.6),PIT)
		for row in 5:
			_put(BLOCK,a+U*(.42+row*.62)-X*s*.33,Vector3(.82,.14,3.63),ROCK)
			for col in 7:
				if rng.randf()<.18: continue
				_skull(a+U*(.69+row*.62)-X*s*.51+Z*(col-3)*.46,-s*PI/2+_r(-.22,.22),_r(.34,.435))
		for side in [-1,1]:
			_beam(a+Z*1.77*side,a+Z*1.77*side+U*3.35,.54,ROCK)
			_beam(a+Z*1.77*side+U*3.35,a+U*4.33,.38,ROCK)
		_votive(a-X*s*1.16+Z*1.12,7)
	for dz in [-2.,6.]:
		var a:Vector3=wall-X*s*1.14+Z*dz
		for i in 21:
			var h:=_r(.35,3.8)
			var f:=Basis(Z,_r(-.42,.42))*Basis(X,_r(-.44,.44))*Basis(U,_r(0,2))
			var q:Vector3=a+Z*_r(-1.7,1.7)+f.y*h*.5
			_put(BLOCK,q,Vector3(.58,h,.61),SALT.lightened(_r(0,.25)),f)
		_light(a-X*s*1.94+U*2.1,Color("55cbe7"),2.2,7.)
	# Windrows thin into individual bones towards the aisle.
	for i in 290:
		var spread:=pow(_r(0,1),3.)
		var q:=Vector3(s*(15.99-6.4*spread),.032+_r(0,.25)*exp(-spread*12.),z+_r(-8,8))
		var f:=Basis(U,_r(0,TAU))*Basis(Z,PI*.5+_r(-.35,.35)*(1.-spread))
		_put(FEMUR,q,Vector3.ONE*_r(.32,.73),BONE.darkened(_r(0,.42)),f)
		if i%23==0: _skull(q+U*.11,_r(-PI,PI),.28)
	_cage(Vector3(s*_r(8.7,12.7),_r(4.35,6.1),z+_r(-6,5)))
	if index%2==0: _cage(Vector3(s*_r(3.,6.3),6.2,z-3.))

func _cage(p:Vector3)->void:
	_beam(p+U*2.,Vector3(p.x,10.7,p.z),.069,IRON,METAL)
	for i in 12:
		var a:=Z.rotated(U,TAU*i/12.)*.64
		var b:=Z.rotated(U,TAU*(i+1)/12.)*.64
		_beam(p+a,p+a+U*1.65,.047,IRON,METAL)
		_beam(p+a+U*1.65,p+U*2.17,.055,IRON,METAL)
		for y in [.1,.69,1.63]: _beam(p+a+U*y,p+b+U*y,.09,IRON,METAL)
	_put(DRUM,p,Vector3(1.36,.12,1.36),IRON)
	_skull(p+U*1.36,.4,.39)
	_beam(p+U*.37,p+U*1.28,.083,BONE)
	for i in 6:
		_put(ROUND,p+U*(.7+i*.08),Vector3(.43,.041,.32),BONE)
	for s in [-1,1]:
		_beam(p+U*1.11+X*s*.23,p+U*.32+X*s*.32,.081,BONE)
		_beam(p+U*.4,p+Z*.48+X*s*.21+U*.16,.09,BONE)
	_light(p+U*.54,FIRE,2.6,5.)
	_put(ROUND,p+U*.53,Vector3(.21,.34,.21),FIRE,Basis.IDENTITY,GLOW)

func _apse()->void:
	var eye:=Vector3(0,5.76,-112.)
	_put(BLOCK,eye-Z*1.7,Vector3(39,14,1.4),SHALE)
	for i in 33:
		var x:=i-16.
		var h:=9.-4.*sin(absf(x)*.61)
		_put(DRUM,Vector3(x,h*.5,-112.86),Vector3(.92,h,1.),ROCK)
		_put(DRUM,Vector3(x,h-.24,-112.86),Vector3(.97,.18,1.),GOLD)
	for i in 64:
		var a:=X.rotated(Z,i*TAU/64.)
		var b:=X.rotated(Z,(i+1)*TAU/64.)
		for r in [2.8,4.21,4.57]:
			_beam(eye+a*r,eye+b*r,.17,GOLD,METAL)
		_beam(eye+a*2.8,eye+a*(4.14 if i%2 else 4.55),.078,Color("eb4a16"),GLOW)
		if i%4==0:
			_skull(eye+a*4.4+Z*.19,0,.48)
			_beam(eye+a*2.8,eye+a*4.58,.23,IRON)
	_skull(eye+Z*.61,0,5.34)
	for s in [-1,1]:
		_put(ROUND,eye+Vector3(s*.97,-.31,3.08),Vector3(.16,.25,.14),FIRE,Basis.IDENTITY,GLOW)
		_light(eye+Vector3(s*3.,.36,1.8),Color("ff481a"),13.,10.)
		for j in 6:
			_votive(Vector3(s*(1.+j*2.45),0,-110.7),14)
		_cage(Vector3(s*6.,2.64,-111.))
		for j in 3:
			_beam(eye+X*s*2.8-U*j*.7,eye+X*s*15.+U*(4.-j*2.),.11,IRON,METAL)
