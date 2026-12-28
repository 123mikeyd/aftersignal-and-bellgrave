extends Node3D
## Ground pivot, front +Z. Set kind before add_child. Interaction rules belong to the city.
var kind = 0
var identity: int = 0 # Set before add_child: guard, sister, smith, bowyer, clerk, pilgrim.
var _chest: Node3D
var _head: Node3D
var _eyes: Node3D
var _lip: Node3D
var _turn: Tween
var _detent := 0.0
signal interacted(kind_id: int)
const SIGNAL = [Color('ff7024'), Color('67ff4e'), Color('329bff'), Color('ffbf25'), Color('ff253e'), Color('b27aff')]
const IRON = '434046'
const EDGE = '8e8275'
const BRASS = 'b3844e'
const ROCK = '615b57'
const WOOD = '543528'
const CLOTH = '384745'
const LINEN = 'cbbda0'
const HIDE = '382621'
const SKIN = 'aa7054'
const HOT = 'lit'
static var grain: ImageTexture
var _batches := {}
var _lamp: OmniLight3D
var _moving: Node3D
var _clock := 0.0

func _ready() -> void:
	if grain == null:
		var noise := FastNoiseLite.new()
		noise.frequency = 0.05
		noise.fractal_octaves = 6
		noise.fractal_gain = 0.69
		var im := noise.get_seamless_image(256,256)
		im.generate_mipmaps()
		grain = ImageTexture.create_from_image(im)
	_lamp = OmniLight3D.new()
	_lamp.light_color = SIGNAL[kind]
	_lamp.omni_range = [4.5,2.7,2.8,3.1,6.0,6.5][kind]
	add_child(_lamp)
	match kind:
		0: _hearth()
		1: _survivor()
		2: _writ()
		3: _winch()
		4: _portcullis()
		5: _threshold()
	_flush(self)

func interact() -> void:
	if kind == 3:
		if _turn and _turn.is_valid(): _turn.kill()
		_detent -= PI/2
		_turn = create_tween().set_trans(Tween.TRANS_SINE)
		_turn.tween_property(_moving,"rotation:z",_moving.rotation.z+0.096,0.09)
		_turn.tween_property(_moving,"rotation:z",_detent-0.082,0.43).set_ease(Tween.EASE_IN_OUT)
		_turn.tween_property(_moving,"rotation:z",_detent,0.13)
	interacted.emit(kind)

func _process(delta: float) -> void:
	_clock += delta
	_lamp.light_energy = 1.5 + 0.21*sin(_clock*2.8)
	match kind:
		0:
			_lamp.light_energy += 0.34*sin(_clock*17.0)+0.19*cos(_clock*23)
			_lamp.position.x = 0.11*sin(5*_clock)
		1:
			var t := _clock+identity*1.32
			var breath := sin(t*(3.45+identity*0.14))
			var startle := pow(maxf(0,sin(t*1.21)),12)
			_chest.position.y = 0.47+0.011*breath+0.017*startle
			_chest.rotation.x = 0.036*cos(t*3.5)-0.063*startle
			_head.rotation = Vector3(0.038*breath-0.16*startle,0.19*sin(t*1.8)+0.32*startle*(-1 if identity%2 else 1),0.052*sin(t*2)+0.017*sin(t*26))
			_eyes.scale.y = 1.0-0.94*pow(maxf(0,cos(t*2.33)),130)+0.12*startle
			_lip.scale.y = 1.0+0.35*breath+0.41*startle
			_moving.rotation.y = 0.16*sin(t*3.6)
			_lamp.light_energy *= 0.55
		2:
			_moving.position.y = 1.25 + 0.065*sin(_clock*2)
			_moving.rotation.y = 0.35*sin(_clock*1.2)
			_moving.rotation.z = 0.045*sin(_clock*2.3)
		3:
			if not _turn or not _turn.is_running():
				_moving.rotation.z = _detent+0.048*sin(_clock*3)*pow(maxf(0,cos(_clock*1.5)),4)

# Bake static fittings together per finish rather than rendering hundreds of separate bolts.
func _part(mesh: Mesh, at: Vector3, finish: String, basis3 := Basis.IDENTITY) -> void:
	if not _batches.has(finish):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_batches[finish] = st
	_batches[finish].append_from(mesh,0,Transform3D(basis3,at))

func _flush(parent: Node3D) -> void:
	for finish in _batches:
		var mat := StandardMaterial3D.new()
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		if finish == HOT or finish == 'core':
			mat.albedo_color = Color.BLACK
			mat.emission_enabled = true
			mat.emission = SIGNAL[kind] if finish == HOT else Color('ffe599')
			mat.emission_energy_multiplier = 2.4
		else:
			mat.albedo_color = Color.WHITE if finish=='spark' else Color(finish).lightened(0.09)
			mat.albedo_texture = grain
			mat.uv1_triplanar = true
			mat.uv1_scale = Vector3.ONE * 1.6
			mat.roughness = 0.87
			if finish in [IRON,EDGE,BRASS]:
				mat.metallic = 0.58
				mat.roughness = 0.52
			if finish in ['fffdf3','fbe1a4']:
				mat.emission_enabled = true
				mat.emission = Color(finish)
				mat.emission_energy_multiplier = 0.16 if kind==1 else 0.55
			if kind==1 and parent==_head and finish not in [IRON,EDGE,BRASS,LINEN]:
				mat.uv1_scale = Vector3.ONE*0.51
		var item := MeshInstance3D.new()
		item.mesh = _batches[finish].commit()
		item.material_override = mat
		if kind==0 and finish in [HOT,'core','spark']:
			item.material_override = _flame_material(finish)
			item.custom_aabb = AABB(Vector3(-0.95,-0.1,-0.95),Vector3(1.9,1.85,1.9))
			item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(item)
	_batches.clear()

func _pivot(at: Vector3) -> void:
	_flush(self)
	_moving = Node3D.new()
	_moving.position = at
	add_child(_moving)

func _box(p: Vector3, size: Vector3, finish: String, tilt := 0.0) -> void:
	var b := BoxMesh.new()
	b.size = size
	_part(b,p,finish,Basis(Vector3.BACK,tilt))

func _oval(p: Vector3, radii: Vector3, finish: String, tilt := 0.0) -> void:
	var s := SphereMesh.new()
	s.radial_segments = 14
	s.rings = 8
	_part(s,p,finish,Basis(Vector3.BACK,tilt)*Basis.from_scale(radii*2))

func _rod(a: Vector3,b: Vector3,r: float,finish: String,tip := -1.0,sides := 12) -> void:
	var c := CylinderMesh.new()
	c.radial_segments = sides
	c.rings = 1
	c.height = a.distance_to(b)
	c.bottom_radius = r
	c.top_radius = r if tip < 0 else tip
	_part(c,(a+b)*0.5,finish,Basis(Quaternion(Vector3.UP,a.direction_to(b))))

func _ring(p: Vector3,r: float,t: float,finish: String,flat := false) -> void:
	var tor := TorusMesh.new()
	tor.inner_radius = r-t
	tor.outer_radius = r+t
	tor.rings = 48
	tor.ring_segments = 8
	_part(tor,p,finish,Basis(Vector3.RIGHT,0.0 if flat else PI/2))

func _rad(angle: float) -> Vector3:
	return Vector3(cos(angle),sin(angle),0)

func _hearth() -> void:
	_lamp.position = Vector3(0,1.22,0.12)
	_rod(Vector3.ZERO,Vector3.UP*0.14,0.63,ROCK,0.56,8)
	_rod(Vector3.UP*0.13,Vector3.UP*0.6,0.28,IRON,0.18)
	_rod(Vector3.UP*0.48,Vector3.UP*0.87,0.2,IRON,0.54,16)
	for row in [Vector2(0.18,0.28),Vector2(0.56,0.29),Vector2(0.86,0.54)]:
		_ring(Vector3.UP*row.x,row.y,0.038,BRASS,true)
	for i in 16:
		var d := Vector3.RIGHT.rotated(Vector3.UP,i*PI/8)
		_rod(d*0.23+Vector3.UP*0.48,d*0.59+Vector3.UP*0.99,0.042,EDGE,0.006,5)
		_oval(d*0.54+Vector3.UP*0.83,Vector3.ONE*0.034,BRASS)
		_oval(d*0.39+Vector3.UP*0.89,Vector3(0.11,0.07,0.1),HIDE)
	# Split plank shield with the upper right quadrant sheared away.
	var hub := Vector3(-0.53,0.45,0.48)
	for i in range(-4,5):
		var h := sqrt(0.45*0.45-pow(i*0.098,2))
		var top: float = h if i<1 else [0,0.27,0.12,0.17,0.04][i]
		_box(hub+Vector3(i*0.098,(top-h)/2,0),Vector3(0.095,h+top,0.065),WOOD if i%2 else '65352b')
	for i in range(6,33):
		var a := i*PI/16
		_rod(hub+_rad(a)*0.44,hub+_rad(a+PI/16)*0.44,0.035,EDGE)
		_oval(hub+_rad(a)*0.42+Vector3.BACK*0.035,Vector3.ONE*0.019,BRASS)
	_box(hub+Vector3.BACK*0.04,Vector3(0.054,0.84,0.02),BRASS)
	_oval(hub+Vector3.BACK*0.05,Vector3(0.145,0.145,0.085),IRON)
	_ring(hub+Vector3.BACK*0.066,0.14,0.014,BRASS)
	_pivot(Vector3.UP*0.86)
	for i in 17:
		var foot := Vector3.RIGHT.rotated(Vector3.UP,i*2.4)*0.33*(i/17.0)
		var length := 0.95-i*0.035+0.11*sin(i*5)
		var hue := 'core' if i%4==0 else HOT
		var last := foot
		for k in range(1,8):
			var t := k/7.0
			var point := foot+Vector3(0.105*sin(i+t*6)*t,length*t,0.09*cos(i+t*4)*t)
			_rod(last,point,0.13*(1.0-t+1.0/7),hue,0.13*(1.0-t),8)
			last = point
		_oval(foot+Vector3(0.18*sin(i),i*2,0.12),Vector3(0.009,0.022,0.009),'spark')
	_flush(_moving)

func _flame_material(finish: String) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = """shader_type spatial;
render_mode unshaded, cull_disabled;
uniform bool spark;
uniform float heat;
varying float height;
void vertex(){
    float t = TIME + MODEL_MATRIX[3].x;
    float h = VERTEX.y;
    if(spark){
        float id = round(h*0.5);
        float age = fract(id*0.61+t*(0.55+0.19*sin(id)));
        VERTEX.y = (h-id*2.0)*(1.0-age)+0.28+age*1.32;
        VERTEX.x += age*(0.22*sin(id+age*8.0)+0.16);
        height = age;
    }else{
        float phase = VERTEX.x*8.0+VERTEX.z*6.0;
        VERTEX.y *= 1.0+0.18*sin(t*10.0+phase)+0.09*cos(t*17.0-phase);
        VERTEX.xz += h*vec2(0.13*sin(t*7.0-h*6.0+phase*0.4),0.09*cos(t*5.0-h*4.0));
        height = h+0.1*sin(phase+t*7.0);
    }
}
void fragment(){
    float f = smoothstep(0.04,0.9,height);
    ALBEDO = mix(vec3(3.8,1.45,0.23),vec3(1.42,0.041,0.001),f)*(0.78+heat);
    if(spark) ALBEDO *= 1.0-f;
}"""
	mat.set_shader_parameter('spark',finish=='spark')
	mat.set_shader_parameter('heat',1.0 if finish=='core' else 0.0)
	return mat

func _joint(parent: Node3D, at: Vector3) -> Node3D:
	var node := Node3D.new()
	node.position = at
	parent.add_child(node)
	return node

func _survivor() -> void:
	identity = clampi(identity,0,5)
	var coat: String = ['354a68','223539','89402a','46592c','692c46','96703c'][identity]
	var skin: String = ['c38769','db9971','8d5036','c47c54','ad7150','deb194'][identity]
	_lamp.position = Vector3(0.46,1.79,0.37)
	_lamp.light_color = Color('ffdeab')
	# One knee down, the other braced. Free hand presses a stained field dressing.
	var hip := Vector3(0,0.41,-0.12)
	for side in [-1,1]:
		var knee := Vector3(side*0.22,0.51 if side<0 else 0.11,0.27)
		var ankle := Vector3(side*0.25,0.1,0.46 if side<0 else -0.25)
		_rod(hip,knee,0.16,coat,0.108)
		_oval(knee,Vector3.ONE*0.115,coat)
		_rod(knee,ankle,0.099,HIDE,0.071)
		_oval(ankle+Vector3(0,-0.025,0.055* -side),Vector3(0.092,0.078,0.165),HIDE)
		for i in 3:
			_oval(ankle.lerp(knee,0.39+i*0.12),Vector3(0.096,0.038,0.095),WOOD)
	_flush(self)
	_chest = _joint(self,Vector3.UP*0.47)
	var torso := _joint(_chest,Vector3.DOWN*0.47)
	_rod(hip-Vector3.UP*0.12,Vector3(-0.045,0.84,0.02),0.26,coat,0.19)
	_oval(Vector3(-0.05,0.83,0.02),Vector3(0.263,0.15,0.184),coat)
	_oval(Vector3(-0.025,0.56,-0.03),Vector3(0.245,0.065,0.244),HIDE)
	_oval(Vector3(-0.04,0.68,0.153),Vector3(0.16,0.09,0.052),LINEN)
	_oval(Vector3(-0.06,0.67,0.19),Vector3(0.091,0.067,0.023),'741d19')
	var hand := Vector3(0.46,1.14,0.19)
	for side in [-1,1]:
		var shoulder := Vector3(-0.045+side*0.19,0.84,0.03)
		var elbow := Vector3(side*0.34,0.58 if side<0 else 0.87,0.16)
		var fist := hand if side>0 else Vector3(-0.083,0.64,0.24)
		_rod(shoulder,elbow,0.113,coat,0.08)
		_oval(elbow,Vector3.ONE*0.081,coat)
		_rod(elbow,fist,0.081,WOOD,0.045)
		_rod(elbow.lerp(fist,0.44),elbow.lerp(fist,0.84),0.069,LINEN,0.057)
		_oval(fist,Vector3(0.058,0.056,0.042),skin)
		for finger in 4:
			_oval(fist+Vector3(0.029,(finger-1.5)*0.022,0.034),Vector3(0.051-finger*0.003,0.012,0.015),skin,0.1*side)
		_oval(fist+Vector3(-0.023,0.027,0.043),Vector3(0.034,0.016,0.016),skin,-0.68)
	for i in 3:
		_oval(Vector3(-0.06,0.89+0.028*i,0.046),Vector3(0.222-i*0.018,0.061,0.164),LINEN if identity==1 else coat,0.12*i)
	_gear(coat)
	_rod(hand-Vector3.UP*0.85,hand+Vector3.UP*1.02,0.019,WOOD)
	_oval(hand+Vector3.UP*1.02,Vector3(0.043,0.09,0.043),HOT)
	_flush(torso)
	_head = _joint(torso,Vector3(-0.077,1.126,0.163))
	_portrait(skin,coat)
	_moving = _joint(torso,hand+Vector3.UP*0.98)
	var cloth := SurfaceTool.new()
	cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 28:
		for j in 10:
			for corner in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]:
				var u: float = (i+corner.x)/28
				var v: float = (j+corner.y)/10
				var tear := 0.17*pow(sin(14*v),8)*pow(u,10)
				cloth.add_vertex(Vector3(-u*1.12+tear,-0.52*v-0.14*u+0.046*sin(9*u+v),0.105*sin(12*u+v)*u))
	cloth.generate_normals()
	_part(cloth.commit(),Vector3.ZERO,'fffdf3')
	_rod(Vector3.ZERO,Vector3.DOWN*0.52,0.026,HOT)
	_flush(_moving)

func _gear(coat: String) -> void:
	_ring(Vector3(0.063,0.554,0.206),0.043,0.011,BRASS)
	for i in 4:
		_oval(Vector3(0.13+i*0.022,0.556,0.16-i*0.026),Vector3.ONE*0.008,BRASS)
	match identity:
		0: # Riveted lames and a snapped sword.
			for i in 3:
				_oval(Vector3(-0.282+i*0.016,0.79+i*0.052,0.058),Vector3(0.139,0.091,0.145),IRON if i%2 else EDGE,0.34)
				_oval(Vector3(-0.299+i*0.016,0.78+i*0.052,0.2),Vector3.ONE*0.014,BRASS)
			_rod(Vector3(0.155,0.55,0.111),Vector3(0.273,0.54,0.18),0.039,HIDE)
			_rod(Vector3(0.24,0.33,0.18),Vector3(0.31,0.714,0.18),0.029,HIDE)
			_box(Vector3(0.279,0.56,0.18),Vector3(0.2,0.033,0.042),BRASS,-0.18)
			_oval(Vector3(0.31,0.71,0.18),Vector3.ONE*0.046,BRASS)
		1: # Hospitaller's beads and medicine flasks.
			for i in 17:
				var t := (i-8)/8.0
				_oval(Vector3(-0.048+t*0.18,0.79+t*t*0.142,0.213-0.069*t*t),Vector3.ONE*0.014,WOOD)
			_box(Vector3(-0.048,0.753,0.23),Vector3(0.022,0.117,0.015),BRASS)
			_box(Vector3(-0.048,0.769,0.23),Vector3(0.081,0.022,0.015),BRASS)
			for i in 2:
				var p := Vector3(0.178+i*0.087,0.48,0.17-i*0.046)
				_oval(p,Vector3(0.053,0.072,0.05),'376963')
				_rod(p+Vector3.UP*0.05,p+Vector3.UP*0.093,0.023,BRASS)
		2: # Forge apron and cross-peen hammer.
			_box(Vector3(-0.04,0.724,0.164),Vector3(0.31,0.316,0.048),HIDE)
			for side in [-1,1]:
				_rod(Vector3(-0.04+side*0.12,0.832,0.19),Vector3(-0.04+side*0.174,0.938,0.06),0.024,WOOD)
				_oval(Vector3(-0.04+side*0.12,0.832,0.21),Vector3.ONE*0.014,BRASS)
			_rod(Vector3(0.155,0.55,0.111),Vector3(0.258,0.54,0.19),0.039,HIDE)
			_rod(Vector3(0.17,0.297,0.19),Vector3(0.29,0.663,0.19),0.026,WOOD)
			_box(Vector3(0.28,0.63,0.19),Vector3(0.242,0.112,0.116),IRON,-0.3)
			_box(Vector3(0.38,0.6,0.19),Vector3(0.048,0.12,0.125),EDGE,-0.3)
		3:
			_rod(Vector3(0,0.45,-0.23),Vector3(-0.34,1.066,-0.19),0.073,WOOD,0.106)
			for i in 6:
				var p := Vector3(-0.514+i*0.041,1.3+0.048*sin(i*4),-0.192)
				_rod(Vector3(-0.28,0.94,-0.19),p,0.008,WOOD)
				_oval(p-Vector3.UP*0.037,Vector3(0.015,0.073,0.014),LINEN,0.38)
			_rod(Vector3(-0.263,0.923,0.128),Vector3(0.18,0.548,0.15),0.033,HIDE)
		4: # Brass-cornered ledger, parchment and sealing wax.
			var p := Vector3(0.22,0.495,0.183)
			_box(p,Vector3(0.206,0.275,0.068),LINEN,0.2)
			for side in [-1,1]:
				_box(p+Vector3.BACK*side*0.039,Vector3(0.222,0.291,0.019),coat,0.2)
				_box(p+Vector3(-0.023*side,0.114*side,0.05),Vector3(0.219,0.022,0.012),BRASS,0.2)
			_ring(p+Vector3.BACK*0.054,0.048,0.008,BRASS)
			_oval(p+Vector3.BACK*0.055,Vector3(0.037,0.037,0.018),'9e2319')
		5:
			_rod(Vector3(-0.401,1.017,-0.17),Vector3(0.276,1.017,-0.17),0.112,coat)
			for x in [-0.3,0.185]:
				_rod(Vector3(x,1.017,-0.17),Vector3(x+0.039,1.017,-0.17),0.116,HIDE)
			_rod(Vector3(0.116,0.928,0.144),Vector3(0.22,0.576,0.185),0.019,HIDE)
			_oval(Vector3(0.22,0.507,0.183),Vector3(0.11,0.123,0.063),WOOD)
			_ring(Vector3(0.22,0.507,0.225),0.078,0.009,BRASS)

func _portrait(skin: String, coat: String) -> void:
	var hair: String = ['48302a','49291d','211a19','9c4626','33241f','bbb2a0'][identity]
	var jaw: float = [0.103,0.083,0.109,0.089,0.092,0.085][identity]
	var bruise := '793b36'
	_head.scale = Vector3(0.93+jaw,1.16-jaw*1.6,1)
	_oval(Vector3.ZERO,Vector3(0.119,0.156,0.128),skin)
	_oval(Vector3(0,-0.067,0.025),Vector3(jaw,0.091,0.099),skin)
	_oval(Vector3(0,-0.12,0.068),Vector3(jaw*0.58,0.035,0.048),skin)
	_oval(Vector3(0,0.035,-0.046),Vector3(0.135,0.147,0.116),hair)
	for side in [-1,1]:
		_oval(Vector3(side*0.115,-0.01,0),Vector3(0.021,0.041,0.023),skin,side*-0.13)
		_oval(Vector3(side*0.057,-0.028,0.084),Vector3(0.044,0.043,0.032),skin)
		_oval(Vector3(side*0.048,0.009,0.111),Vector3(0.037,0.024,0.012),bruise,-side*0.2)
		_rod(Vector3(side*0.013,0.051,0.126),Vector3(side*0.083,0.025,0.093),0.011,hair,0.006)
		_rod(Vector3(side*0.027,-0.011,0.123),Vector3(side*0.071,-0.018,0.113),0.0027,bruise,0.001)
		_rod(Vector3(side*0.023,-0.049,0.124),Vector3(side*0.045,-0.079,0.109),0.003,bruise,0.001)
	_oval(Vector3(0,-0.01,0.127),Vector3(0.016,0.048,0.018),skin)
	_oval(Vector3(0,-0.036,0.137),Vector3(jaw*0.24,0.018,0.022),skin)
	for i in 3:
		var x := (0.05+i*0.009)*(-1 if identity%2 else 1)
		_oval(Vector3(x,-0.033-i*0.01,0.116-i*0.003),Vector3(0.006,0.012,0.004),'862321',0.48)
	match identity:
		0:
			_oval(Vector3(0,0.082,-0.01),Vector3(0.149,0.129,0.159),IRON)
			_rod(Vector3.UP*0.06,Vector3.UP*0.089,0.214,EDGE,0.141)
			_ring(Vector3.UP*0.1,0.145,0.009,BRASS,true)
			_oval(Vector3(-0.046,0.009,0.128),Vector3(0.041,0.036,0.01),HIDE)
			_rod(Vector3(-0.056,0.012,0.129),Vector3(0.116,0.061,0.084),0.009,HIDE)
		1:
			_oval(Vector3(0,0.016,-0.071),Vector3(0.167,0.187,0.154),coat)
			_oval(Vector3(0,0.102,0.02),Vector3(0.151,0.061,0.122),LINEN)
			for side in [-1,1]:
				_oval(Vector3(side*0.116,-0.042,0.035),Vector3(0.033,0.166,0.06),LINEN,side*0.17)
				_oval(Vector3(side*0.15,-0.042,-0.003),Vector3(0.057,0.215,0.083),coat,side*0.21)
		2,5:
			for i in range(-4,5):
				_oval(Vector3(i*0.022,-0.12+absf(i)*0.011,0.068-0.003*i*i),Vector3(0.033,0.065+0.035*(identity-2)/3,0.048),hair,i*0.086)
			if identity==2:
				_oval(Vector3(0,0.093,0),Vector3(0.14,0.05,0.137),LINEN,-0.137)
				_oval(Vector3(0.062,0.079,0.121),Vector3(0.031,0.019,0.009),'732b1d')
			else:
				_oval(Vector3(0,0.099,0),Vector3(0.167,0.117,0.16),HIDE)
				_oval(Vector3(0,0.076,0),Vector3(0.248,0.021,0.235),WOOD,0.07)
				for i in range(-3,4):
					_rod(Vector3(0,0.108,0.165),Vector3(i*0.014,0.159,0.148),0.006,LINEN,0.01)
		3:
			_oval(Vector3(0,0.021,-0.086),Vector3(0.168,0.194,0.158),coat)
			_oval(Vector3(-0.046,0.094,0.056),Vector3(0.109,0.042,0.079),hair,0.31)
			for i in 10:
				_oval(Vector3(0.116+0.014*sin(i*2),0.05-0.032*i,0.042+i*0.009),Vector3(0.033,0.042,0.032),hair,0.46*cos(i*3))
			_ring(Vector3(0.119,-0.204,0.114),0.036,0.007,BRASS,true)
		4:
			_oval(Vector3(-0.043,0.139,0),Vector3(0.196,0.082,0.165),coat,0.19)
			_oval(Vector3(0,0.077,0),Vector3(0.147,0.035,0.144),HIDE)
			_oval(Vector3(-0.119,0.092,0.096),Vector3.ONE*0.023,BRASS)
			_oval(Vector3(-0.17,0.179,0.078),Vector3(0.024,0.122,0.014),LINEN,0.57)
			for side in [-1,1]:
				_oval(Vector3(0.024*side,-0.064,0.123),Vector3(0.031,0.011,0.01),hair,-side*0.31)
	_flush(_head)
	_eyes = _joint(_head,Vector3.UP*0.01)
	for side in [-1,1]:
		if identity==0 and side<0: continue
		var p := Vector3(0.047*side,0,0.12)
		_oval(p,Vector3(0.024,0.012,0.009),'e3cdb4',-side*0.14)
		_oval(p+Vector3(0.002,0.002,0.008),Vector3(0.009,0.01,0.004),'190f0c')
		_oval(p+Vector3(-0.001,0.006,0.012),Vector3.ONE*0.0026,'fffdf3')
	_flush(_eyes)
	_lip = _joint(_head,Vector3(0,-0.083,0.122))
	_oval(Vector3.ZERO,Vector3(0.033,0.014,0.008),bruise)
	_oval(Vector3.BACK*0.006,Vector3(0.029,0.011,0.005),'210c0b')
	_oval(Vector3(0,0.006,0.011),Vector3(0.021,0.003,0.002),LINEN)
	_flush(_lip)

func _plinth() -> void:
	for i in 3:
		_rod(Vector3.UP*i*0.11,Vector3.UP*(i+1)*0.11,0.62-i*0.09,ROCK,0.59-i*0.09,8)
	_rod(Vector3.UP*0.33,Vector3.UP*0.74,0.32,IRON,0.25,8)
	_ring(Vector3.UP*0.36,0.32,0.025,BRASS,true)

func _writ() -> void:
	_plinth()
	_lamp.position = Vector3(0,1.1,-0.24)
	_rod(Vector3.UP*0.65,Vector3.UP*0.79,0.26,ROCK,0.49,8)
	_ring(Vector3.UP*0.8,0.39,0.014,HOT,true)
	_pivot(Vector3.UP*1.25)
	_box(Vector3.ZERO,Vector3(0.55,0.68,0.013),'fbe1a4')
	for s in [-1,1]:
		var y: float = s*0.33
		_rod(Vector3(-0.325,y,0),Vector3(0.325,y,0),0.059,'fbe1a4')
		for side in [-1,1]:
			_rod(Vector3(side*0.31,y,0),Vector3(side*0.38,y,0),0.068,BRASS,0.044)
			_oval(Vector3(side*0.385,y,0),Vector3.ONE*0.039,HOT)
		_box(Vector3(0.252*s,0,0),Vector3(0.018,0.61,0.023),HOT)
		for i in 10:
			_box(Vector3(-0.02,0.213-i*0.036,s*0.009),Vector3(0.31+0.075*sin(i*4),0.009,0.005),HIDE)
		_oval(Vector3(0.106,-0.155,0.018*s),Vector3(0.072,0.072,0.022),'982321')
		_ring(Vector3(0.106,-0.155,0.038*s),0.04,0.007,BRASS)
	_ring(Vector3.ZERO,0.57,0.009,HOT)
	_flush(_moving)

func _winch() -> void:
	_plinth()
	var hub := Vector3(0,1.04,0.28)
	_lamp.position = hub+Vector3(0.35,0.18,0.36)
	_box(Vector3(0,0.76,-0.13),Vector3(0.34,1.24,0.33),WOOD)
	for i in 4:
		_box(Vector3(0,0.51+i*0.28,-0.13),Vector3(0.38,0.075,0.37),IRON)
	_rod(hub-Vector3.BACK*0.67,hub+Vector3.BACK*0.12,0.145,BRASS)
	_pivot(hub)
	hub = Vector3.ZERO
	_ring(hub,0.54,0.068,IRON)
	_ring(hub+Vector3.BACK*0.061,0.54,0.017,HOT)
	for i in 24:
		var a := i*TAU/24
		_box(_rad(a)*0.605-Vector3.BACK*0.041,Vector3(0.095,0.06,0.08),EDGE,a+0.21)
	_ring(Vector3.BACK*0.123,0.138,0.016,IRON)
	_rod(Vector3.BACK*0.118,Vector3.BACK*0.211,0.079,BRASS,0.068,6)
	for i in 8:
		var d := _rad(i*PI/4)
		_rod(hub,hub+d*0.69,0.046,BRASS,0.036)
		_oval(hub+d*0.69,Vector3.ONE*0.057,EDGE)
		_oval(hub+d*0.54+Vector3.BACK*0.065,Vector3.ONE*0.032,BRASS)
	var end := hub+Vector3(0.34,0.39,0.14)
	_rod(hub+Vector3.BACK*0.14,end,0.057,EDGE)
	_rod(end,end+Vector3.BACK*0.34,0.052,WOOD)
	for i in 5:
		_ring(end+Vector3.BACK*(0.04+0.056*i),0.053,0.01,BRASS if i%4==0 else HIDE)
	_oval(end+Vector3.BACK*0.34,Vector3.ONE*0.083,HOT)
	_flush(_moving)

func _portcullis() -> void:
	_lamp.position = Vector3(0,2.7,0.95)
	for i in range(-11,12):
		var x := i*0.4
		var height := 4.45+1.52*(1-absf(x)/4.5)
		_box(Vector3(x,height/2,0),Vector3(0.148,height,0.21),IRON)
		_rod(Vector3(x,height,0),Vector3(x,height+0.5,0),0.182,EDGE,0,4)
		for y in [0.43,2.46,4.23]:
			_oval(Vector3(x,y,0.177),Vector3.ONE*0.065,BRASS)
	for y in [0.43,2.46,4.23]:
		_box(Vector3(0,y,0),Vector3(9.45,0.235,0.36),IRON)
		_box(Vector3(0,y+0.116,0),Vector3(9.45,0.035,0.375),EDGE)
	for s in [-1,1]:
		var x: float = s*4.75
		_box(Vector3(x,2.85,0),Vector3(0.44,5.7,0.59),IRON)
		for i in 7:
			_box(Vector3(x,0.3+i*0.88,0),Vector3(0.5,0.17,0.71),EDGE)
		_rod(Vector3(0,6,0),Vector3(4.55*s,4.42,0),0.112,BRASS)
		for z in [-0.24,0.24]:
			_rod(Vector3(0,2.46,z),Vector3(x,0.45,z),0.093,EDGE)
			_rod(Vector3(0,2.46,z),Vector3(x,4.22,z),0.093,EDGE)
		var p := Vector3(0,2.46,0.33*s)
		_box(p,Vector3(1.25,1.25,0.13),IRON,PI/4)
		_ring(p+Vector3.BACK*0.078*s,0.58,0.04,BRASS)
		_ring(p+Vector3.BACK*0.085*s,0.48,0.023,HOT)
		_oval(p+Vector3.BACK*0.1*s,Vector3(0.155,0.155,0.025),HOT)
		_rod(p+Vector3(0,-0.34,0.106*s),p+Vector3.BACK*0.106*s,0.104,HOT,0.04)

func _threshold() -> void:
	var center := Vector3.UP*2.1
	_lamp.position = center+Vector3.BACK*0.72
	for i in 32:
		var a := i*TAU/32
		var d := _rad(a)
		_box(center+d*2.18,Vector3(0.46+0.08*sin(i*7),0.407,0.58),ROCK if i%2 else IRON,a)
		for s in [-1,1]:
			var p: Vector3 = center+d*2.18+Vector3.BACK*0.3*s
			_box(p,Vector3(0.19,0.19,0.044),BRASS,a+PI/4)
			_box(p+Vector3.BACK*0.023*s,Vector3(0.104,0.104,0.023),HOT,a+PI/4)
		if i%2==0 and d.y> -0.75:
			_rod(center+d*2.32,center+d*(2.73+0.28*cos(i*PI/2)),0.135,BRASS,0,5)
	for r in [1.86,1.97,2.4]:
		_ring(center,r,0.047 if r>2 else 0.026,BRASS if r>2 else HOT)
	for s in [-1,1]:
		for i in 4:
			_box(Vector3(s*1.85,0.17+i*0.34,0),Vector3(1.25-i*0.19,0.34,1.22-i*0.17),ROCK)
	var veil := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE*4.04
	veil.mesh = quad
	veil.position = center
	var mist := ShaderMaterial.new()
	mist.shader = Shader.new()
	mist.shader.code = """shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D grain_map : repeat_enable, filter_linear_mipmap;
void fragment(){
    vec2 p = UV*2.0-1.0;
    float r = length(p);
    if(r>1.0) discard;
    float a = r*4.1 - TIME*0.37;
    vec2 q = mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*p;
    float n = texture(grain_map,q*0.41 + TIME*0.028).r;
    float waves = pow(abs(sin(r*17.0 - TIME*1.9 + n*4.0)),6.0);
    ALBEDO = vec3(0.017,0.006,0.04)+vec3(0.46,0.145,1.0)*(pow(r,4.0)*(n+waves)+n*n*0.36)+vec3(1.0,0.72,1.0)*pow(r,35.0)*2.0;
}"""
	mist.set_shader_parameter('grain_map',grain)
	veil.material_override = mist
	add_child(veil)
