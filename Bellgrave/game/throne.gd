extends Node3D
## The Toll of the Unborn — environment only. All coordinates local to the chapter.
var rng := RandomNumberGenerator.new()
var grain: Texture2D

func _ready() -> void:
	rng.seed = 7339
	var rock := FastNoiseLite.new()
	rock.frequency = 0.027
	rock.fractal_octaves = 6
	var img := rock.get_seamless_image(512,512)
	img.generate_mipmaps()
	grain = ImageTexture.create_from_image(img)
	_plane("Causeway", Vector3(0,0,-50), Vector2(32,120), _paint(PAVING))

	stone = _paint(MASONRY)
	var tube := CylinderMesh.new()
	tube.radial_segments = 8
	tube.rings = 0
	var thorn := tube.duplicate() as CylinderMesh
	thorn.top_radius = 0
	var orb := SphereMesh.new()
	orb.radial_segments = 10
	orb.rings = 5
	var block := BoxMesh.new()
	for m in [tube, thorn, orb, block]:
		shapes.append(m)
	_reliquary()
	_belfry()
	for i in 4:
		_pier(Vector3(-7 if i%2==0 else 7,0,-22 if i<2 else -55),i)
	for s: int in [-1,1]:
		_flank(s)
	_atmosphere()
	_flush()

func _paint(code: String) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = code
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("grain",grain)
	return mat

func _plane(label: String, at: Vector3, size: Vector2, mat: Material) -> MeshInstance3D:
	var slab := PlaneMesh.new()
	slab.size = size
	var inst := MeshInstance3D.new()
	inst.name = label
	inst.mesh = slab
	inst.material_override = mat
	inst.position = at
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(inst)
	return inst

const PAVING = """
shader_type spatial;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
float n(vec2 p){return texture(grain,p).r;}
float line(float x,float w,float aa){return 1.-smoothstep(w,w+aa,abs(x));}
void fragment(){
 vec2 p=(UV-.5)*vec2(32.,120.)+vec2(0.,-50.);
 float aa=clamp(length(fwidth(p))*.55,.002,.08);
 float f=n(p*.072), g=n(p*.49), grit=n(p*3.1);
 vec2 q=p+.085*vec2(g-.5,n(p*.47+3.)-.5)+.03*(grit-.5);
 vec2 tile=q/vec2(1.98,1.23);
 tile.x+=.5*mod(floor(tile.y),2.);
 float id=fract(sin(dot(floor(tile),vec2(71.9,13.7)))*794.);
 vec2 edge=(.5-abs(fract(tile)-.5))*vec2(1.98,1.23);
 float seam=min(edge.x,edge.y)-.023*grit;
 float relief=smoothstep(.003,.052+aa,seam);
 float crack=line(n(p*.16+id*.025)-.49,.003,.018)*smoothstep(.47,.61,g);
 float x=abs(p.x);
 vec2 a=p+vec2(0.,95.);
 float r=length(a), t=atan(a.y,a.x+.00001);
 float border=min(abs(x-3.4),abs(x-13.6));
 float bands=max(line(border,.041,aa),line(border-.24,.02,aa));
 bands=max(bands,line(border-.12-.09*sin(p.y*8.),.014,aa)*smoothstep(.02,.14,abs(sin(p.y*2.))));
 float rose=max(line(r-12.8,.08,aa),line(abs(r-11.85)-.37,.034,aa));
 rose=max(rose,line(r-11.84-.31*cos(t*48.),.037,aa));
 rose=max(rose,line(abs(r-5.8)-.17,.031,aa));
 rose=max(rose,line(r-7.9-3.48*cos(12.*t),.042,aa));
 rose=max(rose,line(r-3.-2.85*sin(6.*t),.047,aa));
 float gild=max(rose,bands*smoothstep(12.9,13.2,r))*smoothstep(.24,.52,g);
 float ash=smoothstep(.55,.81,f+.17*(g-.5)+.14*smoothstep(8.,15.,x));
 vec3 stone=mix(vec3(.065,.056,.07),vec3(.28,.246,.23),ash);
 stone*=clamp(.92+1.1*(g-.5)+1.6*(grit-.5)+.55*(id-.5),.18,1.9);
 stone*=mix(.12,1.,relief)*(1.-.8*crack);
 vec2 col=vec2(x-7.,min(abs(p.y+22.),abs(p.y+55.)));
 stone*=mix(.13,1.,smoothstep(1.4,3.9,length(col)));
 ALBEDO=mix(stone,vec3(.46,.226,.066),gild*.88);
 ROUGHNESS=clamp(.47+.72*(f-.48)+.23*g-.22*gild,.23,.94);
 METALLIC=gild*.53;
 float h=relief*.035+g*.079+grit*.021-crack*.018;
 NORMAL=normalize(NORMAL-clamp((dFdx(h)*TANGENT+dFdy(h)*BINORMAL)/max(.012,aa*2.),vec3(-.48),vec3(.48)));
 EMISSION=vec3(1.,.187,.036)*(.085*gild+.12*crack*ash+.21*pow(x/16.,9.)*(g+.2)+.061*exp(-abs(x-1.1)*.9)*f);
}
"""

# Alpha stores the finish: masonry, bronze, or fire.
const BLACK := Color(.037,.029,.044,0)
const GREY := Color(.093,.076,.086,0)
const IVORY := Color(.42,.316,.237,0)
const GOLD := Color(.62,.303,.084,.5)
const BRONZE := Color(.24,.103,.047,.5)
const FIRE := Color(1,.126,.018,1)
const HOT := Color(1,.51,.12,1)
const MASONRY = """
shader_type spatial;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 pos;
varying vec3 axis;
void vertex(){pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;axis=normalize(MODEL_NORMAL_MATRIX*NORMAL);}
void fragment(){
 vec2 p=vec2(pos.x+pos.z*.67,pos.y+pos.z*.41-pos.x*.24);
 float stain=texture(grain,p*.087).r;
 float wear=texture(grain,p*.67).r;
 float metal=step(.25,COLOR.a);
 float fire=step(.85,COLOR.a);
 float patina=smoothstep(.57,.76,stain+.21*(wear-.5))*metal;
 vec3 base=mix(COLOR.rgb,vec3(.046,.108,.096),patina);
 base*=clamp(1.+(wear-.5)*1.33+(stain-.5)*1.71,.17,1.72);
 ALBEDO=base;
 METALLIC=metal*.66*(1.-patina);
 ROUGHNESS=.77-.48*metal+.26*(wear-.5)+.29*patina;
 float edge=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
 float under=clamp(.42-axis.y,0.,1.)*exp(-.078*max(pos.y,0.));
 float shine=pow(.5+.5*sin(atan(axis.x,axis.z+.001)*9.+.4),8.);
 EMISSION=base*(vec3(1.,.102,.023)*(under*1.65+edge*1.4)+metal*(.31+.89*shine)+.055)+fire*COLOR.rgb*(3.1+.54*sin(TIME*4.+pos.y*7.+pos.z));
}
"""
var stone: ShaderMaterial
var shapes: Array[Mesh] = []
var batches := {}

func _piece(kind: int, at: Vector3, size: Vector3, tint: Color, rot := Basis.IDENTITY) -> void:
	var key := Vector2i(kind,floori(at.z/32.))
	if not batches.has(key): batches[key] = []
	batches[key].append([Transform3D(rot*Basis.from_scale(size),at),tint])

func _rod(a: Vector3,b: Vector3,r: float,c: Color, taper := false) -> void:
	var v := b-a
	_piece(1 if taper else 0,(a+b)*.5,Vector3(2*r,v.length()*.5,2*r),c,Basis(Quaternion(Vector3.UP,v.normalized())))

func _flush() -> void:
	for k: Vector2i in batches:
		var data: Array = batches[k]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = shapes[k.x]
		mm.instance_count = data.size()
		for i in data.size():
			mm.set_instance_transform(i,data[i][0])
			mm.set_instance_color(i,data[i][1])
		var inst := MultiMeshInstance3D.new()
		inst.multimesh = mm
		inst.material_override = stone
		if k.y < -4 or k.x==2: inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(inst)
	batches.clear()

# Revolution profiles run from the inside of the mouth over the lip to the crown.
func _turn(label: String, origin: Vector3, profile: Array, count: int) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in profile.size()-1:
		var lo: Array = profile[j]
		var hi: Array = profile[j+1]
		var slope := Vector2(hi[1]-lo[1],lo[0]-hi[0]).normalized()
		for i in count:
			for corner: int in [0,1,2,2,1,3]:
				var a := TAU*(i+(corner>>1))/count
				var row: Array = profile[j+(corner&1)]
				st.set_color(lo[2])
				st.set_normal(Vector3(sin(a)*slope.x,slope.y,cos(a)*slope.x))
				st.add_vertex(Vector3(sin(a)*row[0],row[1],cos(a)*row[0]))
	var mesh := MeshInstance3D.new()
	mesh.mesh = st.commit()
	mesh.name = label
	mesh.position = origin
	mesh.material_override = stone
	add_child(mesh)

func _pier(o: Vector3,i: int) -> void:
	_turn("Pier%d"%i,o,[[1.6,0,GREY],[1.6,.38,GOLD],[1.53,.49,BLACK],[1.38,.68,BRONZE],[1.38,1.1,GOLD],[1.44,1.17,GREY],[1.16,1.58,BLACK],[1.16,7.7,GOLD],[1.32,7.77,BRONZE],[1.32,8.1,GREY],[1.59,8.8,BLACK],[1.59,9,GOLD],[1.26,9.2,GREY],[.01,15,BLACK]],16)
	for j in 12:
		var d := Vector3(sin(j*PI/6),0,cos(j*PI/6))
		var p := o+d*1.18
		_rod(p+Vector3.UP*1.23,p+Vector3.UP*8.2,.153,BRONZE)
		_rod(p+Vector3.UP*8.6,p+Vector3.UP*(11.1+j%2),.29,IVORY,true)
		var slit := o+d.rotated(Vector3.UP,PI/12)*1.16
		_rod(slit+Vector3.UP*2.2,slit+Vector3.UP*6.9,.043,FIRE,true)
		for h in [1.6,7.48]:
			_piece(2,p+Vector3.UP*h,Vector3(.49,.72,.49),GOLD)
	_piece(2,o+Vector3.UP*10,Vector3(2.3,4.6,2.3),FIRE)
	_rod(o+Vector3.UP*13,o+Vector3.UP*17,.34,GOLD,true)

func _loop(o: Vector3, radius: float, width: float, c: Color, rot:=Basis.IDENTITY, stretch:=1., steps:=32) -> void:
	var last := o+rot*Vector3(radius,0,0)
	for j in range(1,steps+1):
		var a := TAU*j/steps
		var pt := o+rot*Vector3(cos(a),stretch*sin(a),0)*radius
		_rod(last,pt,width,c)
		last = pt

func _belfry() -> void:
	var o := Vector3(0,9,-126)
	_turn("Bell",o,[[.01,16,BLACK],[6,14,BRONZE],[7.2,6,BRONZE],[10.7,0,GOLD],[12,0,GOLD],[12,.47,BRONZE],[11.5,.7,GOLD],[11.5,1.1,GOLD],[10.1,2.26,BRONZE],[10,2.54,GOLD],[9.8,2.78,GOLD],[9.55,2.81,BRONZE],[8.6,5,GOLD],[8,7.2,GOLD],[7.53,10.8,GOLD],[7.34,14,BRONZE],[7.57,14.2,GOLD],[7.57,14.6,BRONZE],[7.28,14.7,BRONZE],[7.24,16,GOLD],[7.49,16.13,GOLD],[7.44,16.46,BRONZE],[6.72,16.79,GOLD],[5.96,17.7,BRONZE],[3.3,18.64,GOLD],[.01,18.64,BLACK]],96)
	_rod(o+Vector3.DOWN*4,o+Vector3.UP*15,.68,BRONZE)
	_piece(2,o+Vector3.DOWN*3.1,Vector3(3.3,4.3,3.3),GOLD)
	for h in [-3.2,-2.82]: _rod(o+Vector3.UP*h,o+Vector3.UP*(h+.13),1.68,FIRE)
	for j in 48:
		var a := TAU*j/48
		var d := Vector3(sin(a),0,cos(a))
		var v := d.rotated(Vector3.UP,PI/2)
		var gem := o+d*7.29+Vector3.UP*15.35
		_piece(2,gem,Vector3(.64,.91,.64),GOLD if j%3 else FIRE)
		_rod(o+d*11.34+Vector3.UP*1.1,o+d*10.01+Vector3.UP*2.4,.13,GOLD)
		if j%3: continue
		var p := o+d*7.94+Vector3.UP*7.73
		for s: int in [-1,1]:
			var q := p+v*s*1.31
			_rod(p-d*.51+Vector3.UP*5.65,q,.145,BRONZE)
			_rod(q,p+d*.89-Vector3.UP*3.15,.16,BRONZE)
		_piece(2,p,Vector3(1.22,2.37,1.22),BRONZE)
		_piece(2,p+d*.37,Vector3(.65,1.79,.65),FIRE)
		_rod(p,p-d*.42+Vector3.UP*4,.145,GOLD,true)
		_rod(p+d*2-Vector3.UP*7,p+d*1.57-Vector3.UP*rng.randf_range(8,12),.2,GOLD,true)
	_loop(o+Vector3.UP*20,2.34,.58,GOLD)
	for s: int in [-1,1]:
		var anchor := o+Vector3.UP*21
		var delta := Vector3(s*1.52,1.22,-.29)
		for j in 25:
			_loop(anchor+delta*j,.75,.235,BRONZE,Basis(Quaternion(Vector3.UP,delta.normalized()))*Basis(Vector3.UP,j%2*1.29),1.93,10)
		for k in 5:
			var start := Vector3(s*(16+k*5),-18,-133-6*k)
			_spire(start,5.3,46+18*sin(k*1.7))
			for j in 3:
				var prev := start+Vector3.UP*(5+j*6)
				for i in 16:
					var u := (i+1.)/16.
					var next := start+Vector3(s*(6*sin(PI*u)-13*u),5+j*6+u*(37+k*4),12*sin(u*PI)+j)
					_rod(prev,next,1.7*(1.-u)+.12,IVORY)
					if i%3==1: _rod(prev,prev+Vector3(s*3,6,1),.85,IVORY,true)
					prev = next

func _spire(o: Vector3,r: float,h: float) -> void:
	var cap := o+Vector3.UP*h
	_rod(o,cap,r,BLACK)
	_rod(cap,cap+Vector3.UP*r*4.7,r*1.21,GREY,true)
	for dy in [-.55,0.]:
		_rod(cap+Vector3.UP*r*dy,cap+Vector3.UP*r*(dy+.17),r*1.24,BRONZE)
	for i in 8:
		var d := Vector3(sin(i*PI/4),0,cos(i*PI/4))
		var a := cap+d*r
		_rod(o+d*r,a,.18*r,GREY)
		_rod(a,a+Vector3.UP*r*(2.4+i%2),r*.24,IVORY,true)
		var win := cap+d.rotated(Vector3.UP,PI/8)*r*.94
		_rod(win-Vector3.UP*r*3.53,win-Vector3.UP*r*.7,r*.085,FIRE,true)

func _flank(s: int) -> void:
	_piece(3,Vector3(s*16.48,-2.96,-50),Vector3(.93,6.58,120),GREY)
	for k in 12:
		var z := 10.-k*11.
		var o := Vector3(19.1*s,0,z)
		_spire(o-Vector3.UP*21,2.18,28.+5.*cos(k*1.6))
		_spire(Vector3(s*rng.randf_range(37,53),-24,z-4),rng.randf_range(3,6),rng.randf_range(32,66))
		for j in 2:
			var prev := o+Vector3.UP*4+Vector3(s*j,0,0)
			for i in 12:
				var u := (i+1.)/12.
				var pt := o+Vector3(s*(j+4*sin(u*PI)-14*u*u),4+u*(18+4*j+sin(k)*3),-3*sin(u*PI))
				_rod(prev,pt,.89-.73*u,IVORY)
				if i%3==0:
					_piece(2,prev,Vector3.ONE*(2.-u*1.4),IVORY)
					_rod(prev,prev+Vector3(s*2.6,4,-1),.59,IVORY,true)
				prev = pt
		if k==11: continue
		for side in [-1,1]:
			var root_pt := Vector3(s*16.68,0,z-5.5+side*5.5)
			_rod(root_pt,root_pt+Vector3.UP*5,.57,BRONZE)
			for tier in 2:
				var last := root_pt+Vector3.UP*(3.7+tier*1.6)
				for j in 8:
					var t := (j+1.)/8.
					var q := root_pt+Vector3(0,3.7+tier*1.6+7*t,-side*5.5*t*t)
					_rod(last,q,.32-tier*.18,GREY if tier==0 else GOLD)
					last=q
		for j in 9:
			var p := Vector3(s*16.4,.3,z-j*1.22)
			_rod(p,p+Vector3.UP*rng.randf_range(.8,2.3),.17,BRONZE,true)
			_piece(2,p,Vector3(.39,.51,.39),GOLD)
		for j in 52:
			var p := Vector3(s*(15.94-5*pow(rng.randf(),3)),0,z-rng.randf()*10.9)
			var size := rng.randf_range(.047,.32)
			_piece(3,p,Vector3(1,.57,1.3)*size,GREY if j%7 else BRONZE,Basis.from_euler(Vector3(rng.randf(),rng.randf()*PI,0)))
		for j in 7:
			var p := Vector3(s*rng.randf_range(14.6,15.7),0,z-rng.randf()*1.1)
			var tip := p+Vector3.UP*rng.randf_range(.15,.73)
			_rod(p,tip,.066,IVORY)
			_piece(2,tip+Vector3.UP*.064,Vector3(.072,.21,.072),HOT)

const CINDERS = """
shader_type spatial;
render_mode unshaded;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
void fragment(){
 vec2 p=UV*8.;
 float n=texture(grain,p*.68+TIME*.005).r+.48*texture(grain,p*4.-TIME*.009).r;
 ALBEDO=vec3(3.,.14,.013)*smoothstep(.58,.93,n)+vec3(4.,1.,.15)*smoothstep(.9,1.21,n);
}
"""
func _atmosphere() -> void:
	_plane("Pyre",Vector3(0,-18,-54),Vector2(245,240),_paint(CINDERS))
	var ash := GPUParticles3D.new()
	ash.name = "Ash"
	ash.amount = 3600
	ash.lifetime = 11
	ash.preprocess = 6
	ash.position = Vector3(0,-3,-51)
	ash.visibility_aabb = AABB(Vector3(-42,-10,-75),Vector3(84,55,150))
	ash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents = Vector3(26,4,65)
	mat.direction = Vector3(.44,1,.2)
	mat.spread = 33
	mat.initial_velocity_min = 1.14
	mat.initial_velocity_max = 2.93
	mat.gravity = Vector3(-.12,.03,0)
	mat.scale_min = .25
	mat.scale_max = 1.32
	ash.process_material = mat
	var flake := QuadMesh.new()
	flake.size = Vector2(.036,.058)
	var ember := StandardMaterial3D.new()
	ember.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	ember.billboard_keep_scale = true
	ember.emission_enabled = true
	ember.emission = Color(1,.19,.046)
	ember.emission_energy_multiplier = 3.2
	flake.material = ember
	ash.draw_pass_1 = flake
	add_child(ash)

# Recessed sanctuary beyond the arena. Backlight comes from the chapter sky rig.
func _reliquary() -> void:
	var o := Vector3(0,2.2,-133)
	_turn("Reliquary",o-Vector3.BACK*2,[[14,-14,BLACK],[14,11,BLACK]],32)
	get_node("Reliquary").scale.z = .125
	for rad in [3.8,4.3,6.5,6.83,7.3]:
		_loop(o,rad,.083 if rad==6.5 else .18,FIRE if rad==6.5 else BRONZE,Basis.IDENTITY,1,48)
	for j in 24:
		var angle := TAU*j/24
		var d := Vector3(sin(angle),cos(angle),0)
		var v := Vector3(d.y,-d.x,0)
		_rod(o+d*2,o+d*6.43,.094,GOLD)
		_rod(o+d*4.4+v*.45,o+d*6.24,.13,FIRE,true)
		_rod(o+d*7.3,o+d*(9.6+j%2),.32,IVORY,true)
		_piece(2,o+d*6.9,Vector3.ONE*.57,GOLD)
	_piece(2,o,Vector3(7.2,7.2,2.7),BRONZE)
	_piece(2,o+Vector3.BACK,Vector3(3.6,5.4,1.6),FIRE)
	_piece(2,o+Vector3.BACK*1.59,Vector3(.82,5.2,.81),BLACK)
	for j in 10:
		_piece(3,Vector3(0,-.21+j*.115,-110.31-j*.59),Vector3(14.-.56*j,.42,.62),GREY)
	for s: int in [-1,1]:
		for j in 10:
			var p := Vector3(s*(5.4+j*1.16),-8,-115.+minf(4,j*.55))
			_rod(p,p+Vector3.UP*(10+j*.66),.64,BLACK)
			_rod(p+Vector3.UP*(10+j*.66),p+Vector3.UP*(13+j*.84),.6,BRONZE,true)
			var front := p+Vector3.BACK*.614
			_rod(front+Vector3.UP*8,front+Vector3.UP*(9.84+j*.66),.064,FIRE,true)
			for h in [8.2,9.88+j*.66]:
				_rod(p+Vector3.UP*h,p+Vector3.UP*(h+.127),.707,GOLD)
		_spire(Vector3(s*11,-14,14),3,29)
	_piece(3,Vector3(0,2,12),Vector3(34,9,3),BLACK)
	for j in range(-15,16):
		var h := 9.+3*cos(j*.38)
		_rod(Vector3(j,0,11),Vector3(j,h,11),.46,BRONZE)
		_rod(Vector3(j,h,11),Vector3(j,h+3,11),.45,IVORY,true)
