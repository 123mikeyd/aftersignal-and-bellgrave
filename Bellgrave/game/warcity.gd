extends Node3D

var kind = 0
var _rng := RandomNumberGenerator.new()
var _frame := Transform3D.IDENTITY
var _batches := {}
var _wall: Color
var _rim: Color
var _smoke: Array[Vector4] = []
static var _weather: ImageTexture

# Share a mipmapped, seamless height field across all districts and effects.
static func _weather_map() -> ImageTexture:
	if not _weather:
		var noise := FastNoiseLite.new()
		noise.seed=1793
		noise.frequency=.036
		noise.fractal_octaves=5
		noise.fractal_gain=.57
		var image := noise.get_seamless_image(384,384)
		image.generate_mipmaps()
		_weather=ImageTexture.create_from_image(image)
	return _weather
const INK := Color("211d26")
const WOOD := Color("603829")
const GOLD := Color("db9c45")
const RED := Color("922638")
const FIRE := Color("ff8632")
const WHITE := Color("efd4a2")

# XZ center, Y footprint radius. Both rings leave uninterrupted cross streets.
static func solids(k:int) -> Array:
	var out := []
	for q in 4:
		for j in 3:
			var angle := deg_to_rad(90.0*q + float([[42,21,62],[49,26,69],[45,19,71],[39,25,65]][k][j]))
			var d := float([14.8,30.1,30.8][j])
			var r := float([[3.2,3.9,3.4],[3.5,3.7,3.8],[2.8,3.7,3.7],[3.6,3.9,3.9]][k][j])
			out.append(Vector3(d*cos(angle),r,d*sin(angle)))
	return out

func _ready():
	_rng.seed = 8371+kind
	_wall = [Color("414052"),Color("b47c5c"),Color("d9b97e"),Color("787686")][kind]
	_rim = [Color("746b73"),Color("63342a"),GOLD,Color("bbb1a0")][kind]
	_ground()
	for i in 24:
		_face(TAU*i/24.0,49.0)
		match kind:
			0: _fort(i)
			1: _tenement(i)
			2: _nave(i)
			3: _court(i)
		_face(TAU*(i+0.4)/24.0,68+_rng.randf_range(0,11))
		var h := _rng.randf_range(17,48)
		_tower(h,4.8,_wall.darkened(0.42))
		for side in [-1,1]:
			_box(Vector3(side*6,h*0.29,0),Vector3(5,h*0.64,7),_wall.darkened(0.48))
	var footprints := solids(kind)
	for i in footprints.size():
		var v: Vector3 = footprints[i]
		_face(atan2(-v.x,-v.z),Vector2(v.x,v.z).length(),v.y/3.6)
		match kind:
			0: _siege(i)
			1: _butcher(i)
			2: _relic(i)
			3:
				if i%3==1: _king()
				else: _scaffold(i)
	_flush()
	_atmosphere()

func _face(a:float,d:float,s:=1.0):
	var b := Basis(Vector3.UP,a)
	_frame = Transform3D(b.scaled(Vector3.ONE*s),-b.z*d)

# Batch by primitive profile; preserve per-piece pigment without material churn.
func _piece(profile:int,p:Vector3,size:Vector3,c:Color,b:=Basis.IDENTITY):
	# Opaque batch: spare alpha stores the surface family, not opacity.
	if profile==0 and c.r>.99: c.a=.05
	elif c==GOLD or c==Color("526564"): c.a=.25
	elif c==WOOD or (c.r>c.g*1.36 and c.g>c.b and c.r<.5): c.a=.5
	elif size.x>1.25 and size.y>1.15 and size.z>1.25 and profile!=0: c.a=.75
	if not _batches.has(profile): _batches[profile]=[]
	_batches[profile].append([_frame*Transform3D(b*Basis.from_scale(size),p),c])

func _box(p:Vector3,size:Vector3,c:Color,roll:=0.0):
	_piece(-1,p,size,c,Basis(Vector3.BACK,roll))

func _pot(p:Vector3,r:float,h:float,c:Color,top:=1.0):
	_piece(roundi(top*10),p,Vector3(r,h,r),c)

func _bar(a:Vector3,b:Vector3,w:float,c:Color,depth:=0.0):
	var y := (b-a).normalized()
	var x := y.cross(Vector3.BACK if absf(y.z)<0.95 else Vector3.RIGHT).normalized()
	_piece(-1,(a+b)*0.5,Vector3(w,a.distance_to(b),depth if depth>0 else w),c,Basis(x,y,x.cross(y)))

func _loop(p:Vector3,rx:float,ry:float,w:float,c:Color,n:=24):
	for j in n:
		var a := TAU*j/n
		var b := TAU*(j+1)/n
		_bar(p+Vector3(rx*cos(a),ry*sin(a),0),p+Vector3(rx*cos(b),ry*sin(b),0),w,c)

func _flush():
	var mat := ShaderMaterial.new()
	mat.shader=Shader.new()
	mat.shader.code="""shader_type spatial;
	uniform sampler2D weather : repeat_enable, filter_linear_mipmap;
	varying vec3 wp;
	varying vec3 local;
	varying flat vec3 dims;
	varying float flicker;
	void vertex(){
		dims=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
		local=VERTEX*dims;
		vec3 origin=MODEL_MATRIX[3].xyz;
		float phase=dot(origin,vec3(7.1,13.6,4.7));
		flicker=.62+.23*sin(TIME*7.4+phase)+.15*sin(TIME*13.7-phase);
		if(COLOR.a<.1){
			float tip=VERTEX.y+.5;
			VERTEX.x+=tip*(.52+.58*sin(phase+TIME*4.));
			VERTEX.z+=tip*.46*cos(phase+TIME*5.);
			VERTEX.y+=tip*(flicker-.65)*.78;
		}
		wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	}
	void fragment(){
		vec3 col=COLOR.rgb;
		vec2 p=vec2(local.x+local.z,local.y)+.31*wp.xz;
		float salt=texture(weather,p*.19).r;
		float grit=texture(weather,p*1.87).r;
		float streak=texture(weather,p*vec2(.83,.084)).r;
		float wear=clamp(.46*salt+.34*streak+.2*grit,0.,1.);
		float relief=.008*grit+.016*salt;
		float gloss=0.;
		if(COLOR.a<.1){
			float heat=clamp(.65-local.y/dims.y+.35*(grit-.5),0.,1.);
			col=mix(vec3(.96,.048,.003),vec3(1.,.58,.13),heat*heat);
			EMISSION=col*(1.4+heat*3.8)*flicker;
		}else if(col.r>.98){
			vec2 lead=abs(fract(vec2(p.x+p.y,p.x-p.y)*1.7)-.5);
			float panes=smoothstep(.0,.065+fwidth(p.y),.5-max(lead.x,lead.y));
			EMISSION=col*(.4+panes)*(.48+salt)*(.75+.38*flicker);
			col*=.3;
		}else if(COLOR.a<.35){
			float patina=smoothstep(.53,.71,wear);
			col=mix(col,vec3(.038,.089,.078),.87*patina);
			METALLIC=.68-.38*patina;
			gloss=.39-.24*patina;
		}else if(COLOR.a<.6){
			vec2 uv=dims.x>dims.y?p.yx:p;
			float fibre=texture(weather,uv*vec2(2.7,.14)+salt*.09).r;
			col*=.32+1.32*fibre;
			relief+=.012*fibre;
		}else if(COLOR.a<.85){
			// Deep lime joints, chipped arrises and differently dressed blocks.
			vec2 tile=vec2(p.x,wp.y)/vec2(1.46,.65)+.055*(grit-.5)+.085*(salt-.5);
			tile.x+=.5*mod(floor(tile.y),2.);
			vec2 f=abs(fract(tile)-.5);
			float lip=.5-max(f.x,f.y)-max(0.,f.x+f.y-.8)*.23;
			float cut=smoothstep(.004,.065+min(.09,fwidth(wp.y)),lip);
			float block=fract(52.982*fract(dot(floor(tile),vec2(.06711,.005837))));
			col*=mix(.27,.69+.54*block,cut);
			relief+=.032*cut;
		}
		vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
		vec3 u=cross(dy,NORMAL),v=cross(NORMAL,dx);
		float det=dot(dx,u);
		NORMAL=normalize(NORMAL-(u*dFdx(relief)+v*dFdy(relief))*sign(det)/max(abs(det),.000001));
		ALBEDO=col*clamp(.96+1.43*(wear-.5)+.32*(grit-.5),.22,1.4)*mix(.31,1.,smoothstep(0.,2.6,wp.y+.84*(salt-.5)));
		ROUGHNESS=clamp(.88-gloss-.26*wear,.22,.94);
	}"""
	mat.set_shader_parameter("weather",_weather_map())
	for key in _batches:
		var mesh: Mesh
		if key==-1: mesh=BoxMesh.new()
		else:
			var cyl := CylinderMesh.new()
			cyl.height=1
			cyl.bottom_radius=1
			cyl.top_radius=key*0.1
			cyl.radial_segments=10
			cyl.rings=0
			mesh=cyl
		var mm := MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_colors=true
		mm.mesh=mesh
		var data: Array = _batches[key]
		mm.instance_count=data.size()
		for j in data.size():
			mm.set_instance_transform(j,data[j][0])
			mm.set_instance_color(j,data[j][1].srgb_to_linear())
		var node := MultiMeshInstance3D.new()
		node.multimesh=mm
		node.material_override=mat
		add_child(node)
	_batches.clear()

func _ground():
	var floor_node := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size=Vector2(180,180)
	floor_node.mesh=plane
	var mat := ShaderMaterial.new()
	mat.shader=Shader.new()
	mat.shader.code="""shader_type spatial;
	uniform sampler2D weather : repeat_enable, filter_linear_mipmap_anisotropic;
	uniform vec3 stone : source_color;
	uniform vec3 metal : source_color;
	uniform vec3 sites[12];
	uniform float district;
	float hash(vec2 v){vec3 p=fract(v.xyx*.1031);p+=dot(p,p.yzx+33.33);return fract((p.x+p.y)*p.z);}
	float line(float x,float w,float aa){return 1.-smoothstep(w,w+aa,abs(x));}
	void fragment(){
		vec2 p=(UV-.5)*180.; float d=length(p); float a=atan(p.y,p.x+.00001);
		float aa=clamp(fwidth(d),.004,.13);
		float damp=texture(weather,p*.051).r;
		float veins=texture(weather,p*.31).r;
		float chip=texture(weather,p*1.17).r;
		float grit=texture(weather,p*4.17).r;
		float stains=.48*damp+.33*veins+.19*chip;
		vec2 t=p/vec2(1.18,.78)*(district==1.?1.55:1.)+.16*(veins-.5)+.067*(chip-.5)+.033*grit;
		t.x+=.5*mod(floor(t.y),2.);
		t.x+=.24*hash(vec2(floor(t.y)));
		vec2 f=abs(fract(t)-.5); float edge=.5-max(f.x,f.y)-.22*max(f.x+f.y-.78,0.);
		float mortar=smoothstep(.008,.04+aa*.28,edge);
		vec3 col=stone*(.69+.54*hash(floor(t)))*mix(.32,1.,mortar);
		float band=abs(mod(d+5.,10.)-5.);
		float paths=min(abs(p.x),abs(p.y));
		col*=1.-.33*line(paths-3.2,.28,aa);
		float trim=max(line(band-.27,.048,aa),line(paths-3.2,.05,aa));
		float ray=abs(mod(a* (district==2.?8.:4.)/3.141593+.5,1.)-.5);
		float crest=max(line(d-7.,.11,aa),line(d-6.6,.036,aa));
		crest=max(crest,line(d-1.5,.14,aa));
		crest=max(crest,line(ray*d-(6.5-d)*.16,.07,aa)*step(1.55,d)*step(d,6.5));
		if(district==0.){
			float shield=max(abs(p.x)*.81+abs(p.y)*.53,abs(p.y));
			crest=max(line(shield-5.,.12,aa),line(abs(p.x)-abs(p.y)*.6,.14,aa)*step(d,4.));
			trim*=.38;
		}else if(district==1.){
			float petal=4.65+1.6*cos(a*6.);
			crest=max(line(d-petal,.095,aa),max(line(d-7.,.16,aa),line(d-2.,.1,aa)));
		}else if(district==3.){
			float crown=max(abs(p.x)*.9,p.y)-3.;
			crest=max(line(d-6.,.17,aa),line(d-5.5,.05,aa));
			crest=max(crest,line(crown,.13,aa)*step(-2.,p.y));
			crest=max(crest,line(p.y+2.+1.35*cos(2.83*p.x),.13,aa)*step(abs(p.x),3.34));
			crest=max(crest,line(p.y-1.87,.16,aa)*step(abs(p.x),3.34));
		}
		float inlay=max(crest,.72*trim)*smoothstep(.29,.51,chip*.6+veins*.4)*mix(.12,1.,mortar);
		col=mix(col,metal,inlay);
		float wet=smoothstep(.55,.68,damp*.74+veins*.22+.04*chip);
		float fracture=1.-smoothstep(.002,.013+aa*.18,abs(veins-.45));
		fracture*=smoothstep(.49,.63,damp);
		col*=clamp(.87+1.45*(stains-.5)+.63*(grit-.5)+.37*(chip-.5),.26,1.36);
		col*=1.-.44*wet-.34*fracture;
		if(district==3. || district==1.) col=mix(col,vec3(.103,.012,.016),.63*smoothstep(.65,.79,stains));
		for(int i=0;i<12;i++){vec3 s=sites[i];col*=mix(.35,1.,smoothstep(s.y*.6,s.y*1.45,length(p-s.xz)));}
		ALBEDO=col*mix(1.,.44,smoothstep(38.,46.,d));
		ROUGHNESS=mix(.86-.22*chip,.24+.11*grit,max(wet,inlay));
		METALLIC=.54*inlay;
		float h=.018*smoothstep(.006,.092,edge)+.008*chip+.016*veins+.002*grit-.005*fracture;
		vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
		vec3 u=cross(dy,NORMAL),v=cross(NORMAL,dx);
		float det=dot(dx,u);
		NORMAL=normalize(NORMAL-(u*dFdx(h)+v*dFdy(h))*sign(det)*(1.-.74*wet)/max(abs(det),.000001));
	}"""
	mat.set_shader_parameter("weather",_weather_map())
	mat.set_shader_parameter("stone",[Color("675b59"),Color("916b55"),Color("b99b75"),Color("807579")][kind])
	mat.set_shader_parameter("metal",[Color("af5e3a"),Color("dbac69"),GOLD,Color("b3875c")][kind])
	mat.set_shader_parameter("district",float(kind))
	mat.set_shader_parameter("sites",PackedVector3Array(solids(kind)))
	floor_node.material_override=mat
	add_child(floor_node)

# Integrate a soft ellipsoid against scene depth per wisp. One transparent
# batch for street mist, smoke and flying cinders; no global fog changes.
func _atmosphere():
	var mm := MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.mesh=QuadMesh.new()
	mm.instance_count=24+_smoke.size()*12
	for i in mm.instance_count:
		var a := TAU*i/24.0
		var p := Vector3(cos(a),0,sin(a))*(20.0 if i%2 else 39.0)
		var r := 1.0
		var mode := 0.0
		if i>=24:
			var src := _smoke[floori((i-24)/12.0)]
			p=Vector3(src.x,src.y,src.z)
			r=src.w
			mode=1.0 if i%12<3 else 2.0
		mm.set_instance_transform(i,Transform3D(Basis.IDENTITY,p))
		mm.set_instance_custom_data(i,Color(r,mode,fmod(i*.618034,1.),0))
	var mat := ShaderMaterial.new()
	mat.shader=Shader.new()
	mat.shader.code="""shader_type spatial;
	render_mode unshaded, depth_draw_never, depth_test_disabled, fog_disabled;
	uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
	uniform sampler2D weather : repeat_enable, filter_linear_mipmap;
	uniform vec3 mist : source_color;
	varying flat vec3 state;
	varying flat float radius;
	void vertex(){
		float r=INSTANCE_CUSTOM.x, mode=INSTANCE_CUSTOM.y, seed=INSTANCE_CUSTOM.z;
		float life=fract(seed+TIME*(mode<.5?.034:(mode<1.5?.21:.45)));
		state=vec3(mode,life,seed);
		vec2 size=vec2(17.,3.7);
		vec3 drift=vec3(9.*life-4.5,1.,1.5*sin(seed*61.));
		if(mode>.5){
			size=(mode<1.5?vec2(2.7+2.8*life):vec2(.029,.105))*r;
			drift=vec3(life*life*3.+.54*sin(37.*seed+life*6.),.89+life*5.8,.75*cos(seed*23.+life*4.))*r;
		}
		radius=size.y*.5;
		MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],vec4(MODEL_MATRIX[3].xyz+drift,1.));
		VERTEX.xy*=size;
	}
	void fragment(){
		vec2 q=2.*UV-1.;
		float z=texture(depth_tex,SCREEN_UV).r;
		vec4 hit=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,z,1.);
		float span=sqrt(max(0.,1.-dot(q,q)));
		float visible=clamp((VERTEX.z-hit.z/hit.w)/radius+span,0.,2.*span);
		float wisps=texture(weather,UV*.33+state.z+vec2(-.023,.036)*TIME,1.4).r;
		float density=span*visible*sin(3.14159*state.y)*smoothstep(.24,.82,wisps);
		ALBEDO=mist;
		ALPHA=.15*density;
		if(state.x>.5){
			ALBEDO=mix(vec3(.032,.022,.024),vec3(1.6,.21,.018),pow(1.-state.y,7.));
			ALPHA=.46*density;
		}
		if(state.x>1.5){ALBEDO=vec3(5.,1.22,.09);ALPHA=visible*(1.-state.y);}
	}"""
	mat.set_shader_parameter("weather",_weather_map())
	mat.set_shader_parameter("mist",[Color("9b5547"),Color("c19a79"),Color("91abc6"),Color("bea395")][kind])
	var node := MultiMeshInstance3D.new()
	node.name="DriftingSmoke"
	node.multimesh=mm
	node.extra_cull_margin=16
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.material_override=mat
	add_child(node)

func _tower(h:float,r:float,c:Color):
	_pot(Vector3(0,h*.5,0),r,h,c,.9)
	var near_tower := _frame.origin.length()<54
	if near_tower: _pot(Vector3(0,h-5,0),r*.93,.38,_rim,1.1)
	_pot(Vector3(0,h,0),r,1.2,_rim,1.1)
	_pot(Vector3(0,h+r,0),r*1.15,r*2,INK if kind!=2 else GOLD,0)
	_pot(Vector3(0,h+2*r,0),.22,3,_rim,0)
	for x in [-.45,0,.45]:
		if near_tower: _box(Vector3(x*r,h-3,r*.86),Vector3(.77,3.86,.42),INK)
		_box(Vector3(x*r,h-3,r*.88),Vector3(.44,3.4,.45),FIRE)
		if near_tower: _box(Vector3(x*r,h-1.33,r*.88),Vector3(.36,.36,.44),FIRE,PI/4)

func _banner(x:float,y:float,z:float,w:float,h:float):
	_box(Vector3(x,y,z),Vector3(w*1.32,.16,.22),GOLD)
	_box(Vector3(x,y-h*.45,z),Vector3(w,h*.9,.12),RED)
	for side in [-1,1]:
		_box(Vector3(x+side*w*.42,y-h*.45,z+.07),Vector3(w*.045,h*.9,.04),GOLD)
		_bar(Vector3(x,y-h*.53,z+.12),Vector3(x+side*w*.28,y-h*.31,z+.12),.09*w,GOLD)
	_box(Vector3(x,y-h*.42,z+.13),Vector3(.08*w,.55*h,.1),WHITE)
	for j in 7:
		var l := h*(.16-.036*absf(j-3))
		_box(Vector3(x+(j-3)*w/7,y-.9*h-l*.5,z),Vector3(w/7,l,.12),RED)

func _flame(p:Vector3,r:float):
	var pos := _frame*p
	_smoke.append(Vector4(pos.x,pos.y,pos.z,r*_frame.basis.x.length()))
	_pot(p,.56*r,.68*r,INK,1.8)
	for j in 7:
		var h := _rng.randf_range(1.1,2.7)*r
		_pot(p+Vector3(.62*r*cos(j*2.4),h*.5,.62*r*sin(j*2.4)),.4*r,h,FIRE if j%2 else Color("ffcd67"),0)

func _fort(i:int):
	var h := 12.0 if i%6 else 22.0
	_box(Vector3(0,h*.5,0),Vector3(13.4,h,5),_wall)
	for j in 5:
		_box(Vector3((j-2)*2.65,h+.8,0),Vector3(1.65,2.6,5.3),_wall)
		_box(Vector3((j-2)*2.65,h-2,2.58),Vector3(.26,2,.26),INK)
	for y in [1,3,h-3.4,h]: _box(Vector3(0,y,0),Vector3(13.4,.38,5.6),_rim)
	if i%6==0:
		# Voussoirs and a projecting keystone framing the portcullis.
		for j in 15:
			var a := PI*(j+.5)/15.0
			_box(Vector3(5.24*cos(a),9.2+4.24*sin(a),3.32),Vector3(1.06,1.62 if j==7 else 1.02,.86),_rim.lightened(.036*(j%3)),a-PI*.5)
		for side in [-1,1]:
			_box(Vector3(side*5.24,4.6,3.28),Vector3(1,9.2,.8),_rim)
			_box(Vector3(side*5.24,9.2,3.28),Vector3(1.46,.58,1.22),_rim)
		_box(Vector3(0,5.6,2.85),Vector3(10,11.2,.45),INK)
		for j in 13: _box(Vector3((j-6)*.73,5.6,3.15),Vector3(.19,11,.24),_rim)
		for y in [2,6,10]: _box(Vector3(0,y,3.3),Vector3(10,.27,.3),_rim)
		_banner(0,21,3,4.4,9)
	else:
		_banner(0,9,2.94,2.7,7)
		_flame(Vector3(0,14,0),1.45)
	var save := _frame
	_frame=_frame.translated_local(Vector3(-6.3,0,1))
	_tower(25 if i%6 in [0,1] else _rng.randf_range(13,20),3.55,_wall.darkened(.16))
	_frame=save

func _siege(i:int):
	if i%3==1:
		_tower(9,2.8,_wall)
		_banner(0,4.48,2.88,2.1,3.9)
		for j in 10:
			var a := TAU*j/10
			_pot(Vector3(2.95*sin(a),1,2.95*cos(a)),.53,2,_rim,.6)
		return
	for side in [-1,1]:
		for z in [-1.7,1.7]:
			_box(Vector3(side*1.75,1.4,z),Vector3(.48,2.8,.48),WOOD)
			_bar(Vector3(side*2.12,0,z),Vector3(side*1.3,4.1,z),.36,WOOD)
			_pot(Vector3(side*1.3,4.3,z),.32,1.4,INK,0)
	for j in 7:
		_box(Vector3(0,1.8,(j-3)*.6),Vector3(4.35,.35,.58),WOOD)
		_box(Vector3(0,.3+j*.36,1.84),Vector3(4.18,.32,.28),WOOD.lightened(.03*(j%3)))
	for x in [-1.65,0,1.65]:
		_box(Vector3(x,1.34,2.05),Vector3(.17,2.68,.17),INK)
		for y in [.42,1.36,2.34]: _box(Vector3(x,y,2.16),Vector3(.11,.11,.08),GOLD,PI/4)
	for side in [-1,1]:
		_bar(Vector3(side*.12,.22,2.05),Vector3(side*1.64,2.42,2.05),.16,INK)
	_flame(Vector3(0,2.26,0),1.52)

func _tenement(i:int):
	var floors := _rng.randi_range(3,7)
	var lean := _rng.randf_range(-.095,.095)
	_frame.basis*=Basis(Vector3.BACK,lean)
	var plaster := _wall.darkened(_rng.randf_range(.04,.42))
	for j in floors:
		var y := j*3.8+1.65
		var z := j*.31
		_box(Vector3(0,y,z),Vector3(12.5,3.9,6),plaster)
		_box(Vector3(0,y+1.76,z),Vector3(13.1,.4,6.9),WOOD)
		for x in [-6,-2,2,6]: _box(Vector3(x,y,z+3),Vector3(.36,3.85,.46),INK)
		for side in [-1,1]:
			_bar(Vector3(side*5.93,y-.52,z+3.1),Vector3(side*4.86,y+1.66,z+3.1),.19,WOOD)
		for x in [-4,0,4]:
			_box(Vector3(x,y,z+3.03),Vector3(1.68,2.46,.21),INK)
			if _rng.randf()>.38:
				_box(Vector3(x,y,z+3.16),Vector3(1.3,2,.08),FIRE)
				_box(Vector3(x,y,z+3.23),Vector3(.13,2,.1),WOOD)
				_box(Vector3(x,y+.28,z+3.23),Vector3(1.4,.14,.1),WOOD)
			_box(Vector3(x,y-1.2,z+3.3),Vector3(2,.24,.77),WOOD)
	var h := floors*3.8
	for side in [-1,1]:
		_bar(Vector3(side*6.9,h-.55,1),Vector3(0,h+8,1),.64,INK,9)
		_bar(Vector3(side*6,h-.3,4.7),Vector3(0,h+6,4.7),.29,WOOD)
	_pot(Vector3(0,h+3,1),6,7,WOOD,0)
	_box(Vector3(3,h+3,0),Vector3(1.4,10,1.4),_rim)
	_box(Vector3(3,h+8,0),Vector3(1.78,.34,1.78),INK)
	if i%3==1:
		var mouth := _frame*Vector3(3,h+8,0)
		_smoke.append(Vector4(mouth.x,mouth.y,mouth.z,1.28))
	if i%2==0:
		_frame=_frame.translated_local(Vector3(-4,0,-4))
		_tower(h+9,3.4,plaster)

func _butcher(i:int):
	var cloth := [RED,Color("356260"),Color("a44730")][i%3] as Color
	for side in [-1,1]:
		for z in [-1.55,1.55]:
			_box(Vector3(2.33*side,1.98,z),Vector3(.21,3.96,.21),WOOD)
		_bar(Vector3(2.36*side,3.48,1.55),Vector3(1.43*side,3.96,1.55),.14,WOOD)
		_box(Vector3(0,3.68,1.55*side),Vector3(5,.21,.2),WOOD)
	for j in 11:
		var x := (j-5)*.46
		var c: Color = cloth if j%2 else WHITE
		for side in [-1,1]:
			_bar(Vector3(x,4.8,0),Vector3(x,3.82,2.11*side),.463,c,.15)
			_box(Vector3(x,3.63,2.1*side),Vector3(.461,.43,.12),c)
			_box(Vector3(x,3.43,2.1*side),Vector3(.315,.315,.11),c,PI/4)
		_box(Vector3(x,.6,1.48),Vector3(.44,1.2,.28),WOOD.lightened(.035*(j%3)))
	_box(Vector3(0,1.24,1.15),Vector3(5.2,.18,1.23),_rim)
	for y in [.18,1.04]: _box(Vector3(0,y,1.65),Vector3(4.96,.14,.09),INK)
	for x in [-2.31,-1.38,1.38,2.31]:
		for y in [.18,1.04]: _box(Vector3(x,y,1.71),Vector3(.083,.083,.04),GOLD,PI/4)
	# The butcher's hanging trade shield and cleaver.
	_box(Vector3(0,.6,1.77),Vector3(.86,.86,.13),RED.darkened(.33),PI/4)
	_box(Vector3(0,.6,1.86),Vector3(.09,.84,.06),GOLD,-.52)
	_box(Vector3(-.065,.88,1.88),Vector3(.39,.38,.06),WHITE,-.52)
	_box(Vector3(0,.59,-.38),Vector3(4.8,1.18,2.8),WOOD.darkened(.23))
	for j in 5:
		var x := (j-2)*.88
		var y := _rng.randf_range(2.11,2.55)
		_bar(Vector3(x,3.7,1.45),Vector3(x,y+.38,1.45),.048,INK)
		_pot(Vector3(x,y+.33,1.45),.083,.72,WHITE)
		_pot(Vector3(x,y,1.45),.315,.84,RED,.34)
		_pot(Vector3(x,y-.46,1.45),.17,.27,Color("672031"),1.9)
		for rib in 3: _box(Vector3(x,y-.19+rib*.115,1.705-rib*.028),Vector3(.31,.047,.05),WHITE,.19)
		_pot(Vector3(x,1.4,1.38),.31,.135,RED)
	for x in [-2.26,2.26]:
		_pot(Vector3(x,2.68,1.74),.19,.62,FIRE)
		_pot(Vector3(x,3.08,1.74),.32,.29,INK,.2)

func _nave(i:int):
	var intact := i%5!=2
	var h := 27.0 if intact else 11.0
	_box(Vector3(0,2,0),Vector3(13.3,4,4),_wall)
	for y in [.45,3.73]: _box(Vector3(0,y,2.08),Vector3(13.3,.36,.56),_rim)
	# Blind lancet arcade beneath the rose glass.
	for x in [-4.5,-1.5,1.5,4.5]:
		_box(Vector3(x,1.59,2.04),Vector3(2.18,1.93,.15),_wall.darkened(.53))
		_box(Vector3(x,2.55,2.025),Vector3(1.53,1.53,.15),_wall.darkened(.53),PI/4)
		for side in [-1,1]:
			_bar(Vector3(x+side*1.13,2.55,2.18),Vector3(x,3.68,2.18),.18,_rim)
		_box(Vector3(x,1.87,2.17),Vector3(.79,.79,.17),GOLD,PI/4)
	for side in [-1,1]:
		var x: float = side*6.25
		_pot(Vector3(x,h*.5,0),1.38,h,_wall,.78)
		for y in [4,h-1,h]: _pot(Vector3(x,y,0),1.68,.66,GOLD)
		_pot(Vector3(x,h+4,0),1.57,8,GOLD,0)
		if intact:
			_bar(Vector3(x,16,0),Vector3(x*.55,22,0),1.3,_wall,2.2)
			_bar(Vector3(x*.55,22,0),Vector3(0,25,0),1.3,_wall,2.2)
			_bar(Vector3(x,16,1.22),Vector3(0,25,1.22),.33,GOLD)
	if not intact:
		for j in 8: _pot(Vector3((j-4)*1.42,5,0),.82,_rng.randf_range(3,9),GOLD,0)
		return
	for j in 9:
		var x := (j-4)*1.09
		var l := 8.5-absf(x)*.57
		_box(Vector3(x,4+l*.5,0),Vector3(1.02,l,.35),[Color("ffad40"),Color("35758a"),RED][j%3])
		_box(Vector3(x-.51,8,0),Vector3(.13,9,.66),GOLD)
	var center := Vector3(0,16,0)
	_loop(center,5,5,.64,GOLD)
	_loop(center,4.4,4.4,.22,WHITE)
	_loop(center,1.1,1.1,.41,GOLD)
	for j in 12:
		var v := Vector3(cos(TAU*j/12),sin(TAU*j/12),0)
		_bar(center+v*1.25,center+v*4.3,1.02,FIRE if j%2 else Color("53aab4"),.22)
		_bar(center+v,center+v*5,.13,GOLD)
		_box(center+v*3.64+Vector3.BACK*.21,Vector3(.66,.66,.24),WHITE,PI/4)
	if i%3==0:
		for side in [-1,1]:
			_bar(Vector3(side*6,26,0),Vector3(side*4,37,12),.94,GOLD)
			_bar(Vector3(side*4,37,12),Vector3(side*3,41,22),.53,_wall)

func _base():
	_pot(Vector3(0,.25,0),3.52,.5,_rim)
	_pot(Vector3(0,.74,0),3.13,.52,_wall,.93)
	_pot(Vector3(0,1.12,0),2.92,.24,GOLD)

func _relic(i:int):
	_base()
	var h := [3.1,15.0,7.0][i%3] as float
	_pot(Vector3(0,h*.5+1,0),1.83,h,_wall,.8)
	for j in 12:
		var v := Vector3(sin(j*PI/6),0,cos(j*PI/6))*1.66
		_pot(v+Vector3.UP*(1+h*.5),.27,h,WHITE)
		if i%3!=1:
			_pot(v+Vector3.UP*(1+h),.38,_rng.randf_range(1,4),GOLD,0)
		var l := _rng.randf_range(.3,1.15)
		_pot(v*1.5+Vector3.UP*(1.24+l*.5),.11,l,WHITE)
		_pot(v*1.5+Vector3.UP*(1.35+l),.085,.26,FIRE,0)
	for y in [1.45,1.88,h+.74]: _pot(Vector3.UP*y,2.08,.33,GOLD)
	if i%3==1:
		_pot(Vector3.UP*(h+1.4),1.99,1.2,GOLD,1.5)
		_pot(Vector3.UP*(h+5),2,7,_wall,0)
	else:
		_loop(Vector3.UP*(h+2.8),1.67,1.67,.23,GOLD)
		_box(Vector3.UP*(h+2.8),Vector3(.95,.95,.53),FIRE,PI/4)

func _court(i:int):
	_box(Vector3(0,6,0),Vector3(13.2,12,5),_wall)
	for y in [1,8,11.8]: _box(Vector3(0,y,0),Vector3(13.4,.5,6.4),_rim)
	for x in [-5,0,5]:
		_box(Vector3(x,4,2.66),Vector3(3.4,8,.24),INK)
		for j in 6: _box(Vector3(x+(j-2.5)*.58,4,2.9),Vector3(.15,8,.19),_rim)
		_banner(x,11.5,3.22,2.17,5)
	for j in 13: _pot(Vector3(j-6,13,2),.145,2.4,GOLD,0)
	if i%3==0:
		_frame=_frame.translated_local(Vector3(0,12,0)).scaled_local(Vector3.ONE*1.94)
		_king()

func _king():
	_base()
	var bronze := Color("526564")
	_pot(Vector3.UP*3.7,2.57,5,bronze,.54)
	_pot(Vector3.UP*7.3,1.36,3,bronze,1.56)
	_pot(Vector3.UP*6.1,1.69,.44,GOLD)
	_pot(Vector3.UP*9.57,1.0,2.07,bronze,1.13)
	_pot(Vector3.UP*10.53,1.2,.58,GOLD)
	for j in 9:
		var v := Vector3(sin(j*TAU/9),0,cos(j*TAU/9))
		_pot(v*1.15+Vector3.UP*11.25,.26,1.53,GOLD,0)
		_bar(v*2.57+Vector3.UP*1.3,v*1.38+Vector3.UP*6,.22,_rim)
	for side in [-1,1]:
		_pot(Vector3(side*1.9,8.37,0),1.04,1.37,bronze,.66)
		_bar(Vector3(side*2,8,0),Vector3(side*2.18,6.55,.83),1.12,bronze)
		_bar(Vector3(side*2.18,6.55,.83),Vector3(side*.33,7,2.36),.94,bronze)
		_box(Vector3(side*.34,7,2.37),Vector3(.66,.73,.86),_rim)
		_box(Vector3(side*.43,9.81,1.05),Vector3(.74,.17,.12),GOLD,.15*side)
		_bar(Vector3(side*1.63,8.93,.83),Vector3(0,7.65,1.93),.23,GOLD)
	_box(Vector3(0,9.49,1.09),Vector3(.28,.69,.41),bronze)
	_box(Vector3(0,9.14,1),Vector3(.62,.12,.2),INK)
	_box(Vector3(0,4.05,2.5),Vector3(.66,5.43,.29),_rim)
	_box(Vector3(0,4.05,2.68),Vector3(.1,5.43,.09),GOLD)
	_box(Vector3(0,6.55,2.51),Vector3(2.97,.34,.56),GOLD)
	_pot(Vector3(0,7.93,2.51),.23,2.45,GOLD)
	_box(Vector3(0,9.12,2.51),Vector3(.59,.59,.59),GOLD,PI/4)

func _scaffold(i:int):
	_pot(Vector3.UP*.69,3.31,1.38,WOOD.darkened(.29))
	for y in [.19,1.16]: _pot(Vector3.UP*y,3.34,.14,INK)
	for j in 16:
		var a := j*TAU/16
		_piece(-1,Vector3(3.31*sin(a),.67,3.31*cos(a)),Vector3(.15,1.26,.09),INK,Basis(Vector3.UP,a))
	for j in 13:
		var x := (j-6)*.5
		_box(Vector3(x,1.46,0),Vector3(.485,.19,2*sqrt(10.89-x*x)),WOOD.lightened(.035*(j%3)))
	for side in [-1,1]:
		_box(Vector3(side*2.48,3.59,.18),Vector3(.39,7.18,.42),WOOD)
		_bar(Vector3(side*2.48,4.6,.18),Vector3(side*.9,6.35,.18),.29,WOOD)
		for y in [2,5.9,6.85]: _box(Vector3(side*2.48,y,.18),Vector3(.44,.23,.47),INK)
		_flame(Vector3(side*2.05,1.88,1.83),.49)
	_box(Vector3(0,6.46,.18),Vector3(6.48,.44,.44),WOOD)
	for j in 3:
		var x := (j-1)*1.35
		var y := 4.1+.27*((i+j)%3)
		_bar(Vector3(x,y,.44),Vector3(x,6.61,.44),.078,WHITE)
		_loop(Vector3(x,y-.52,.44),.32,.56,.085,WHITE,14)
		for n in 4: _pot(Vector3(x,y+n*.09,.44),.117,.078,GOLD)
