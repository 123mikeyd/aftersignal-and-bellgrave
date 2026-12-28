extends Node3D
## Ground pivot, +Z front. The world owns proximity and interaction.
var kind = 6

const INK := Color("171323")
const IRON := Color("453952")
const BRASS := Color("ba7742")
const BONE := Color("cebda0")
const SILVER := Color("abbed9")
const HUES := [Color("ffbe51"), Color("99d6ff"), Color("76f5ff"), Color("3bffaf"), Color("ff5135")]
static var _models := {}
static var _metal: ShaderMaterial
static var _mist: Shader
var _pen: SurfaceTool
var _hue: Color
var _motion := 0.0

func _ready() -> void:
	if kind not in range(6, 11): return
	_hue = HUES[kind - 6]
	var body := MeshInstance3D.new()
	add_child(body)
	if not _models.has(kind):
		_pen = SurfaceTool.new()
		_pen.begin(Mesh.PRIMITIVE_TRIANGLES)
		match kind:
			6: _palace()
			7: _return_gate()
			8: _pell()
			9: _catacomb()
			10: _reliquary()
		_pen.index()
		_pen.set_material(_finish())
		_models[kind] = _pen.commit()
		_pen = null
	body.mesh = _models[kind]
	body.extra_cull_margin = 0.2
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	match kind:
		6: _veil(1.03, 1.67, 1.0)
		7: _veil(1.12, 1.51, 0.0)
		9: _veil(0.91, 1.03, 2.0)
	_sparks()
	var light := OmniLight3D.new()
	light.position = Vector3(0, 1.15, 0.48)
	light.light_color = _hue
	light.light_energy = 0.85
	light.omni_range = 2.7
	light.distance_fade_enabled = true
	light.distance_fade_begin = 16
	light.distance_fade_length = 6
	add_child(light)

# One indexed surface per kind. UV stores radiance and animation group.
func _finish() -> ShaderMaterial:
	if _metal: return _metal
	_metal = ShaderMaterial.new()
	_metal.shader = Shader.new()
	_metal.shader.code = """shader_type spatial;
render_mode cull_disabled, diffuse_toon, specular_toon;
void vertex(){
 if(UV.y > 2.5){float h=max(VERTEX.y-.36,0.0); VERTEX.x+=.09*h*sin(TIME*5.+VERTEX.y*7.+VERTEX.x*4.); VERTEX.y+=.12*h*sin(TIME*7.+VERTEX.x*13.);}
 else if(UV.y > 1.5){VERTEX.y+=.085*sin(TIME*1.9); VERTEX.xz=mat2(vec2(cos(.32*sin(TIME)),sin(.32*sin(TIME))),vec2(-sin(.32*sin(TIME)),cos(.32*sin(TIME))))*VERTEX.xz;}
 else if(UV.y > .5){VERTEX.y+=.038*sin(TIME*1.6);}
}
void fragment(){
 vec3 c=COLOR.rgb;
 if(!OUTPUT_IS_SRGB){c=pow(c,vec3(2.2));}
 ALBEDO=c*.77; ROUGHNESS=.47; METALLIC=.23;
 float rim=pow(1.-abs(dot(NORMAL,VIEW)),3.);
 EMISSION=c*(.16+.24*rim+UV.x*(1.55+.25*sin(TIME*2.+VERTEX.y*3.)));
 if(UV.y>.5 && UV.y<1.5){EMISSION+=vec3(.05,.65,.83)*(rim+.09+.05*sin(VERTEX.y*82.+TIME*4.));}
}"""
	return _metal

func _veil(w: float, h: float, mode: float) -> void:
	if not _mist:
		_mist = Shader.new()
		_mist.code = """shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform vec4 tint : source_color;
uniform float shape;
void fragment(){
 vec2 p=UV*2.-1.;
 float d=length(p);
 if(shape>.5){d=length(vec2(abs(p.x)+.34,min(p.y+.36,0.0)))/1.35;}
 float a=atan(p.y,p.x+.00001);
 float waves=sin(23.*d+3.*a-TIME*2.+sin(7.*a+TIME));
 float fire=sin(p.x*19.+TIME+sin(p.y*9.-TIME*3.))*.055;
 if(shape>1.5){d+=fire;}
 float edge=exp(-13.*abs(1.-d));
 float beam=.06/(.06+abs(p.x+.02*sin(p.y*5.+TIME)));
 ALBEDO=vec3(.012,.008,.035)+tint.rgb*(.045+.06*waves+.21*beam+1.7*edge+.12*pow(d,4.));
 ALPHA=(1.-smoothstep(1.,1.06,d))*(.79+.17*edge);
}"""
	var mat := ShaderMaterial.new()
	mat.shader = _mist
	mat.set_shader_parameter("tint", _hue)
	mat.set_shader_parameter("shape", mode)
	var pane := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(w, h) * 2.0
	pane.mesh = quad
	pane.material_override = mat
	pane.position = Vector3(0, h, -0.06)
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pane)

func _sparks() -> void:
	var cloud := GPUParticles3D.new()
	var flow := ParticleProcessMaterial.new()
	flow.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	flow.emission_box_extents = Vector3(1.0 if kind != 8 else 0.55, 0.22, 0.36)
	flow.direction = Vector3.UP
	flow.spread = 16
	flow.gravity = Vector3(0, 0.12, 0)
	flow.initial_velocity_min = 0.27
	flow.initial_velocity_max = 0.85
	flow.scale_min = 0.35
	flow.scale_max = 1.0
	var fade := GradientTexture1D.new()
	fade.gradient = Gradient.new()
	fade.gradient.offsets = PackedFloat32Array([0, 0.18, 0.68, 1])
	fade.gradient.colors = PackedColorArray([Color.TRANSPARENT, Color.WHITE, _hue, Color.TRANSPARENT])
	flow.color_ramp = fade
	cloud.process_material = flow
	var spark := SphereMesh.new()
	spark.radius = 0.018
	spark.height = 0.09 if kind == 9 else 0.055
	spark.radial_segments = 4
	spark.rings = 1
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = _hue * 2.0
	spark.material = mat
	cloud.draw_pass_1 = spark
	cloud.position.y = 0.31
	cloud.local_coords = true
	cloud.amount = 44
	cloud.lifetime = 3.0
	cloud.preprocess = 2.5
	cloud.visibility_aabb = AABB(Vector3(-2,-1,-2),Vector3(4,5,4))
	cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cloud)

# Tapered, elliptic sections. For strokes in the XY plane the second axis is depth.
func _rod(a: Vector3, b: Vector3, r: float, end: float, c: Color, glow := 0.0, depth := 1.0, sides := 6) -> void:
	var axis := (b-a).normalized()
	var u := axis.cross(Vector3.BACK if absf(axis.z)<0.95 else Vector3.UP).normalized()
	var v := axis.cross(u)*depth
	_pen.set_color(c)
	_pen.set_uv(Vector2(glow, _motion))
	var prev := u
	for i in range(1,sides+1):
		var t := TAU*i/sides
		var next := u*cos(t)+v*sin(t)
		var x := a+prev*r
		var y := a+next*r
		var z := b+prev*end
		var w := b+next*end
		_pen.set_normal((next-prev).cross(b-a+(next+prev)*0.5*(end-r)).normalized())
		if r>0: _tri(x,z,y)
		if end>0: _tri(z,w,y)
		if r>0:
			_pen.set_normal(-axis)
			_tri(a,x,y)
		if end>0:
			_pen.set_normal(axis)
			_tri(b,w,z)
		prev = next

func _tri(a: Vector3,b: Vector3,c: Vector3) -> void:
	# Clip the underside of ring mouldings and teeth to the floor.
	a.y = maxf(0, a.y)
	b.y = maxf(0, b.y)
	c.y = maxf(0, c.y)
	_pen.add_vertex(a)
	_pen.add_vertex(b)
	_pen.add_vertex(c)

func _gem(p: Vector3, r: float, h: float, c: Color, glow := 0.0, depth := 0.8) -> void:
	_rod(p-Vector3.UP*h,p,0,r,c,glow,depth)
	_rod(p,p+Vector3.UP*h,r,0,c,glow,depth)

func _oval(center: Vector3, x: float, y: float, r: float, c: Color, glow := 0.0, n := 32) -> void:
	var a := center+Vector3.RIGHT*x
	for i in range(1,n+1):
		var t := TAU*i/n
		var b := center+Vector3(x*cos(t),y*sin(t),0)
		_rod(a,b,r,r,c,glow,1,4)
		a=b

func _palace() -> void:
	for s in [-1.0,1.0]:
		var foot := Vector3(s*1.17,0,0)
		_rod(foot,foot+Vector3.UP*2.3,.21,.17,BRASS,.15,1,8)
		for j in 5:
			var p := foot+Vector3(0.081*(j-2),0.18,.19-.018*abs(j-2))
			_rod(p,p+Vector3.UP*1.98,.026,.021,_hue,.8 if j%2==0 else .1)
		for y in [0,.16,.31,1.91,2.04,2.21]:
			var p: Vector3 = foot+Vector3.UP*y
			_rod(p,p+Vector3.UP*.11,.32,.26,BRASS if y==0 or y==2.04 else _hue,.32,1,8)
		for j in 3:
			var p := foot+Vector3(s*(.08+.17*j),2.2,0)
			_rod(p,p+Vector3.UP*(1.31-.35*j),.135,0,BRASS,.24)
			_gem(p+Vector3(0,.51-.12*j,.11),.052,.27,_hue,1)
		for j in 3:
			var a := Vector3.ZERO
			for i in 13:
				var t := i/12.0
				var p := Vector3(s*(1.01+j*.115)*(1-t*t),2.13+t*(1.14+j*.14),.12)
				var r := .09 if j==1 else .028
				if i: _rod(a,p,r,r,BRASS if j==1 else _hue,.18 if j==1 else .95)
				if j==2 and i%2==1: _gem(p+Vector3.UP*.12,.056,.16,_hue,.52)
				a=p
	_oval(Vector3(0,3.76,-.14),.61,.61,.018,_hue,.9)
	_rod(Vector3(-.42,3.52,.26),Vector3(.42,3.52,.26),.09,.09,_hue,.6)
	for j in range(-2,3):
		var a := Vector3(.156*j,3.55,.26)
		var b := Vector3(.27*j,4.23-.16*(abs(j)%2)-.08*abs(j),.26)
		_rod(a,b,.135,0,_hue,.38)
		_gem(b,.054,.098,Color("fff8c2"),1)
	_gem(Vector3(0,3.6,.39),.105,.17,Color("cf3630"),.42)

func _return_gate() -> void:
	var p := Vector3(0,1.53,0)
	_oval(p,1.21,1.52,.125,IRON)
	_oval(p,1.11,1.42,.032,_hue,1)
	_oval(p,1.32,1.52,.023,SILVER,.5)
	for i in 36:
		var t := TAU*i/36
		var a := Vector3(cos(t),sin(t),0)
		var b := p+a*Vector3(1.21,1.51,0)+Vector3.BACK*.13
		_rod(b-a*.06,b+a*(.29 if i%3==0 else .08),.047,0,SILVER,.54,1,4)
	for s in [-1.0,1.0]:
		for j in 6:
			var a := Vector3(s*(.67+.098*j),.01+.17*j,.19)
			_rod(a,a+Vector3(s*.49,.6+.08*j,-.14),.114,0,SILVER,.18,1,4)
		_gem(Vector3(s*.77,.31,.29),.13,.29,_hue,.9)
	_gem(Vector3(0,3.07,.15),.19,.48,SILVER,.36)
	_gem(Vector3(0,3.07,.32),.086,.23,_hue,1)
	# Inward curling waymark.
	_rod(Vector3(.37,1.54,.08),Vector3(-.28,1.54,.08),.016,.05,_hue,.92)
	for s in [-1.0,1.0]: _rod(Vector3(-.3,1.54,.08),Vector3(.01,1.54+s*.32,.08),.06,0,SILVER,.96)

func _pell() -> void:
	for s in [-1.0,1.0]:
		var stake := Vector3(s*1.09,0,-.15)
		_rod(stake,stake+Vector3.UP*1.84,.135,.072,IRON)
		_gem(stake+Vector3.UP*1.84,.12,.28,BRASS)
		for i in 10:
			var t := i/9.0
			var p := Vector3(s*(.61+.48*t),1.27+.45*t-.34*sin(t*PI),.17-.32*t)
			_oval(p,.051 if i%2 else .027,.066,.015,SILVER,.23,8)
	_motion=1
	var robe := Color("215374")
	_rod(Vector3(0,.43,0),Vector3(0,1.01,0),.34,.17,robe,.23,.7,10)
	_rod(Vector3(0,.96,0),Vector3(0,1.42,0),.16,.32,robe,.25,.65)
	for i in 11:
		var t := TAU*i/11
		var p := Vector3(cos(t),0,sin(t))
		_rod(p*.24+Vector3.UP*.76,p*.38+Vector3.UP*(.1+.19*sin(t*4)*.5),.101,0,robe if i%2 else _hue,.32)
	_oval(Vector3(0,1.74,-.22),.38,.38,.012,_hue,.83)
	_rod(Vector3(0,1.44,0),Vector3(0,1.78,0),.264,.22,robe,.2)
	_rod(Vector3(0,1.78,0),Vector3(-.08,1.99,-.08),.22,.046,robe,.24)
	_gem(Vector3(0,1.69,.183),.17,.215,INK)
	for s in [-1.0,1.0]:
		_rod(Vector3(s*.025,1.69,.315),Vector3(s*.106,1.713,.26),.014,.006,_hue,1)
		_rod(Vector3(s*.19,1.49,.185),Vector3(0,1.89,.19),.022,.012,_hue,.65)
		var elbow := Vector3(s*.448,1.083,.08)
		var wrist := Vector3(s*.61,1.27,.17)
		_rod(Vector3(s*.19,1.39,0),elbow,.146,.085,robe,.26)
		_rod(elbow,wrist,.087,.056,SILVER,.32)
		_rod(wrist-Vector3.UP*.062,wrist+Vector3.UP*.056,.097,.097,BRASS,.14)
		_gem(wrist+Vector3.UP*.115,.065,.11,_hue,.38)
		for j in 4:
			var finger := wrist+Vector3((j-1.5)*.026,.15,.02)
			_rod(finger,finger+Vector3(-s*.034,.084,.025),.015,.006,_hue,.43)
		_rod(Vector3(s*.21,1.42,.15),Vector3(0,1.19,.21),.025,.02,SILVER,.25)
	_gem(Vector3(0,1.17,.22),.064,.134,_hue,.95)

func _catacomb() -> void:
	var ash := Color("827572")
	_rod(Vector3(0,1.94,0),Vector3(0,2.73,0),1.02,1.39,ash,0,.52,12)
	_rod(Vector3(0,2.73,0),Vector3(0,3.38,0),1.39,.83,BONE,0,.52,12)
	_rod(Vector3(0,3.38,0),Vector3(0,3.55,0),.83,.32,BONE,0,.52,12)
	for s in [-1.0,1.0]:
		_rod(Vector3(s*1.16,0,0),Vector3(s*1.03,2.12,0),.32,.26,ash,0,1.45)
		_gem(Vector3(s*1.02,2.12,.22),.39,.52,BONE)
		_gem(Vector3(s*.58,2.56,.615),.46,.395,INK,0,.52)
		_gem(Vector3(s*.58,2.53,.83),.058,.17,_hue,1)
		_rod(Vector3(s*.1,2.71,.75),Vector3(s*1.21,3.04,.36),.135,.07,BONE)
		_rod(Vector3(s*.035,2.44,.67),Vector3(s*.108,2.17,.64),.018,.1,INK)
		for j in 4:
			var p := Vector3(s*(.114+.223*j),2.04-.044*j,.34)
			_rod(p,p-Vector3.UP*(.29 if j!=2 else .57),.138,.014 if j==2 else .081,BONE)
			var q := Vector3(s*(.11+.22*j),0,.34)
			_rod(q,q+Vector3.UP*(.13+.09*j),.11,.026,BONE)
		for j in 3:
			var p := Vector3(s*(1.07+.16*j),.36,.54)
			_rod(p-Vector3.UP*.36,p,.153,.13,INK)
			_motion=3
			_rod(p,p+Vector3(-s*.13,.56+.38*(j%2),0),.117,0,_hue,.72)
			_rod(p+Vector3.BACK*.09,p+Vector3(0,.44,.1),.065,0,Color("d8fff1"),1)
			_motion=0
	_gem(Vector3(0,3.16,.6),.094,.25,_hue,.72)

func _reliquary() -> void:
	for i in 3:
		var p := Vector3.UP*(.13*i)
		_rod(p,p+Vector3.UP*.13,1.02-.115*i,.98-.115*i,BRASS if i==1 else IRON,.03,.74,8)
	_rod(Vector3.UP*.39,Vector3.UP*.89,.68,.37,INK,0,.73,8)
	_rod(Vector3.UP*.88,Vector3.UP*1.16,.41,.92,IRON,0,.55,8)
	_rod(Vector3.UP*1.16,Vector3.UP*1.3,.92,.92,SILVER,.05,.55,8)
	_rod(Vector3(-.71,1.15,0),Vector3(-1.34,1.28,0),.19,0,SILVER)
	for s in [-1.0,1.0]:
		_rod(Vector3(s*.69,1.28,.36),Vector3(-s*.51,.4,.45),.067,.067,BRASS)
		for i in 6:
			_gem(Vector3(s*(.15+.107*i),1.21,.455-.03*i),.029,.059,_hue,.83)
	_oval(Vector3(0,.79,.53),.228,.228,.039,BRASS,.25,12)
	_gem(Vector3(0,.79,.54),.18,.234,Color("9b1429"),.3)
	_gem(Vector3(0,.79,.695),.048,.131,_hue,1)
	_motion=2
	var base := Vector3(0,1.55,0)
	_rod(base,base+Vector3.UP*1.42,.059,.046,BRASS,.18)
	for i in 7:
		var p := base+Vector3.UP*(.075*i+.12)
		_rod(p,p+Vector3.UP*.054,.072,.072,INK)
	_gem(base,.094,.12,_hue,.63)
	_gem(Vector3(0,2.84,0),.117,.36,BRASS,.17)
	for s in [-1.0,1.0]:
		_rod(Vector3(0,2.64,0),Vector3(s*.55,2.64,0),.091,.248,IRON,0,.48)
		for y in [-1.0,1.0]:
			var tip := Vector3(s*.38,2.64+y*.49,0)
			_rod(Vector3(s*.53,2.64,0),tip,.22,0,SILVER,.14,.34,4)
			_rod(Vector3(s*.74,2.64,0),tip,.032,0,_hue,.95)
			_rod(Vector3(0,2.64,.098),Vector3(s*.49,2.64+y*.157,.1),.027,.01,BRASS,.42)
	_gem(Vector3(0,2.64,.137),.114,.186,_hue,.95)
