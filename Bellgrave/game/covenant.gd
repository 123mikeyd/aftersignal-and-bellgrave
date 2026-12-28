extends Node3D

@export_range(0,5) var kind:int = 0
# Stone, recesses, trim, livery, fire, paving.
const INKS = [
	['505464','191924','c58551','8e2221','ff6124','4a4342'],
	['dfbaad','183731','f4c579','bd1049','ff7098','94736f'],
	['8fc9e4','183556','e4ffff','387caa','5aeaff','6388a4'],
	['686c5d','182d29','b08b4e','762c2b','a9ff48','49584a'],
	['eee1cb','36345a','e0ac51','675199','b698ff','837f94'],
	['777e72','172c28','c9a56d','a32e1f','ffb453','555951']]
var stone:Color
var dark:Color
var trim:Color
var cloth:Color
var fire:Color
var rng := RandomNumberGenerator.new()
var frame := Basis.IDENTITY
var batches := {}
var lamps:Array[OmniLight3D] = []
var elapsed := 0.0
var glow := StandardMaterial3D.new()

func _ready():
	kind = clampi(kind,0,5)
	rng.seed = 15896+kind
	stone = Color(INKS[kind][0])
	dark = Color(INKS[kind][1])
	trim = Color(INKS[kind][2])
	cloth = Color(INKS[kind][3])
	fire = Color(INKS[kind][4])
	_floor_seal()
	for i in 16:
		frame = Basis(Vector3.UP,TAU*i/16)
		match kind:
			0: _iron(i)
			1: _rose(i)
			2: _ice(i)
			3: _ward(i)
			4: _storm(i)
			5: _monastery(i)
		_beacon(i)
	_flush()
	_motes()

# Author bays in a tangent frame, +Z outwards. A single draw per shape/finish.
func _put(shape:int,p:Vector3,size:Vector3,c:Color,b:=Basis.IDENTITY):
	if not batches.has(shape): batches[shape] = []
	batches[shape].append([Transform3D(frame*b.scaled_local(size),frame*p),c])

func _box(x,y,z,w,h,d,c:Color,tilt:=0.0):
	_put(0,Vector3(x,y,z),Vector3(w,h,d),c,Basis(Vector3.BACK,tilt))

func _pillar(x,y,z,r,h,c:Color,tip:=false):
	_put(2 if tip else 1,Vector3(x,y,z),Vector3(r,h,r),c)

func _beam(a:Vector3,b:Vector3,w:float,c:Color):
	_put(0,(a+b)*0.5,Vector3(w,a.distance_to(b)+0.03,w),c,Basis(Quaternion(Vector3.UP,a.direction_to(b))))

func _flush():
	glow.emission_enabled = true
	glow.emission = fire
	glow.emission_energy_multiplier = 2.2
	var matte := StandardMaterial3D.new()
	matte.vertex_color_use_as_albedo = true
	matte.roughness = 0.76
	for shape in batches:
		var mesh:PrimitiveMesh
		if shape == 0:
			mesh = BoxMesh.new()
		elif shape == 3 or shape == 4:
			var ball := SphereMesh.new()
			ball.radial_segments = 7
			ball.rings = 3
			mesh = ball
		else:
			var column := CylinderMesh.new()
			column.radial_segments = 8
			column.rings = 0
			column.height = 1
			column.bottom_radius = 1
			column.top_radius = 0 if shape == 2 else 1
			mesh = column
		mesh.material = glow if shape == 4 else matte
		var m := MultiMesh.new()
		m.transform_format = MultiMesh.TRANSFORM_3D
		m.use_colors = true
		m.mesh = mesh
		m.instance_count = batches[shape].size()
		for j in m.instance_count:
			m.set_instance_transform(j,batches[shape][j][0])
			var pigment:Color = batches[shape][j][1]
			m.set_instance_color(j,pigment.srgb_to_linear()*0.74)
		var node := MultiMeshInstance3D.new()
		node.multimesh = m
		if shape >= 3: node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	batches.clear()

func _arch(z:float,w:float,h:float,rise:float,c:Color):
	for side in [-1,1]:
		var x:float = side*w
		_pillar(x,h/2,z,0.43,h,c)
		for y in [0.35,h-0.2,h+0.16]: _pillar(x,y,z,0.64,0.26,trim)
		var prev := Vector3(x,h,z)
		for j in range(1,9):
			var t := j/8.0
			var next := Vector3(x*(1-t*t),h+rise*t,z)
			_beam(prev,next,0.55,c)
			_beam(prev+Vector3(0,0.45,0),next+Vector3(0,0.45,0),0.11,trim)
			prev = next
	_box(0,h+rise,z,0.8,0.8,0.85,trim,PI/4)

func _wheel(p:Vector3,r:float,n:int,c:Color):
	for j in n:
		var a := TAU*j/n
		_box(p.x+r*cos(a),p.y+r*sin(a),p.z,0.14,2.04*r*tan(PI/n),0.18,c,a)

func _iron(i:int):
	var h := 15.0 if i%4 else 24.0
	_box(0,5,34,14,10,4,stone)
	for j in range(-4,5):
		_box(j*1.5,10.6,32.5,1,1.4,1.5,dark)
		_box(j*1.5,4,31.9,0.22,8,0.3,dark)
	for y in [1,6,9]: _box(0,y,31.7,13,0.38,0.45,dark)
	_pillar(6,h/2,30,3.1,h,stone)
	for y in [1,6,h-2,h]: _pillar(6,y,30,3.35,0.5,dark)
	_pillar(6,h+4,30,3.5,8,dark,true)
	for k in range(-1,2):
		_box(6+k, h-4,26.9,0.45,3,0.24,dark)
		_put(4,Vector3(6+k,h-4,26.72),Vector3(0.18,2.4,0.16),fire)
	_arch(29,3.7,6,5,dark)
	_box(0,6,29.6,4,10,0.25,cloth)
	for side in [-1,1]:
		_box(side*1.83,6,29.43,0.1,10,0.1,trim)
		_box(side*0.53,6,29.22,0.24,5,0.22,trim,side*0.44)
		_box(side*1.22,7.45,29.16,1.5,0.2,0.24,trim,side*0.44)
	for k in 13:
		var x := k-6.0
		_box(x,1,25.8,0.16,2.0,0.18,dark)
		_pillar(x,2.4,25.8,0.2,0.85,trim,true)
	_box(0,1.5,25.8,12,0.17,0.2,dark)

func _rose(i:int):
	_arch(31,5.8,4.5,5,stone)
	for x in [-4,4]:
		_box(x,0.37,27,4.4,0.74,3.5,stone)
		_box(x,0.78,27,4.6,0.14,3.7,trim)
		_box(x,1.16,27,4,0.8,3.2,dark)
		for j in 56:
			var p := Vector3(x+rng.randf_range(-2,2),rng.randf_range(1.35,1.95),rng.randf_range(25.5,28.5))
			_put(3,p,Vector3(0.84,0.64,0.8),dark.lightened(rng.randf()*0.16))
			_put(3,p+Vector3(0,0.3,-0.25),Vector3.ONE*rng.randf_range(0.22,0.49),cloth.lerp(Color('ff94ad'),rng.randf()))
		_pillar(x,5.5,36,2.15,rng.randf_range(11,18),dark,true)
	for j in 35:
		var a := j*0.67
		_put(3,Vector3(5.8+cos(a)*0.53,j*0.16,31+sin(a)*0.53),Vector3.ONE*0.6,cloth if j%3==0 else dark)
	if i%4==0:
		_wheel(Vector3(0,6,32),3.6,36,trim)
		for k in 8:
			var a := TAU*k/8
			_wheel(Vector3(2*cos(a),6+2*sin(a),32),1.5,16,cloth)
		_put(4,Vector3(0,6,32),Vector3.ONE,fire)
	else:
		_pillar(0,3,42,0.8,6,dark)
		for j in 40:
			_put(3,Vector3(rng.randfn(0,2.3),rng.randfn(8,1.45),rng.randfn(42,1.75)),Vector3(4,3,4),cloth.lerp(stone,rng.randf()*0.85))

func _ice(i:int):
	_arch(33,6.3,9,10,stone)
	for k in 15:
		var h := rng.randf_range(8,33)
		_put(2,Vector3(rng.randf_range(-9,9),h*0.36,rng.randf_range(40,50)),Vector3(4,h,5),cloth.lerp(stone,rng.randf()),Basis(Vector3.BACK,rng.randf_range(-0.4,0.4)))
	for k in range(-5,6):
		var y := 19-sqrt(absf(k)/6.3)*10
		var h := rng.randf_range(1,5)
		_put(2,Vector3(k,y-h*0.5,33),Vector3(0.44,h,0.44),trim,Basis(Vector3.RIGHT,PI))
	for x in [-4,4]:
		_pillar(x,2,28,1,6,stone,true)
		_pillar(x+1,1,27,0.68,3,cloth,true)
	for x in ([-2,2] if i%2 else [0]):
		for side in [-1,1]: _box(x+0.62*side,1.5,28,0.25,3.6,0.32,dark,side*0.27)
		for j in 5:
			var r := 1.48-0.289*j
			_put(1,Vector3(x,3.15,27.75-j*0.08),Vector3(r,0.2,r),[dark,trim,cloth,trim,Color('c33b30')][j],Basis(Vector3.RIGHT,PI/2))
		for j in 4:
			var p := Vector3(x+rng.randfn(0,0.32),rng.randfn(3.15,0.32),27.28)
			_beam(p,p+Vector3(0.34,0.24,-1.3),0.057,dark)
			_box(p.x+0.34,p.y+0.24,p.z-1.3,0.18,0.13,0.39,trim)

func _ward(i:int):
	_box(0,5,36,15,10,5,stone)
	_box(0,10,35,15,0.8,7,dark)
	for j in range(-2,3):
		_box(j*2.5,6,33.4,1.9,5,0.32,dark)
		for x in [-0.4,0.4]:
			_put(4,Vector3(j*2.5+x,6,33.2),Vector3(0.48,3.8,0.18),fire)
	_pillar(5,8,36,1.25,16,dark)
	for y in [11,14,16]: _pillar(5,y,36,1.45,0.3,trim)
	for x in [-4,4]:
		_pillar(x,3,29,1.45,6,dark)
		for y in [0.4,1,5,6]: _pillar(x,y,29,1.57,0.26,trim)
		for k in range(-2,3):
			_put(4,Vector3(x+k*0.45,3,27.55+0.08*k*k),Vector3(0.26,3.8,0.26),fire)
		_beam(Vector3(x,6,29),Vector3(x,8,29),0.44,trim)
		_beam(Vector3(x,8,29),Vector3(x,8,34),0.44,trim)
	_box(0,7.3,29,9,0.38,0.4,trim)
	_box(0,5.4,29,3.4,4,0.14,Color('d6cc99'))
	_box(0,5.45,28.85,0.63,2.8,0.2,cloth)
	_box(0,5.7,28.84,2.2,0.64,0.2,cloth)
	for x in [-1.6,1.6]:
		for z in [25.3,26.6]: _pillar(x,0.55,z,0.1,1.1,trim)
	_box(0,1.15,26,3.8,0.25,1.7,dark)
	_put(3,Vector3(0,1.5,26),Vector3(3.3,0.74,1.15),Color('ada794'))
	for x in [-1,0,1]: _box(x,1.53,26,0.15,0.72,1.23,cloth)
	if i%2: _arch(31,5.9,8,4,dark)

func _storm(i:int):
	var h := 27.0 if i%4==0 else rng.randf_range(9,17)
	_pillar(0,h/2,37,3,h,stone)
	_pillar(0,h+6,37,3.6,12,trim,true)
	for y in [1,h-3,h]:
		_pillar(0,y,37,3.7,0.63,trim)
		_pillar(0,y+0.48,37,3.36,0.3,dark)
	for x in [-2,0,2]:
		_box(x,h/2,34,0.86,h-4,0.52,cloth)
		_put(4,Vector3(x,h/2,33.66),Vector3(0.22,h-4,0.26),fire)
	for side in [-1,1]:
		_beam(Vector3(side*5,2,28),Vector3(side*2,h*0.7,35),0.76,stone)
		_pillar(side*5,4,28,0.76,8,stone)
		_pillar(side*5,10,28,0.87,4,trim,true)
	if i%2==0:
		var p := Vector3(0,7,28)
		for r in [2.9,3.4]: _wheel(p,r,36,trim)
		for j in 12:
			var a := j*TAU/12
			_box(4*cos(a),7+4*sin(a),28,2 if j%3==0 else 1,0.22,0.24,trim,a)
		_put(4,p,Vector3(1.3,4,1.3),fire)
		for j in 8:
			_put(4,p+Vector3(rng.randf_range(-0.35,0.35),j+1,0),Vector3(0.21,2,0.2),fire,Basis(Vector3.BACK,0.47 if j%2 else -0.47))

func _monastery(i:int):
	for k in 17:
		var x := rng.randf_range(-8,8)
		var z := rng.randf_range(35,52)
		var h := rng.randf_range(7,22)
		var c := dark.lerp(Color('758952'),rng.randf())
		_pillar(x,h/2,z,0.18,h,c)
		for j in 7:
			var y := h*(j+1)/8
			_pillar(x,y,z,0.21,0.12,dark)
			if j>2:
				var side := 1 if j%2 else -1
				for leaf in 3:
					var tilt := side*rng.randf_range(-0.55,0.88)
					_put(3,Vector3(x+side*1.1,y+side*sin(tilt),z+leaf*0.41),Vector3(3.4,0.44,1.15),c,Basis(Vector3.BACK,tilt))
		if k%2==0:
			_put(3,Vector3(x,h,z),Vector3(6.8,2,6.3),dark)
	if i%4==0:
		for tier in 3:
			var y := 3.0+tier*4
			var w := 6.0-tier
			_box(0,y-1,33,w*1.4,4,6,cloth)
			for x in range(-3,4): _box(x,y-0.8,29.95,0.32,3.7,0.27,dark)
			for j in 5: _box(0,y+1+0.36*j,33,w*2-j,0.48,9-j,dark if j else trim)
			for side in [-1,1]: _box(side*w,y+1.5,33,2.3,0.42,9,dark,side*0.5)
		_pillar(0,16,33,0.54,6,trim,true)
		for x in [-3,3]: _pillar(x,3.5,26,0.38,7,cloth)
		_box(0,6.7,26,10,0.6,1,dark)
		_box(0,5.45,26,8,0.36,0.58,cloth)
		_box(0,5.85,25.7,1.3,1.7,0.22,trim)
	else:
		for j in 10:
			var x := rng.randf_range(-5,5)
			var z := rng.randf_range(26,32)
			var h := rng.randf_range(1.1,3.1)
			_box(x,0.25,z,1.5,0.5,1.4,dark)
			_box(x,h/2,z,0.91,h,0.69,stone)
			_box(x,h,z,1.2,0.23,1,dark)
			for k in 4: _box(x,h-0.32-k*0.16,z-0.36,0.26,0.063,0.05,trim)

func _beacon(i:int):
	var p := Vector3(-2.8,2.3,25)
	_pillar(p.x,0.3,25,0.72,0.6,dark)
	_pillar(p.x,1,25,0.28,2,stone)
	for y in [0.7,1.7,2.9]: _pillar(p.x,y,25,0.56,0.17,trim)
	_put(4,p,Vector3(0.86,1.28,0.86),fire)
	for dx in [-0.31,0.31]: _box(p.x+dx,2.3,24.7,0.065,1.14,0.08,dark)
	_pillar(p.x,3.3,25,0.75,0.85,dark,true)
	if i%2==0:
		var light := OmniLight3D.new()
		light.position = frame*(p+Vector3.FORWARD*0.67)
		light.light_color = fire
		light.omni_range = 9
		lamps.append(light)
		add_child(light)

func _process(delta:float):
	elapsed += delta
	var camera := get_viewport().get_camera_3d()
	var eye := to_local(camera.global_position) if camera else Vector3.ZERO
	var pulse := 0.2*sin(elapsed*7)+0.13*sin(elapsed*17)
	if kind==4: pulse += 3*pow(maxf(0,sin(elapsed*1.4)),60)
	glow.emission_energy_multiplier = 2.2+pulse
	for lamp in lamps:
		var near := 1.0-smoothstep(3,15,lamp.position.distance_to(eye))
		lamp.light_energy = 4.8+near*7+pulse+sin(elapsed*4+lamp.position.x)

func _motes():
	var dust := GPUParticles3D.new()
	var fx := ParticleProcessMaterial.new()
	fx.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	fx.emission_box_extents = Vector3(27,4,27)
	fx.gravity = Vector3(0.19,-0.48,0.09) if kind in [1,2,4] else Vector3(0.08,0.24,0.06)
	fx.scale_min = 0.24
	fx.scale_max = 1.2
	fx.angular_velocity_min = -120
	fx.angular_velocity_max = 120
	var speck := BoxMesh.new()
	speck.size = Vector3(0.1,0.04,0.08) if kind==1 else Vector3(0.047,0.26 if kind==4 else 0.06,0.04)
	speck.material = glow
	dust.position.y = 7 if fx.gravity.y<0 else 3
	dust.amount = 1100
	dust.lifetime = 6
	dust.preprocess = 4
	dust.process_material = fx
	dust.draw_pass_1 = speck
	dust.visibility_aabb = AABB(Vector3(-34,-14,-34),Vector3(68,28,68))
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dust)

func _floor_seal():
	var floor_node := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(120,120)
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = """
shader_type spatial;
uniform vec3 stone : source_color;
uniform vec3 brass : source_color;
uniform vec3 ember : source_color;
uniform float petals;
varying vec2 pos;
void vertex(){pos=VERTEX.xz;}
float hash(vec2 p){vec3 v=fract(p.xyx*vec3(.1031,.103,.0973));v+=dot(v,v.yzx+33.33);return fract((v.x+v.y)*v.z);}
float noise(vec2 p){vec2 k=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash(k),hash(k+vec2(1,0)),f.x),mix(hash(k+vec2(0,1)),hash(k+1.),f.x),f.y);}
float line(float d,float w,float aa){return 1.-smoothstep(w,w+aa,abs(d));}
void fragment(){
 vec2 p=pos; float r=length(p),a=atan(p.y,p.x); float aa=max(.004,fwidth(r)*.65);
 float grit=noise(p*2.)*.54+noise(p*9.)*.31+noise(p*41.)*.15;
 vec2 q=mat2(vec2(.707,.707),vec2(-.707,.707))*p/vec2(1.8,1.12);
 q.x+=.5*mod(floor(q.y),2.); vec2 edge=.5-abs(fract(q)-.5);
 float gap=min(edge.x,edge.y)+.026*(grit-.5);
 float tile=hash(floor(q));float veins=sin(p.x*3.+p.y*4.+grit*8.+tile*4.);
 vec3 base=stone*(.47+.58*tile+.55*grit+.17*veins)*(.42+.58*smoothstep(.003,.023+aa,gap));
 base*=1.-.46*smoothstep(19.,26.,r);
 float rose=abs(cos(a*petals*.5));
 float seal=line(r-6.8,.047,aa)+line(r-7.1,.023,aa)+line(r-1.-5.4*rose,.045,aa)+line(r-5.9+3.5*rose,.03,aa);
 seal+=line(r-22.,.075,aa)+line(r-23.4,.04,aa)+line(r-22.7-.55*cos(a*48.),.04,aa);
 seal+=line(r-7.57,.35,aa)*line(sin(48.*a),.13,aa*5.);
 float metal=clamp(seal,0.,1.)*(.52+.42*grit);
 ALBEDO=mix(base,brass,metal);METALLIC=.38*metal;ROUGHNESS=.56+.28*grit-.28*metal;
 EMISSION=ember*metal*(.09+.18*pow(.5+.5*cos(a*4.-TIME*1.6),6.));
}
"""
	mat.set_shader_parameter('stone',Color(INKS[kind][5]))
	mat.set_shader_parameter('brass',trim)
	mat.set_shader_parameter('ember',fire)
	mat.set_shader_parameter('petals',float(kind+4))
	plane.material = mat
	floor_node.mesh = plane
	floor_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(floor_node)
