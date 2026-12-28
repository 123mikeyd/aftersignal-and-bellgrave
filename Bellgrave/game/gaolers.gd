extends Node3D

# Dungeon wardens. Coordinates are in metres, relative to the soles.
var kind := 0
# Set both selectors before entering the tree. Same order as relics.KEEPER.
var variant:int = 0
var design:int
enum { ORRIS, VELDRA, HARL, GRISTJAW, FENRICK, SARLA, PLANK, BRANNOC,
	MAUD, OSWYN, SALT, GULVER, HOLT, MERVA, DREN, TOLLUND }
const U = Vector3.UP
const X = Vector3.RIGHT
const F = Vector3.FORWARD
const O = Vector3.ZERO
const SOOT = Color("19151f")
const MAIL = Color("454651")
const STEEL = Color("959ba2")
const RUST = Color("86452e")
const GILT = Color("cf9551")
const HIDE = Color("573534")
const BLOOD = Color("832036")
const MEAT = Color("ae6063")
const BONE = Color("dfc69e")
const MOSS = Color("324945")
const PEARL = Color("a69baf")
const WINE = Color("472039")
const FIRE = Color("ff500b")
const HOT = Color("ffcf52")
const VENOM = Color("87ffb0")
const SIDES = [-1,1]
static var cache := {}
static var finish: ShaderMaterial
var joints := {}
var rest := {}
var batch: SurfaceTool
var active: MeshInstance3D
var pivot: Vector3
var recipe: Array = []

func _ready() -> void:
	kind = clampi(kind,0,3)
	variant = clampi(variant,0,3)
	design = kind+4*variant
	if cache.has(design):
		for row in cache[design]:
			_joint(row[0],row[1],row[2])
			active.mesh = row[3]
	else:
		if not finish:
			finish = ShaderMaterial.new()
			finish.shader = Shader.new()
			finish.shader.code = """
shader_type spatial;
render_mode cull_disabled;
varying vec3 local;
void vertex(){local=VERTEX;}
void fragment(){
 vec3 n=normalize(NORMAL)*(FRONT_FACING?1.0:-1.0);
 NORMAL=n;
 float rust=fract(dot(fract(floor(local*192.)*vec3(.141,.319,.713)),vec3(7.37,13.8,19.2)));
 float metal=step(.4,COLOR.a)*(1.-step(.9,COLOR.a));
 ALBEDO=COLOR.rgb*(.78+.31*rust);
 METALLIC=.58*metal;
 ROUGHNESS=.68-.35*metal+.17*rust;
 EMISSION=COLOR.rgb*(.075+3.5*step(.9,COLOR.a)+.32*pow(1.-clamp(dot(n,VIEW),0.,1.),3.));
}
"""
		_frame()
		_flush()
		cache[design] = recipe
	animate("idle",0,0)

# One cached surface per articulated part; no runtime geometry rebuilds.
func _joint(id:String,parent:String,at:Vector3) -> void:
	active = MeshInstance3D.new()
	active.name = id
	joints[id] = active
	rest[id] = at
	pivot = at
	var host:Node3D = joints.get(parent,self)
	host.add_child(active)
	active.position = at-rest.get(parent,O)

func _flush() -> void:
	if batch:
		active.mesh = batch.commit()
		recipe.back().append(active.mesh)
		batch = null

func _part(id:String,parent:String,at:Vector3) -> void:
	_flush()
	_joint(id,parent,at)
	recipe.append([id,parent,at])
	batch = SurfaceTool.new()
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	batch.set_material(finish)

func _tri(a:Vector3,b:Vector3,c:Vector3,col:Color) -> void:
	var normal := (c-a).cross(b-a).normalized()
	if normal == O: return
	var tag := .15
	if col in [GILT,MAIL,STEEL,RUST]: tag = .65
	elif col in [FIRE,HOT,VENOM]: tag = 1.
	batch.set_color(Color(col,tag))
	batch.set_normal(normal)
	batch.add_vertex(a-pivot)
	batch.add_vertex(b-pivot)
	batch.add_vertex(c-pivot)

func _quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color) -> void:
	_tri(a,b,c,col)
	_tri(a,c,d,col)

func _profile(at:Vector3,rows:Array,col:Color,n:=12,pleat:=0.) -> void:
	var prev := PackedVector3Array()
	for row in rows:
		var ring := PackedVector3Array()
		for i in n:
			var a := TAU*i/n
			var r := 1.-pleat*(i%2)
			ring.append(at+Vector3(sin(a)*r*row[1],row[0],-cos(a)*r*row[2]))
		if not prev.is_empty():
			for i in n: _quad(prev[i-1],prev[i],ring[i],ring[i-1],col)
		prev = ring

func _bulb(at:Vector3,x:float,y:float,z:float,col:Color,n:=9) -> void:
	_profile(at,[[-y,0,0],[-.63*y,.8*x,.8*z],[0,x,z],[.65*y,.78*x,.78*z],[y,0,0]],col,n)

func _bar(a:Vector3,b:Vector3,r:float,end:float,col:Color,n:=7) -> void:
	var axis := (b-a).normalized()
	var u := axis.cross(X if absf(axis.y)>.9 else U).normalized()
	var v := axis.cross(u)
	var last := u
	for i in range(1,n+1):
		var angle := TAU*i/n
		var d := cos(angle)*u+sin(angle)*v
		_quad(a+last*r,b+last*end,b+d*end,a+d*r,col)
		last = d

func _loop(c:Vector3,x:Vector3,y:Vector3,r:float,col:Color,n:=14) -> void:
	var prev := c+x
	for i in range(1,n+1):
		var a := TAU*i/n
		var pt := c+x*cos(a)+y*sin(a)
		_bar(prev,pt,r,r,col,5)
		prev = pt

func _chain(a:Vector3,b:Vector3,sag:float,count:int) -> void:
	for i in count:
		var f := (i+.5)/count
		var axis := b-a-U*4*sag*(1.-2*f)
		var across := axis.normalized().cross(F).rotated(axis.normalized(),1.24*(i%2))
		_loop(a.lerp(b,f)-U*4*sag*f*(1.-f),axis*.76/count,across*.04,.013,STEEL if i%3 else RUST,8)

func _frame() -> void:
	_part("body","",U*1.29)
	var w:float = [.55,.36,.49,.71][kind]
	var skin:Color = [MAIL,WINE,HIDE,SOOT][kind]
	_profile(O,[[1.06,.29,.23],[1.48,w*.7,.29],[1.79,w*.76,.32],[2.15,w,.39],[2.37,w,.33],[2.52,.18,.2],[2.54,0,0]],skin,16)
	match kind:
		0: _warden()
		1: _brood()
		2: _butcher()
		3: _kiln()
	if variant: _regalia()
	_head()
	for s:int in SIDES:
		if kind!=1: _boot(s)
		_arm(s,w,skin)

func _boot(s:int) -> void:
	var hip := Vector3(.25*s,1.31,0)
	var knee := Vector3(.35*s,.72,-.1)
	var ankle := Vector3(.4*s,.19,.02)
	var r := .235 if kind==3 else .17
	var col := HIDE if kind==2 else MAIL
	var key := str(s)
	_part("leg"+key,"",hip)
	_bar(hip,knee,r*1.22,r,SOOT)
	_part("shin"+key,"leg"+key,knee)
	_bar(knee,ankle,r*1.19,r*.79,col)
	_bulb(knee+F*.08,r*1.15,r*1.26,r,col)
	for i in 3:
		var c := ankle.lerp(knee,.12+.29*i)
		_bar(c,c+U*.054,r*(1.+.14*i),r*(1.07+.14*i),RUST if kind!=3 else FIRE)
	_profile(ankle-U*.19+F*.09,[[0,0,0],[0,r*1.22,.34],[.09,r*1.27,.35],[.2,r,.27],[.26,0,0]],col,10)
	_bar(knee+F*r,knee+F*(r+.19),.095,0,STEEL if kind!=3 else HOT)

func _warden() -> void:
	_profile(O,[[.71,.53,.4],[1.44,.39,.31],[1.58,.41,.32]],SOOT,24,.12)
	for i in 5:
		var y := 1.47+.17*i
		var r := .41+.045*i
		_profile(U*y,[[0,r,.36],[.05,r+.05,.42],[.21,r+.016,.39]],MAIL)
		_loop(U*(y+.05),X*(r+.05),F*.42,.019,RUST,12)
	for s:int in SIDES:
		_chain(Vector3(.56*s,2.38,-.31),Vector3(0,1.76,-.45),.14,10)
		for j in 3:
			var k := Vector3(s*(.17+.12*j),1.48,-.4+.039*j)
			_loop(k,X*.047,U*.066,.014,GILT,9)
			_bar(k,k-U*(.34-.045*j),.019,.019,GILT)
			_bar(k-U*(.3-.045*j),k-U*(.3-.045*j)+X*.067,.03,.023,GILT)
	_bulb(Vector3(0,1.69,-.45),.135,.16,.054,GILT)
	_bar(Vector3(0,1.73,-.51),Vector3(0,1.61,-.51),.022,.045,SOOT)

func _brood() -> void:
	_part("train","",O)
	_profile(O,[[0,0,0],[0,.62,.49],[.27,.71,.6],[.81,.63,.52],[1.31,.44,.34],[1.66,.24,.24]],WINE,24,.12)
	for i in 12:
		var a := TAU*i/12
		var d := Vector3(sin(a),0,-cos(a))
		var side := d.cross(U)
		var prev := d*.36+U*1.36
		for j in range(1,9):
			var f := j/8.
			var pt := d*(.38+.83*f*f)+U*(.09+1.27*pow(1.-f,2))+side*(.2*sin(f*5+i))
			_bar(prev,pt,.21-.016*j,.19-.016*j,WINE if j%2 else BLOOD,8)
			prev = pt
		_bulb(prev,.084,.09,.084,MEAT,7)
	_part("ribs","body",U*1.29)
	for s:int in SIDES:
		for j in 6:
			var h := 2.32-.119*j
			var k := Vector3(.35*s,h,.04)
			_bar(k,Vector3(.045*s,h-.145,-.404+.018*j),.093,.027,PEARL)
			_bulb(Vector3(.38*s,1.32-.139*j,-.22-.042*j),.088,.105,.09,MEAT)
		for j in 3:
			var a := Vector3(.21*s,2.21,.16)
			var b := Vector3(s*(.55+.25*j),2.88-.18*j,.23)
			var c := b+Vector3(.13*s,-.29,-.36)
			_bar(a,b,.136,.08,WINE)
			_bar(b,c,.088,.062,BLOOD)
			_maw(c,.109,8)

func _maw(c:Vector3,r:float,n:int) -> void:
	_bulb(c,r,r,.28*r,SOOT,12)
	_loop(c,X*r,U*r,.19*r,MEAT,16)
	for i in n:
		var a := TAU*i/n
		var d := X*sin(a)+U*cos(a)
		_bar(c+d*r*.92+F*.1*r,c+d*r*(.42+.17*(i%2))+F*r*.46,r*.126,0,BONE,5)

func _butcher() -> void:
	_profile(O,[[.56,.51,.39],[1.42,.39,.33],[1.61,.38,.32]],MOSS,20,.1)
	for i in 10:
		var x := (i-5)*.085
		var a := Vector3(x,1.47,-.39+.49*x*x)
		var b := Vector3(x*1.21,.37+.12*sin(i*7.),-.46+.51*x*x)
		_quad(a,a+X*.088,b+X*.104,b,HIDE if i%2 else Color("674139"))
		_tri(a+X*.01,a+X*.082,b+U*(.1+.35*absf(sin(i)))+F*.012,BLOOD)
	for s:int in SIDES:
		_bar(Vector3(.4*s,2.38,-.24),Vector3(-.26*s,1.47,-.32),.092,.074,SOOT)
		for i in 6:
			var v := Vector3(s*(.3-i*.084),2.25-i*.117,-.419)
			_bar(v-X*.043,v+X*.043,.012,.012,BONE,5)
		_chain(Vector3(.35*s,1.56,-.26),Vector3(.13*s,1.46,-.45),.21,7)
	_loop(U*1.49,X*.42,F*.371,.067,SOOT)
	_loop(Vector3(0,1.48,-.453),X*.12,U*.092,.022,GILT,8)
	for i in 3:
		_profile(U*(2.36+i*.075),[[0,.55-i*.062,.425],[.12,.44-i*.06,.34]],MOSS,18,.075)

func _kiln() -> void:
	_profile(O,[[.91,.58,.42],[1.4,.48,.39],[1.73,.61,.48],[2.29,.76,.55],[2.56,.52,.4],[2.61,0,0]],RUST,12)
	for i in 4:
		_loop(U*(1.05+.14*i),X*(.59-.026*i),F*.46,.065,MAIL,12)
	var c := Vector3(0,2.01,-.5)
	_bulb(c,.428,.419,.15,FIRE,16)
	_bulb(c+F*.088,.27,.29,.087,HOT)
	_loop(c,X*.472,U*.457,.081,MAIL,16)
	for i in range(-3,4):
		var q := c+X*.108*i+F*.183
		var h := sqrt(.2-.01166*i*i)
		_bar(q-U*h,q+U*h,.036,.041,SOOT)
		for s:int in SIDES: _bar(q+U*h*s,q+U*h*s-F*.18,.041,.039,MAIL)
	for s:int in SIDES:
		for i in 2:
			var v := Vector3(s*(.41+i*.245),2.31,.23)
			var tip := v+Vector3(s*(.095+.14*i),.872-.25*i,.08)
			_bar(v,tip,.19,.133,MAIL,9)
			_bar(tip-U*.1,tip,.167,.175,RUST,9)
			_bulb(tip-U*.028,.133,.028,.133,FIRE)

func _head() -> void:
	_part("head","body",Vector3(0,2.43,-.114))
	var c := Vector3(0,2.76,-.21)
	if variant: _crest(c)
	if kind==0:
		_profile(c,[[-.36,.16,.18],[-.18,.29,.24],[.21,.32,.25],[.36,.19,.18],[.44,0,0]],MAIL,8)
		_bulb(c+F*.21,.181,.316,.098,SOOT)
		for s:int in SIDES:
			_bulb(c+Vector3(.053*s,.073,-.304),.038,.021,.025,FIRE)
		for s:int in SIDES:
			var hinge := c+X*s*.255+F*.175
			_part("door"+str(s),"head",hinge)
			var edge := hinge+Vector3(-s*.137,0,-.231)
			var a := hinge-U*.235
			var b := hinge+U*.237
			var d := edge-U*.32
			var e := edge+U*.345
			_quad(a,b,e,d,RUST)
			for pair in [[a,b],[b,e],[e,d],[d,a]]: _bar(pair[0],pair[1],.023,.023,GILT)
			for i in 6:
				var pt := edge+U*(.246-i*.097)
				_bar(pt,pt+Vector3(-s*.094,-.036,-.044),.036,0,STEEL)
				_bar(hinge+U*(.21-i*.084),pt,.019,.014,MAIL)
	elif kind==1:
		_bulb(c,.304,.354,.306,PEARL,14)
		_maw(c+Vector3(0,-.106,-.28),.242,19)
		_maw(c+Vector3(0,-.106,-.371),.105,12)
		for i in range(-3,4):
			var v := c+Vector3(.086*i,.153-.012*i*i,-.232+.008*i*i)
			_bulb(v,.048,.063,.046,SOOT)
			_bulb(v+F*.039,.024,.039,.019,VENOM)
			_bar(v+U*.07,v+Vector3(i*.051,.287+.011*i*i,.019),.058,0,GILT)
	elif kind==2:
		_profile(c,[[-.33,.33,.27],[.01,.305,.293],[.26,.238,.23],[.44,0,0]],SOOT,16,.057)
		_profile(c+F*.233,[[-.345,0,0],[-.164,.145,.149],[.08,.247,.127],[.2,.196,.101],[.251,0,0]],BONE,10)
		for s:int in SIDES:
			var eye := c+Vector3(.102*s,.058,-.337)
			_bulb(eye,.084,.052,.033,SOOT)
			_bulb(eye+F*.03,.023,.018,.011,VENOM)
			for j in 4:
				var v := c+Vector3(.047*s,-.066-.052*j,-.383+.009*j)
				_bar(v,v+Vector3(.048*s,-.025,.03),.012,.012,SOOT,5)
			_bar(c+X*s*.213,c+Vector3(.47*s,-.39,.15),.087,0,MOSS)
		_loop(c+Vector3(0,-.232,-.372),X*.061,U*.084,.015,RUST,10)
	else:
		_profile(c,[[-.3,.17,.18],[0,.295,.27],[.27,.327,.24],[.36,.225,.2],[.41,0,0]],SOOT,10)
		for i in 3: _loop(c+U*(.12+i*.099),X*.321,F*.27,.042,RUST,10)
		for s:int in SIDES:
			var v := c+Vector3(s*.224,.075,-.213)
			_bar(v,c+F*.297,.054,.028,HOT)
			_bar(v+U*.056,c+F*.299+U*.048,.072,.065,MAIL)
			for i in 3:
				var pt := c+Vector3(s*(.04+.068*i),-.046,-.268+.021*i)
				_bar(pt,pt-U*(.269-.041*i),.031,.008,FIRE)

func _arm(s:int,w:float,skin:Color) -> void:
	var key := str(s)
	var a := Vector3(s*w,2.29,0)
	var b := a+Vector3(.266*s,-.621,.046)
	var c := b+Vector3(.033*s,-.466,-.37)
	var r:float = [.186,.106,.196,.27][kind]
	_part("arm"+key,"body",a)
	_bar(a,b,r*1.2,r*.78,skin)
	_bulb(a.lerp(b,.47),r*1.17,.291,r*1.15,skin)
	_bulb(a,r*1.57,r*1.32,r*1.53,skin)
	if variant:
		_pauldron(a,s)
	elif kind in [0,3]:
		for i in 3:
			var h := a+X*s*(.12+.093*i)-U*.084*i
			_profile(h,[[-.11,.299,.348],[.08,.323,.356],[.24,.189,.226],[.26,0,0]],MAIL if i%2 else RUST,10)
			_bar(h+U*.16,h+U*(.46-.04*i)+X*s*(.135+i*.099),.096,0,STEEL if kind==0 else SOOT)
			_bulb(h+F*.35,.043,.043,.043,GILT if kind==0 else FIRE,6)
	_part("hand"+key,"arm"+key,b)
	_bulb(b,r,r,r,skin)
	_bar(b,c,r*.91,r*.72,skin)
	for i in 5:
		var pt := b.lerp(c,.19+.147*i)
		var radius := r*(1.32-.068*i)
		_bar(pt,pt+(c-b)*.126,radius,radius*.98,[MAIL,MEAT,MOSS,RUST][kind])
	_bulb(c,r*1.21,r*1.26,r*1.22,skin)
	for i in 4:
		var pt := c+Vector3((i-1.5)*r*.46,-r*.45,-r*.67)
		var tip := pt+Vector3(.023*s,-r,-.06)
		_bar(pt,tip,r*.31,r*.23,skin)
		_bar(tip,tip+Vector3(-.042*s,-.12-.14*float(kind==1),.078),r*.24,0,BONE if kind!=3 else HOT)
	if variant:
		_part("tool"+key,"hand"+key,c)
		_implement(c,s)
	elif kind==0 and s==1:
		var hub := c+F*.74+U*.135
		_bar(c-F*.34,hub,.047,.062,RUST)
		_loop(c-F*.36,X*.14,U*.146,.037,GILT)
		_bar(hub,hub+F*.47,.117,.058,MAIL)
		for i in 4:
			var v := hub+F*.129*i
			_bar(v,v-U*(.39-.16*(i%2)),.069,.049,STEEL,5)
	elif kind==2 and s==1:
		var h := c+F*.73+U*.21
		_bar(c-F*.56-U*.16,h,.048,.067,HIDE)
		var l := h-U*.63-F*.29
		var m := h-U*.726+F*.23
		var q := h-U*.41+F*.499
		var top := h+U*.127+F*.46
		for side:int in SIDES:
			var ridge := h+X*side*.078-U*.24+F*.144
			var outline := [h-F*.17+U*.122,l,m,q,top]
			for i in 5:
				var v:Vector3 = outline[i-1]
				var z:Vector3 = outline[i]
				_tri(v,z,ridge,MAIL)
				_bar(v,z,.024,.024,STEEL)
			_loop(ridge,X*.003+F*.084,U*.086,.016,RUST,10)
	elif kind==3:
		for i in 3:
			var v := c+Vector3((i-1)*.193,0,-.194)
			_bulb(v,.122,.251,.177,MAIL,7)
			_bar(v+F*.138,v+F*.31,.074,0,FIRE)
	elif kind==1:
		_maw(c+F*.114,.091,9)
	else:
		_chain(c,c-U*.69,.0,8)
		_loop(c-U*.76,X*.111,U*.135,.028,RUST)

func _plate(c:Vector3,x:Vector3,y:Vector3,col:Color,trim:Color) -> void:
	var corners := [c-x-y,c+x-y,c+x+y,c-x+y]
	for i in 4:
		_tri(corners[i-1],corners[i],c+x.cross(y).normalized()*.038,col)
		_bar(corners[i-1],corners[i],.019,.019,trim)

func _braid(a:Vector3,b:Vector3,r:float) -> void:
	var axis := (b-a).normalized()
	var right := axis.cross(X).normalized()*r
	for k in 3:
		var last := a
		for i in range(1,17):
			var pt := a.lerp(b,i/16.)+right.rotated(axis,i*.72+k*TAU/3)
			_bar(last,pt,r,r,[WINE,MEAT,BLOOD][k],5)
			last = pt
	_maw(b,r*2.8,10)

func _regalia() -> void:
	_part("mantle","body",U*2.39)
	var c := U*2+F*(.73 if kind==3 else .49)
	match design:
		FENRICK: # Pardon roll with a broken wax seal
			_plate(c,X*.21,U*.49,BONE,GILT)
			for i in 8:
				var a := c+U*(.36-.063*i)+F*.04
				_bar(a-X*.15,a+X*(.15-.045*(i%3)),.012,.012,HIDE)
			_bulb(c-U*.33+F*.05,.105,.11,.046,BLOOD)
		SARLA:
			for s:int in SIDES: _braid(c+X*.35*s+U*.44,c-X*.19*s-U*.73,.055)
		PLANK:
			for i in range(-2,3):
				_plate(c+X*.19*i-U*.22,X*.081,U*(.62-.048*abs(i)),HIDE,RUST)
			for s:int in SIDES: _bar(c-X*.46+U*.31*s+F*.05,c+X*.46+U*.31*s+F*.05,.041,.041,MAIL)
		BRANNOC:
			for i in 3: _loop(c-U*.24*i,X*(.37-.06*i),U*.31,.052,GILT)
		MAUD:
			_profile(O,[[1.15,.55,.46],[1.75,.475,.44],[2.39,.68,.48]],WINE,16)
			for i in 7:
				for s:int in SIDES:
					var eye := c+X*s*.18+U*(.34-.16*i)
					_loop(eye,X*.038,U*.038,.012,GILT,8)
					_bar(eye,eye-X*s*.36-U*.16,.017,.017,BONE)
		OSWYN:
			for i in range(-2,3):
				var tooth := c+X*.14*i+U*(.18+.041*i*i)
				_bar(tooth,tooth-U*(.87-.1*abs(i)),.094,.009,BONE)
				_loop(tooth,X*.082,F*.082,.021,GILT)
		SALT: # Patchwork gambeson
			for i in range(-2,3):
				for j in 5:
					_plate(c+X*.185*i+U*(.27-.23*j)-F*.022*i*i,X*.09,U*.115,MOSS if (i+j)%2 else PEARL,BONE)
		GULVER:
			_profile(O,[[1.12,.45,.48],[1.34,.79,.72],[1.81,.84,.76],[1.89,.79,.71]],SOOT,16)
			_loop(U*1.84,X*.83,F*.75,.083,RUST)
			for s:int in SIDES: _loop(U*1.61+X*.78*s,X*.205,U*.17,.056,STEEL)
		HOLT:
			for i in range(-2,3):
				var glove := c+X*.2*i+U*(.066*i*i)
				_bulb(glove,.107,.162,.081,HIDE)
				for j in 4:
					var finger := glove+X*.042*(j-1.5)-U*.097
					_bar(finger,finger-U*(.2+.048*sin(j)),.026,.019,GILT)
		MERVA:
			_maw(c,.31,16)
			for s:int in SIDES:
				for j in 4:
					var rootlet := c+X*s*.22-U*.086*j
					_bar(rootlet,rootlet+X*s*(.47-.1*j)-U*.79,.12,.006,MOSS)
		DREN:
			for j in 5:
				for i in range(-2,3):
					var coin := c+X*.21*i+U*(.32-.195*j)-F*(.019*i*i+.01*j)
					_bulb(coin,.129,.137,.04,RUST)
					_loop(coin+F*.026,X*.1,U*.107,.013,GILT,10)
		TOLLUND:
			_loop(c,X*.46,U*.45,.073,GILT)
			_bar(c+U*.43,c-U*.28,.058,.081,MAIL)
			_bulb(c-U*.26,.15,.15,.15,HOT)

func _crest(c:Vector3) -> void:
	match design:
		FENRICK:
			_profile(c,[[.23,.46,.39],[.29,.45,.39],[.31,.28,.27],[.71,.23,.23],[.75,0,0]],SOOT,8)
			_loop(c+U*.39,X*.286,F*.26,.045,GILT)
		SARLA:
			for s:int in SIDES: _braid(c+X*.22*s,c+X*.48*s-U*.89+F*.18,.061)
		DREN:
			_bulb(c+F*.39,.319,.383,.112,RUST,16)
			_loop(c+F*.444,X*.29,U*.35,.03,GILT)
			for s:int in SIDES:
				var eye := c+F*.493+X*.111*s+U*.057
				_bulb(eye,.101,.05,.024,SOOT)
				_bulb(eye+F*.023,.018,.026,.016,VENOM)
			_bar(c+F*.49,c+F*.71-U*.21,.084,0,GILT)
			_loop(c,X*.49,U*.55,.048,GILT)
		PLANK:
			for i in range(-2,3):
				var v := c+X*.119*i+F*(.43-.02*i*i)
				var h := .39-.033*absi(i)
				_plate(v+U*(.146+h*.5),X*.057,U*(h*.5),HIDE,GILT)
				_plate(v-U*h*.5,X*.057,U*h*.5,HIDE,GILT)
		BRANNOC: _loop(c,X*.51,U*.56,.087,GILT)
		MAUD:
			for s:int in SIDES:
				_bar(c+X*.23*s,c+X*.52*s+U*.77,.134,.019,WINE)
				_loop(c+X*.52*s+U*.77,X*.055,U*.109,.017,GILT)
		OSWYN:
			for i in range(-3,4): _bar(c+X*.087*i+U*.25,c+X*.164*i+U*(.88-.11*abs(i)),.089,.018,BONE)
		SALT:
			for i in range(-3,4): _bar(c+X*.073*i+F*.22+U*.2,c+X*.113*i+U*(.41+.2*cos(i*4.)),.116,0,PEARL,4)
		GULVER:
			_profile(c,[[.19,.43,.39],[.29,.42,.38],[.48,.32,.31],[.54,0,0]],MAIL)
			_bulb(c+U*.56,.12,.085,.115,RUST)
		HOLT:
			for i in range(-2,3): _bar(c+X*.11*i+U*.23,c+X*.19*i+U*(.8-.09*abs(i)),.081,.061,GILT)
		MERVA:
			for s:int in SIDES:
				var fork := c+X*.49*s+U*.49
				_bar(c,fork,.16,.094,HIDE)
				for i in 3: _bar(fork,fork+X*s*(.33-.21*i)+U*(.21+.14*i),.084,0,MOSS)
		TOLLUND: _bell(c+U*.2,.81)

func _bell(c:Vector3,r:float) -> void:
	_profile(c,[[-.06*r,.44*r,.44*r],[.03*r,.44*r,.44*r],[.19*r,.31*r,.31*r],[.54*r,.26*r,.26*r],[.63*r,0,0]],RUST,16)
	_loop(c,X*.44*r,F*.44*r,.037*r,GILT)
	_loop(c+U*.58*r,X*.12*r,U*.14*r,.043*r,GILT)
	_bulb(c-U*.09*r,.118*r,.155*r,.118*r,HOT)

func _pauldron(a:Vector3,s:int) -> void:
	var r:float = [.325,.206,.28,.446][kind]
	var col:Color = [SOOT,BLOOD,HIDE,GILT,WINE,BONE,PEARL,MAIL,HIDE,MOSS,RUST,RUST][design-4]
	_profile(a,[[-.34*r,r,r],[.32*r,1.12*r,r],[.99*r,.57*r,.61*r],[1.1*r,0,0]],col,10)
	_loop(a,X*r,F*r,.032,GILT if variant!=2 else STEEL)
	match design:
		SARLA,MERVA: _maw(a+F*r,r*.78,10)
		BRANNOC,DREN: _loop(a+F*r,X*r,U*r,.049,GILT)
		TOLLUND: _bell(a+X*.3*s,.66)
		PLANK,FENRICK: _plate(a+F*r,X*r,U*r*.81,col,GILT)
		_:
			for j in 3: _bar(a+X*s*.105*j,a+X*s*(.14+.19*j)+U*(r+.33-.13*j),.11,0,col)

func _implement(c:Vector3,s:int) -> void:
	var side := X*s
	var h := c+F*.79
	match design:
		FENRICK: # Seal press and writ shield
			if s<0:
				_plate(c+F*.24,X*.37,U*.58,WINE,GILT)
				_plate(c+F*.3,X*.24,U*.41,BONE,RUST)
				_bulb(c+F*.35,.18,.18,.05,BLOOD)
			else:
				_bar(c-F*.28,h,.066,.105,HIDE)
				_profile(h,[[-.34,0,0],[-.34,.37,.37],[-.23,.37,.37],[-.05,.18,.18],[.31,.14,.14],[.35,0,0]],GILT)
				_bulb(h-U*.34,.31,.061,.31,FIRE)
		SARLA:
			_braid(c,h+side*.33+F*.47,.069)
		MAUD: # Paired bodkins
			_loop(c-F*.23,U*.21,F*.29,.038,GILT)
			_bar(c,c+F*1.59,.097,0,STEEL,5)
			_bar(c-U*.24,c+U*.24,.047,.047,GILT)
		OSWYN:
			_bar(c-F*.23,h,.052,.063,BONE)
			for i in 7:
				var nib := c+F*(.19+.099*i)
				_bar(nib,nib+side*(.32+.095*cos(i*3.))+F*.11,.083,0,BONE)
			_maw(h,.141,9)
		HOLT:
			_bulb(c+F*.16,.308,.28,.26,MAIL)
			for i in range(-2,3):
				var knuckle := c+X*.135*i+F*.32
				var tip := knuckle+F*(.61-.094*absi(i))+X*.071*i
				_bar(knuckle,tip,.088,.059,GILT)
				_bar(tip,tip-U*.29+F*.1,.062,0,STEEL)
		MERVA:
			_bar(c,h,.113,.074,HIDE)
			for i in range(-1,2):
				var fork := h+X*.28*i+F*.19
				_bar(h,fork,.084,.059,MOSS)
				_bar(fork,fork+F*.54-X*.21*i,.07,0,BONE)
			_maw(h,.178,11)
		BRANNOC:
			var hub := c+F*.58
			_loop(hub,F*.53,U*.53,.099,GILT,22)
			for i in 10:
				var d := F*cos(i*TAU/10)+U*sin(i*TAU/10)
				_bar(hub+d*.52,hub+d*.81,.106,0,HOT,5)
		GULVER:
			if s>0:
				_bar(c-F*.54,h+F*.24,.074,.083,STEEL)
				h += F*.45
				_profile(h,[[-.34,0,0],[-.26,.29,.33],[.07,.43,.51]],MAIL)
				_loop(h+U*.07,X*.43,F*.51,.04,GILT)
				_bulb(h,.399,.06,.46,FIRE)
			else:
				_loop(c+F*.23,X*.59,U*.59,.074,RUST)
				_bulb(c+F*.23,.58,.58,.18,MAIL)
				_bulb(c+F*.4,.14,.14,.1,HOT)
		TOLLUND:
			_bar(c,h,.083,.094,MAIL)
			_bell(h-U*.19,1.14 if s>0 else .88)
		PLANK,SALT,DREN:
			if s<0:
				if design==PLANK: _plate(c+F*.26,X*.27,U*.74,HIDE,RUST)
				elif design==SALT: _chain(c,c-U*.76,.0,9); _bulb(c-U*.81,.19,.21,.19,PEARL,5)
				else: _bulb(c+F*.21,.42,.42,.1,RUST); _loop(c+F*.26,X*.41,U*.41,.043,GILT)
				return
			_bar(c-F*.49,h+F*.34,.058,.074,HIDE)
			if design==PLANK:
				_plate(h,F*.31,U*.41,MAIL,STEEL)
				for i in 6: _bar(h+F*(i*.11-.28)-U*.41,h+F*(i*.11-.22)-U*.58,.064,0,STEEL)
			elif design==SALT:
				for i in range(-3,4):
					var v := h+F*.112*i
					_bar(v,v+F*.086*i-U*(.41+.047*i*i),.153,0,PEARL,4)
			else:
				_bulb(h,.102,.47,.47,RUST,16)
				_loop(h,F*.46,U*.46,.066,GILT,18)
				for j in range(-3,4):
					var edge := h+F*.132*j
					_bar(edge,edge-U*(.62-.018*j*j),.079,.061,STEEL)
				for k:int in SIDES: _loop(h+X*.079*k,F*.23,U*.23,.031,GILT)

func animate(pose:String,p:float,t:float) -> void:
	if joints.is_empty(): return
	p = clampf(p,0.,1.)
	var wind := smoothstep(0.,1.,p) if pose=="wind" else 0.
	var hit := 0.
	if pose=="strike":
		wind = 1.-smoothstep(0.,.32,p)
		hit = smoothstep(0.,.33,p)*(1.-smoothstep(.41,1.,p))
	var hurt := sin(PI*pow(p,.61)) if pose=="hurt" else 0.
	var dead := smoothstep(0.,1.,p) if pose=="dead" else 0.
	const CADENCE = [8.,8.,8.,6.4, 9.2,5.7,6.2,5.4, 10.8,7.1,7.6,5.9, 8.6,4.8,9.6,4.6]
	var phase:float = t*CADENCE[design]
	var run := float(pose=="run")
	var step := sin(phase)*run
	var breath := sin(t*(3.7 if kind==1 else 2.3))*(1.-dead)
	var turn := .105*step+(.53*wind-.46*hit if kind in [0,2] else 0.)
	var pitch := .021*breath-.13*run+.16*wind-.31*hit+.32*hurt
	var body:Node3D = joints.body
	body.position = rest.body+F*(.31*hit-.14*wind-.18*hurt)
	if variant:
		var sway := cos(phase)*run
		var roll := .0
		match design:
			FENRICK: pitch += .12*run+.19*wind; turn *= .37
			SARLA: body.position.x += .22*step; turn += .32*sway+.6*(wind-hit)
			PLANK: roll = .18*maxf(step,0.)-.18*hit; step *= .78
			BRANNOC: roll = .17*step; pitch -= .15*run; turn += .45*(wind-hit)
			MAUD: turn += .27*step-.47*wind+.53*hit; step *= .63
			OSWYN: body.position.y += .14*absf(step); pitch += .22*sway-.22*hit
			SALT: roll = .14*sway+.24*wind; turn += .35*step+.41*(wind-hit)
			GULVER: pitch -= .21*absf(step); turn += .68*wind-.55*hit
			HOLT: pitch -= .28*run; roll = -.13*step; turn += .37*step
			MERVA: body.position += F*(.21*sway+.21*hit); pitch -= .31*absf(step)+.18*hit
			DREN: roll = -.18*step; turn += .73*(wind-hit); pitch += .14*sway
			TOLLUND: roll = .24*step+.33*(wind-hit); pitch += .11*run
		body.position.x -= roll*.58
		joints.mantle.rotation = Vector3(.04*absf(step)+.065*wind,0,-.33*roll)
		body.rotation = Vector3(pitch,turn,roll+.059*hurt)
	else:
		body.rotation = Vector3(pitch,turn,.059*hurt)
	if kind==1:
		body.rotation.z += .09*step+.04*breath
		body.scale = Vector3(1.+.24*dead,1.-.78*dead,1.+.24*dead)
		joints.train.scale = body.scale
		joints.train.rotation.y = .16*step+.04*breath
		body.position.y *= body.scale.y
	else:
		body.position.y += .017*breath+.06*absf(step)-.08*wind-.81*dead
		body.rotation.x += 1.5*dead
	joints.head.rotation = Vector3(-pitch*.6-.2*wind+.17*hit,-turn*.69+.054*breath,.048*breath)
	for s:int in SIDES:
		var key := str(s)
		if kind==0: joints["door"+key].rotation.y = -s*(.051*breath+.68*wind+.31*hit)
		if kind!=1:
			var bend := maxf(0.,-s*cos(phase))*run
			var leg:Node3D = joints["leg"+key]
			leg.position = rest["leg"+key]+U*(.085*bend-.08*wind-.81*dead)
			leg.rotation = Vector3(.42*s*step+.31*bend+.37*wind+1.47*dead,0,.13*s*dead)
			joints["shin"+key].rotation.x = -.63*bend-.71*wind
		var arm := Vector3(-.33*step*s+.052*breath+.29*hurt,0,s*(.064*breath+.21*dead))
		var wrist := Vector3(.04*breath,0,0)
		if variant:
			var tool := Vector3(.07*breath,-s*.29,0)
			if s>0 and design in [PLANK,SALT,DREN,GULVER,FENRICK]:
				tool.y -= .69*(1.-wind-hit)
			var beat := sin(PI*p*2.)*hit if pose=="strike" else 0.
			match design:
				FENRICK: # Stamp down behind a raised writ
					arm.x += 2.12*wind+.81*hit if s>0 else .63+.46*wind-.42*hit
					tool.x -= .61*hit if s>0 else arm.x
				SARLA: # Wind braids apart, then lash across the chest
					arm += Vector3(.4+.82*hit,s*(.72*hit-.6*wind),s*(.31+.89*wind))
					tool += Vector3(-.37-.53*hit+.34*step,s*(.74*hit-.63*beat),0)
				PLANK: # Shield lead, low horizontal saw
					arm.x += .53+.61*hit if s>0 else .49+.71*wind
					arm.y += -.83*wind+.91*hit if s>0 else -.32*wind
					tool += Vector3(-arm.x+.31*wind,0,1.43*hit if s>0 else 0.)
				BRANNOC: # Counter-rotating grinding wheels
					arm += Vector3(.22+.94*hit+.5*s*wind,s*.38*hit,s*.76*wind)
					tool += Vector3(-arm.x+.17*cos(phase)*run,0,s*(1.44*wind-1.13*hit))
				MAUD: # Close both needles like shears
					arm += Vector3(.36+.91*hit+s*.13*hit,s*(.69*hit-.52*wind),s*.49*wind)
					tool += Vector3(-arm.x+.18*hit,s*.38*hit,0)
				OSWYN: # Staggered rakes
					arm += Vector3(.72+(1.+.56*s)*wind+.33*hit+s*.54*beat,s*.41*hit,s*.41)
					tool += Vector3(-.46-.45*hit,0,s*(1.1*wind-.64*beat))
				SALT: # Rock the chain, then split overhead
					arm.x += 2.37*wind+.89*hit if s>0 else .48*step+.86*wind-.47*hit
					tool.x += -.42*hit if s>0 else -.69*step-.83*wind+1.23*hit
				GULVER: # Scoop under the lid and overturn the bowl
					arm.x += .29-.51*wind+1.11*hit if s>0 else .65+.41*wind
					tool += Vector3(-arm.x+.78*hit if s>0 else -arm.x,0,2.69*hit if s>0 else 0.)
				HOLT: # Hook with the leading claw, follow with the other
					arm += Vector3(.49+.84*hit+s*.5*beat,s*(.69*hit-.39*wind),s*(.22+.79*wind))
					tool += Vector3(-.49-.48*hit,s*.24*hit,s*1.16*wind)
				MERVA: # Rear up and spear down
					arm += Vector3(.26+1.77*wind+.93*hit,s*.27*hit,s*.38*wind)
					tool += Vector3(-.28-.68*hit+.22*step,s*.33*hit,0)
				DREN: # Feint with the buckler, reverse the copper axe
					arm.x += .52+1.21*wind+.41*hit if s>0 else .67+.72*wind-.38*hit
					arm.y += -.47*wind+1.16*hit if s>0 else -.33*wind
					tool += Vector3(-.58*arm.x,0,PI*hit if s>0 else 0.)
				TOLLUND: # Swing both bells inward on opposing arcs
					arm += Vector3(.35+(1.1+.64*s)*wind+.81*hit,s*.61*hit,s*.71*wind)
					tool += Vector3(-.71*arm.x+.32*step,0,s*(.87*wind-1.37*hit+.37*beat))
			joints["tool"+key].rotation = tool
		elif kind==1:
			arm += Vector3(.51*wind+1.51*hit,s*.54*hit,s*(.26+.78*wind))
			wrist.x += .71*wind-.23*hit
		elif kind==3:
			arm.x += 2.37*wind+1.18*hit
			arm.y += s*(.46*hit-.21*wind)
			wrist.x += .34*wind-.18*hit
		elif s==1:
			arm.x += (1.93 if kind==2 else 1.31)*wind+.72*hit
			arm.y += -.54*wind+.94*hit
			wrist.x += .46*wind-.17*hit
			wrist.y = -.62*(1.-wind-hit)
		else:
			arm.z -= .41*wind+.23*hit
			arm.x += .56*wind-.17*hit
		joints["arm"+key].rotation = arm
		joints["hand"+key].rotation = wrist
