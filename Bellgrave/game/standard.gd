extends Node3D

var kind = 0
var activated := false
var _beacon: Node3D
var _frame := Transform3D.IDENTITY
var _batches := {}
var _rng := RandomNumberGenerator.new()
var _height: float
var _time := 0.0
static var _patina: ImageTexture

const OAK := Color("785136")
const TAR := Color("382821")
const IRON := Color("515459")
const EDGE := Color("969184")
const GILT := Color("d99c49")
const ROPE := Color("ad895c")
const RED := Color("772930")
const FIRE := Color("ffb94e")
const Y := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK

func _ready() -> void:
	_rng.seed = 871 + kind
	match kind:
		0: _cart()
		1: _ram()
		2: _boat()
		3: _chest()
		4: _vigil()
		5: _flag()
		_: return
	_flush(self)
	_beacon = Node3D.new()
	_beacon.name = "Beacon"
	if kind == 5: _beacon.position.x = -.759
	add_child(_beacon)
	_height = [2.13, 2.85, 2.05, 1.8, 1.97, 3.78][kind]
	_beacon.position.y = _height
	_rod(-Y*.24, Vector3.ZERO, .005, FIRE, .095, 6)
	_rod(Vector3.ZERO, Y*.19, .095, FIRE, .002, 6)
	for i in 4:
		var p := X.rotated(Y,i*PI/2)*.185
		_rod(-Y*.29,p,.011,GILT)
		_rod(p,Y*.25,.011,GILT)
	_flush(_beacon)
	var lamp := OmniLight3D.new()
	lamp.light_color = FIRE
	lamp.light_energy = 2.4
	lamp.omni_range = 3.4
	_beacon.add_child(lamp)
	_beacon.visible = not activated
	set_process(not activated)

func activate() -> void:
	activated = true
	if _beacon:
		_beacon.hide()
	set_process(false)

func _process(delta: float) -> void:
	_time += delta
	_beacon.position.y = _height + .075*sin(_time*2.5)
	_beacon.rotation.y = _time*.84

# Bake the small fittings into a handful of surfaces, not individual draw nodes.
func _flush(parent: Node3D) -> void:
	if not _patina:
		var noise := FastNoiseLite.new()
		noise.frequency = .052
		noise.fractal_octaves = 5
		var image := noise.get_seamless_image(256,256)
		image.convert(Image.FORMAT_RGB8)
		for y in 256:
			for x in 256:
				var value := clampf(.48+image.get_pixel(x,y).r*.85,.48,1.)
				image.set_pixel(x,y,Color(value,value,value))
		image.generate_mipmaps()
		_patina = ImageTexture.create_from_image(image)
	var mesh := ArrayMesh.new()
	for key in _batches:
		var st: SurfaceTool = _batches[key]
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.roughness = .84
		if key != 2:
			mat.albedo_texture = _patina
			mat.uv1_triplanar = true
			mat.uv1_scale = Vector3(.83,3.9,1.41) if kind in [0,1,2,3] else Vector3.ONE*1.55
		if key == 1:
			mat.metallic = .56
			mat.roughness = .38
		elif key == 2:
			mat.emission_enabled = true
			mat.emission = FIRE
			mat.emission_energy_multiplier = 2.6
		st.set_material(mat)
		st.index()
		st.commit(mesh)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	parent.add_child(node)
	_batches.clear()

func _face(a: Vector3,b: Vector3,c: Vector3,d: Vector3,col: Color) -> void:
	var key := 2 if col == FIRE else (1 if col in [IRON,EDGE,GILT] else 0)
	if not _batches.has(key):
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		_batches[key] = tool
	var st: SurfaceTool = _batches[key]
	st.set_color(col)
	st.set_normal((_frame.basis*((b-a).cross(d-a))).normalized())
	for v in [a,c,b,a,d,c]:
		st.add_vertex(_frame*v)

func _box(p: Vector3,size: Vector3,col: Color,axes := Basis.IDENTITY) -> void:
	var h := axes.scaled_local(size*.5)
	for i in 3:
		var u := h[(i+1)%3]
		var v := h[(i+2)%3]
		for s in [-1,1]:
			var o: Vector3 = p+h[i]*s
			_face(o-u-v*s,o+u-v*s,o+u+v*s,o-u+v*s,col)

func _axis(v: Vector3) -> Basis:
	var up := v.normalized()
	var side := up.cross(Z if abs(up.z)<.95 else X).normalized()
	return Basis(side,up,side.cross(up))

func _beam(a: Vector3,b: Vector3,w: float,h: float,col: Color) -> void:
	_box((a+b)*.5,Vector3(w,a.distance_to(b),h),col,_axis(b-a))

func _rod(a: Vector3,b: Vector3,r: float,col: Color,end := -1.,n := 12) -> void:
	var axes := _axis(b-a)
	if end < 0: end = r
	for i in n:
		var u := axes*X.rotated(Y,TAU*i/n)
		var v := axes*X.rotated(Y,TAU*(i+1)/n)
		_face(a+u*r,a+v*r,b+v*end,b+u*end,col)
		_face(a,a+v*r,a+u*r,a+u*r,col)
		_face(b,b+u*end,b+v*end,b+v*end,col)

func _oval(p: Vector3,r: Vector3,col: Color,tilt := 0.) -> void:
	var basis := Basis(X,tilt).scaled_local(r)
	for j in 8:
		var a := PI*(j/8.-.5)
		var b := a+PI/8
		for i in 12:
			var u := X.rotated(Y,i*TAU/12)
			var v := X.rotated(Y,(i+1)*TAU/12)
			_face(p+basis*(u*cos(a)+Y*sin(a)),p+basis*(v*cos(a)+Y*sin(a)),p+basis*(v*cos(b)+Y*sin(b)),p+basis*(u*cos(b)+Y*sin(b)),col)

func _wood() -> Color:
	return OAK.lightened(_rng.randf_range(0,.12)).darkened(_rng.randf_range(0,.32))

func _wheel(p: Vector3,r: float) -> void:
	for i in 24:
		var a := X.rotated(Z,i*TAU/24)
		var b := X.rotated(Z,(i+1)*TAU/24)
		_beam(p+a*(r-.06),p+b*(r-.06),.093,.105,_wood())
		_beam(p+a*(r-.012),p+b*(r-.012),.024,.12,IRON)
		if i%2 == 0: _beam(p,p+a*(r-.07),.047,.048,OAK)
	_rod(p-Z*.113,p+Z*.113,.115,TAR)
	_rod(p-Z*.129,p+Z*.129,.078,EDGE)

func _cart() -> void:
	_frame = Transform3D(Basis(X,-.37)*Basis(Z,-.19),Vector3(-.42,.6776,0))
	for i in 7:
		_box(Z*(i-3)*.167,Vector3(1.94,.09,.163),_wood())
	for s in [-1,1]:
		_box(Vector3(.8,-.09,s*.39),Vector3(2.88,.095,.09),OAK)
		for x in [-.88,.81]:
			_box(Vector3(x,.29,s*.58),Vector3(.082,.72,.085),TAR)
			for y in [.15,.36,.56]:
				_rod(Vector3(x,y,s*.6),Vector3(x,y,s*.641),.024,EDGE)
		for i in 3:
			_box(Vector3(0,.145+i*.2,s*.534),Vector3(1.93,.178,.061),_wood())
			_box(Vector3(-.92,.145+i*.2,0),Vector3(.07,.178,1.04),_wood())
	_rod(Vector3(-.3,-.3755,-.54),Vector3(-.3,-.3755,.77),.075,TAR)
	for z in [-.39,.39]:
		_box(Vector3(-.3,-.24,z),Vector3(.18,.41,.12),IRON)
	_wheel(Vector3(-.3,-.3755,.74),.68)
	for i in 35:
		_apple(Vector3(-.72+i%7*.211,.143+.05*sin(i),-.39+floori(i/7.)*.195))
	_frame = Transform3D.IDENTITY
	# Detached wheel lying among the windfalls.
	_frame = Transform3D(Basis(X,PI/2),Vector3(.67,.129,1.13))
	_wheel(Vector3.ZERO,.65)
	_frame = Transform3D.IDENTITY
	for i in 17:
		var a := i*2.4
		_apple(Vector3(1.26+.72*cos(a)*sqrt(i/17.),.085,.86*sin(a)))
	var p := Vector3(-.86,1.24,.24)
	for i in 10:
		var t := (i+1)*.1
		var q := Vector3(-.86+1.15*t,1.24-.48*t+.59*t*t,.24+.49*t*t)
		var r := .038+.19*pow(t,4)
		_rod(p,q,.038+.19*pow(t-.1,4),GILT if i in [0,3,7,9] else ROPE,r,20)
		if i==9:
			var normal := (q-p).normalized()
			_rod(q,q+normal*.026,r+.018,GILT,-1,24)
			_rod(q+normal*.027,q+normal*.03,r-.021,TAR,-1,24)
			_rod(q+normal*.031,q+normal*.034,r*.64,FIRE,-1,24)
		p=q

func _apple(p: Vector3) -> void:
	_oval(p,Vector3(.093,.085,.093),[Color("bf2821"),Color("951a16"),Color("d76a28")][_rng.randi_range(0,2)])
	_rod(p+Y*.076,p+Y*.122+X*.016,.008,TAR,-1,5)

func _ram() -> void:
	for s in [-1,1]:
		_box(Vector3(0,.38,s*.69),Vector3(3.15,.17,.18),TAR)
		for x in [-1.06,1.06]:
			_wheel(Vector3(x,.37,s*.89),.37)
			_beam(Vector3(x,.39,s*.69),Vector3(x,2.23,0),.16,.15,OAK)
			_beam(Vector3(x*.29,.44,s*.69),Vector3(x,1.12,s*.42),.105,.105,_wood())
			_rod(Vector3(x*.71,2.13,0),Vector3(x*.71,1.24,s*.18),.032,ROPE)
		for i in 4:
			_box(Vector3(0,2.31-i*.113,s*(.105+i*.215)),Vector3(3.16,.072,.25),_wood(),Basis(X,s*.48))
	_rod(-X*1.64+Y*2.36,X*1.64+Y*2.36,.081,TAR)
	_rod(Vector3(-1.85,1,0),Vector3(1.68,1,0),.225,OAK,.26,20)
	for x in [-1.73,-.75,.75,1.44,1.62]:
		_rod(Vector3(x-.062,1,0),Vector3(x+.062,1,0),.272,IRON)
		for i in 10:
			_oval(Vector3(x,1,0)+Y.rotated(X,i*TAU/10)*.27,Vector3.ONE*.026,EDGE)
	_rod(Vector3(1.64,1,0),Vector3(2.09,1,0),.32,IRON,.208,8)
	_rod(Vector3(2.09,1,0),Vector3(2.17,1,0),.222,EDGE,-1,8)

func _boat() -> void:
	_box(Vector3(0,.055,0),Vector3(2.68,.11,.67),TAR)
	for s in [-1,1]:
		for i in 16:
			var a := (i-8)/8.
			var b := a+.125
			for j in 5:
				var u := Vector3(a*(1.79+j*.073),.09+.13*j+.23*a*a,s*(.49+j*.065)*(1-a*a))
				var v := Vector3(b*(1.79+j*.073),.09+.13*j+.23*b*b,s*(.49+j*.065)*(1-b*b))
				var axis := (v-u).normalized()
				var normal := axis.cross(Y).normalized()
				var plank := Basis(axis,normal.cross(axis),normal)
				_box((u+v)*.5,Vector3(u.distance_to(v)+.019,.157,.092),OAK.darkened(.08*j) if j<4 else TAR,plank)
				if j==4: _rod(u+Y*.08,v+Y*.08,.029,ROPE)
		for x in [-.65,.65]:
			_rod(Vector3(x,.11,0),Vector3(x,.68,s*.66),.041,TAR)
		_box(Vector3(.65*s,.48,0),Vector3(.35,.075,1.22),OAK)
		_person(Vector3(.65*s,.33,0),-.55*s,RED if s==1 else Color("486168"),s==1)
	_rod(Vector3(-1.78,.88,.39),Vector3(.85,.54,.92),.034,ROPE)
	_beam(Vector3(.77,.55,.9),Vector3(1.56,.43,1.07),.177,.045,OAK)

func _person(p: Vector3,yaw: float,cloth: Color,reach: bool) -> void:
	_frame = Transform3D(Basis(Y,yaw),p)
	var skin := Color("bf8764")
	var shawl := cloth.lightened(.16)
	_oval(Vector3(0,.174,.063),Vector3(.31,.174,.423),cloth)
	_rod(Y*.15,Y*.77+Z*.052,.261,cloth,.189,18)
	for i in 14:
		var v := X.rotated(Y,i*TAU/14)
		_rod(Y*.12+v*.24,Y*.64+v*.18,.043,cloth.darkened(.13),.019,7)
	_rod(Y*.45,Y*.506,.239,TAR,.23)
	_oval(Vector3(0,.761,.057),Vector3(.302,.145,.226),shawl)
	var head := Vector3(0,.996,.14 if not reach else .052)
	_oval(head,Vector3(.186,.227,.203),shawl,.29)
	_oval(head+Vector3(0,-.028,.115),Vector3(.142,.178,.117),TAR,.3)
	_oval(head+Vector3(0,-.043,.143),Vector3(.118,.15,.097),skin,.39)
	_oval(head+Vector3(0,-.055,.235),Vector3(.023,.04,.029),skin)
	for s in [-1,1]:
		_oval(head+Vector3(s*.049,-.031,.232),Vector3(.028,.008,.007),TAR)
		var shoulder := Vector3(.216*s,.74,.076)
		var elbow := Vector3(.24*s,.495,.285)
		var hand := Vector3(.033*s,.777,.394)
		if reach:
			elbow = Vector3(.39*s,.89,.256)
			hand = Vector3(.49*s,1.18,.363)
		_rod(shoulder,elbow,.11,cloth,.088)
		_oval(elbow,Vector3.ONE*.092,cloth)
		_rod(elbow,hand,.087,cloth,.053)
		_rod(elbow.lerp(hand,.8),hand,.066,ROPE,.054)
		_oval(hand+Y*.052,Vector3(.036,.087,.053),skin,.15)
		_oval(hand+Vector3(-s*.028,.035,.026),Vector3(.018,.044,.024),skin)
	_frame = Transform3D.IDENTITY

func _chest() -> void:
	for s in [-1,1]:
		for t in [-1,1]: _box(Vector3(.76*s,.09,.416*t),Vector3(.2,.18,.18),IRON)
	for i in 5:
		_box(Y*(.21+.119*i),Vector3(1.82,.115,1.02),_wood())
	for i in 14:
		var a := (i+.5)*PI/14
		var v := Z.rotated(X,-a)
		_box(Y*.76+v*.49,Vector3(1.83,.111,.075),RED.lightened(.035*(i%3)),Basis(X,-a))
		for x in [-.847,-.533,.533,.847]:
			_box(X*x+Y*.76+v*.54,Vector3(.099,.127,.036),IRON,Basis(X,-a))
			if i%2: _oval(X*x+Y*.76+v*.56,Vector3.ONE*.023,GILT)
	for s in [-1,1]:
		_rod(X*(s*.916)+Y*.76,X*(s*.927)+Y*.76,.503,RED,-1,28)
		_box(Vector3(.932*s,.462,0),Vector3(.035,.618,1.016),TAR)
		for z in [-.44,.44]:
			_box(Vector3(.956*s,.456,z),Vector3(.033,.614,.066),IRON)
			_rod(Vector3(.954*s,.61,z*.41),Vector3(1.024*s,.61,z*.41),.041,GILT)
		_rod(Vector3(1.024*s,.61,-.18),Vector3(1.024*s,.61,.18),.033,EDGE)
		for x in [-.847,-.533,.533,.847]:
			_box(Vector3(x,.45,.528*s),Vector3(.099,.636,.054),IRON)
			for y in [.21,.43,.66]: _oval(Vector3(x,y,.559*s),Vector3.ONE*.026,GILT)
		for y in [.16,.742]: _box(Vector3(0,y,.56*s),Vector3(1.86,.059,.04),GILT)
		_box(Vector3(0,.725,.584*s),Vector3(.309,.309,.053),GILT,Basis(Z,PI/4))
		_rod(Vector3(0,.725,.61*s),Vector3(0,.725,.63*s),.121,IRON,-1,8)
		_box(Vector3(0,.699,.635*s),Vector3(.042,.103,.018),TAR)
		for i in 5:
			var a := (i-2)*.21
			_beam(Vector3(i*.089-.178,.889,.51*s),Vector3(i*.089-.178+a*.15,1.023+.061*cos(i*PI),.48*s),.039,.046,GILT)
	for i in 23:
		var q := Vector3(_rng.randf_range(-.62,.94),0,_rng.randf_range(.65,1.02))
		_rod(q,q+Y*.018,.061,GILT)

func _vigil() -> void:
	_person(Vector3(-.82,0,.012),.83,Color("44585a"),false)
	_person(Vector3(.01,0,-.53),.03,Color("825645"),false)
	_person(Vector3(.85,0,.116),-.89,Color("5e524c"),false)
	for i in 7:
		var p := Vector3(.4*cos(i*2.4),0,.74+.28*sin(i*2.4))
		var q := p+Y*_rng.randf_range(.095,.286)
		_rod(p,q,.038,Color("d7bc88"))
		_rod(q,q+Y*.082,.023,FIRE,.001,7)
	_rod(Y*.006+Z*.73,Y*.636+Z*.73,.026,TAR)
	_rod(Vector3(-.18,.49,.73),Vector3(.18,.49,.73),.024,GILT)

func _flag() -> void:
	var foot := -X*.759
	_rod(foot,foot+Y*3.04,.066,OAK,.048)
	_rod(foot+Y*2.8,foot+Y*3.08,.065,IRON)
	_rod(foot+Y*3.08,foot+Y*3.39,.096,GILT,.001,5)
	for i in 11:
		var a := i*2.4
		_oval(foot+Vector3(.308*cos(a),.135,.28*sin(a)),Vector3(.21,.135,.182),IRON.darkened(.035*i))
	for y in [1.62,2.88]:
		for i in 5: _rod(foot+Y*(y+i*.024),foot+Y*(y+i*.024+.022),.077,ROPE)
	for j in 32:
		var length := 1.-.24*pow(j/32.,3)*_rng.randf()
		if j in [4,12,18,19,27]: length-=.19
		for i in 40:
			var a := i/40.
			var b := (i+1)/40.
			if a>=length or (j in [15,24] and i>28-j/3): continue
			var u := j/32.
			var v := (j+1)/32.
			var linen := Color("d8ccb0").darkened(.034*sin(j*5.)+.19*pow(a,4))
			if j==2 or i==2: linen=ROPE
			_face(_fold(a,u),_fold(b,u),_fold(minf(b,length),v),_fold(a,v),linen)

func _fold(t: float,h: float) -> Vector3:
	return Vector3(-.75+2.18*t-.16*h*t,2.976-1.36*h-.332*sin(t*2.2)+.08*sin(12*t+h)*t,.22*sin(10*t+h)*t+.096*sin(21*t+h*3)*sqrt(t))
