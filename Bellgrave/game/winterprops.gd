extends Node3D
## Visual markers. Set kind before adding to the world; interaction belongs to the caller.
@export_range(0, 5) var kind: int = 0

const SLATE = 0
const IRON = 1
const GOLD = 2
const SNOW = 3
const OAK = 4
const WINE = 5
const FIRE = 6
const SUN = 7
const ICE = 8
const RUBY = 9
const PALETTE = ['485267','211f29','cf9147','cedfeb','633932','861e32','ff5414','ffce61','56ebff','ff2032']
const FRONT = Basis(Vector3.RIGHT, PI/2)
static var library := {}
var batches := {}
var spirit: MeshInstance3D
var lamp: OmniLight3D
var time := 0.0

func _ready() -> void:
	if not library.has(kind):
		match kind:
			0: _hearth()
			1: _relic()
			2: _gate()
			3: _winch()
			4: _throne()
			5: _ferry()
			_: return
		library[kind] = [_bake(false), _bake(true)]
		batches.clear()
	var body := MeshInstance3D.new()
	body.mesh = library[kind][0]
	add_child(body)
	if library[kind][1] != null:
		spirit = MeshInstance3D.new()
		spirit.mesh = library[kind][1]
		spirit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(spirit)
		spirit.position.y = [1.03,2.15,0,0,2.55,0][kind]
	set_process(spirit != null)
	if kind != 3:
		lamp = OmniLight3D.new()
		lamp.light_color = Color(PALETTE[[FIRE,ICE,RUBY,GOLD,SUN,ICE][kind]])
		lamp.position = Vector3(0,[1.48,1.93,2.25,0,2.45,1.5][kind],-.58)
		lamp.omni_range = 4.6 if kind == 0 else 3.1
		lamp.light_energy = 1.15
		add_child(lamp)

func _process(delta: float) -> void:
	time += delta
	if kind == 0:
		var flicker := sin(time*11)*.09 + sin(time*17)*.065
		spirit.scale.y = 1.0 + flicker
		spirit.rotation.y = time*.7
		lamp.light_energy = 2.5 + flicker*5
	else:
		lamp.light_energy = 1.4 + .45*sin(time*3)
		if kind == 1:
			spirit.position.y = 2.15 + .09*sin(time*2)
			spirit.rotation.y = time*.72
		else:
			spirit.rotation.z = time*.18

# Merge the ornament into one surface per finish, shared by all copies.
func _bake(moving: bool) -> ArrayMesh:
	var result := ArrayMesh.new()
	for key in batches:
		if (key >= 10 and key < 20) != moving: continue
		var k: int = key % 10
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(PALETTE[k])
		mat.metallic = .55 if k in [IRON,GOLD] else .05
		mat.roughness = .32 if k in [IRON,GOLD,ICE] else .78
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		if k >= FIRE or k == GOLD:
			mat.emission_enabled = true
			mat.emission = mat.albedo_color
			mat.emission_energy_multiplier = .16 if k == GOLD else 1.25
		if key >= 20 and k in [ICE,SNOW]:
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.albedo_color.a = .65 if k == ICE else .46
		batches[key].set_material(mat)
		batches[key].commit(result)
	return result if result.get_surface_count() else null

func _surface(k: int) -> SurfaceTool:
	if not batches.has(k):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		batches[k] = st
	return batches[k]

func _box(k:int, p:Vector3, size:Vector3, rot:=Basis.IDENTITY):
	var m := BoxMesh.new()
	m.size = size
	_surface(k).append_from(m,0,Transform3D(rot,p))

func _rod(k:int, a:Vector3, b:Vector3, r:float, end:float=-1, sides:int=10):
	var m := CylinderMesh.new()
	m.bottom_radius = r
	m.top_radius = r if end < 0 else end
	m.height = a.distance_to(b)
	m.radial_segments = sides
	m.rings = 0
	_surface(k).append_from(m,0,Transform3D(Basis(Quaternion(Vector3.UP,a.direction_to(b))), (a+b)*.5))

func _tier(k:int,y:float,h:float,r:float,t:float=-1):
	_rod(k,Vector3.UP*y,Vector3.UP*(y+h),r,t,12)

func _ring(k:int,p:Vector3,r:float,w:float):
	var m := TorusMesh.new()
	m.inner_radius = r-w
	m.outer_radius = r+w
	m.rings = 36
	m.ring_segments = 8
	_surface(k).append_from(m,0,Transform3D(FRONT,p))

func _jewel(k:int,p:Vector3,r:float,h:float):
	_rod(k,p,p+Vector3.UP*h,r,0,5)
	_rod(k,p,p-Vector3.UP*h,r,0,5)

func _plinth():
	_tier(SLATE,0,.16,1.19,1.1)
	_tier(GOLD,.16,.04,1.06)
	_tier(IRON,.2,.12,.95,.86)
	for i in 12:
		var p := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/12)*.96
		_jewel(GOLD,p+Vector3.UP*.23,.042,.08)

func _hearth():
	_plinth()
	_tier(SLATE,.32,.34,.48,.3)
	_tier(GOLD,.63,.09,.4)
	_tier(IRON,.72,.34,.34,.79)
	_tier(GOLD,1,.07,.8)
	_tier(FIRE,1.07,.04,.68)
	for i in 12:
		var v := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/12)
		_rod(GOLD,v*.36+Vector3.UP*.71,v*.84+Vector3.UP*1.27,.064,0)
		var h := .52+.25*sin(i*4.2)
		_rod(10+FIRE,v*.38,v*.26+Vector3.UP*h,.19,0,6)
	_rod(10+SUN,Vector3.ZERO,Vector3(.14,1.02,.05),.35,0,7)
	for x in [-.98,.98]:
		for z in [-.64,.64]:
			var p := Vector3(x,0,z)
			_rod(IRON,p,p+Vector3.UP*2.5,.11,.075)
			for y in [.06,.32,2.14,2.4]: _rod(GOLD,p+Vector3.UP*y,p+Vector3.UP*(y+.09),.14)
			_rod(GOLD,p+Vector3.UP*2.1,Vector3(x*.43,2.62,z),.045)
	_tier(GOLD,2.46,.09,1.52)
	_tier(IRON,2.55,.84,1.53,.24)
	_tier(SNOW,2.71,.7,1.31,.24)
	_tier(GOLD,3.41,.61,.19,0)
	for i in 12:
		var v := Vector3.RIGHT.rotated(Vector3.UP,TAU*i/12)
		_rod(GOLD,v*1.54+Vector3.UP*2.51,v*.2+Vector3.UP*3.46,.046,.02)
		_rod(SNOW,v*1.42+Vector3.UP*2.48,v*1.42+Vector3.UP*(2.25+.11*sin(i*4)),.06,0)

func _relic():
	_plinth()
	_tier(SLATE,.32,.86,.61,.4)
	_tier(GOLD,1.18,.18,.45,.76)
	_tier(SNOW,1.36,.09,.78)
	for i in 12:
		var v := Vector3.RIGHT.rotated(Vector3.UP,TAU*i/12)
		_rod(GOLD,v*.59+Vector3.UP*.33,v*.4+Vector3.UP*1.2,.055,.035)
		_rod(SNOW,v*.72+Vector3.UP*1.4,v*.72+Vector3.UP*(1.05+.2*sin(i*5)),.075,0)
	var c := Vector3(0,2.15,.16)
	_ring(GOLD,c,.84,.048)
	_ring(ICE,c,.76,.014)
	for i in 16:
		var d := Vector3.UP.rotated(Vector3.BACK,i*TAU/16)
		_rod(GOLD,c+d*.83,c+d*(1.0 if i%4 else 1.29),.074,0,4)
	_jewel(10+ICE,Vector3.ZERO,.28,.59)
	for i in 5:
		var v := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/5)
		_jewel(10+SNOW,v*.43,.055,.19)
		_jewel(10+ICE,v*.59+Vector3.UP*.22,.03,.06)

func _gate():
	for s in [-1,1]:
		var x:float = s*4.62
		_box(SLATE,Vector3(x,2,0),Vector3(.64,4,.69))
		for y in [.17,3.7,4.02]: _box(GOLD,Vector3(x,y,0),Vector3(.76,.21,.82))
		_rod(IRON,Vector3(x,4,0),Vector3(x,5,0),.37,0,4)
		for i in 10:
			var u:float = s*(.2+i*.43)
			var h:float = 3.34+1.23*pow(1-i/9.0,2)
			_box(IRON,Vector3(u,h*.5,0),Vector3(.15,h,.18))
			_rod(GOLD,Vector3(u,h,0),Vector3(u,h+.42,0),.165,0,4)
			_jewel(RUBY,Vector3(u,h-.1,-.105),.07,.14)
			for y in [.39,2.94]: _jewel(GOLD,Vector3(u,y,-.19),.08,.12)
		for y in [.39,2.94]:
			_box(WINE,Vector3(2.17*s,y,0),Vector3(4.34,.32,.33))
			for dy in [-.16,.16]: _box(GOLD,Vector3(2.17*s,y+dy,0),Vector3(4.34,.042,.35))
		for y in [.6,3.42]:
			var a := Vector3(x,y,-.28)
			var b := Vector3(0,2,-.32)
			_rod(IRON,a,b,.126)
			for i in 17:
				var p := a.lerp(b,i/17.0)
				_rod(GOLD,p,p+a.direction_to(b)*.068,.139)
	var c := Vector3(0,2,-.47)
	_rod(WINE,c,c+Vector3.BACK*.87,.96,-1,12)
	_ring(GOLD,c,.96,.093)
	_ring(RUBY,c,.81,.032)
	_ring(GOLD,c+Vector3.UP*.18,.31,.099)
	_box(GOLD,c+Vector3.DOWN*.19,Vector3(.91,.59,.19))
	_jewel(IRON,c+Vector3(0,-.18,-.1),.17,.27)
	_jewel(RUBY,c+Vector3(0,-.18,-.21),.079,.17)

func _winch():
	for x in [-.85,.85]:
		_box(OAK,Vector3(x,.14,0),Vector3(.42,.28,2.44))
		for z in [-.94,.94]:
			_box(GOLD,Vector3(x,.16,z),Vector3(.45,.31,.17))
			_rod(IRON,Vector3(x,.22,z),Vector3(0,1.69,z*.45),.15,.1)
	for i in 20: _ring(OAK,Vector3(0,1.69,i*.052-.36),.4,.05)
	_rod(IRON,Vector3(0,1.69,-.91),Vector3(0,1.69,.93),.32)
	var c := Vector3(0,1.69,-.65)
	_ring(OAK,c,1.18,.16)
	for r in [.48,1.04,1.31]: _ring(GOLD,c+Vector3.FORWARD*.07,r,.047)
	for i in 12:
		var v := Vector3.UP.rotated(Vector3.BACK,TAU*i/12)
		_rod(OAK,c,c+v*1.54,.109,.073)
		_rod(GOLD,c+v*1.45,c+v*1.57,.105,.088)
		_jewel(GOLD,c+v*1.18+Vector3.FORWARD*.15,.076,.095)
	_ring(GOLD,c+Vector3.FORWARD*.24,.32,.063)
	_jewel(SUN,c+Vector3.FORWARD*.28,.128,.21)

func _throne():
	_tier(SLATE,0,.2,1.68,1.58)
	_tier(GOLD,.2,.08,1.51)
	_tier(IRON,.28,.2,1.41,1.26)
	_box(GOLD,Vector3(0,.73,0),Vector3(1.75,.5,1.37))
	_box(WINE,Vector3(0,1,0),Vector3(1.56,.19,1.29))
	_box(WINE,Vector3(0,1.87,.57),Vector3(1.64,1.92,.2))
	for s in [-1,1]:
		var x:float = s*.84
		_box(GOLD,Vector3(x,1.37,0),Vector3(.23,.21,1.61))
		_rod(GOLD,Vector3(x,.48,-.65),Vector3(x,1.47,-.65),.14)
		_jewel(SUN,Vector3(x,1.56,-.65),.122,.21)
		for i in 4:
			var p := Vector3(x+s*i*.203,.28,.55)
			var tip := p+Vector3.UP*(3.25+.32*cos(i*2))
			_rod(GOLD,p,tip,.16,.09,6)
			_rod(GOLD,tip,tip+Vector3.UP*.74,.156,0,5)
			_jewel(SUN,tip+Vector3.FORWARD*.11,.05,.19)
		for j in 3:
			var a := Vector3(x,2.5,.45-j*.09)
			for i in range(1,10):
				var t := i/9.0
				var b := Vector3(x*(1-t*t),2.5+t*(1.92-j*.25),a.z)
				_rod(GOLD if j!=1 else SUN,a,b,.076)
				a = b
	var c := Vector3(0,0,.17)
	_ring(10+SUN,c,.7,.036)
	_ring(10+GOLD,c,.57,.022)
	for i in 24:
		var v := Vector3.UP.rotated(Vector3.BACK,i*TAU/24)
		_rod(10+SUN,c+v*.68,c+v*(.87 if i%3 else 1.09),.046,0,4)
	_jewel(10+SUN,c,.16,.43)

# Clinker hull and wind-filled cloth use the same ruled panel construction.
func _panel(k:int,a:Vector3,b:Vector3,c:Vector3,d:Vector3):
	# Keep unindexed panels separate from indexed primitive meshes.
	var st := _surface(20+k)
	var n := (c-a).cross(b-a).normalized()
	for p in [a,b,c,a,c,d]:
		st.set_normal(n)
		st.add_vertex(p)

func _hull(t:float,s:int,h:float) -> Vector3:
	return Vector3(s*(.21+.34*h)*(1-t*t),.29+.51*h+.52*pow(t,4),t*(1.4+.24*h))

func _cloth(t:float,u:float) -> Vector3:
	return Vector3(u*(.96-.11*sin(t*PI)),2.62-1.55*t+.14*u*u*t,-.05-.39*sin(PI*t)*(1-.55*u*u))

func _ferry():
	_tier(SLATE,0,.16,.88,.8)
	_tier(SNOW,.16,.19,.83,.62)
	for s in [-1,1]:
		for i in 16:
			var t := i/8.0-1
			var b := t+.125
			for j in 4:
				var h := j*.25
				_panel(OAK if j%2 else IRON,_hull(t,s,h),_hull(b,s,h),_hull(b,s,h+.25),_hull(t,s,h+.25))
				_rod(GOLD,_hull(t,s,h),_hull(b,s,h),.015)
			_rod(SNOW,_hull(t,s,1),_hull(b,s,1),.049)
			if i%2: _jewel(GOLD,_hull(t,s,.69),.068,.098)
		var p := _hull(s,s,1)
		_rod(GOLD,p,p+Vector3.UP*.45,.09,.034)
		_ring(GOLD,p+Vector3(0,.41,-s*.14),.14,.033)
		_rod(GOLD,p,Vector3(0,2.74,0),.017)
	_rod(OAK,Vector3.UP*.34,Vector3.UP*2.99,.072,.039)
	_rod(GOLD,Vector3(-1.14,2.64,0),Vector3(1.14,2.64,0),.055)
	_jewel(ICE,Vector3.UP*3,.079,.2)
	for i in 12:
		var t := i/12.0
		var b := (i+1)/12.0
		for j in 10:
			var u := j*.2-1
			_panel(ICE if j%3 else SNOW,_cloth(t,u),_cloth(t,u+.2),_cloth(b,u+.2),_cloth(b,u))
		for u in [-1.,1.,t-.5,.5-t]:
			var end:float = sign(u)*1.0 if abs(u)==1 else (b-.5 if u==t-.5 else .5-b)
			_rod(GOLD,_cloth(t,u)+Vector3.FORWARD*.025,_cloth(b,end)+Vector3.FORWARD*.025,.026)
	_ring(GOLD,Vector3(0,1.85,-.47),.24,.037)
