extends Node3D
## Set kind before entering the tree. Front is local +Z; interaction belongs to the world.
var kind = 0

const GOLD = "c8934e"
const EDGE = "ffe0a1"
const IRON = "37333b"
const STEEL = "92909a"
const INK = "19141c"
const HIDE = "572c23"
const TEAL = "234048"
const LINEN = "c2ab89"
const RED = "85212a"
static var _models := {}
static var _effects := {}
var _body: MeshInstance3D
var _light: OmniLight3D
var _power: float
var _time := 0.0
var _vertices := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _surface := PackedVector2Array()
var _indices := PackedInt32Array()
var _sphere := SphereMesh.new()
var _cube := BoxMesh.new()
var _tube := CylinderMesh.new()

func _ready() -> void:
	if kind not in range(6): return
	_body = MeshInstance3D.new()
	add_child(_body)
	if not _models.has(kind):
		_sphere.radial_segments = 10
		_sphere.rings = 5
		_tube.radial_segments = 10
		_tube.rings = 0
		match kind:
			0: _shrine()
			1: _journal()
			2: _chest()
			3: _lark()
			4: _gate()
			5: _stain()
		_models[kind] = _bake()
	_body.mesh = _models[kind]
	match kind:
		0:
			_lamp(Vector3(0,.72,.14),"ff7426",3.6,2.2)
			_aura(Vector3(0,.76,-.09),Vector2(1.25,1.44),0)
		1:
			_lamp(Vector3(0,.48,.24),"ffbb47",1.45,.27)
			_aura(Vector3(0,.46,-.08),Vector2(.98,1.1),1)
		2:
			_lamp(Vector3(0,.51,.49),"95deff",1.8,.48)
			_aura(Vector3(0,.46,.394),Vector2(1.76,.56),2)
		3:
			_lamp(Vector3(.39,.955,.39),"ffb657",2.35,.74)
			_aura(Vector3(.39,.955,.405),Vector2(.68,.74),3)
		4:
			_lamp(Vector3(0,1.36,0),"ffbf51",4.6,2.1)
			_aura(Vector3(0,1.88,0),Vector2(2.5,3.76),4)
		5:
			_lamp(Vector3(0,.44,0),"ff1232",1.9,.73)
			_aura(Vector3(0,.72,0),Vector2(1.32,1.45),5)
	_process(0)

func _process(delta: float) -> void:
	_time += delta
	var wave := sin(_time*2.3)
	var flicker := .06*sin(_time*13.0)+.04*sin(_time*23.0)
	_light.light_energy = _power*(1.0+.11*wave+(flicker if kind in [0,3] else 0.0))
	if kind == 1:
		_body.position.y = .46+.044*wave
		_body.rotation = Vector3(-.34,.45*sin(_time*.86),-.12)
	elif kind == 3:
		_body.scale.y = 1.0+.003*wave

func _lamp(p: Vector3, tint: String, reach: float, power: float) -> void:
	_light = OmniLight3D.new()
	_light.position = p
	_light.light_color = Color(tint)
	_light.omni_range = reach
	_light.distance_fade_enabled = true
	_light.distance_fade_begin = 19
	_light.distance_fade_length = 7
	_power = power
	add_child(_light)

# Bake all solid parts into one indexed surface. UV encodes metalness and radiance.
func _bake() -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _vertices
	a[Mesh.ARRAY_NORMAL] = _normals
	a[Mesh.ARRAY_COLOR] = _colors
	a[Mesh.ARRAY_TEX_UV] = _surface
	a[Mesh.ARRAY_INDEX] = _indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = """shader_type spatial;
	varying vec3 pos;
	void vertex(){pos=VERTEX;}
	void fragment(){
		vec3 p = fract(floor(pos*330.)*.1031);
		p += dot(p,p.yzx+33.33);
		float grain=fract((p.x+p.y)*p.z);
		vec3 c = COLOR.rgb;
		if (!OUTPUT_IS_SRGB) c=pow(c,vec3(2.2));
		ALBEDO=c*(.84+.22*grain);
		METALLIC=UV.x;
		ROUGHNESS=.82-.51*UV.x+.1*grain;
		EMISSION=c*UV.y;
	}"""
	mesh.surface_set_material(0,mat)
	_vertices.clear(); _normals.clear(); _colors.clear(); _surface.clear(); _indices.clear()
	return mesh

func _tone(col: String, glow: float) -> Vector2:
	return Vector2(.68 if col in [GOLD,EDGE,IRON,STEEL] else .0,glow)

func _part(shape: PrimitiveMesh, p: Vector3, size: Vector3, b: Basis, col: String, glow: float) -> void:
	var a := shape.get_mesh_arrays()
	var base := _vertices.size()
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var tint := Color(col)
	var finish := _tone(col,glow)
	for i in vs.size():
		_vertices.append(p+b*(vs[i]*size))
		_normals.append(b*(ns[i]/size).normalized())
		_colors.append(tint); _surface.append(finish)
	for ix in a[Mesh.ARRAY_INDEX]: _indices.append(base+ix)

func _box(p: Vector3, size: Vector3, col: String, angle:=0.0, glow:=0.0, axis:=Vector3.BACK) -> void:
	_part(_cube,p,size,Basis(axis,angle),col,glow)

func _oval(p: Vector3, radii: Vector3, col: String, glow:=0.0, angle:=0.0) -> void:
	_part(_sphere,p,radii*2,Basis(Vector3.BACK,angle),col,glow)

func _rod(a: Vector3,b: Vector3,r: float,col: String,glow:=0.0) -> void:
	var rot := Basis(Quaternion(Vector3.UP,(b-a).normalized()))
	_part(_tube,(a+b)*.5,Vector3(r*2,a.distance_to(b)*.5,r*2),rot,col,glow)

func _ring(p: Vector3,r: float,width: float,col: String,glow:=0.0,stretch:=1.0) -> void:
	for i in 24:
		var a := i*TAU/24
		var b := (i+1)*TAU/24
		_rod(p+Vector3(cos(a),sin(a)*stretch,0)*r,p+Vector3(cos(b),sin(b)*stretch,0)*r,width,col,glow)

func _shrine() -> void:
	_rod(Vector3(0,0,0),Vector3(0,.105,0),.665,"302931")
	_rod(Vector3(0,.104,0),Vector3(0,.125,0),.57,"ff4710",1.35)
	for i in 18:
		var a := TAU*i/18
		var d := Vector3(sin(a),0,cos(a))
		_box(d*.67+Vector3(0,.103,0),Vector3(.218,.2+.01*sin(i),.18),["514752","6a605c","443c42"][i%3],a,0,Vector3.UP)
		_box(d*.766+Vector3(0,.112,0),Vector3(.022,.12,.012),GOLD,a,0,Vector3.UP)
		if i%3==0:
			_rod(d*.56+Vector3(0,.135,0),d*.14+Vector3(0,.36,0),.074,INK)
			_rod(d*.56+Vector3(0,.177,0),d*.14+Vector3(0,.406,0),.026,"ff5211",1.1)
	for i in 62:
		var a := i*2.4
		var r := .52*sqrt(i/62.0)
		_oval(Vector3(sin(a)*r,.21-.15*r+.04*sin(i),cos(a)*r),Vector3(.096,.069,.085),[INK,"5c2017","ff530b","b82908"][i%4],.85 if i%4>=2 else 0)
	_box(Vector3(0,.84,.04),Vector3(.128,1.13,.054),STEEL)
	_box(Vector3(0,.88,.04),Vector3(.068,1.04,.073),IRON)
	_box(Vector3(0,1.03,.04),Vector3(.012,.65,.08),"ff9f38",0,1.8)
	for side in [-1,1]:
		var d := float(side)
		_rod(Vector3(0,1.41,.04),Vector3(.28*d,1.465,.04),.034,GOLD)
		_rod(Vector3(.28*d,1.465,.04),Vector3(.36*d,1.56,.04),.023,EDGE)
		_box(Vector3(.28*d,1.465,.04),Vector3(.074,.074,.08),GOLD,PI/4)
		_rod(Vector3(.14*d,1.43,.04),Vector3(.06*d,1.29,.04),.017,GOLD)
	_rod(Vector3(0,1.42,.04),Vector3(0,1.81,.04),.04,HIDE)
	for i in 8: _oval(Vector3(0,1.49+i*.042,.04),Vector3(.048,.011,.048),GOLD)
	for y in [1.41,1.84]:
		_box(Vector3(0,y,.04),Vector3(.13,.13,.117),GOLD,PI/4)
		_box(Vector3(0,y,.04),Vector3(.075,.075,.13),"ff5422",PI/4,1.4)

func _journal() -> void:
	_box(Vector3.ZERO,Vector3(.35,.461,.088),LINEN,0,.24)
	for i in 6: _box(Vector3(0,0,i*.014-.036),Vector3(.353,.465,.002),GOLD)
	for side in [-1,1]:
		var d := float(side)
		_box(Vector3(0,0,d*.056),Vector3(.384,.5,.024),HIDE)
		_box(Vector3(.009,0,d*.069),Vector3(.325,.454,.004),GOLD,0,.65)
		_box(Vector3(.009,0,d*.072),Vector3(.313,.442,.004),"743e2c")
		_ring(Vector3(.009,0,d*.076),.09,.006,EDGE,.95)
		for j in 8:
			var a := j*PI/4
			_box(Vector3(.009-.093*sin(a),.093*cos(a),.077*d),Vector3(.008,.067 if j%2 else .114,.009),GOLD,a,.85)
		_box(Vector3(.009,0,.078*d),Vector3(.084,.084,.012),EDGE,PI/4,1.55)
		_oval(Vector3(.009,0,.085*d),Vector3(.028,.04,.012),RED)
		for y in [-.218,.218]:
			_box(Vector3(.16*d,y,0),Vector3(.06,.06,.152),GOLD,0,.32)
			_oval(Vector3(.16*d,y,.077),Vector3(.01,.01,.005),EDGE,.75)
	_rod(Vector3(-.173,-.25,0),Vector3(-.173,.25,0),.068,"482321")
	for y in [-.21,-.16,.16,.21]: _rod(Vector3(-.173,y,0),Vector3(-.173,y+.018,0),.073,GOLD, .5)
	_box(Vector3(.069,-.267,0),Vector3(.042,.126,.007),RED,-.1)

func _chest() -> void:
	_box(Vector3(0,.265,0),Vector3(1.15,.401,.68),INK)
	for i in 4: _box(Vector3(0,.118+i*.094,0),Vector3(1.167,.086,.71),[HIDE,"6e3727"][i%2])
	_rod(Vector3(-.565,.492,0),Vector3(.565,.492,0),.342,HIDE)
	for i in 11:
		var a := PI*(i+.5)/11
		_box(Vector3(0,.492+.34*sin(a),.34*cos(a)),Vector3(1.16,.092,.03),[HIDE,"713f2e"][i%2],-a,0,Vector3.RIGHT)
	for x in [-.54,-.318,.318,.54]:
		_box(Vector3(x,.266,0),Vector3(.081,.41,.752),IRON)
		_box(Vector3(x,.058,0),Vector3(.117,.116,.776),GOLD)
		for i in 12:
			var a := PI*(i+.5)/12
			_box(Vector3(x,.492+.363*sin(a),.363*cos(a)),Vector3(.081,.099,.032),IRON,-a,0,Vector3.RIGHT)
			_oval(Vector3(x,.492+.38*sin(a),.38*cos(a)),Vector3(.017,.017,.017),GOLD)
		for y in [.155,.28,.389]: _oval(Vector3(x,y,.377),Vector3(.02,.02,.012),GOLD)
	for y in [.109,.421,.503]: _box(Vector3(0,y,0),Vector3(1.203,.047,.758),GOLD)
	_box(Vector3(0,.462,0),Vector3(1.19,.028,.748),"73ccff",0,2.2)
	for side in [-1,1]:
		_box(Vector3(0,.447,.393*side),Vector3(.24,.24,.038),IRON,PI/4)
		_box(Vector3(0,.447,.416*side),Vector3(.177,.177,.015),GOLD,PI/4)
		_oval(Vector3(0,.467,.43*side),Vector3(.044,.044,.015),"81deff",2.1)
		_box(Vector3(0,.418,.43*side),Vector3(.028,.08,.014),INK)

# Horizontal sections: elevation, width radius, depth radius, forward bias.
func _drape(rows: Array, col: String, fold:=0.0, opening:=0.0) -> void:
	var start := _vertices.size()
	var count := 48
	for j in rows.size():
		var row: Array = rows[j]
		for i in count+1:
			var a := opening+(TAU-2*opening)*i/count
			var f: float = 11*a+row[0]*2.8
			var w := 1.0+fold*sin(f)
			var point := Vector3(row[1]*sin(a)*w,row[0],row[3]+row[2]*cos(a)*w)
			_vertices.append(point)
			var slope := fold*9*cos(f)
			_normals.append(Vector3(sin(a)-slope*cos(a),.1,cos(a)+slope*sin(a)).normalized())
			_colors.append(Color(col).darkened(fold*(1-sin(f))*1.55))
			_surface.append(_tone(col,0))
			if i>0 and j>0:
				var k := start+j*(count+1)+i
				_indices.append_array([k-count-2,k-1,k,k-count-2,k,k-count-1])
	if opening>0:
		for i in [0,count]:
			for j in range(1,rows.size()):
				var k: int = start+j*(count+1)+i
				_rod(_vertices[k-count-1],_vertices[k],.008,GOLD)

func _lark() -> void:
	var skin := "be8060"
	_drape([[.075,.29,.21,0],[.12,.29,.21,0],[.55,.225,.178,0],[.98,.164,.122,0],[1.25,.215,.15,0],[1.379,.222,.123,0],[1.44,.085,.09,0]],TEAL,.072)
	_drape([[.15,.316,.225,-.014],[.63,.26,.19,-.02],[1.19,.24,.16,-.036],[1.375,.294,.19,0],[1.46,.16,.146,0]],"1c2934",.088,.77)
	_drape([[.98,.195,.159,0],[1.064,.188,.156,0]],HIDE)
	_drape([[1.205,.292,.207,0],[1.24,.296,.21,0],[1.395,.267,.188,0],[1.477,.144,.148,0]],TEAL,.055)
	_drape([[1.201,.293,.208,0],[1.219,.299,.214,0]],GOLD,.055)
	_box(Vector3(0,.715,.193),Vector3(.198,.566,.023),LINEN)
	for x in [-.088,.088]:
		_box(Vector3(x,.715,.206),Vector3(.006,.56,.003),HIDE)
	for i in 5:
		_box(Vector3(0,.47+.016*i,.206),Vector3(.185,.004,.003),GOLD)
	_box(Vector3(0,.722,.209),Vector3(.045,.183,.008),RED)
	_box(Vector3(0,.753,.209),Vector3(.132,.041,.009),RED)
	_box(Vector3(0,1.027,.166),Vector3(.105,.079,.035),GOLD)
	_box(Vector3(0,1.027,.187),Vector3(.066,.047,.011),HIDE)
	_oval(Vector3(-.168,.942,.149),Vector3(.094,.103,.067),HIDE)
	_box(Vector3(-.168,.979,.211),Vector3(.145,.048,.017),"784335")
	_oval(Vector3(-.168,.957,.225),Vector3(.014,.014,.008),GOLD)
	for i in 3:
		var x := .09+.046*i
		_rod(Vector3(x,.895,.154),Vector3(x,1.011,.154),.02,["6d2431","47676a","966235"][i])
		_rod(Vector3(x,1.01,.154),Vector3(x,1.047,.154),.014,LINEN)
		_rod(Vector3(x,.959,.154),Vector3(x,.977,.154),.023,GOLD)
	for side in [-1,1]:
		var d := float(side)
		_oval(Vector3(d*.114,.066,.06),Vector3(.096,.066,.172),"291f21")
		var elbow := Vector3(.288*d,1.045,.035)
		var wrist := Vector3(.39,1.207,.34) if d>0 else Vector3(-.277,.85,.168)
		_rod(Vector3(.212*d,1.33,0),elbow,.095,TEAL)
		_oval(elbow,Vector3(.095,.099,.095),TEAL)
		_rod(elbow,wrist,.069,"334c50")
		for i in 7:
			_rod(elbow.lerp(wrist,.32+.09*i),elbow.lerp(wrist,.40+.09*i),.075-.002*i,LINEN if i<6 else HIDE)
		_oval(wrist,Vector3(.05,.061,.058),HIDE)
		for i in 4: _oval(wrist+Vector3(-.024*d,.04-.021*i,.036),Vector3(.035,.013,.029),"754333")
		_rod(Vector3(.177*d,1.36,.156),Vector3(0,1.282,.209),.006,GOLD)
	_ring(Vector3(0,1.276,.214),.039,.008,GOLD)
	_box(Vector3(0,1.272,.217),Vector3(.039,.039,.014),RED,PI/4)
	# Cowl, lining and a tapered jaw beneath the brow.
	_oval(Vector3(0,1.576,-.025),Vector3(.166,.195,.167),INK)
	_drape([[1.391,.192,.174,0],[1.483,.155,.169,0],[1.61,.158,.195,-.007],[1.71,.149,.198,-.006],[1.771,.109,.151,-.021],[1.81,.008,.012,-.053]],TEAL,.046,.66)
	_oval(Vector3(0,1.708,-.005),Vector3(.15,.099,.171),TEAL)
	_oval(Vector3(0,1.686,.117),Vector3(.123,.043,.076),"162c33")
	_drape([[1.446,.02,.024,.109],[1.464,.051,.065,.085],[1.505,.081,.083,.067],[1.557,.098,.095,.056],[1.59,.096,.093,.052],[1.619,.099,.106,.05],[1.68,.094,.086,.05]],skin)
	for side in [-1,1]:
		var d := float(side)
		_oval(Vector3(d*.04,1.579,.139),Vector3(.027,.009,.007),"704435",0,d*.12)
		_oval(Vector3(d*.039,1.58,.143),Vector3(.018,.005,.005),LINEN)
		_oval(Vector3(d*.038,1.58,.148),Vector3(.006,.006,.003),INK)
		_rod(Vector3(d*.017,1.596,.154),Vector3(d*.065,1.604,.131),.006,"392528")
		_oval(Vector3(d*.013,1.536,.154),Vector3(.009,.006,.008),"a26550")
		_oval(Vector3(d*.087,1.548,.099),Vector3(.016,.106,.022),"675046",0,d*.104)
	_oval(Vector3(0,1.562,.15),Vector3(.012,.036,.014),skin)
	_oval(Vector3(0,1.541,.161),Vector3(.014,.012,.012),skin)
	_oval(Vector3(0,1.504,.15),Vector3(.03,.005,.004),"713431")
	_oval(Vector3(0,1.498,.15),Vector3(.021,.005,.005),"a65549")
	var c := Vector3(.39,.955,.39)
	_ring(c+Vector3(0,.188,0),.055,.009,GOLD)
	_rod(c-Vector3(0,.092,0),c+Vector3(0,.092,0),.076,"ffb64d",1.75)
	for d in [-1,1]:
		_rod(c+Vector3(0,.09*d,0),c+Vector3(0,.117*d,0),.107,IRON)
		_rod(c+Vector3(0,.117*d,0),c+Vector3(0,.14*d,0),.074,GOLD)
	for i in 6:
		var q := c+Vector3(sin(i*PI/3),0,cos(i*PI/3))*.088
		_rod(q-Vector3(0,.095,0),q+Vector3(0,.095,0),.009,GOLD)

func _gate() -> void:
	for side in [-1,1]:
		var d := float(side)
		for i in 3:
			var x := d*(1.01+.193*i)
			var h := 2.65-.464*i
			_box(Vector3(x,h*.5,0),Vector3(.186,h,.37),"49404a")
			_box(Vector3(x,h*.47,0),Vector3(.104,h*.89,.396),INK)
			_box(Vector3(x,h*.47,0),Vector3(.019,h*.86,.4),GOLD,0,.69)
			for y in [.18,.31,h-.23,h-.119]:
				_box(Vector3(x,y,0),Vector3(.238,.064,.475),GOLD if y>.22 else IRON)
			_box(Vector3(x,h,0),Vector3(.187,.187,.41),GOLD,PI/4)
			_oval(Vector3(x,h+.188,0),Vector3(.067,.285,.08),IRON)
		var prev := Vector3(d*1.01,2.19,0)
		for i in range(1,19):
			var t := i/18.0
			var q := Vector3(d*1.01*(1-t*t),2.19+1.56*t,0)
			_rod(prev,q,.131,IRON)
			for z in [-.126,.126]: _rod(prev+Vector3(0,0,z),q+Vector3(0,0,z),.032,GOLD)
			_rod(prev-Vector3(d*.129,.062,0),q-Vector3(d*.129,.062,0),.029,EDGE,1.45)
			if i%3==0: _box(q,Vector3(.168,.168,.293),GOLD,PI/4)
			prev=q
		_rod(Vector3(d*.881,0,0),Vector3(d*.881,2.13,0),.031,EDGE,1.4)
		for i in 10: _box(Vector3(d*1.01,.47+.169*i,0),Vector3(.065,.065,.417),EDGE,PI/4,.68)
	_ring(Vector3(0,3.716,0),.253,.029,GOLD)
	_box(Vector3(0,3.716,0),Vector3(.22,.22,.335),GOLD,PI/4)
	_box(Vector3(0,3.716,0),Vector3(.139,.139,.349),EDGE,PI/4,1.63)

func _stain() -> void:
	_oval(Vector3(0,.013,0),Vector3(.515,.013,.341),"560416",.24)
	for i in 36:
		var a := i*2.4
		var d := Vector3(sin(a),0,cos(a))
		var r := .219+.095*cos(i*5.74)
		d.z *= .72
		var size := .018+.013*sin(i*3.73)
		_part(_sphere,d*r+Vector3(0,.015,0),Vector3(.11+size,.015,.42),Basis(Vector3.UP,a),"6b0419",.12)
		_oval(d*(r+.274+.095*sin(i))+Vector3(0,.011,0),Vector3(size,.006,size*1.5),"75051d",.2)
		_oval(d*(r*.78)+Vector3(0,.024,0),Vector3(.009,.004,.021),"e40926",.58)

# A single animated veil per prop, including sparks. Only free wisps face the camera.
func _aura(center: Vector3, extent: Vector2, mode: int) -> void:
	var veil := MeshInstance3D.new()
	if not _effects.has(mode):
		var quad := QuadMesh.new()
		quad.size = extent
		var mat := ShaderMaterial.new()
		mat.shader = Shader.new()
		mat.shader.code = FX.replace("PRESET",str(mode))
		quad.material = mat
		_effects[mode] = quad
	veil.mesh = _effects[mode]
	veil.position = center
	veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(veil)

const FX = """shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;
const int mode = PRESET;
void vertex(){
	if(mode!=4 && mode!=2){
		vec3 up=normalize(MODEL_MATRIX[1].xyz);
		vec3 right=normalize(cross(up,INV_VIEW_MATRIX[2].xyz));
		MODELVIEW_MATRIX=VIEW_MATRIX*mat4(vec4(right,0.),vec4(up,0.),vec4(cross(right,up),0.),MODEL_MATRIX[3]);
	}
}
float hash(vec2 p){
	vec3 a=fract(p.xyx*vec3(.1031,.1030,.0973));
	a+=dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}
float noise2d(vec2 p){
	vec2 i=floor(p), f=fract(p); f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void fragment(){
	float t=TIME;
	float x=UV.x*2.-1., y=1.-UV.y;
	vec2 p=vec2(x,y*2.-1.);
	vec3 fire=vec3(1.,.38,.043);
	vec3 hue=vec3(1.,.64,.15);
	if(mode==2) hue=vec3(.28,.72,1.);
	if(mode==5) hue=vec3(1.,.016,.059);
	float falloff=max(0.,1.-length(p));
	vec3 rgb=hue*falloff*falloff*(.81+.14*sin(t*3.));
	if(mode==0 || mode==5){
		float speed=mode==0 ? 2.75 : 1.13;
		vec2 flow=vec2(x*3.,y*3.-t*speed);
		float n=noise2d(flow)*.63+noise2d(flow*2.7)*.27+noise2d(flow*6.1)*.1;
		float bend=x+.46*y*sin(6.*y-2.*t)+.5*(n-.5);
		float heat=1.-abs(bend)*1.18-y*1.29+(n-.5)*1.22;
		if(mode==0){
			rgb+=vec3(1.,.112,.004)*smoothstep(.0,.18,heat)+fire*smoothstep(.19,.55,heat)+vec3(1.,.93,.45)*smoothstep(.42,.88,heat);
		}else{
			float thread=abs(sin(11.*bend+5.*y+4.*n));
			rgb+=hue*(.25+pow(thread,8.)*1.55)*smoothstep(-.23,.46,heat);
			vec2 head=vec2(bend*.83,(y-.6-.042*sin(t*2.))*2.1);
			float mask=1.-smoothstep(.07,.176,length(head));
			float eyes=1.-smoothstep(.01,.039,length(vec2(abs(head.x)-.061,head.y-.01)));
			rgb+=hue*mask*.7+vec3(1.,.57,.34)*eyes;
		}
		rgb*=smoothstep(.0,.105,y)*(1.-smoothstep(.82,1.,y));
	}else if(mode==4){
		float top=max(0.,(y-.567)/.39);
		float edge=.71*(1.-top*top)-abs(x);
		float mist=noise2d(vec2(6.*x,3.*y-t*.55));
		float stream=x+(.064+.11*top)*sin(10.*y-2.*t)+.21*(mist-.5);
		float filaments=noise2d(vec2(39.*stream,4.*y-t));
		rgb=hue*(.12+.53*mist+.31*filaments+1.25*exp(-15.*abs(edge)));
		rgb+=vec3(1.,.9,.47)*(exp(-34.*abs(stream))*1.97+pow(filaments,7.)*1.4);
		rgb*=smoothstep(-.098,.013,edge);
	}
	vec2 cells=vec2(UV.x*14.,y*6.-t*.9);
	float seed=hash(floor(cells));
	vec2 star=fract(cells)-.5+vec2(.34*sin(seed*38.+t),.35*cos(seed*43.));
	star.y*=1.5;
	rgb+=hue*step(.69,seed)*(1.-smoothstep(.006,.077,length(star)))*sin(3.14159*y)*1.6;
	ALBEDO=rgb;
	ALPHA=1.-smoothstep(.83,1.,abs(x));
}
"""
