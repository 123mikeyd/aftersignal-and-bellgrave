extends Node3D
## Ground pivot, front +Z. World handles range, mining rewards and trade.
var kind = 0
const IRON = "393740"
const EDGE = "98949a"
const BRASS = "ca8b40"
const GOLD = "ffcd69"
const WOOD = "633820"
const OAK = "976039"
const DARK = "241c20"
const BONE = "d2b98e"
const AXLE = Vector3(.91,1.16,.68)
const STRIKE = Vector3(.03,.97,.68)
static var _cache := {}
static var _finish: ShaderMaterial
var _batch: SurfaceTool
var _rng := RandomNumberGenerator.new()
var _body: MeshInstance3D
var _hammer: MeshInstance3D
var _sparks: MultiMeshInstance3D
var _fire: OmniLight3D
var _time := 0.0
var _spent := false

func _ready() -> void:
	set_process(false)
	if kind not in range(6): return
	if not _cache.has(kind):
		_rng.seed = 345+kind
		_begin()
		match kind:
			0: _forge()
			5: _cart()
			_: _deposit()
		_cache[kind] = _bake()
	_body = _place(kind,"Station")
	if kind == 0:
		_machine()
		set_process(true)
		_process(0)
	if _spent: exhaust()

func exhaust() -> void:
	_spent = true
	if not _body: return
	_body.set_instance_shader_parameter("heat",0.0)
	if kind in range(1,5):
		_body.scale = Vector3(.83,.16,.83)
		_body.position.y = -.036
	if _fire:
		_fire.hide()
		_sparks.hide()
		_hammer.rotation.z = 0
		set_process(false)

func _place(key, label: String) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = _cache[key]
	part.name = label
	add_child(part)
	return part

# One shared surface per rigid assembly. UV stores metalness and incandescence.
func _begin() -> void:
	if not _finish:
		_finish = ShaderMaterial.new()
		_finish.shader = Shader.new()
		_finish.shader.code = """shader_type spatial;
instance uniform float heat = 1.0;
varying vec3 p;
void vertex(){ p=VERTEX; }
float grit(vec3 v){
 vec3 a=fract(floor(v)*.1031); a+=dot(a,a.yzx+33.33);
 return fract((a.x+a.y)*a.z);
}
void fragment(){
 float g=grit(p*218.)*.18+grit(p*46.)*.1;
 vec3 c=COLOR.rgb;
 if(!OUTPUT_IS_SRGB) c=pow(c,vec3(2.2));
 ALBEDO=c*(.82+g)*mix(.24,1.,heat);
 METALLIC=UV.x; ROUGHNESS=.73+g*.5-.64*UV.x;
 EMISSION=c*UV.y*heat;
}"""
	_batch = SurfaceTool.new()
	_batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	_batch.set_material(_finish)

func _bake() -> ArrayMesh:
	_batch.index()
	var model := _batch.commit()
	_batch = null
	return model

func _paint(c: String, glow: float) -> void:
	_batch.set_color(Color(c))
	_batch.set_uv(Vector2(.76 if c in [IRON,EDGE,BRASS,GOLD] else .0,glow))

func _tri(a: Vector3,b: Vector3,c: Vector3) -> void:
	_batch.set_normal((c-a).cross(b-a).normalized())
	_batch.add_vertex(a)
	_batch.add_vertex(b)
	_batch.add_vertex(c)

# Regular frustum along arbitrary axis; four sides give square-cut timber.
func _beam(a: Vector3,b: Vector3,r: float,col: String,top:=-1.0,n:=8,glow:=0.0,roll:=0.0) -> void:
	_paint(col,glow)
	var axis := (b-a).normalized()
	var x := axis.cross(Vector3.UP if absf(axis.y)<.99 else Vector3.BACK).normalized()
	var z := x.cross(axis)
	if top < 0: top = r
	for i in n:
		var t := TAU*i/n+roll
		var u := x*cos(t)+z*sin(t)
		var v := x*cos(t+TAU/n)+z*sin(t+TAU/n)
		var d := a+r*u
		var e := a+r*v
		var f := b+top*u
		var h := b+top*v
		_tri(a,e,d)
		_tri(d,e,f)
		if top>0:
			_tri(f,e,h)
			_tri(b,f,h)

func _box(p: Vector3,s: Vector3,col: String,angle:=0.0,axis:=Vector3.BACK,glow:=0.0) -> void:
	_paint(col,glow)
	var basis3 := Basis(axis,angle)
	var axes := [basis3.x*s.x*.5,basis3.y*s.y*.5,basis3.z*s.z*.5]
	for i in 3:
		for signum in [-1,1]:
			var m: Vector3 = p+axes[i]*signum
			var u: Vector3 = axes[(i+1)%3]*signum
			var v: Vector3 = axes[(i+2)%3]
			_tri(m-u-v,m-u+v,m+u+v)
			_tri(m-u-v,m+u+v,m+u-v)

func _rock(p: Vector3,r: float,c: String,glow:=0.0) -> void:
	var a := p-Vector3.UP*r*.58
	var b := p+Vector3.UP*r*.26
	var t := _rng.randf()*TAU
	_beam(a,b,r,c,r*.83,7,glow,t)
	_beam(b,b+Vector3(.15,.46,.07)*r,r*.83,c,r*.44,7,glow,t)

func _deposit() -> void:
	_rock(Vector3.ZERO,.62,"383238")
	for i in 29:
		var p := Vector3.RIGHT.rotated(Vector3.UP,i*2.4)*_rng.randf_range(.37,.75)
		_rock(p,_rng.randf_range(.05,.21),"514442" if i%3 else DARK)
	match kind:
		1:
			for i in 9:
				var p := Vector3.RIGHT.rotated(Vector3.UP,i*2.4)*sqrt(i)*.162
				var r := .49-i*.031
				p.y = r*.96
				_rock(p,r,"4c4142" if i%2 else "373640")
				for j in 6:
					var d := Vector3.RIGHT.rotated(Vector3.UP,j*1.047+i)*r
					var a := p+d*.92-Vector3.UP*r*_rng.randf_range(.08,.44)
					var b := p+d.rotated(Vector3.UP,.35)*.62+Vector3.UP*r*.48
					_beam(a,b,r*.14,"753b2a",r*.19,5)
					for k in 5:
						var q := a.lerp(b,k*.25)+d*_rng.randf_range(-.02,.07)
						_beam(q-d*.1,q+d*.1,r*_rng.randf_range(.12,.23),[EDGE,IRON,"8d4934","b36e45"][_rng.randi_range(0,3)],r*.063,5,.19,k*.47)
		2: _ossuary()
		3:
			for i in 13:
				var d := Vector3.RIGHT.rotated(Vector3.UP,i*2.4)*sqrt(i)*.14
				_rock(d+Vector3.UP*.16,.23,"393048")
				var a := d*.74+Vector3.UP*.17
				var b := d*1.31+Vector3.UP*(1.08-i*.052)
				var tip := (b-a).normalized()
				var r := .147-i*.005
				_beam(a,b,r,"326780" if i%2 else "5950a0",r*.86,6,.48)
				_beam(b,b+tip*r*1.8,r*.86,"83efff" if i%2 else "bfaaff",0,6,.92)
				_beam(b-tip*.045,b-tip*.027,r*.89,"91efff",-1,6,.75)
		4:
			for i in 33:
				var d := Vector3.RIGHT.rotated(Vector3.UP,i*2.4)*sqrt(i)*.113
				var w := _rng.randf_range(.14,.32)
				var h := (.94-d.length())*_rng.randf_range(.48,1.06)
				var angle := -d.x*.65
				var p := d+Vector3.UP*(h*.5+.06)
				_box(p,Vector3(w,h,w),"ce997e" if i%2 else "dbbea7",angle)
				for j in 3:
					_box(p+Vector3.UP.rotated(Vector3.BACK,angle)*(h*.5+j*.035),Vector3(w+.025-j*.052,.042,w+.025-j*.052),["ba927b","d2b99b","ead3b9"][j],angle,Vector3.BACK,.13)

func _ossuary() -> void:
	for i in 17:
		var d := Vector3.RIGHT.rotated(Vector3.UP,i*2.4)
		var p := d*.38+Vector3.UP*(.11+i*.014)
		var v := d.rotated(Vector3.UP,1.18)*_rng.randf_range(.21,.43)+Vector3.UP*.074
		_beam(p-v,p+v,.035,BONE)
		for side in [-1,1]:
			for j in [-1,1]: _rock(p+v*side+Vector3.UP*.028*j,.057,BONE)
	for p in [Vector3(-.28,.43,.23),Vector3(.27,.36,.4),Vector3(.07,.56,-.12)]:
		_rock(p,.19,BONE,.19)
		_box(p+Vector3(0,-.085,.125),Vector3(.23,.126,.13),BONE)
		for side in [-1,1]:
			_beam(p+Vector3(.071*side,.004,.11),p+Vector3(.071*side,.004,.183),.053,DARK,.041)
			_box(p+Vector3(.072*side,.049,.162),Vector3(.116,.029,.047),BONE,.17*side)
		_beam(p+Vector3(0,-.064,.18),p+Vector3(0,-.064,.197),.034,DARK,-1,3,0,PI*.5)
		for j in 6: _box(p+Vector3((j-2.5)*.032,-.147,.18),Vector3(.026,.056,.04),"f4dfb1",0,Vector3.BACK,.31)

func _forge() -> void:
	# Firebrick hearth, recessed grate and radial voussoirs.
	var f := Vector3(-.39,0,-.55)
	for i in 22:
		_rock(Vector3(_rng.randf_range(-1.48,1.4),0,_rng.randf_range(-1.12,.99)),_rng.randf_range(.058,.154),"494042")
	for row in 12:
		var w := clampf(1.96-(row-5)*.34,.78,1.96)
		var count := 4 if row<7 else 2
		for j in count:
			var p := f+Vector3(w*((j+.5)/count-.5),.12+row*.24,0)
			if row in [3,4,5,6] and j in [1,2]: p.z -= .39
			_box(p,Vector3(w/count-.012,.232,1.06 if row<7 else .76),["615150","473f41","534849","55413a"][(j+row*3)%4],_rng.randf_range(-.012,.012))
	for y in [.71,1.75,2.65,2.91]:
		var w := 2.07 if y<2 else .94
		_box(f+Vector3.UP*y,Vector3(w,.11,1.24 if y<2 else .94),IRON)
		for j in 7: _rock(f+Vector3(w*(j-3)*.14,y,.625 if y<2 else .47),.033,BRASS)
	_box(f+Vector3.UP*2.973,Vector3(.68,.02,.69),DARK)
	for i in 11:
		var a := (i+.5)*PI/11
		_box(f+Vector3(.61*cos(a),1.09+.61*sin(a),.57),Vector3(.29 if i!=5 else .37,.168,.31),"887064" if i%2 else "715950",a)
	for side in [-1,1]:
		_box(f+Vector3(.61*side,.926,.57),Vector3(.27,.33,.31),"7a6154")
	_box(f+Vector3(0,1.04,.16),Vector3(.94,.62,.058),DARK)
	for i in 38:
		var p := f+Vector3(_rng.randf_range(-.4,.4),.82,_rng.randf_range(.23,.63))
		_rock(p,.094,"ff4813" if i%3 else DARK,2.2)
		if i%2:
			_beam(p,p+Vector3(.055,_rng.randf_range(.19,.59),-.06),.099,"ff7517" if i%3 else "ffce48",0,5,3.2)
	for j in 7: _beam(f+Vector3((j-3)*.14,.74,.67),f+Vector3((j-3)*.14,.96,.67),.021,IRON)
	# Hoop-bound stump, waist, horn, polished face and billet.
	var p := Vector3(.03,0,.68)
	_beam(p,p+Vector3.UP*.57,.334,WOOD,.29,12)
	for y in [.08,.48]: _beam(p+Vector3.UP*y,p+Vector3.UP*(y+.064),.348-y*.077,IRON,-1,12)
	for j in 12:
		var d := Vector3.RIGHT.rotated(Vector3.UP,j*PI/6)
		_beam(p+d*.333,p+d*.29+Vector3.UP*.57,.013,OAK)
		_rock(p+d*.318+Vector3.UP*.51,.026,BRASS)
	for y in [.61,.85]: _box(p+Vector3.UP*y,Vector3(.63,.094,.34),IRON)
	_box(p+Vector3.UP*.73,Vector3(.32,.22,.26),IRON)
	_box(p+Vector3.UP*.915,Vector3(.67,.05,.36),EDGE)
	_beam(p+Vector3(-.29,.82,0),p+Vector3(-.72,.898,0),.145,EDGE,.017,10)
	_box(p+Vector3.UP*.96,Vector3(.112,.04,.54),"ff8125",0,Vector3.BACK,2.6)
	for z in [.47,.89]:
		_box(Vector3(.91,.6,z),Vector3(.21,1.2,.18),WOOD)
		for y in [.12,1.13]: _box(Vector3(.91,y,z),Vector3(.245,.15,.2),IRON)
		_beam(Vector3(.91,.78,z),Vector3(1.35,.04,z),.075,OAK,-1,4)
	_beam(AXLE-Vector3.BACK*.38,AXLE+Vector3.BACK*.38,.079,BRASS)
	for i in 9:
		var q := Vector3(.71+i%3*.17,.055+floorf(i/3.0)*.127,-.43)
		_beam(q-Vector3.BACK*.42,q+Vector3.BACK*.42,.092,WOOD,-1,9)
		_beam(q+Vector3.BACK*.42,q+Vector3.BACK*.43,.072,OAK)

func _machine() -> void:
	if not _cache.has("hammer"):
		_begin()
		_box(Vector3(-.31,0,0),Vector3(1.29,.118,.147),OAK)
		for x in [-.65,-.55,-.12,.24]: _box(Vector3(x,0,0),Vector3(.058,.14,.171),IRON)
		_box(Vector3(-.88,0,0),Vector3(.213,.314,.22),IRON)
		for y in [-.169,.169]: _box(Vector3(-.88,y,0),Vector3(.226,.042,.23),EDGE)
		_rock(Vector3(-.88,0,.11),.049,BRASS)
		_cache.hammer = _bake()
		_begin()
		_beam(Vector3.DOWN*.5,Vector3.UP*.5,.49,"ffb62d",.07,4,5.0)
		_cache.spark = _bake()
	_hammer = _place("hammer","Hammer")
	_hammer.position = AXLE
	_sparks = MultiMeshInstance3D.new()
	_sparks.name = "Sparks"
	_sparks.multimesh = MultiMesh.new()
	_sparks.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_sparks.multimesh.mesh = _cache.spark
	_sparks.multimesh.instance_count = 26
	_sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_sparks)
	_fire = OmniLight3D.new()
	_fire.position = Vector3(-.39,1.1,.25)
	_fire.light_color = Color("ff6a1c")
	_fire.omni_range = 3.9
	_fire.distance_fade_enabled = true
	_fire.distance_fade_begin = 22
	add_child(_fire)

func _process(delta: float) -> void:
	_time += delta
	var t := fmod(_time,1.2)
	_hammer.rotation.z = -.98*smoothstep(.13,.91,t)*(1.0-pow(clampf((t-.91)/.29,0,1),2))
	_fire.light_energy = 2.9+.27*sin(_time*17)+.15*sin(_time*31)+maxf(0,1-t*8)
	_sparks.visible = t<.38
	if not _sparks.visible: return
	for i in _sparks.multimesh.instance_count:
		var velocity := Vector3.RIGHT.rotated(Vector3.UP,i*2.4)*(1.0+i%7*.33)+Vector3.UP*(1.14+i%5*.54)
		var p := STRIKE+velocity*t+Vector3.DOWN*6.7*t*t
		var b := Basis(Quaternion(Vector3.UP,(velocity+Vector3.DOWN*13.4*t).normalized()))
		_sparks.multimesh.set_instance_transform(i,Transform3D(b.scaled_local(Vector3(.019,.105,.019)*(1-t/.38)),p))

func _cart() -> void:
	# Two iron-shod wheels and strapped oak bed.
	_beam(Vector3(-1.39,.51,0),Vector3(1.39,.51,0),.076,IRON)
	for side in [-1,1]:
		var hub := Vector3(side*1.18,.51,0)
		for i in 16:
			var d := Vector3.UP.rotated(Vector3.RIGHT,i*TAU/16)
			var e := d.rotated(Vector3.RIGHT,TAU/16)
			_beam(hub+d*.445,hub+e*.445,.068,OAK,-1,6)
			_beam(hub+d*.495,hub+e*.495,.029,IRON,-1,6)
			if i%2==0: _beam(hub,hub+d*.43,.034,WOOD)
		_beam(hub-Vector3.RIGHT*.138,hub+Vector3.RIGHT*.138,.122,WOOD)
		_rock(hub+Vector3.RIGHT*side*.154,.081,BRASS)
		for z in [-.56,.56]:
			var post := Vector3(side*.996,0,z)
			_beam(post+Vector3.UP*.53,post+Vector3.UP*2.14,.051,OAK)
			for y in [.64,.96,1.92,2.08]: _beam(post+Vector3.UP*y,post+Vector3.UP*(y+.062),.068,BRASS)
			_beam(post+Vector3.UP*1.68,post+Vector3(-side*.38,2.13,0),.039,WOOD)
		_box(Vector3(side*.76,.305,.51),Vector3(.11,.61,.12),WOOD)
		for j in 3: _box(Vector3(side*1.014,.7+j*.122,0),Vector3(.064,.112,1.18),WOOD)
	for j in 7: _box(Vector3(0,.622,(j-3)*.179),Vector3(2.12,.105,.174),OAK)
	for z in [-.61,.61]:
		for i in 3: _box(Vector3(0,.714+i*.113,z),Vector3(2.1,.104,.07),WOOD if i%2 else "78452a")
		for x in [-.94,-.55,.55,.94]:
			_box(Vector3(x,.8,z*1.063),Vector3(.079,.46,.036),IRON)
			for y in [.65,.92]: _rock(Vector3(x,y,z*1.1),.024,BRASS)
	_box(Vector3(0,1.04,.18),Vector3(2.27,.102,1.28),OAK)
	_box(Vector3(0,1.095,.37),Vector3(.73,.015,.89),"204748")
	# Curved panelled awning, valance, sewn gold hem and hanging drops.
	for i in 11:
		var x := (i-5)*.218
		var c := "722437" if i%2==0 else "412034"
		for j in 10:
			var a := (j-4.5)*.26
			_box(Vector3(x,1.96+.56*cos(a),.86*sin(a)),Vector3(.218,.041,.282*Vector2(.56*sin(a),.86*cos(a)).length()),c,atan2(.56*sin(a),.86*cos(a)),Vector3.RIGHT)
		for side in [-1,1]:
			var q := Vector3(x,2.04,side*.834)
			_box(q,Vector3(.216,.184,.036),c)
			_box(q-Vector3.UP*.078,Vector3(.216,.021,.044),BRASS)
			_box(q-Vector3.UP*.117,Vector3(.147,.147,.03),c,PI/4)
			_rock(q-Vector3.UP*.205,.023,GOLD,.21)
	# Ledger bindings, page blocks and spine bands.
	for i in 5:
		var q := Vector3(-.71,1.135+i*.09,.45)
		var c: String = ["315054","572336","452a20"][i%3]
		_box(q,Vector3(.396,.068,.274),BONE)
		for y in [-.04,.04]: _box(q+Vector3.UP*y,Vector3(.43,.014,.31),c)
		_box(q+Vector3.BACK*.145,Vector3(.43,.09,.023),c)
		for x in [-.174,.146,.173]: _box(q+Vector3(x,0,.16),Vector3(.012,.082,.01),BRASS)
	for i in 17:
		var q := Vector3(.53+i%4*.115,1.092,.33+floorf(i/4.0)*.105)
		for j in 1+i*7%9:
			_beam(q,q+Vector3.UP*.016,.051,GOLD if j%2 else BRASS,-1,10,.28)
			q.y += .017
	var pivot := Vector3(0,1.69,.45)
	_beam(pivot-Vector3.UP*.59,pivot-Vector3.UP*.51,.154,BRASS,.068)
	_beam(pivot-Vector3.UP*.54,pivot+Vector3.UP*.093,.027,BRASS)
	_rock(pivot+Vector3.UP*.11,.048,GOLD,.35)
	for side in [-1,1]:
		var tip: Vector3 = pivot+Vector3(.317,.039,0)*side
		_beam(pivot,tip,.023,GOLD,.015)
		var pan := tip-Vector3.UP*.308
		for j in 3: _beam(tip,pan+Vector3.RIGHT.rotated(Vector3.UP,j*TAU/3)*.126,.007,BRASS)
		_beam(pan-Vector3.UP*.058,pan,.062,BRASS,.132,14)
		_beam(pan,pan+Vector3.UP*.011,.134,GOLD,-1,14,.24)
