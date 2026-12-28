extends Node3D
## Origin at floor level. The seal faces +Z. Gameplay owns passage and interaction.
var kind: int = 0
var active: bool = false

const IRON = Color("302937")
const SLATE = Color("605b70")
const GOLD = Color("d8954c")
const IVORY = Color("ffe4a4")
const BRIAR = Color("642034")
const RUBY = Color("ff1640", 0.9)
const SUN = Color("ffae25", 0.94)
const ICE = Color("72faff", 0.88)
const VIOLET = Color("b665ff", 0.85)
const PEARL = Color("fff5c9", 0.95)
const U = Vector3.UP
const X = Vector3.RIGHT
const Z = Vector3.BACK
var _batch: SurfaceTool
var _metal: ShaderMaterial
var _pane: ShaderMaterial
var _parts: Array[Node3D] = []
var _time := 0.0
var _open := 0.0

func _ready() -> void:
	# Each rigid assembly is one surface. Vertex alpha encodes the enchanted inlay.
	_metal = ShaderMaterial.new()
	_metal.shader = Shader.new()
	_metal.shader.code = """shader_type spatial;
	render_mode cull_disabled;
	uniform float power = 0.0;
	void fragment(){
		float fire = 1.0-step(.99,COLOR.a);
		vec3 tint = pow(COLOR.rgb, vec3(2.2));
		ALBEDO = tint;
		METALLIC = .36;
		ROUGHNESS = .38;
		EMISSION = tint*(.11+fire*(1.25+power+.2*sin(TIME*3.0+VERTEX.y*2.0)));
	}"""
	_begin()
	match kind:
		0: _gate()
		1: _clock()
		2: _glass(false)
		3: _lever()
		4: _glass(true)
		5: _relic()
	_batch = null
	_open = float(active)
	_pose()
	set_process(kind in [1,4,5])

func activate() -> void:
	if active: return
	active = true
	set_process(true)

func _process(delta: float) -> void:
	_time += delta
	if active and _open < 1.0:
		_open = minf(1.0, _open + delta * (2.2 if kind == 3 else .84))
	_pose()
	if _open == 1.0 and kind in [0,2,3]: set_process(false)

func _pose() -> void:
	var t := smoothstep(0.0,1.0,_open)
	_metal.set_shader_parameter("power", t*.7 + sin(t*PI)*2.0)
	if _pane: _pane.set_shader_parameter("opening",t)
	match kind:
		0:
			for i in 2:
				_parts[i].scale.x = 1.0-.86*t
				_parts[i].position.x = (2*i-1)*2.58*t
			_parts[2].rotation.z = t*PI
			_parts[2].scale = Vector3.ONE*maxf(.001,1.0-t*2.4)
			_parts[2].visible = t < .42
		1:
			_parts[0].position.y = 2.47+.07*sin(_time*2)
			_parts[0].rotation.z = PI*t
		2: _parts[0].rotation.z = t*PI*.5
		3:
			_parts[0].rotation.x = -.62+1.55*t
			_parts[1].position.y = -.12*t
		4:
			for i in 2: _parts[i].rotation.z = (1-2*i)*(_time*(.32+i*.14)+t*2.0)
		5:
			_parts[0].position.y = 1.92+.095*sin(_time*2.4)+t*.9
			_parts[0].rotation.y = .55*sin(_time*1.6)+TAU*t
			_parts[0].rotation.z = -.38+.14*cos(_time*1.7)

func _begin() -> void:
	_batch = SurfaceTool.new()
	_batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	_batch.set_material(_metal)

func _finish(at := Vector3.ZERO, moving := false) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = _batch.commit()
	node.position = at
	add_child(node)
	if moving: _parts.append(node)
	_begin()
	return node

func _tri(a: Vector3,b: Vector3,c: Vector3,col: Color) -> void:
	_batch.set_color(col)
	_batch.set_normal((c-a).cross(b-a).normalized())
	_batch.add_vertex(a)
	_batch.add_vertex(b)
	_batch.add_vertex(c)

# Clockwise tapered sections, including caps for freestanding stonework.
func _rod(a: Vector3,b: Vector3,r: float,s: float,col: Color,n := 6,caps := false) -> void:
	var d := (b-a).normalized()
	var e := d.cross(Z if absf(d.z)<.95 else X).normalized()
	var f := d.cross(e)
	var v := e
	for i in range(1,n+1):
		var w := e*cos(TAU*i/n)+f*sin(TAU*i/n)
		if r>0: _tri(a+r*v,b+s*v,a+r*w,col)
		if s>0: _tri(a+r*w,b+s*v,b+s*w,col)
		if caps:
			_tri(a,a+r*v,a+r*w,col)
			_tri(b,b+s*w,b+s*v,col)
		v = w

func _gem(p: Vector3,r: float,h: float,col: Color) -> void:
	_rod(p,p+U*h,r,0,col)
	_rod(p,p-U*h,r,0,col)

func _ring(p: Vector3,x: Vector3,y: Vector3,r: float,col: Color,n := 36) -> void:
	var a := p+x
	for i in range(1,n+1):
		var b := p+x*cos(TAU*i/n)+y*sin(TAU*i/n)
		_rod(a,b,r,r,col,5)
		a = b

func _base(glow: Color) -> void:
	_rod(Vector3.ZERO,U*.18,.96,.87,SLATE,8,true)
	_rod(U*.18,U*.32,.87,.61,IRON,8,true)
	_rod(U*.3,U*.36,.7,.68,GOLD,8,true)
	_rod(U*.36,U*.94,.6,.46,SLATE,8,true)
	_rod(U*.94,U*1.14,.49,.84,IRON,8,true)
	_rod(U*1.14,U*1.2,.84,.81,GOLD,8,true)
	_rod(U*1.2,U*1.24,.72,.71,glow,16,true)
	for i in 8:
		var v := X.rotated(U,TAU*i/8)
		_rod(v*.62+U*.32,v*.5+U*.98,.09,.05,IRON,4)
		_gem(v*.59+U*.65,.066,.2,glow)

func _gate() -> void:
	for side in [-1.0,1.0]:
		var foot: Vector3 = X*side*2.67
		_rod(foot,foot+U*5.35,.33,.21,IRON,8,true)
		for y in [.18,1.0,4.9,5.3]:
			_rod(foot+U*y,foot+U*(y+.09),.33,.33,GOLD,8,true)
		var a := foot+U*5.3
		for i in range(1,13):
			var angle := i*PI/24
			var b := foot*cos(angle)+U*(5.3+1.48*sin(angle))
			_rod(a,b,.22,.22,IRON,8)
			_rod(a+Z*.215,b+Z*.215,.04,.04,GOLD)
			a = b
		for j in 5:
			var start: Vector3 = X*side*(.22+j*.49)
			var high := 6.65-.067*j*j
			_rod(start,start+U*high,.103,.064,IRON,6,true)
			for k in 2:
				a = start+U*.09
				for i in range(1,19):
					var phase := i*.87+k*PI+j
					var b := start+U*(high*i/18)+X*.22*sin(phase)+Z*.17*cos(phase)
					_rod(a,b,.079,.071,BRIAR if k else IRON,5)
					if i%2==k:
						var tip := b+Vector3(.36*cos(phase),.33,.19)
						_rod(b,tip,.109,0,GOLD if i%5==0 else BRIAR,5)
						if i%3==0: _gem(b+Z*.09,.067,.115,RUBY)
					a = b
		for h in [1.0,5.1]:
			_rod(U*h,foot+U*h,.105,.105,GOLD,6,true)
			_rod(foot+U*h+Z*.28,U*3.13+Z*.34,.066,.066,RUBY)
		_finish(Vector3.ZERO,true)
	for r in [.63,.84,1.04]: _ring(Vector3.ZERO,X*r,U*r,.043,GOLD if r!=.84 else RUBY)
	for i in 12:
		var v := U.rotated(Z,i*PI/6)
		_rod(v*.89,v*(1.45 if i%3==0 else 1.17),.12,0,GOLD)
	_rod(-Z*.08,Z*.02,.62,.62,IRON,12,true)
	_gem(Z*.12,.34,.76,RUBY)
	_gem(Z*.41,.112,.43,IVORY)
	_finish(U*3.13+Z*.55,true)

func _clock() -> void:
	_base(SUN)
	for side in [-1,1]:
		var p: Vector3 = X*side*.99+U*2.47
		_rod(X*side*.49+U*1.2,p,.15,.07,GOLD,8)
		_rod(p,p+U*.72,.12,0,IRON)
		_gem(p,.15,.25,SUN)
		_rod(p,X*side*.69+U*2.47,.05,.05,GOLD)
	_ring(U*2.47-Z*.5,X*1.14,U*1.14,.031,SUN,56)
	for i in 24:
		var v := U.rotated(Z,i*PI/12)
		_rod(U*2.47-Z*.5+v*.98,U*2.47-Z*.5+v*1.14,.013,.027,GOLD)
	_finish()
	for side in [-1,1]:
		var v: Vector3 = U*side
		_rod(v*.81,v*.92,.63,.68,GOLD,20,true)
		_rod(v*.92,v*.98,.61,.51,IRON,20,true)
		_rod(v*.98,v*1.01,.51,.49,SUN,20,true)
		for i in 12:
			var d := X.rotated(U,TAU*i/12)
			_rod(d*.065,d*.48+v*.61,.013,.019,IVORY)
			_rod(d*.48+v*.61,d*.49+v*.81,.019,.016,IVORY)
		if side>0:
			_rod(v*.04,v*.63,.035,.446,RUBY,20,true)
		else:
			_rod(v*.55,v*.81,.37,.47,RUBY,20,true)
			_rod(v*.48,v*.55,.015,.37,RUBY,20,true)
	_rod(U*.06,-U*.52,.031,.016,RUBY)
	for side in [-1,1]: _rod(X*side*.57-U*.84,X*side*.57+U*.84,.037,.037,GOLD)
	_ring(Vector3.ZERO,X*.7,U*.7,.026,GOLD)
	var body := _finish(U*2.47,true)
	var shell := StandardMaterial3D.new()
	shell.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shell.albedo_color = Color(1,.69,.28,.19)
	shell.roughness = .09
	shell.rim_enabled = true
	for side in [-1,1]:
		_rod(Vector3.ZERO,U*side*.62,.065,.5,IVORY,24)
		_rod(U*side*.62,U*side*.82,.5,.5,IVORY,24)
	var bulb := _finish()
	bulb.reparent(body,false)
	bulb.material_override = shell
	bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _glass(portal: bool) -> void:
	var center := U*(2.215 if portal else 2.42)
	var glow := VIOLET if portal else ICE
	var rim := Vector3(1.11,1.97,0)
	_ring(center,X*1.19,U*2.05,.132,IRON,64)
	_ring(center+Z*.085,X*1.255,U*2.11,.038,GOLD,64)
	_ring(center+Z*.13,X*1.105,U*1.966,.031,glow,64)
	for i in 32:
		var v := U.rotated(Z,TAU*i/32)
		var a := center+rim*v+Z*.137
		_rod(a,a+v*(.32 if i%4==0 and i!=16 else .17),.073,0,GOLD,5)
		if i%4==0: _gem(a+v*.125,.077,.12,glow)
	if not portal:
		for side in [-1,1]:
			var p: Vector3 = X*side*.87
			_rod(p,p+U*.21,.41,.3,SLATE,8,true)
			_rod(p+U*.21,p+U*1.39,.23,.073,GOLD)
			_rod(p+U*.47,center-U*1.97,.093,.075,IRON)
			for i in 3:
				var a: Vector3 = center+U*2.02+X*side*.18*i
				_rod(a,a+U*(.58-.13*i)+X*side*.22,.127,0,GOLD)
		# Star fracture with branching silvered edges.
		var hit := center+Vector3(.43,.28,.045)
		for i in 8:
			var v := X.rotated(Z,TAU*i/8+.22)
			var a := hit
			for j in range(1,13):
				var b := hit+v*.17*j+v.cross(Z)*.054*sin(4*j+i)
				if ((b-center)/Vector3(1.11,1.97,1)).length()>1.03: break
				_rod(a,b,.014,.01,IRON,4)
				_rod(a+Z*.015,b+Z*.015,.006,.005,ICE,4)
				if j==2: _rod(b,b+v.rotated(Z,.8)*.21,.011,0,ICE)
				a = b
	_finish()
	if portal:
		for layer in 2:
			for i in 48:
				var v := U.rotated(Z,TAU*i/48+.12*sin(i))
				var a := v*(.67+.53*absf(sin(i*2.37)))+Z*(.21+.25*sin(i*1.61))
				var wing := v.cross(Z)*(.04+.074*absf(cos(i)))
				for s in [-1,1]: _tri(a,a+wing*s+v*.06,a-v*.034+Z*.026,IRON if i%3 else VIOLET)
			_finish(center,true)
	else:
		for i in 4:
			var v := U.rotated(Z,i*PI/2)
			_rod(v*.09,v*.39,.067,0,ICE)
		_ring(Vector3.ZERO,X*.2,U*.2,.022,GOLD)
		_finish(center+U*2.1+Z*.24,true)
	var face := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(2.26,3.99)
	face.mesh = quad
	face.position = center
	_pane = ShaderMaterial.new()
	_pane.shader = Shader.new()
	_pane.shader.code = GLASS_SHADER
	_pane.set_shader_parameter("void_gate",portal)
	face.material_override = _pane
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(face)

const GLASS_SHADER = """shader_type spatial;
render_mode cull_disabled;
uniform bool void_gate;
uniform float opening;
float oval(vec2 p,vec2 size){return 1.0-smoothstep(.89,1.,length(p/size));}
void fragment(){
 vec2 p=UV*2.-1.; float r=length(p); if(r>1.) discard;
 float t=TIME; vec3 col;
 if(void_gate){
  float a=atan(p.y,p.x)+r*5.+t*.85+opening*4.;
  float sw=sin(7.*a+sin(a*3.-t)*2.+r*13.);
  float mist=sin(33.*r+sw*2.+sin(a*4.)+t*3.);
  float edge=pow(r,5.)*(.62+.28*sw+.22*mist);
  col=vec3(.021,.002,.053)+vec3(.49,.06,1.)*(edge+.14*(1.+mist)*r);
  col+=vec3(.83,.31,1.45)*exp(-55.*abs(r-.89+.03*sw));
  col*=smoothstep(.09+.52*opening,.79,r);
 }else{
  p.x+=sin(p.y*35.-t*3.)*(.012+.034*opening)+.024*sin(t+p.y*7.);
  p.y+=.045*sin(t*1.7+r*8.);
  vec2 q=p+vec2(0.,.18); vec2 m=vec2(abs(q.x),q.y);
  float hood=oval(q-vec2(0.,.24),vec2(.62,.75));
  float shoulders=oval(q-vec2(0.,.94),vec2(.99,.58));
  float face=oval(q*vec2(1.+.77*max(q.y,0.),1.),vec2(.38,.36));
  float eyes=oval(m-vec2(.156,.004),vec2(.112,.061));
  float lips=oval(q-vec2(0.,.208),vec2(.087,.064));
  float veil=.11+.11*sin(31.*m.x+7.*sin(q.y*2.));
  float ghost=max(hood,shoulders)*veil+face*(.63-.6*eyes-.47*lips-.38*length(q));
  ghost+=oval(m-vec2(.15,.005),vec2(.042,.024))*2.;
  ghost+=.6*exp(-90.*abs(m.x-.155))*step(.05,q.y)*step(q.y,.29);
  col=vec3(.025,.055,.12)+vec3(.38,1.,1.15)*ghost*(1.-.95*opening);
  col+=vec3(.3,.6,.76)*(pow(r,6.)+.36*exp(-10.*abs(p.x+.9*p.y+.39+.28*VIEW.x)));
 }
 ALBEDO=col*.24; EMISSION=col; METALLIC=.72; ROUGHNESS=.115;
}"""

func _lever() -> void:
	_rod(Vector3.ZERO,U*.19,1.04,.97,IRON,8,true)
	_rod(U*.19,U*.25,.96,.93,GOLD,8,true)
	var pivot := U*.79
	for s in [-1,1]:
		var a: Vector3 = X*s*.45
		_rod(a+U*.25,a+pivot,.31,.176,SLATE,6,true)
		_rod(a+pivot,a*1.63+pivot,.22,.15,GOLD,10,true)
		_gem(a*1.63+pivot,.116,.164,SUN)
	_rod(-X*.49+pivot,X*.49+pivot,.19,.19,IRON,12,true)
	_finish()
	_rod(Vector3.ZERO,U*1.31,.107,.076,GOLD,8,true)
	_rod(-X*.57+U*1.29,X*.57+U*1.29,.135,.135,BRIAR,12,true)
	for s in [-1,1]:
		_rod(X*s*.39+U*1.29,X*s*.53+U*1.29,.16,.16,SUN,10,true)
	for i in 9:
		var v := (Z if i%2 else X)*.062
		_ring(X*.56+U*(1.29-.124*i),v,U*.092,.021,GOLD if i%2 else SLATE,10)
	_gem(X*.56+U*.19,.097,.16,SUN)
	_finish(pivot,true)
	_rod(U*.34,U*.41,.85,.81,SLATE,8,true)
	_ring(U*.419,X*.71,Z*.71,.031,SUN)
	_finish(Vector3.ZERO,true)

func _relic() -> void:
	_base(ICE)
	for i in 6:
		var v := X.rotated(U,i*PI/3)
		var a := v*.76+U*1.15
		_rod(a,a+v*.13+U*.48,.112,0,GOLD)
		_gem(a+v*.13+U*.48,.047,.109,ICE)
	_ring(U*1.39,X*.55,Z*.55,.018,PEARL)
	_finish()
	_rod(-U*.77,U*.71,.03,.009,GOLD)
	for i in 21:
		var t := i/21.0
		var a := U*(-.49+1.13*t)+X*(.19*t*t)
		var b := U*(-.49+1.13*(t+.055))+X*(.19*pow(t+.055,2))
		_rod(a,b,.022,.018,PEARL)
		for s in [-1,1]:
			if (i==6 and s==1) or (i==13 and s==-1): continue
			var w: float = (.13+.18*sin(PI*pow(t,.65)))*(1.0-t*.52)
			var tip: Vector3 = a+X*s*w+U*(.27-.13*t)+Z*.075
			_tri(a,b,tip,ICE if i%4 else PEARL)
			_tri(a,tip,tip-U*.052,ICE)
	_finish(U*1.92,true)
