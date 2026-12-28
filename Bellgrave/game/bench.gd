extends Node3D
## The Court of the Last Bell. The host owns the sky, bounds and combatants.

const ASH := Color("67616a")
const SLATE := Color("363541")
const IRON := Color("312b31")
const OAK := Color("673f30")
const BRASS := Color("dc9f51")
const BONE := Color("e4ce9d")
const WINE := Color("992439")
const STEEL := Color("93a1ac")
var rng := RandomNumberGenerator.new()
var batches := {}
var turn := Basis.IDENTITY
var fires: Array[OmniLight3D] = []
var age := 0.0

const NOISE := """
float hash21(vec2 p){
 vec3 q=fract(p.xyx*vec3(.1031,.103,.0973));
 q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);
}
float n(vec2 p){
 vec2 i=floor(p), f=fract(p);f=f*f*(3.-2.*f);
 return mix(mix(hash21(i),hash21(i+vec2(1,0)),f.x),mix(hash21(i+vec2(0,1)),hash21(i+1.),f.x),f.y);
}
"""
const DIRT := """
shader_type spatial;
varying vec2 soil;
void vertex(){soil=VERTEX.xz;}
""" + NOISE + """
float line(float d,float w){return 1.-smoothstep(w,w+max(.009,fwidth(d)),abs(d));}
void fragment(){
 vec2 p=soil;
 float r=length(p), a=atan(p.y,p.x+.0001);
 float mud=n(p*.52+.5*n(p*1.9)), grit=n(p*42.), dust=n(p*7.7);
 float scuff=n(p*vec2(3.,14.)+vec2(0.,2.*sin(p.x*.8)));
 float t=.48*mud+.23*dust+.18*grit+.11*scuff;
 float wheel=r+.048*(dust-.5)+.018*(grit-.5);
 float rut=exp(-abs(wheel-6.6)*2.)+exp(-abs(wheel-16.8)*2.8);
 vec3 clay=mix(vec3(.046,.026,.022),vec3(.36,.229,.129),smoothstep(.22,.83,t));
 clay*=1.-rut*.48*(1.-.6*scuff);
 clay+=vec3(.08,.065,.05)*smoothstep(.77,.9,grit)*dust;
 // Broken lime scoring, eight long points and forty-eight measuring cuts.
 float cut=abs(fract(a*7.639437+.5)-.5)*r*.1308997;
 float spike=abs(fract(a*1.2732395+.5)-.5)*r*.785398;
 float mark=line(wheel-18.86,.085)+line(wheel-18.51,.022)+line(wheel-6.,.036)+line(wheel-2.34,.035);
 mark+=line(cut,.043)*smoothstep(17.93,18.43,r)*(1.-smoothstep(18.5,18.6,r));
 mark+=line(spike+.24*abs(wheel-2.32)-.29,.036)*step(.9,r);
 mark+=line(spike+.43*abs(wheel-18.25)-.44,.05)*step(16.,r);
 clay=mix(clay,vec3(.64,.485,.302),clamp(mark,0.,1.)*smoothstep(.25,.71,dust*.5+grit*.5)*.82);
 ALBEDO=clay*(1.-.65*smoothstep(17.7,22.,r));
 ROUGHNESS=.65+.32*mud;
 NORMAL_MAP=vec3(.5+.13*(grit-.5),.5+.07*(scuff-.5),1.);
}
"""
const PATINA := """
shader_type spatial;
varying vec3 pos;
void vertex(){pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
""" + NOISE + """
void fragment(){
 vec2 q=vec2(pos.x+.71*pos.z,pos.y-.27*pos.z);
 float wash=n(q*vec2(4.,.61));
 ALBEDO=COLOR.rgb*(.53+.44*wash+.34*n(q*15.)+.17*n(q*1.5));
 ROUGHNESS=.82;
}
"""
const FLAME := """
shader_type spatial;
render_mode unshaded, cull_disabled;
void vertex(){
 float h=VERTEX.y+.5;
 float phase=MODEL_MATRIX[3].x*11.+MODEL_MATRIX[3].z*5.;
 VERTEX.x+=h*h*(.33*sin(TIME*6.+phase+h*3.)+.22);
 VERTEX.y+=h*(.16*sin(phase+TIME*9.)+.1*cos(TIME*15.+phase));
}
void fragment(){ALBEDO=mix(vec3(6.,2.1,.24),vec3(2.,.125,.012),1.-UV.y);}
"""
const VEIL := """
shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
varying vec3 pos;
void vertex(){pos=VERTEX;}
""" + NOISE + """
void fragment(){
 vec2 p=vec2(pos.x+.67*pos.z,pos.y);
 float mist=n(p*vec2(.08,.27)+vec2(TIME*.045,0.));
 ALBEDO=vec3(.22,.24,.31);
 ALPHA=(.31+.43*mist)*(1.-smoothstep(-3.,6.+9.*mist,pos.y));
}
"""

func _shader(code: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = code
	return m

func setup(g) -> void:
	if has_node("Dirt"):
		return
	rng.seed = 783079
	var floor_mesh := CylinderMesh.new()
	floor_mesh.top_radius = 33
	floor_mesh.bottom_radius = 33
	floor_mesh.height = .8
	floor_mesh.radial_segments = 96
	var ground := MeshInstance3D.new()
	ground.name = "Dirt"
	ground.mesh = floor_mesh
	ground.position.y = -.4
	ground.material_override = _shader(DIRT)
	add_child(ground)
	for i in 48:
		turn = Basis(Vector3.UP, TAU*i/48.)
		_rail(i)
	for i in 16:
		turn = Basis(Vector3.UP, TAU*i/16.)
		_arcade(i)
		if i%4 == 0:
			_armory()
		elif i%2 == 1:
			_gallery()
		else:
			_bell()
	_flush()
	for i in 53:
		turn = Basis(Vector3.UP, TAU*i/53.)
		var z := -rng.randf_range(51,92)
		var h := rng.randf_range(6,28)
		var w := rng.randf_range(3,9)
		_box(Vector3(0,h*.5-6,z),Vector3(w,h+12,w),SLATE)
		_box(Vector3(0,h,z),Vector3(w*1.09,.54,w*1.09),IRON)
		_box(Vector3(0,h-3.36,z),Vector3(w*1.04,.24,w*1.04),ASH)
		_spindle(Vector3(0,h+w,z),w*1.24,w*2.5,IRON,"point")
		for side in [-1.,1.]:
			var crown := Vector3(side*w*.47,h,z+w*.47)
			_spindle(crown-Vector3.UP*h*.46,w*.21,h+1.,SLATE)
			_spindle(crown+Vector3.UP*(h*.04+2.),w*.29,3.6,IRON,"point")
		for j in 3:
			_box(Vector3((j-1)*w*.2,h-2,z+w*.5),Vector3(.32,2.4,.15),BRASS if rng.randf()<.22 else IRON)
	_flush(true)
	var haze := CylinderMesh.new()
	haze.top_radius = 38
	haze.bottom_radius = 38
	haze.height = 34
	haze.cap_top = false
	haze.cap_bottom = false
	var bank := MeshInstance3D.new()
	bank.name = "MistBeyondTheCloister"
	bank.mesh = haze
	bank.material_override = _shader(VEIL)
	bank.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bank)

# Build in a tangent frame. +Z faces the fighters; batch by profile, not prop.
func _part(kind: String, p: Vector3, size: Vector3, tint: Color, rot := Basis.IDENTITY) -> void:
	if not batches.has(kind):
		batches[kind] = []
	batches[kind].append([Transform3D(turn*rot*Basis.from_scale(size),turn*p),tint])

func _box(p: Vector3, size: Vector3, tint: Color, tilt := 0.) -> void:
	_part("block",p,size,tint,Basis(Vector3.BACK,tilt))

func _spindle(p: Vector3, width: float, height: float, tint: Color, kind := "shaft") -> void:
	_part(kind,p,Vector3(width,height,width),tint)

func _bar(a: Vector3,b: Vector3,w: float,d: float,c: Color) -> void:
	_box((a+b)*.5,Vector3(w,a.distance_to(b)+.012,d),c,atan2(a.x-b.x,b.y-a.y))

func _flush(distant := false) -> void:
	var patina := _shader(PATINA)
	for kind in batches:
		var mesh: PrimitiveMesh
		if kind == "block":
			mesh = BoxMesh.new()
		else:
			var tube := CylinderMesh.new()
			tube.radial_segments = 10
			tube.height = 1
			tube.bottom_radius = .23 if kind == "cup" else .5
			tube.top_radius = {"point":0.,"fire":0.,"robe":.29}.get(kind,.5)
			tube.rings = 4 if kind == "fire" else 0
			mesh = tube
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = mesh
		mm.instance_count = batches[kind].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i,batches[kind][i][0])
			mm.set_instance_color(i,batches[kind][i][1].srgb_to_linear())
		var group := MultiMeshInstance3D.new()
		group.name = kind
		group.multimesh = mm
		group.material_override = patina
		if distant:
			group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if kind == "fire":
			group.material_override = _shader(FLAME)
			group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(group)
	batches.clear()

func _rail(i: int) -> void:
	for j in 4:
		_box(Vector3((j-1.5)*.665,.05,-20.27),Vector3(.644,rng.randf_range(.2,.28),1.38),ASH.darkened(rng.randf()*.32))
	for y in [.42,.84]:
		_box(Vector3(0,y,-20.62),Vector3(2.72,.16,.13),OAK)
	_box(Vector3(-1.35,.58,-20.6),Vector3(.24,1.16,.3),OAK)
	for y in [.22,.84,1.12]:
		_box(Vector3(-1.35,y,-20.6),Vector3(.28,.095,.34),IRON)
		_box(Vector3(-1.35,y,-20.41),Vector3(.058,.058,.04),BRASS,PI/4.)
	if i%6 != 3:
		return
	var foot := Vector3(0,0,-21.55)
	_spindle(foot+Vector3.UP*.38,1.12,.76,SLATE,"robe")
	_spindle(foot+Vector3.UP*.85,.74,.22,BRASS)
	_spindle(foot+Vector3.UP*1.2,1.46,.59,IRON,"cup")
	_spindle(foot+Vector3.UP*1.48,1.49,.1,BRASS)
	for j in 12:
		var v := Vector3(cos(j*TAU/12.),0,sin(j*TAU/12.))
		_spindle(foot+v*.67+Vector3.UP*1.65,.13,.54,IRON,"point")
		_spindle(foot+v*rng.randf_range(.12,.5)+Vector3.UP*1.85,.48,rng.randf_range(.91,1.64),BONE,"fire")
	var light := OmniLight3D.new()
	light.position = turn*(foot+Vector3.UP*2.05)
	light.light_color = Color("ff7728")
	light.omni_range = 9
	light.light_volumetric_fog_energy = .36
	add_child(light)
	fires.append(light)

func _process(delta: float) -> void:
	age += delta
	for i in fires.size():
		fires[i].light_energy = 6.4+.55*sin(10.*age+i*2.)+.36*sin(17.*age+i)

func _arcade(i: int) -> void:
	var z := -30.
	var h := 13. if i%4 == 0 else 9.6
	var x := -5.97
	_box(Vector3(0,.78,z),Vector3(12,1.56,2.4),SLATE)
	for k in 12:
		_box(Vector3(x,(k+.5)*h/12.,z),Vector3(1.64,h/12.-.024,2.3),ASH.darkened(rng.randf()*.33))
	for y in [.4,4.9,h]:
		_box(Vector3(x,y,z),Vector3(2.08,.44,2.66),SLATE)
		_box(Vector3(x,y+.24,z),Vector3(2.16,.09,2.75),ASH)
	_spindle(Vector3(x,h+2,z),2.62,4.,SLATE,"point")
	for side in [-1.,1.]:
		for layer in 2:
			var prev := Vector3(side*(5.83-layer*.58),5,z+layer*.56)
			for k in range(1,10):
				var t := k/9.
				var end := Vector3(side*(5.83-layer*.58)*(1.-t*t),5.+t*(7.3-layer*.87),prev.z)
				_bar(prev,end,.97 if layer==0 else .23,1.12 if layer==0 else .39,SLATE if layer==0 else ASH)
				prev=end
	_box(Vector3(0,12.32,z),Vector3(.79,.79,1.42),BRASS,PI/4.)
	# Pleated swallow-point standards with an embroidered sword and aureole.
	var cloth := WINE if i%4 < 2 else Color("214960")
	_box(Vector3(x,8.8,z+1.64),Vector3(3.5,.12,.16),BRASS)
	for j in range(-10,11):
		var length := 5.9-.105*absf(j)+rng.randf_range(-.11,.11)
		var tone := BRASS if abs(j)==9 else cloth.darkened(.15+.14*sin(j*1.61))
		_box(Vector3(x+j*.135,8.78-length*.5,z+1.68+.068*sin(j*1.61)),Vector3(.139,length,.092),tone)
	for j in 16:
		var a := TAU*j/16.
		_box(Vector3(x+.76*cos(a),6.55+.76*sin(a),z+1.86),Vector3(.055,.31,.045),BRASS,a)
	_box(Vector3(x,6.09,z+1.91),Vector3(.13,3.54,.05),BONE)
	_box(Vector3(x,6.56,z+1.94),Vector3(1.12,.11,.05),BONE)
	_box(Vector3(x,7.82,z+1.96),Vector3(.3,.3,.05),BRASS,PI/4.)

func _armory() -> void:
	for side in [-1.,1.]:
		var x: float = 3.12*side
		for y in [.38,1.76]:
			_box(Vector3(x,y,-25.9),Vector3(4.65,.22,.34),OAK)
		for k in [-2,2]:
			_box(Vector3(x+k,1.07,-26),Vector3(.23,2.14,.5),OAK)
		for k in range(-4,5):
			var p := Vector3(x+.46*k,0,-25.67)
			var h := rng.randf_range(2.42,3.5)
			_spindle(p+Vector3.UP*h*.5,.084,h,OAK)
			_spindle(p+Vector3.UP*h,.17,.19,BRASS)
			_spindle(p+Vector3.UP*(h+.37),.25,.62,STEEL,"point")
		for k in range(-1,2):
			var p := Vector3(x+k*1.43,.96,-25.47)
			for j in 4:
				var w: float = [1.31,1.19,.47,.31][j]
				_part("shaft",p+Vector3.BACK*j*.07,Vector3(w,.11,w),[BRASS,WINE if k==0 else SLATE,IRON,STEEL][j],Basis(Vector3.RIGHT,PI/2))

func _gallery() -> void:
	for row in 3:
		var y := .45+row*.7
		var z := -25.-row*1.29
		_box(Vector3(0,y*.5,z),Vector3(10,y,1.3),OAK)
		for j in range(-5,6):
			if rng.randf()<.27:
				continue
			var p := Vector3(j*.84+rng.randf_range(-.08,.08),y,z)
			var c: Color = [SLATE,Color("493347"),Color("594736"),Color("354d57"),WINE][rng.randi_range(0,4)]
			var h := rng.randf_range(1.21,1.54)
			_spindle(p+Vector3.UP*h*.5,.74,h,c,"robe")
			p.y+=h
			_spindle(p,.78,.38,c.lightened(.09),"robe")
			_spindle(p+Vector3.UP*.32,.46,.46,c,"robe")
			_spindle(p+Vector3.UP*.61,.28,.18,c,"point")
			_box(p+Vector3(0,.31,.18),Vector3(.24,.26,.1),Color("211a21"))
			_box(p+Vector3(0,.26,.23),Vector3(.14,.085,.034),Color("bc8361"))
			_box(p+Vector3(0,-.1,.36),Vector3(.095,.095,.06),BRASS,PI/4.)
			for side in [-1.,1.]:
				var hand := p+Vector3(side*.39,rng.randf_range(-.42,.48),.34)
				_bar(p+Vector3(side*.32,.03,.13),hand,.16,.22,c)
				_spindle(hand,.14,.17,Color("bd8c70"))

func _bell() -> void:
	_box(Vector3(0,9.4,-30),Vector3(7.64,.54,.78),OAK)
	_spindle(Vector3(0,8.6,-30),.32,1.36,IRON)
	_spindle(Vector3(0,6.91,-30),3.2,2.33,Color("947052"),"robe")
	for y in [5.62,5.91,7.72]:
		_spindle(Vector3(0,y,-30),3.54 if y<6 else 2.23,.15,BRASS)
	_spindle(Vector3(0,5.28,-30),.44,.83,IRON)
	_spindle(Vector3(0,4.83,-30),.77,.54,BRASS,"cup")
