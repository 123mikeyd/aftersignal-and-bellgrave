extends Node3D
## Four wards around a road crossing. All dimensions and blockers are settlement-local.
var kind = 0
static var _meshes := {}
# Opaque finish IDs in vertex alpha (8-bit, spaced to survive quantization).
static var _weather: NoiseTexture2D
const BEAM := Color("392d27",.96)
const OAK := Color("71503a",.96)
const IRON := Color("28272a")
const STONE := Color("655e59",.90)
const PALE := Color("90816b",.90)
const BRASS := Color("9b6734")
const FIRE := Color("f18035")
const ICE := Color("6ca5b6")
const CLOTH := Color("682831",.98)
const LINEN := Color("827055",.98)
const U := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
var _frame: Transform3D
var _batch: SurfaceTool
var _mist: SurfaceTool
var _rng := RandomNumberGenerator.new()

# x, z, yaw, footprint radius, trade. Coordinates below describe the NE ward.
static func _lots(k:int, q:int) -> Array:
	var a := [8.7,-19.4,-0.16,3.45,"house"]
	var b := [15.0,-15.0,-PI/4,3.55,"house"]
	var c := [19.4,-8.7,-1.41,3.45,"house"]
	var d := [9.3,-9.3,-PI/4,1.6,"well"]
	match k:
		0:
			if q == 0: b[4] = "inn"
			if q == 2: a[4] = "market"
			d[4] = ["market","well","cart","market"][q]
		1:
			a[4] = "tower"
			c[4] = "tower"
			b = [13.95,-13.95,-PI/4,3.65,"gate"]
			d = [7.,-12.,-PI/4,1.6,"brazier"]
		2:
			a[4] = "chapel"
			c[4] = "chapel"
			b[4] = "sanctum"
			d = [12.,-7.,-PI/4,1.6,"relic"]
		3:
			d[4] = ["cargo","cart","market","cargo"][q]
			if q == 0:
				return [[13.7,-13.7,-PI/4,2.35,"wreck"],[9.6,-17.8,0,2.05,"bow"],[17.8,-9.6,0,2.05,"bow"],d]
			b[4] = "crane" if q != 2 else "inn"
			if q == 3: c[4] = "cargo"
	return [a,b,c,d]

static func solids(k:int) -> Array:
	var result := []
	for q in 4:
		for lot in _lots(k,q):
			var center := Vector3(lot[0],0,lot[1]).rotated(U,q*PI/2)
			result.append(Vector3(center.x,lot[3],center.z))
			if lot[4] == "gate":
				for side in [-1,1]:
					var p:Vector3 = center + X.rotated(U,q*PI/2+lot[2])*side*4.65
					result.append(Vector3(p.x,1.6,p.z))
	return result

func _ready() -> void:
	if not _meshes.has(kind):
		_rng.seed = 319 + kind
		_batch = SurfaceTool.new()
		_batch.begin(Mesh.PRIMITIVE_TRIANGLES)
		_mist = SurfaceTool.new()
		_mist.begin(Mesh.PRIMITIVE_TRIANGLES)
		for q in 4:
			for lot in _lots(kind,q):
				_frame = Transform3D(Basis(U,q*PI/2),Vector3.ZERO) * Transform3D(Basis(U,lot[2]),Vector3(lot[0],0,lot[1]))
				match lot[4]:
					"house","inn": _house(q,lot[4]=="inn")
					"market","cart","cargo": _trade(lot[4])
					"well": _well()
					"tower": _tower(q,lot[0]<10)
					"gate": _gate(q)
					"brazier","relic": _altar(kind==2)
					"chapel","sanctum": _spire(q,lot[4]=="sanctum")
					"crane": _crane()
					"wreck": _wreck()
		_batch.set_material(_material())
		_batch.index()
		var mesh := _batch.commit()
		if kind == 0:
			var smoke := ShaderMaterial.new()
			smoke.shader = Shader.new()
			smoke.shader.code = """shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
void vertex(){
 float t=fract(TIME*.18+COLOR.r);
 VERTEX+=vec3(t*1.55,4.8*t,.22*sin(t*7.+TIME));
 VERTEX+=INV_VIEW_MATRIX[0].xyz*(UV.x-.5)*(.7+2.1*t)+vec3(0.,(UV.y-.5)*(1.+t*2.),0.);
 COLOR.a=1.-t;
}
void fragment(){ALBEDO=vec3(.29,.26,.25); ALPHA=.34*COLOR.a*(1.-smoothstep(.04,.5,length(UV-.5)));}"""
			_mist.set_material(smoke)
			_mist.commit(mesh)
		_meshes[kind] = mesh
		_batch = null
		_mist = null
	var model := MeshInstance3D.new()
	model.mesh = _meshes[kind]
	add_child(model)

# Vertex alpha selects the finish: rough plaster/stone, timber, or luminous glass.
func _material() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = """shader_type spatial;
uniform sampler2D grit : repeat_enable, filter_linear_mipmap;
varying vec3 pos;
float dice(vec2 cell){
 vec3 p=fract(cell.xyx*vec3(.1031,.1030,.0973));
 p+=dot(p,p.yzx+33.33);
 return fract((p.x+p.y)*p.z);
}
void vertex(){pos=VERTEX;}
void fragment(){
 float id=COLOR.a;
 vec2 st=UV+vec2(13.4,8.7);
 float dust=texture(grit,st*1.22).r;
 float wear=texture(grit,st*.122).r;
 float runoff=texture(grit,st*vec2(.46,.045)).r;
 float ground=1.-smoothstep(.12,1.85,pos.y+.8*(wear-.5));
 float damp=smoothstep(.55,.78,wear*.72+runoff*.28+.14*ground);
 vec3 paint=COLOR.rgb;
 float relief=dust*.013;
 if(id<.85){
   EMISSION=paint*(.035+id*1.75)*(.06+dust*.72+wear*.5);
   paint*=.23;
 }else if(id<.95){
   bool roof=id>.93;
   vec2 size=roof?vec2(.35,.235):vec2(.78,.354);
   vec2 grid=(st+vec2(dust-.5,wear-.5)*.061)/size;
   grid.x+=dice(vec2(floor(grid.y),1.));
   float tone=dice(floor(grid));
   vec2 f=fract(grid);
   vec2 edge=min(f,1.-f)*size;
   float seam=min(edge.x,edge.y)-.025*(dust-.42);
   float aa=min(.055,length(fwidth(st))*.4);
   float block=smoothstep(.005-aa,.028+aa,seam);
   float exposed=id>.91 && !roof ? smoothstep(.48,.59,wear*.63+runoff*.37+.14*ground) : 1.;
   vec3 stone=paint*(.56+tone*.68)*mix(.24,1.,block);
   if(roof){
     stone*=.62+.47*(1.-f.y)+.34*smoothstep(.82,.98,f.y);
     relief+=.034*(1.-f.y);
   }else if(id>.91){
     stone*=vec3(.69,.61,.57);
   }
   relief+=exposed*(.034*block-.044);
   paint=mix(paint,stone,exposed)*(id>.91 && !roof?.39:.79);
 }else if(id<.97){
   float fibre=texture(grit,st*vec2(1.24,.094)).r;
   paint*=.37+fibre*1.36;
   relief+=fibre*.021;
 }else if(id<.99){
   paint*=.53+.19*sin(st.x*23.+wear*3.);
 }
 if(id>.85){
   paint=mix(paint,vec3(.054,.062,.024)*(.31+dust),damp*.84);
   paint*=(.32+dust*.89+wear*.36)*(.32+.7*smoothstep(.28,.56,runoff))*(1.-ground*.55);
 }
 // View-space surface gradient gives the mortar and tile lips grazing highlights.
 vec3 dx=dFdx(VERTEX), dy=dFdy(VERTEX);
 vec3 r=cross(dy,NORMAL), s=cross(NORMAL,dx);
 float det=dot(dx,r);
 vec3 slope=(r*dFdx(relief)+s*dFdy(relief))*sign(det)/max(abs(det),.000001);
 NORMAL=normalize(NORMAL-slope/(1.+length(slope)));
 ALBEDO=paint;
 ROUGHNESS=id<.85?.32:.91-.23*damp;
}
"""
	if not _weather:
		var noise := FastNoiseLite.new()
		noise.frequency = .049
		_weather = NoiseTexture2D.new()
		_weather.width = 512
		_weather.height = 512
		_weather.noise = noise
		_weather.seamless = true
	mat.set_shader_parameter("grit",_weather)
	return mat

func _glow(c:Color, strength:float=.78) -> Color:
	return Color(c,strength)

func _face(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color) -> void:
	_batch.set_color(col.srgb_to_linear())
	var n := (c-a).cross(b-a).normalized()
	_batch.set_normal(_frame.basis*n)
	var across := U.cross(n).normalized() if absf(n.y)<.999 else X
	var along := n.cross(across)
	if is_equal_approx(col.a,.96):
		along = (b-a if a.distance_squared_to(b)>b.distance_squared_to(c) else c-b).normalized()
		across = along.cross(n)
	var shift := Vector2(_frame.origin.x,_frame.origin.z)*.37
	for v:Vector3 in [a,b,c,a,c,d]:
		_batch.set_uv(Vector2(across.dot(v),along.dot(v))+shift)
		_batch.add_vertex(_frame*v)

func _box(p:Vector3,size:Vector3,col:Color,rot:Basis=Basis.IDENTITY) -> void:
	var x := rot.x*size.x*.5
	var y := rot.y*size.y*.5
	var z := rot.z*size.z*.5
	_face(p+z-x-y,p+z-x+y,p+z+x+y,p+z+x-y,col)
	_face(p-z-x-y,p-z+x-y,p-z+x+y,p-z-x+y,col)
	_face(p+x+z-y,p+x+z+y,p+x-z+y,p+x-z-y,col)
	_face(p-x+z-y,p-x-z-y,p-x-z+y,p-x+z+y,col)
	_face(p+y-x-z,p+y+x-z,p+y+x+z,p+y-x+z,col)
	_face(p-y-x-z,p-y-x+z,p-y+x+z,p-y+x-z,col)

func _rod(a:Vector3,b:Vector3,t:float,col:Color,depth:float=0.) -> void:
	_box((a+b)*.5,Vector3(t,a.distance_to(b),depth if depth else t),col,Basis(Quaternion(U,(b-a).normalized())))

func _round(p:Vector3,r:float,top:float,h:float,col:Color,n:int=10) -> void:
	for i in n:
		var a := X.rotated(U,TAU*i/n)
		var b := X.rotated(U,TAU*(i+1)/n)
		var end := p+U*h
		var tint := col.darkened(_rng.randf_range(0,.11))
		_face(p+a*r,end+a*top,end+b*top,p+b*r,tint)
		_face(end,end+b*top,end+a*top,end,tint)

func _lamp(p:Vector3) -> void:
	_round(p,.16,.21,.42,_glow(FIRE),6)
	_round(p+U*.42,.28,.06,.21,IRON,6)
	_round(p-U*.09,.08,.21,.1,BRASS,6)

func _window(p:Vector3,h:float,col:Color) -> void:
	var outward := Z*signf(p.z)
	_box(p,Vector3(.94,h+.23,.14),BEAM)
	_box(p+outward*.08,Vector3(.71,h,.05),col)
	_box(p+outward*.12,Vector3(.07,h,.06),IRON)
	_box(p+outward*.12,Vector3(.75,.08,.06),IRON)
	var head := p+outward*.1+U*h*.5
	for side in [-1,1]:
		_rod(head+X*.51*side,head+U*.36,.105,OAK)
		var pane:Vector3 = p+outward*.115+X*.18*side
		_rod(pane-U*h*.48-X*.14,pane+U*h*.48+X*.14,.037,IRON)
		_rod(pane-U*h*.48+X*.14,pane+U*h*.48-X*.14,.037,IRON)
	_box(p-U*(h*.5+.11),Vector3(1.16,.13,.37),OAK)

func _house(q:int,inn:bool) -> void:
	var port:bool = kind==3
	var h := 6.5 if inn else _rng.randf_range(4.55,5.85)
	var lean := _rng.randf_range(.26,.49)*(-1. if _rng.randi()%2 else 1.)
	var wall := Color("665048" if port else ["8b755d","785442","777167","9a826a"][_rng.randi()%4],.92)
	var tile := Color("343a3b" if port else ["45414a","643e34","374247"][_rng.randi()%3],.94)
	var style := (q+roundi(absf(_frame.origin.x)*2.))%4
	_box(U*.42,Vector3(5.3,.84,5.25),STONE)
	_box(U*1.72,Vector3(4.95,2.22,4.83),wall.darkened(.22))
	var jet := X*lean
	_box(jet+U*(h+2.68)*.5,Vector3(5.38,h-2.68,5.17),wall)
	for y in [.78,2.68,h]: _box(jet*float(y>1)+U*y,Vector3(5.69,.28,5.46),BEAM)
	for side in [-1,1]:
		for j in [-1,0,1]:
			_box(Vector3(side*2.49,1.45,j*2.39),Vector3(.21,2.8,.22),BEAM)
			_box(jet+Vector3(side*2.69,(h+2.68)*.5,j*2.54),Vector3(.21,h-2.68,.22),BEAM)
			_box(jet+Vector3(j*2.58,(h+2.68)*.5,side*2.59),Vector3(.18,h-2.68,.18),BEAM)
		for j in [-1,1]:
			_rod(jet+Vector3(side*2.69,2.77,0),jet+Vector3(side*2.69,h,j*2.48),.17,BEAM)
			_rod(jet+Vector3(side*2.55,h,j*2.61),jet+Vector3(side*1.8,2.75,j*2.61),.15,BEAM)
			var lit:bool = inn or side*j==(-1 if style%2 else 1)
			var pane := jet+Vector3(side*1.14,(h+2.7)*.5,j*2.65)
			_window(pane,1.18,_glow(FIRE,.35) if lit else IRON.darkened(.57))
			if not lit:
				for k in [-1,1]: _box(pane+Z*j*.21+U*k*.2,Vector3(1.21,.19,.07),OAK,Basis(Z,k*.31))
			var slit := Vector3(side*2.49,1.61,j*1.18)
			_box(slit,Vector3(.13,1.12,.54),_glow(FIRE,.22) if lit else IRON)
			_box(slit+X*side*.08,Vector3(.06,1.15,.078),IRON)
			_box(slit+X*side*.08,Vector3(.06,.1,.66),BEAM)
		_window(Vector3(side*1.56,1.52,2.45),1.14,_glow(FIRE,.62) if inn or side==1 else IRON)
		_box(Vector3(side*.83,1.22,2.48),Vector3(.19,2.44,.26),BEAM)
		if port:
			for row in 12: _box(jet+Vector3(side*2.71,2.76+row*(h-2.7)/12.,0),Vector3(.08,.07,5.21),BEAM)
	_box(Vector3(0,1.12,2.45),Vector3(1.5,2.24,.16),IRON)
	for i in 6: _box(Vector3((i-2.5)*.225,1.08,2.55),Vector3(.205,2.16,.1),OAK.darkened(.04*i))
	for y in [.39,1.89]: _box(Vector3(0,y,2.63),Vector3(1.44,.11,.1),IRON)
	_lamp(Vector3(.91,1.85,2.72))
	var rise:float = 5.15 if inn else [3.15,4.75,3.68,4.22][style]
	var peak := jet+Vector3(lean*1.54,h+rise,0)
	_box(peak,Vector3(.32,.28,6.48),BEAM)
	for end in [-1,1]:
		var fin:Vector3 = peak+Z*end*3.09
		_round(fin-U*.19,.18,.08,.55,OAK,6)
		_round(fin+U*.35,.12,.008,.37+style*.16,IRON,5)
		if style%2: _box(fin+U*.46,Vector3(.52,.07,.09),IRON)
	for side in [-1,1]:
		var edge:Vector3 = jet+Vector3(side*3.13,h-.38,0)
		_box(edge,Vector3(.23,.27,6.34),BEAM)
		for j in 10:
			var a := edge.lerp(peak,j*.1)-U*.13*sin(j*.1*PI)
			var b := edge.lerp(peak,(j+1)*.1)-U*.13*sin((j+1)*.1*PI)
			_rod(a-U*.055,b,.23,tile.lightened(_rng.randf_range(0,.047)),6.1+.11*sin(j*11.+style))
		for j in [-1,1]:
			var z:Vector3 = Z*2.58*j
			var foot := jet+U*h+z
			var tip := peak+z
			var e:Vector3 = foot+X*side*2.72
			if side*j==1: _face(foot,tip,e,foot,wall)
			else: _face(foot,e,tip,foot,wall)
			if side==1: _rod(foot,tip,.2,BEAM)
			for notch in 6:
				var tooth:Vector3 = edge.lerp(peak,.085+notch*.16)+Z*j*3.04-U*.19
				_round(tooth,.038,.135,.32,OAK,4)
			_rod(edge+Z*j*3.03,peak+Z*j*3.03,.24,BEAM)
			_rod(foot+X*side*1.56,tip.lerp(foot,.54),.16,BEAM)
	_window(jet+Vector3(lean*.52,h+.99,2.63),.86,_glow(FIRE,.4))
	var chimney := jet+Vector3(1.45 if style%2 else -1.45,h+rise+.11+style*.31,-1.46+style*.77)
	var stack := chimney.y-h
	_box(chimney-U*stack*.5,Vector3(.78,stack,.83),Color("694438",.9))
	for i in 2: _box(chimney-U*i*.34,Vector3(.94,.15,.97),STONE.darkened(.28))
	for pot in (2 if inn or style>1 else 1):
		var neck := chimney+Z*(pot-.5)*.43
		var lip := .36+style*.14-pot*.22
		_round(neck,.205,.16,lip,STONE.darkened(.42),8)
		_round(neck+U*lip,.21,.22,.115,IRON,8)
		_round(neck+U*(lip+.115),.15,.15,.01,Color("100e0d"),8)
	chimney+=U*(.44+style*.14)
	if not port:
		for j in 8:
			_mist.set_color(Color(j/8.,0,0))
			for uv in [Vector2.ZERO,Vector2.UP*-1,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.RIGHT]:
				_mist.set_uv(uv)
				_mist.add_vertex(_frame*chimney)
	if inn:
		_box(Vector3(-1.9,3.6,3.27),Vector3(.18,.18,1.71),BEAM)
		for z in [3.1,3.86]: _rod(Vector3(-1.9,3.6,z),Vector3(-1.9,2.98,z),.055,IRON)
		_box(Vector3(-1.9,2.63,3.46),Vector3(.16,1,1.2),BEAM)
		_box(Vector3(-1.9,2.6,3.46),Vector3(.21,.57,.5),BRASS)
		_box(Vector3(-1.9,2.88,3.46),Vector3(.22,.16,.54),PALE)
		_awning(Vector3(0,2.85,3.38),5.39,1.56,.28)

# Folded strips share a continuous top seam, but split into uneven pennons below.
func _rag(p:Vector3,width:float,drop:float,col:Color,folds:int) -> void:
	for i in folds:
		var x := width*(float(i)/folds-.5)
		var a := p+X*x+Z*.046*sin(i*2.4)
		var b := p+X*(x+width/folds)+Z*.046*sin((i+1)*2.4)
		var rip := .74+.24*sin(i*9.17+p.x*4.)
		var c := b-U*drop*rip+Z*.063
		var d := a-U*drop*(rip+.18)+Z*.08+X*.021
		_face(a,b,c,d,col)
		_face(d,c,b,a,col)

func _awning(p:Vector3,width:float,depth:float,angle:float) -> void:
	var tilt := Basis(X,angle)
	for i in 11:
		var at := p+X*(i-5)*width/11.-U*.115*sin(i*PI/10.)
		var dye := CLOTH if i not in [2,8] else LINEN
		_box(at,Vector3(width/11.,.061,depth),dye,tilt)
		_rag(at+tilt.z*depth*.5,width/11.,.29+.13*sin(i*4.),dye,4)

func _trade(trade:String) -> void:
	if trade == "cargo":
		for i in 3:
			var p := Vector3((i-1)*.95,0,.22*sin(i*3.9))
			_round(p,.43,.49,.58,OAK)
			_round(p+U*.58,.49,.43,.58,OAK)
			for y in [.18,.88]: _round(p+U*y,.49,.49,.09,IRON)
		return
	_box(U*.68,Vector3(2.59,.24,1.52),BEAM)
	for j in [-1,1]:
		_box(Vector3(0,.93,j*.73),Vector3(2.59,.41,.1),OAK)
		if trade == "cart":
			var hub := Vector3(0,.56,j*.92)
			for i in 10:
				var a := X.rotated(Z,i*PI/5)
				_rod(hub+a*.49,hub+a.rotated(Z,PI/5)*.49,.125,BEAM)
				_rod(hub,hub+a*.49,.067,OAK)
			_rod(Vector3(-.4,.57,j*.52),Vector3(2.35,.24,j*.52),.12,OAK)
		else:
			for side in [-1,1]: _box(Vector3(side*1.18,1.25,j*.64),Vector3(.12,2.5,.12),OAK)
	for i in 21:
		_round(Vector3((i%7-3)*.345,1,(floori(i/7.)-1)*.34),.18,.107,.26+.09*sin(i*3.51),[Color("732e20"),Color("81613e"),Color("44452d")][i%3],6)
	if trade=="market":
		_awning(U*2.58,3.42,2.33,.19)
		_lamp(Vector3(1.28,1.67,.77))

func _well() -> void:
	_round(Vector3.ZERO,1.23,1.23,.82,STONE,14)
	_round(U*.82,1,1,.01,IRON,14)
	for i in 14:
		var rot := Basis(U,i*TAU/14)
		_box(rot.z*1.12+U*.93,Vector3(.49,.25,.39),PALE.darkened(_rng.randf()*.3),rot)
	for j in [-1,1]:
		_box(Vector3(j*1.14,1.58,0),Vector3(.17,3.16,.18),BEAM)
		_rod(Vector3(0,3.5,0),Vector3(1.62*j,2.59,0),.18,OAK,2.16)
	_box(U*2.26,Vector3(2.59,.17,.17),OAK)
	_rod(U*2.24,U*1.44,.05,BRASS)
	_round(U*1.14,.21,.28,.36,OAK)

func _tower(q:int,left:bool) -> void:
	var h := 10.+q*1.2+(2. if left else 0.)
	var ruin := (q%2==0)==left
	_round(Vector3.ZERO,3.75,3.1,2.1,STONE,16)
	_round(U*2.,3.12,3.,h-2.,STONE.darkened(.21),16)
	for y in [2.,h*.6,h-.45]: _round(U*y,3.14,3.27,.34,PALE.darkened(.26),16)
	_round(U*(h-.25),3.2,3.68,.74,STONE,16)
	_round(U*(h+.48),3.68,3.68,.51,PALE.darkened(.23),16)
	for i in 16:
		var rot := Basis(U,TAU*i/16)
		var v := rot.z
		if not ruin or i%5>1: _box(v*3.3+U*(h+1.48),Vector3(.83,1.08,.7),STONE,rot)
		if i%2:
			for y in [h*.4,h*.8]:
				_box(v*3.08+U*y,Vector3(.54,2.34,.19),IRON,rot)
				_box(v*3.19+U*y,Vector3(.19,1.83,.08),_glow(FIRE),rot)
		else:
			_box(v*3.08+U*h*.5,Vector3(.83,h,.53),STONE,rot)
	if not ruin:
		_round(U*(h+.97),2.89,.06,5.42,Color("3d4144",.94),16)
		_round(U*(h+6.2),.27,.02,1.52,IRON,6)
		_box(U*(h+6.84),Vector3(1.12,.14,.14),BRASS)
	else:
		for i in 16:
			var v := X.rotated(U,_rng.randf()*TAU)
			_box(v*3.81+U*.45,Vector3(.63,.56,.63),STONE,Basis(v,.28))

func _gate(q:int) -> void:
	var h := 8.9-q*.82
	_box(U*h*.5,Vector3(12.1,h,3.38),STONE.darkened(.28))
	for row in int(h/.68):
		for i in 10:
			if row>6 and q==3 and i<row-5: continue
			_box(Vector3((i-4.5)*1.19+(row%2)*.55,row*.68+.34,1.69),Vector3(1.16,.64,.23),STONE.darkened(_rng.randf()*.23))
	for j in [-1,1]:
		_box(Vector3(2.18*j,1.94,1.95),Vector3(.52,3.88,.71),PALE)
		var top := Vector3(3.46*j,h+1.1,1.95)
		_box(top,Vector3(1.78,.14,.16),IRON)
		_rag(top,1.41,4.36,CLOTH,17)
		var crest := top-U*1.23+Z*.16
		_box(crest-U*.29,Vector3(.09,1.95,.04),BRASS)
		for side in [-1,1]:
			_rod(crest+U*.49,crest+X*side*.36,.073,BRASS)
			_rod(crest-U*.49,crest+X*side*.36,.073,BRASS)
		_lamp(Vector3(2.2*j,2.6,2.44))
	for i in 17:
		var angle := (i-8)*PI/17
		var v := U.rotated(Z,angle)
		_box(U*3.75+v*2.21+Z*1.99,Vector3(.38,.62,.66),PALE.darkened(.045*(i%4)),Basis(Z,angle))
		var x := (i-8)*.225
		var y := 3.72+sqrt(3.61-x*x)
		_box(Vector3(x,y*.5,1.88),Vector3(.24,y,.12),_glow(FIRE,.65))
		_box(Vector3(x,y*.5,2.01),Vector3(.16,y,.15),IRON)
	for y in [1.,2.3,3.65,4.75]: _box(U*y+Z*2.13,Vector3(3.94,.19,.17),BEAM)
	for i in 11:
		if i%5!=q: _box(Vector3(i-5,h+.6,1.52),Vector3(.64,1.26,.7),STONE)

func _altar(blue:bool) -> void:
	_round(Vector3.ZERO,1.43,.9,.74,STONE)
	_round(U*.72,.87,.54,1.14,IRON)
	_round(U*1.79,.56,1.23,.65,BRASS)
	for i in 7:
		var v := X.rotated(U,i*TAU/7)*.72
		_round(U*2.41+v,.33,.01,_rng.randf_range(.5,1.8),_glow(ICE if blue else FIRE),5)
	_round(U*2.41,.64,.02,3.4 if blue else 1.32,_glow(ICE if blue else FIRE),6)

func _spire(q:int,main:bool) -> void:
	var h := (15. if main else 7.)+q*1.45+_rng.randf()
	var base := Color("45454c",.90)
	_round(Vector3.ZERO,3.66,3.,1.45,base,12)
	_round(U*1.44,3.,2.67,h-1.44,base,12)
	for y in [1.47,h*.48,h-.64,h]: _round(U*y,3.16,3.03,.32,PALE,12)
	for i in 12:
		var rot := Basis(U,i*TAU/12.)
		var v := rot.z
		var pier := v*3.17
		if i%2:
			_round(pier,.6,.34,h*.81,PALE,6)
			_round(pier+U*h*.81,.51,.02,h*.43,Color("34393f",.94),6)
			_round(pier+U*h*1.21,.15,.01,1.33,IRON,6)
			_round(pier+U*h*.8,.59,.52,.29,STONE,6)
		else:
			for y in [h*.26,h*.73]:
				_box(v*2.92+U*y,Vector3(1.37,h*.34,.25),IRON,rot)
				for j in [-1,0,1]:
					_box(v*3.06+U*y+rot.x*j*.37,Vector3(.26,h*(.31-abs(j)*.05),.087),_glow(ICE,.28 if j else .49),rot)
				for bar in [-1,0,1]: _box(v*3.13+U*(y+bar*h*.082),Vector3(1.29,.096,.12),IRON,rot)
				for j in [-1,1]: _rod(v*3.1+U*(y+h*.12)+rot.x*j*.83,v*3.1+U*(y+h*.214),.15,PALE)
	_round(U*(h+.31),3.11,1.76,2.3,Color("34393f",.94),12)
	_round(U*(h+2.57),1.92,2.22,.63,STONE,12)
	var length := 10. if main else 5.4
	var p := U*(h+3.2)
	_round(p,2.22,1.42,length*.32,Color("34393f",.94),8)
	_round(p+U*length*.32,1.42,.08,length*.68,Color("293039",.94),8)
	_round(p+U*length,.16,.02,1.78,IRON,6)
	_box(p+U*(length+.77),Vector3(1.14,.12,.13),BRASS)
	for i in 8:
		var a := X.rotated(U,i*PI/4)
		var mid := p+U*length*.32+a*1.42
		_rod(p+a*2.22,mid,.14,IRON)
		_rod(mid,p+U*length,.1,IRON)
		_round(p+a*2.03,.23,.01,length*.37,STONE,5)

func _crane() -> void:
	for i in 16:
		_box(Vector3((i-7.5)*.41,.32,0),Vector3(.395,.26,5.93),OAK.darkened(_rng.randf()*.42))
	for j in [-1,1]:
		for x in [-2.93,2.93]:
			_round(Vector3(x,0,j*2.64),.31,.29,1.48,BEAM,8)
			_round(Vector3(x,1.17,j*2.64),.33,.33,.19,BRASS,8)
		_rod(Vector3(j*2,.51,-1),Vector3(0,5,-1),.29,OAK)
	_box(Vector3(0,4.2,-1),Vector3(.67,8.4,.66),BEAM)
	_rod(Vector3(0,4.12,-1.9),Vector3(0,7.89,4.66),.44,OAK)
	_rod(Vector3(0,8.44,-1),Vector3(0,7.86,4.66),.064,IRON)
	_rod(Vector3(0,7.86,4.46),Vector3(0,3.33,4.46),.066,IRON)
	_box(Vector3(0,2.79,4.46),Vector3(1.34,1.32,1.34),OAK)
	for j in [-1,1]: _box(Vector3(.46*j,2.79,4.46),Vector3(.09,1.36,1.36),IRON)
	_trade("cargo")

func _wreck() -> void:
	# Broken strakes expose the ribs on the listing starboard side.
	for i in 18:
		var x := (i-8.5)*.81
		var width := 2.3-.036*x*x
		var y := 2.49+.045*x*x
		_box(Vector3(x,1.68,0),Vector3(.79,.29,width*1.43),OAK)
		for j in [-1,1]:
			var keel := Vector3(x,.1,j*width*.42)
			var rail := Vector3(x,y,j*width)
			_rod(keel,rail,.22,BEAM)
			if j==1 and i in [4,5,6,11,12]: continue
			for row in 6:
				var v := keel.lerp(rail,(row+.5)/6.)
				_box(v,Vector3(.85,(y-.1)/5.85,.23),OAK.darkened(.08*row),Basis(X,j*.24))
			_box(rail,Vector3(.85,.21,.37),BRASS)
	for j in [-1,1]:
		for i in 17:
			_box(Vector3((i-8)*.74,.24,j*3.49),Vector3(.72,.25,1.83),OAK.darkened(_rng.randf_range(.15,.55)))
		for i in [-6,-3,0,3,6]:
			var post:Vector3 = Vector3(i,0,j*4.26)
			_round(post,.22,.21,1.27,BEAM,7)
			_round(post+U*.98,.24,.24,.16,BRASS,7)
			if abs(i)==6: _lamp(post+U*1.27)
	var mast := Vector3(-2.4,12.6,.67)
	_rod(Vector3(0,.22,0),mast,.38,BEAM)
	_rod(Vector3(-5.58,9.39,.5),Vector3(2.44,10.9,.5),.23,OAK)
	for j in [-1,1]:
		_rod(Vector3(6.74*j,4.33,0),mast,.055,IRON)
		_rod(Vector3(3.66*j,3.27,j*1.69),mast,.05,IRON)
		_lamp(Vector3(6.45*j,4.48,0))
	for i in 14:
		var a := Vector3(-5.34+i*.53,9.48+i*.099,.61)
		var b := a+Vector3(.55,.102,0)
		var bottom := a+Vector3(.78,-_rng.randf_range(2.26,5.45),.45)
		var torn := bottom+Vector3(.49,_rng.randf_range(.2,1.3),.01)
		var cloth := CLOTH if i in [5,6,7] else LINEN.darkened(.23)
		_face(a,b,torn,bottom,cloth)
		_face(a,bottom,torn,b,cloth)
	_rod(Vector3(5.2,1.82,0),Vector3(9.44,5.89,0),.27,OAK)
	_rod(Vector3(-4.26,1.71,0),Vector3(-6.09,6.65,-1),.32,BEAM)
