extends Node3D
## Ground pivot, front +Z. Set kind before adding to the tree.
@export_range(0, 6) var kind: int = 0

const IRON = "414451"
const GILT = "efb854"
const BRASS = "ab6736"
const STONE = "706966"
const DARK = "281e20"
const CLOTH = "765044"
const SKIN = "bc8161"
const FIRE = "ff5314"
const LIT = "light"
const TINT = [FIRE,"ffcc57","ff994d","62ffba","ff3826","62e9ff","ff4169"]
const FACE = Vector3(PI/2,0,0)
static var grain: ImageTexture
static var shapes: Dictionary = {}
var batches: Dictionary = {}
var mats: Dictionary = {}
var holder: Node3D
var floating: Node3D
var lamp: OmniLight3D
var flames: Array[Node3D] = []
var sparks: MultiMesh
var elapsed := 0.0

func _ready() -> void:
	if grain == null:
		var noise := FastNoiseLite.new()
		noise.frequency = 0.083
		noise.fractal_octaves = 5
		var img := noise.get_seamless_image(128,128)
		img.generate_mipmaps()
		grain = ImageTexture.create_from_image(img)
	holder = self
	match kind:
		0: _pyre()
		1: _key()
		2: _captive()
		3: _lever()
		4: _gate()
		5: _abbey()
		6: _debts()
		_: set_process(false); return
	_flush()
	lamp = OmniLight3D.new()
	lamp.light_color = Color(TINT[kind])
	lamp.position = Vector3(0,[0.85,1.7,1.35,1.5,4.65,1.6,1.75][kind],0.52 if kind == 4 else 0.3)
	lamp.omni_range = [5.5,3.1,2.2,3.2,5.0,4.2,3.6][kind]
	add_child(lamp)
	if kind in [0,1,5,6]:
		sparks = _batch("orb",LIT,32,self)
	_process(0.0)

func _material(c: String) -> StandardMaterial3D:
	if mats.has(c): return mats[c]
	var m := StandardMaterial3D.new()
	var color := Color(TINT[kind] if c == LIT else c)
	m.albedo_color = color
	if c in [LIT,FIRE,"ffdb68"]:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = 2.4
	else:
		m.albedo_texture = grain
		m.albedo_color = color.lightened(0.07)*1.24
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(3,1,3)
		if c in [GILT,BRASS,IRON]:
			m.metallic = 0.57
			m.roughness = 0.39
			m.emission_enabled = true
			m.emission = color*0.13
	mats[c] = m
	return m

func _shape(id: String) -> PrimitiveMesh:
	if shapes.has(id): return shapes[id]
	var mesh: PrimitiveMesh
	match id:
		"box": mesh = BoxMesh.new()
		"orb":
			var ball := SphereMesh.new()
			ball.radial_segments = 12
			ball.rings = 7
			mesh = ball
		"ring":
			var hoop := TorusMesh.new()
			hoop.inner_radius = 0.37
			hoop.outer_radius = 0.5
			hoop.rings = 24
			hoop.ring_segments = 6
			mesh = hoop
		_:
			var cyl := CylinderMesh.new()
			cyl.height = 1
			cyl.radial_segments = 12
			cyl.rings = 1
			cyl.top_radius = 0.5 if id == "rod" else (0.32 if id == "skirt" else 0.0)
			mesh = cyl
	shapes[id] = mesh
	return mesh

func _batch(id: String,c: String,count: int,parent: Node3D) -> MultiMesh:
	var mi := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _shape(id)
	mm.instance_count = count
	mi.multimesh = mm
	mi.material_override = _material(c)
	if mi.material_override.emission_enabled and c not in [GILT,IRON,BRASS]:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mm

func _flush() -> void:
	for key in batches:
		var parts: Array = batches[key]
		var mm := _batch(key[0],key[1],parts.size(),holder)
		for i in parts.size(): mm.set_instance_transform(i,parts[i])
	batches.clear()

func _piece(id: String,c: String,p: Vector3,s: Vector3,r := Vector3.ZERO) -> void:
	var key := [id,c]
	if not batches.has(key): batches[key] = []
	batches[key].append(Transform3D(Basis.from_euler(r)*Basis.from_scale(s),p))

func _bar(a: Vector3,b: Vector3,d: float,c: String,id := "rod") -> void:
	var v := b-a
	_piece(id,c,(a+b)*0.5,Vector3(d,v.length(),d),Basis(Quaternion(Vector3.UP,v.normalized())).get_euler())

func _ring(p: Vector3,d: float,c: String,r := FACE) -> void:
	_piece("ring",c,p,Vector3.ONE*d,r)

func _disc(y: float,d: float,h: float,c: String,id := "rod") -> void:
	_piece(id,c,Vector3.UP*y,Vector3(d,h,d))

func _base() -> void:
	_disc(0.07,1.62,0.14,STONE)
	_disc(0.17,1.43,0.07,BRASS)
	_disc(0.27,1.28,0.16,IRON,"skirt")
	_disc(0.37,0.96,0.05,GILT)
	_disc(0.4,0.81,0.025,LIT)
	for i in 12:
		var a := i*TAU/12
		_piece("box",GILT,Vector3(sin(a)*0.56,0.26,cos(a)*0.56),Vector3(0.065,0.2,0.09),Vector3(-0.8,a,0))

func _float_start() -> void:
	_base()
	_flush()
	floating = Node3D.new()
	add_child(floating)
	holder = floating

func _pyre() -> void:
	_disc(0.055,1.94,0.11,DARK)
	_disc(0.13,1.59,0.055,FIRE)
	for i in 15:
		var a := TAU*i/15
		var v := Vector3(sin(a),0,cos(a))
		_piece("box",STONE if i%3 else IRON,v*0.987+Vector3.UP*(0.19+0.0375*sin(i*8)),Vector3(0.395,0.31+0.075*sin(i*8),0.36),Vector3(0.1,a,0.08*sin(i)))
		_bar(v*0.8+Vector3.UP*0.19,-v*0.18+Vector3.UP*(0.52+0.16*sin(i)),0.15,DARK)
		for j in 3:
			_piece("orb",FIRE,v*(0.32+j*0.155)+Vector3.UP*(0.25+0.13*sin(i+j)),Vector3(0.12,0.06,0.12))
		var tongue := Node3D.new()
		tongue.position = v*(0.17 if i%2 else 0.48)+Vector3.UP*0.27
		add_child(tongue)
		flames.append(tongue)
		var outer := MeshInstance3D.new()
		outer.mesh = _shape("point")
		outer.material_override = _material(FIRE if i%2 else "ffdb68")
		outer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		outer.scale = Vector3(0.43,1,0.43)
		outer.position.y = 0.5
		tongue.add_child(outer)
	_piece("box",IRON,Vector3.UP,Vector3(0.16,1.34,0.065))
	_piece("box",GILT,Vector3.UP*1.65,Vector3(0.88,0.08,0.12))
	_disc(1.91,0.086,0.48,DARK)
	for i in 8: _disc(1.73+i*0.053,0.092,0.012,BRASS)
	_ring(Vector3.UP*2.22,0.25,GILT)
	_piece("orb",LIT,Vector3.UP*1.65,Vector3.ONE*0.155)

func _key() -> void:
	_float_start()
	_disc(1.17,0.14,1.13,GILT)
	for y in [0.63,0.72,1.43,1.55,1.67]: _disc(y,0.23,0.058,BRASS)
	_disc(1.49,0.18,0.05,LIT)
	_piece("box",GILT,Vector3(0.24,0.98,0),Vector3(0.49,0.095,0.12))
	for i in 3:
		_piece("box",GILT,Vector3(0.19+i*0.147,0.86,0),Vector3(0.093,0.19 if i==1 else 0.32,0.12))
	var center := Vector3.UP*2.08
	_ring(center,1.04,GILT)
	_ring(center,0.84,BRASS)
	for i in 4:
		var v := Vector3.UP.rotated(Vector3.BACK,i*PI/2)
		_ring(center+v*0.215,0.4,GILT)
		_piece("orb",LIT,center+v*0.445,Vector3.ONE*0.106)
	_piece("box",LIT,center,Vector3.ONE*0.17,Vector3(0,0,PI/4))

func _captive() -> void:
	for side in [-1,1]:
		var x: float = side*1.02
		_piece("box",DARK,Vector3(x,1,0),Vector3(0.18,2,0.2))
		for h in [0.12,1.65,1.84]:
			_piece("box",IRON,Vector3(x,h,0),Vector3(0.23,0.1,0.25))
			_piece("orb",GILT,Vector3(x,h,0.13),Vector3.ONE*0.065)
		_bar(Vector3(x,2,0),Vector3(x,2.29,0),0.21,IRON,"point")
		var foot := Vector3(0.19*side,0.091,0.07)
		_piece("orb",DARK,foot,Vector3(0.195,0.18,0.37))
		_bar(foot,Vector3(0.13*side,0.89,0),0.176,IRON)
		for h in [0.21,0.26,0.31,0.36]: _piece("rod",CLOTH,Vector3(0.177*side,h,0.05),Vector3(0.184,0.043,0.184))
		var elbow := Vector3(0.42*side,1.13,0.08)
		var wrist := Vector3(0.61*side,1.4,0.17)
		var shoulder := Vector3(0.195*side,1.36,0)
		_piece("orb",CLOTH,shoulder,Vector3(0.204,0.196,0.245))
		_bar(shoulder,elbow,0.194,CLOTH,"skirt")
		_bar(shoulder.lerp(elbow,0.73),shoulder.lerp(elbow,0.83),0.157,DARK)
		_bar(elbow,wrist,0.121,SKIN)
		_bar(wrist.lerp(elbow,0.29),wrist,0.171,IRON)
		_piece("orb",SKIN,wrist+Vector3(0.038*side,0.064,0),Vector3(0.11,0.16,0.112))
		for i in 10:
			var t := i/9.0
			var p := wrist.lerp(Vector3(x,1.65,0.135),t)-Vector3.UP*sin(PI*t)*0.21
			_ring(p,0.119,BRASS if i%2 else IRON,FACE if i%2 else Vector3(0.45,0,0.48))
	_piece("skirt",CLOTH,Vector3.UP*0.845,Vector3(0.57,0.435,0.39))
	_piece("skirt",CLOTH,Vector3.UP*1.232,Vector3(0.53,0.425,0.343),Vector3(PI,0,0))
	_piece("rod",DARK,Vector3.UP*1.053,Vector3(0.425,0.085,0.313))
	_piece("box",BRASS,Vector3(0,1.05,0.164),Vector3(0.105,0.072,0.03))
	_disc(1.45,0.237,0.124,SKIN)
	_disc(1.437,0.31,0.071,IRON)
	_piece("orb",LIT,Vector3(0,1.435,0.166),Vector3.ONE*0.064)
	_piece("orb",SKIN,Vector3(0,1.603,0.087),Vector3(0.273,0.355,0.285))
	_piece("orb",DARK,Vector3(0,1.675,0.06),Vector3(0.305,0.262,0.313))
	_piece("skirt",DARK,Vector3(0,1.465,0.185),Vector3(0.217,0.183,0.14),Vector3(PI,0,0))
	_piece("orb",SKIN,Vector3(0,1.565,0.23),Vector3(0.047,0.088,0.054))
	for s in [-1,1]:
		_piece("box",DARK,Vector3(s*0.055,1.594,0.219),Vector3(0.074,0.019,0.018),Vector3(0,0,s*0.15))
		for j in 4:
			_piece("orb",DARK,Vector3(s*(0.121-j*0.013),1.598,0.12-j*0.058),Vector3(0.079,0.251+j*0.054,0.096))

func _lever() -> void:
	_base()
	for s in [-1,1]:
		var x: float = s*0.252
		_piece("skirt",IRON,Vector3(x,0.625,0),Vector3(0.29,0.57,0.52))
		_bar(Vector3(x,0.818,0),Vector3(x*1.42,0.818,0),0.346,BRASS)
		_ring(Vector3(x*1.46,0.818,0),0.27,LIT,Vector3(0,0,PI/2))
		for i in 7:
			var a := i*0.52
			_piece("box",GILT,Vector3(x*1.37,0.818+0.183*sin(a),0.183*cos(a)),Vector3(0.08,0.068,0.08),Vector3(-a,0,0))
	_bar(Vector3(-0.43,0.818,0),Vector3(0.43,0.818,0),0.158,IRON)
	var p := Vector3.UP*0.818
	var v := Vector3(0,0.85,0.54)
	_bar(p,p+v,0.126,GILT)
	for i in 6: _bar(p+v*(0.48+i*0.063),p+v*(0.523+i*0.063),0.155,DARK)
	_bar(p+v-Vector3.RIGHT*0.455,p+v+Vector3.RIGHT*0.455,0.176,LIT)
	for x in [-0.46,-0.39,0.39,0.46]: _piece("orb",GILT,p+v+Vector3.RIGHT*x,Vector3(0.089,0.235,0.235))

func _gate() -> void:
	for i in range(-6,7):
		var x := i*0.626
		_piece("box",IRON,Vector3(x,5.36,0),Vector3(0.21,9.28,0.265))
		_bar(Vector3(x,0.854,0),Vector3(x,0,0),0.432,BRASS,"point")
		_piece("box",BRASS,Vector3(x,0.883,0),Vector3(0.306,0.145,0.315))
		for j in 8:
			var y := 1.32+1.2*j
			_piece("box",BRASS,Vector3(x,y,0),Vector3(0.31,0.31,0.49),Vector3(0,0,PI/4))
			for side in [-1,1]: _piece("orb",GILT,Vector3(x,y,0.25*side),Vector3.ONE*0.13)
	for j in 8:
		var y := 1.32+1.2*j
		_piece("box",IRON,Vector3.UP*y,Vector3(8,0.235,0.371))
		_piece("box",BRASS,Vector3.UP*(y+0.098),Vector3(8,0.03,0.401))
	for side in [-1,1]:
		for i in 2:
			_bar(Vector3(3.71*side,1.32+i*7.2,0),Vector3(0,4.92,0),0.26,BRASS,"box")
		var p := Vector3(0,4.92,side*0.326)
		_piece("rod",IRON,p,Vector3(2.56,0.225,2.56),FACE)
		_ring(p+Vector3.BACK*side*0.109,2.42,GILT)
		_ring(p+Vector3.BACK*side*0.128,1.72,BRASS)
		for i in 16:
			var v := Vector3.UP.rotated(Vector3.BACK,i*PI/8)
			_bar(p+v*1.21,p+v*(1.63 if i%2 else 1.99),0.19,BRASS,"point")
		var q: Vector3 = p+Vector3.BACK*side*0.173
		_piece("rod",LIT,q+Vector3.UP*0.196,Vector3(0.53,0.055,0.53),FACE)
		_piece("skirt",LIT,q-Vector3.UP*0.228,Vector3(0.366,0.617,0.048))

func _abbey() -> void:
	_disc(0.061,2.56,0.122,STONE)
	for side in [-1,1]:
		var x: float = 1.02*side
		_bar(Vector3(x,0,0),Vector3(x,2.39,0),0.346,STONE)
		for y in [0.21,0.39,2.18,2.36]:
			_piece("rod",BRASS,Vector3(x,y,0),Vector3(0.484,0.104,0.484))
		for z in [-0.164,0.164]: _bar(Vector3(x,0.39,z),Vector3(x,2.19,z),0.071,GILT)
		_bar(Vector3(x,2.37,0),Vector3(x,3.34,0),0.323,BRASS,"point")
		var last := Vector3(x,2.36,0)
		for i in range(1,13):
			var t := i/12.0
			var p := Vector3(x*(1-t*t),2.36+1.37*t,0)
			_bar(last,p,0.291,STONE if i%3 else BRASS,"box")
			for z in [-0.16,0.16]: _bar(last+Vector3.BACK*z,p+Vector3.BACK*z,0.065,GILT)
			last = p
	for side in [-1,1]:
		var crest := Vector3(0,3.616,0.224*side)
		_ring(crest,0.536,GILT)
		_piece("box",LIT,crest,Vector3(0.079,0.739,0.092))
		_piece("box",LIT,crest+Vector3.UP*0.067,Vector3(0.398,0.079,0.092))
	var mist := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(2.04,3.73)
	mist.mesh = quad
	mist.position.y = 1.865
	mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var veil := ShaderMaterial.new()
	veil.shader = Shader.new()
	veil.shader.code = """shader_type spatial;
render_mode cull_disabled, unshaded;
uniform sampler2D grain : repeat_enable, filter_linear;
void fragment(){
 vec2 p=vec2(abs(UV.x*2.-1.),1.-UV.y);
 float edge=1.-p.x-pow(max(0.,(p.y*3.73-2.36)/1.37),2.);
 if(edge<0.) discard;
 float a=texture(grain,UV*vec2(.85,.47)+vec2(.0,TIME*.083)).r;
 float b=texture(grain,UV*vec2(.63,.28)+vec2(a*.09,-TIME*.05)).r;
 ALBEDO=vec3(.02,.17,.38)+vec3(.16,1.,1.4)*(a*b*1.9+exp(-edge*11.)+pow(1.-p.y,6.));
}"""
	veil.set_shader_parameter("grain",grain)
	mist.material_override = veil
	add_child(mist)

func _debts() -> void:
	_float_start()
	# A chained ledger beneath the unequal pans of the tithe balance.
	_piece("box","d4ad75",Vector3.UP*0.923,Vector3(1.219,0.691,0.217))
	for s in [-1,1]:
		var z: float = 0.134*s
		_piece("box","761f34",Vector3(0,0.923,z),Vector3(1.296,0.785,0.061))
		for x in [-0.54,0.54]: _piece("box",BRASS,Vector3(x,0.923,z*1.27),Vector3(0.085,0.781,0.025))
		for y in [0.597,1.25]: _piece("box",GILT,Vector3(0,y,z*1.31),Vector3(1.296,0.041,0.022))
		for i in 17:
			_ring(Vector3(-0.633+0.079*i,0.923,z*1.47),0.127,IRON,FACE if i%2 else Vector3(0.41,0,0))
		_ring(Vector3(0,0.923,z*1.68),0.488,GILT)
		_piece("box",LIT,Vector3(0,0.923,z*1.79),Vector3(0.213,0.213,0.112),Vector3(0,0,PI/4))
		var hook := Vector3(0.846*s,2.16+s*0.13,0)
		_bar(Vector3.UP*2.16,hook,0.067,GILT)
		_ring(hook,0.146,BRASS)
		for i in 3:
			var offset := Vector3.RIGHT.rotated(Vector3.UP,TAU*i/3)*0.283
			_bar(hook,hook+offset-Vector3.UP*0.583,0.017,GILT)
		_piece("skirt",BRASS,hook-Vector3.UP*0.642,Vector3(0.628,0.146,0.628),Vector3(PI,0,0))
		_ring(hook-Vector3.UP*0.573,0.663,GILT,Vector3.ZERO)
		if s < 0:
			for i in 5: _piece("rod",GILT,hook-Vector3.UP*(0.561-0.034*i),Vector3(0.3,0.027,0.3))
		else: _piece("box",LIT,hook-Vector3.UP*0.45,Vector3.ONE*0.193,Vector3(0.587,0,PI/4))
	_disc(1.832,0.099,1.1,GILT)
	_ring(Vector3.UP*2.161,0.556,GILT)
	_ring(Vector3.UP*2.161,0.38,BRASS)
	_piece("orb",LIT,Vector3.UP*2.161,Vector3.ONE*0.209)
	_disc(2.527,0.186,0.412,GILT,"point")

func _process(delta: float) -> void:
	elapsed += delta
	if not is_visible_in_tree(): return
	var t := elapsed
	var pulse := sin(t*2.8)*0.26+sin(t*6.1)*0.075
	lamp.light_energy = (2.55 if kind == 0 else 1.03)+pulse
	if mats.has(LIT): mats[LIT].emission_energy_multiplier = 2.13+2*pulse
	if floating:
		floating.position.y = sin(t*1.94)*0.074
		floating.rotation.y = sin(t*0.8)*0.52
	for i in flames.size():
		var f := flames[i]
		f.scale.y = (1.096 if i%2 else 0.61)+sin(t*9+i*17)*0.236+sin(t*16+i)*0.105
		f.rotation.z = 0.179*sin(t*5+i)+0.091*cos(t*11)
	if sparks:
		for i in sparks.instance_count:
			var u := fposmod(t*(0.72 if kind==0 else 0.29)+i*0.618,1.0)
			var a := i*2.39+u*1.73
			var p := Vector3(sin(a),0,cos(a))*(0.31+0.42*absf(sin(i)))
			p.y = 0.29+u*(2.12 if kind==0 else 2.61)
			var size := Vector3(0.026,0.059,0.026)*maxf(0.001,sin(PI*u))
			sparks.set_instance_transform(i,Transform3D(Basis.from_scale(size),p))
