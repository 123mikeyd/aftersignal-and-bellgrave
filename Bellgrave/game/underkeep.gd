extends Node3D
## The twelve stations. Coordinates below are in a facade frame: +Z faces inward.
const TITLES = ['Guild Hospice','Court of White Horses','Oubliette','Furnace','Drowned Clinic','Hanging Library','Giant Stair','Chapel','Belfry','Balcony','Mirror Choir','Coronation Hall']
const GLASS = ['ffb967','97d9ff','69a69d','ff5014','47e6d7','ee9046','bfcfff','e05d86','ffc663','83bcff','aca3ff','ffcc63']
const CLOTH = ['753229','345573','28413e','732918','1a5a60','582b25','454965','77244e','624331','2a4267','473863','841c2b']
const GOLD = Color('c69952')
const EDGE = Color('f0d18b')
const BONE = Color('e2d4b8')
const DARK = Color('171620')
const IRON = Color('403940')
const ROCK = Color('726962')
const WOOD = Color('603725')
const FIRE = Color('ffac42')
static func V(x:float,y:float,z:float) -> Vector3:
	return Vector3(x,y,z)
var room: StaticBody3D
var frame := Basis.IDENTITY
var batches := {}
var forms: Array[Mesh] = []
var rng := RandomNumberGenerator.new()
var index: int
var tint: Color
var cloth: Color
var stone: Color

func make(rooms:Array) -> void:
	_setup()
	for i in mini(rooms.size(),TITLES.size()):
		index = i
		rng.seed = 7513+i
		room = StaticBody3D.new()
		room.name = TITLES[i]
		room.position = rooms[i]
		add_child(room)
		tint = Color(GLASS[i])
		cloth = Color(CLOTH[i])
		stone = ROCK.lerp(cloth,.24).darkened(.26 if i in [2,3,4] else .04)
		frame = Basis.IDENTITY
		_paving()
		for side in 4:
			frame = Basis(Vector3.UP,side*PI/2)
			_facade(side)
		_flush()

func _setup():
	var grain := FastNoiseLite.new()
	grain.frequency = .026
	grain.fractal_octaves = 6
	var tex := NoiseTexture2D.new()
	tex.noise = grain
	tex.seamless = true
	var surface := ShaderMaterial.new()
	surface.shader = Shader.new()
	surface.shader.code = """
shader_type spatial;
uniform sampler2D patina : repeat_enable, filter_linear_mipmap;
varying vec3 p;
varying vec3 n;
varying vec4 dye;
void vertex(){
 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 n=abs(MODEL_NORMAL_MATRIX*NORMAL);
 dye=vec4(COLOR.rgb,INSTANCE_CUSTOM.x);
}
void fragment(){
 vec2 uv=(n.y>max(n.z,n.x)?p.xz:(n.x>n.z?p.zy:p.xy));
 float stain=texture(patina,uv*.142).r;
 float grit=texture(patina,uv*1.35).r;
 float wear=smoothstep(.24,.72,stain*.65+grit*.35);
 vec3 c=dye.rgb*dye.rgb;
 ALBEDO=c*(.51+.36*wear+.31*grit);
 ROUGHNESS=.97-.24*wear;
 if(dye.a>.45){
   METALLIC=.48; ROUGHNESS=.24+.38*grit; ALBEDO=mix(vec3(.035,.058,.05),c,smoothstep(.08,.47,stain));
 }
 if(dye.a>.85){
   METALLIC=0.; EMISSION=c*(1.3+wear*1.8+.16*sin(TIME*5.+p.x*8.+p.z));
 }
}
"""
	surface.set_shader_parameter('patina',tex)
	var shaft := CylinderMesh.new()
	shaft.radial_segments = 12
	shaft.rings = 0
	shaft.height = 1
	shaft.top_radius = .5
	shaft.bottom_radius = .5
	var taper := shaft.duplicate() as CylinderMesh
	taper.top_radius = .13
	var orb := SphereMesh.new()
	orb.radial_segments = 12
	orb.rings = 6
	forms = [BoxMesh.new(),shaft,taper,orb,QuadMesh.new()]
	for m in forms: m.material = surface
	var smoke := ShaderMaterial.new()
	smoke.shader = Shader.new()
	smoke.shader.code = """
shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
uniform sampler2D patina:repeat_enable;
varying float seed;
void vertex(){seed=MODEL_MATRIX[3].x+MODEL_MATRIX[3].z;}
void fragment(){
 float h=1.-UV.y;
 float fog=texture(patina,vec2(UV.x*.26+seed,UV.y*.53+TIME*.19)).r;
 float x=UV.x-.5+h*(.19*sin(TIME*1.7+h*6.+seed)+.42*(fog-.5));
 ALBEDO=vec3(.56,.49,.41);
 ALPHA=.34*fog*(1.-smoothstep(.01,.055+h*.31,abs(x)))*(1.-h);
}
"""
	smoke.set_shader_parameter('patina',tex)
	forms[4].material = smoke

func _put(p:Vector3,size:Vector3,c:Color,k:=0,b:=Basis.IDENTITY,finish:=0.0):
	if not batches.has(k): batches[k] = []
	var style := .65 if c == GOLD or c == EDGE else finish
	batches[k].append([Transform3D(frame*b*Basis.from_scale(size),frame*p),c,style])

func _flush():
	for k in batches:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = forms[k]
		mm.instance_count = batches[k].size()
		for j in mm.instance_count:
			var data:Array = batches[k][j]
			mm.set_instance_transform(j,data[0])
			mm.set_instance_color(j,data[1])
			mm.set_instance_custom_data(j,Color(data[2],0,0))
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.visibility_range_end = 68
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		room.add_child(node)
	batches.clear()

func _solid(p:Vector3,size:Vector3):
	var shape := BoxShape3D.new()
	shape.size = size
	var col := CollisionShape3D.new()
	col.shape = shape
	col.transform = Transform3D(frame,frame*p)
	room.add_child(col)

func _light(p:Vector3,c:Color,power:float,r:float):
	var l := OmniLight3D.new()
	l.position = frame*p
	l.light_color = c
	l.light_energy = power
	l.omni_range = r
	l.omni_attenuation = 1.26
	l.distance_fade_enabled = true
	l.distance_fade_begin = 31
	l.distance_fade_length = 10
	room.add_child(l)

func _line(a:Vector3,b:Vector3,w:float,c:Color,depth:=0.0):
	var axis := (b-a).normalized()
	var rot := Basis(Quaternion(Vector3.UP,axis))
	if depth>0 and depth<.02: rot = Basis(axis.cross(Vector3.UP),axis,Vector3.UP)
	_put((a+b)*.5,V(w,a.distance_to(b)+.012,depth if depth>0 else w),c,0,rot)

func _ring(p:Vector3,r:float,w:float,c:Color,flat:=false,count:=36):
	var prev := p+V(r,0,0)
	for j in range(1,count+1):
		var a := TAU*j/count
		var q := p+V(cos(a),0 if flat else sin(a),sin(a) if flat else 0)*r
		_line(prev,q,w,c,.009 if flat else w)
		prev = q

func _paving():
	_solid(V(0,-.3,0),V(26,.6,26))
	_solid(V(0,16.25,0),V(26,.5,26))
	_put(V(0,-.22,0),V(26,.4,26),DARK)
	_put(V(0,16.25,0),V(26,.5,26),stone.darkened(.46))
	for x in range(-10,10):
		for z in range(-10,10):
			var tone := stone.lightened(rng.randf_range(.0,.17))
			if (x+z)%2==0 and index in [1,7,10,11]: tone = tone.darkened(.32)
			if index in [0,5,7,11] and absf(x+.5)<1.9: tone = cloth.darkened(rng.randf()*.14)
			_put(V((x+.5)*1.3,-.06,(z+.5)*1.3),V(1.283,.12,1.283),tone,0,Basis.IDENTITY,.55 if index in [4,10] else 0.)
	# Brass marquetry lies flush with the flagstones.
	for r in [1.0,3.8,4.05,7.6,7.85,10.4]: _ring(V(0,.005,0),r,.055,GOLD,true,64)
	var points := 8+index%5*2
	for j in points:
		var a := TAU*j/points
		var tip := V(cos(a),0,sin(a))*(7.55 if j%2==0 else 5.7)+V(0,.008,0)
		for s in [-1,1]:
			var b:float = a+s*PI/points
			var mid := V(cos(b)*3.8,.008,sin(b)*3.8)
			_line(mid,tip,.065,GOLD,.008)
			_line(mid,V(cos(a),.008,sin(a)),.035,EDGE,.008)
	_light(V(0,7,0),Color('a0bcff').lerp(tint,.35),3.2,19)

func _facade(side:int):
	for s in [-1,1]:
		var x:float = 8*s
		_solid(V(x,8,-13.3),V(10,16,.6))
		_put(V(x,8,-13.34),V(10,16,.6),DARK)
		for j in 20:
			var left := -5.
			while left<4.99:
				var w := minf(rng.randf_range(1.35,2.65),5-left)
				if left+w>4.4: w=5-left
				_put(V(x+left+w*.5,j*.8+.4,-13.11),V(w-.023,.777,rng.randf_range(.24,.36)),stone.darkened(rng.randf()*.25))
				left+=w
		for h in [.28,.68,10.35,14.9,15.47]:
			_put(V(x,h,-12.8),V(10,.32,.52),stone)
			_put(V(x,h+.18,-12.51),V(10,.056,.09),GOLD)
		_pier(s*3.86)
		_pier(s*11.97)
		_arch(x,7.6,3.64,-12.45,stone.lightened(.12))
		_arch(x,7.6,3.31,-12.44,GOLD,.085)
		_bay(x,s)
		_candles(s*4.96)
		# Fan vaults spring diagonally off the clustered capitals.
		var a := V(s*11.9,10.4,-11.9)
		for j in 12:
			var angle := (j+1)*PI/24
			var b := V(s*11.9*cos(angle),10.4+5.46*sin(angle),-11.9*cos(angle))
			_line(a,b,.43,stone)
			_line(a-V(0,.22,0),b-V(0,.22,0),.075,GOLD)
			a=b
	_solid(V(0,12.5,-13.3),V(6,7,.6))
	_put(V(0,12.5,-13.3),V(6,7,.6),stone)
	for j in 80:
		var x := (j-39.5)*.075
		var h := 5.+4.*sqrt(1.-pow(x/3.,2))
		_put(V(x,(h+9.)*.5,-13.3),V(.075,9.02-h,.6),stone)
	_arch(0,5.,3.24,-12.71,stone.lightened(.2),.45)
	_arch(0,5.,3.55,-12.52,GOLD,.12)
	_rose(V(0,12.54,-12.78),2.26)
	_light(V(4.85,2.45,-10.3),Color('ff9242') if index!=3 else tint,4.4,8.8)
	_light(V(-7.3,5.4,-9.4),tint,3.6 if index!=3 else 7.,10.)
	if side==0: _pendant()

func _pier(x:float):
	for j in [-1,0,1]:
		var p := V(x+j*.41,5.3,-12.31+(.3 if j==0 else 0.))
		_put(p,V(.61,10.6,.61),stone.lightened(.13),1)
		for h in [1.15,1.4,4.95,5.17,9.67,10.03]:
			_put(V(p.x,h,p.z),V(.75,.105,.75),GOLD,1)
	for h in [.3,.85,10.41,10.82]: _put(V(x,h,-12.25),V(1.65,.45,1.48),stone.lightened(.1))
	for j in range(-2,3): _put(V(x+j*.27,11.8,-12.24),V(.32,3.4-abs(j)*.69,.35),GOLD,2)

func _arch(x:float,y:float,r:float,z:float,c:Color,w:=.34):
	for s in [-1,1]:
		var prev := V(x+s*r,y,z)
		for j in range(1,15):
			var a := j*PI/28
			var b := V(x+s*r*cos(a),y+1.333*r*sin(a),z)
			_line(prev,b,w,c.darkened(.08 if j%2 else 0.),w*1.5)
			prev=b

func _rose(p:Vector3,r:float):
	_put(p,V(r*2,r*2,.16),DARK,3)
	_ring(p+V(0,0,.13),r,.18,GOLD)
	for j in 12:
		var a := j*PI/6
		var q := V(cos(a),sin(a),0)*r
		_put(p+q*.62+V(0,0,.11),V(r*.66,r*.255,.1),tint if j%2 else cloth.lightened(.23),3,Basis(Vector3.BACK,a),1.)
		_line(p+q*.27+V(0,0,.19),p+q*.93+V(0,0,.19),.046,GOLD)
	_ring(p+V(0,0,.2),r*.28,.1,EDGE,false,16)
	_put(p+V(0,0,.2),V(.73,.73,.14),FIRE,3,Basis.IDENTITY,1.)

func _candles(x:float):
	var p := V(x,0,-11.28)
	_put(p+V(0,.68,0),V(.47,1.36,.47),GOLD,2)
	_put(p+V(0,1.34,0),V(.92,.11,.92),GOLD,1)
	for j in 7:
		var h := rng.randf_range(.2,.65)
		var q := p+V(.31*cos(j),1.39,.31*sin(j))
		_put(q+V(0,h*.5,0),V(.114,h,.114),BONE,1)
		_put(q+V(0,h+.096,0),V(.096,.23,.096),Color('ffda77'),3,Basis.IDENTITY,1.)
		if j==1: _put(q+V(0,h+1.,0),V(.89,1.84,1),BONE,4)

func _pendant():
	var p := V(0,11.7,0)
	var r := 2.7 if index!=11 else 4.1
	for j in 24:
		var a := j*PI/12
		var q := p+V(cos(a),0,sin(a))*r
		var b := p+V(cos(a+PI/12),0,sin(a+PI/12))*r
		_line(q,b,.23,GOLD)
		_line(q+V(0,.38,0),b+V(0,.38,0),.075,EDGE)
		if j%4==0: _line(q,V(0,16,0),.069,IRON)
		_put(q+V(0,.37,0),V(.16,.79,.16),GOLD,1)
		_put(q+V(0,.92,0),V(.17,.39,.17),FIRE,3,Basis.IDENTITY,1.)
		_put(q-V(0,.38,0),V(.33,.66,.33),tint,3,Basis.IDENTITY,.93)
		if index==11: _put(q+V(0,1.25,0),V(.69,2.52 if j%2 else 3.45,.69),GOLD,2)

func _bay(x:float,s:int):
	var p := V(x,0,-11.55)
	if index in [0,1,4,6,7,11]: _fresco(x)
	match index:
		0: # Canopied cots and folded guild blankets.
			for a in [-1,1]:
				var q := p+V(a*1.35,0,0)
				_put(q+V(0,.53,0),V(1.61,.19,2.39),WOOD)
				_put(q+V(0,.77,0),V(1.54,.32,2.29),BONE)
				_put(q+V(0,1,-.73),V(1.23,.28,.65),BONE,3)
				_put(q+V(0,.9,.49),V(1.57,.16,1.27),cloth)
				_put(q+V(0,.99,.84),V(1.57,.04,.1),GOLD)
				_put(q+V(0,3.07,0),V(1.88,.25,2.49),cloth)
				for b in [-1,1]:
					for z in [-1,1]:
						_put(q+V(.77*b,1.65,z*1.1),V(.106,3.3,.106),WOOD,1)
						_put(q+V(.77*b,3.36,z*1.1),V(.18,.44,.18),GOLD,2)
		1: _horse(p,s)
		2: # Twin suspended cages at uneven heights.
			_put(p+V(0,4.6,-1.18),V(6.1,9,.15),DARK)
			for a in [-1,1]:
				var q := p+V(a*1.31,rng.randf_range(.7,4.9),.48)
				_line(q+V(0,3.88,0),V(q.x,16,q.z),.11,IRON)
				for h in [0,.36,2.9]: _put(q+V(0,h,0),V(2.09,.15,2.09),IRON,1)
				for j in 14:
					var v := V(cos(j*PI/7),0,sin(j*PI/7))
					_line(q+v,q+v+V(0,2.89,0),.081,IRON)
					_line(q+v+V(0,2.89,0),q+V(0,3.91,0),.073,GOLD)
		3:
			_put(p+V(0,7,-.52),V(3.9,7,1.65),IRON,2)
			_put(p+V(0,2.2,-.45),V(5.35,4.4,1.67),IRON)
			_put(p+V(0,1.89,.42),V(3.99,2.84,.15),tint,0,Basis.IDENTITY,1.)
			for j in range(-6,7):
				_put(p+V(j*.31,1.88,.62),V(.115,3.09,.17),DARK)
				_put(p+V(j*.31,1.2,.55),V(.24,rng.randf_range(.87,2.43),.11),FIRE,2,Basis.IDENTITY,1.)
			for h in [.35,3.47,4.38]: _put(p+V(0,h,.48),V(5.6,.21,.54),GOLD)
		4:
			_put(p+V(0,.48,0),V(5.1,.96,2.26),stone)
			_put(p+V(0,.99,0),V(4.87,.05,2.12),Color('277378'),0,Basis.IDENTITY,.95)
			for a in [-1,1]:
				_put(p+V(a*2,2,-.81),V(.38,4,.38),GOLD,1)
				_put(p+V(a*2,4,-.41),V(.4,.4,1.18),GOLD)
				_put(p+V(a*2,2.4,.09),V(.086,2.85,.09),tint,1,Basis.IDENTITY,.95)
				for j in 4: _ring(p+V(a*2,1.024,.09),.11+j*.112,.019,EDGE,true,16)
			for j in 7:
				_put(p+V((j-3)*.45,1.21,.38),V(.37,.4,.34),BONE,3)
				_put(p+V((j-3)*.45,1.19,.54),V(.25,.09,.06),DARK)
		5:
			var start := rng.randf_range(.45,2.6)
			for a in [-1,1]:
				_line(p+V(a*2.78,start,0),p+V(a*2.78,16,0),.135,GOLD)
			for j in 10:
				var q := p+V(0,start+j*.73,0)
				_put(q,V(5.87,.13,1.08),WOOD)
				_put(q+V(0,0,.54),V(5.9,.035,.04),GOLD)
				if j==9: break
				for k in 23:
					var h := rng.randf_range(.36,.605)
					var book := q+V((k-11)*.232,.065+h/2,.13)
					_put(book,V(.212,h,.62),[cloth,WOOD,Color('2e4545'),Color('99482a'),IRON][rng.randi()%5])
					_put(book+V(0,h*.25,.32),V(.175,.047,.034),GOLD)
		6:
			for j in 13:
				var h := (j+1)*.44
				var q := p+V((j-6)*.48*s,0,.04)
				_put(q+V(0,h*.5,0),V(.475,h,2.46),stone)
				_put(q+V(0,h,0),V(.49,.085,2.57),BONE)
				_put(q+V(0,h+.52,1.16),V(.14,1.06,.14),GOLD,1)
			_line(p+V(-3*s,1.38,1.2),p+V(3*s,6.9,1.2),.17,EDGE)
		7:
			for j in 3: _put(p+V(0,.19+j*.34,0),V(5.36-j*.84,.35,2.47-j*.37),BONE)
			_put(p+V(0,2.65,0),V(.27,3.35,.24),GOLD)
			_put(p+V(0,3.3,0),V(2.36,.27,.24),GOLD)
			_ring(p+V(0,3.3,0),.95,.08,EDGE)
			for a in [-1,1]:
				for j in 7:
					var q := p+V(a*(1.03+.103*j),1.08,j*.2-.6)
					_put(q+V(0,.31,0),V(.13,.62,.13),BONE,1)
					_put(q+V(0,.71,0),V(.1,.22,.1),FIRE,3,Basis.IDENTITY,1.)
		8:
			var q := p+V(0,rng.randf_range(2.1,4),.65)
			_put(p+V(0,9,0),V(6.5,.47,1.8),WOOD)
			_line(q,V(x,9,q.z),.24,IRON)
			_put(q+V(0,2.69,0),V(2.52,2.43,2.52),GOLD,3)
			for j in 16:
				var d := 2.49+2.1*exp(-j*.29)
				_put(q+V(0,j*.18,0),V(d,.2,d),EDGE if j in [0,2,12,14] else GOLD,1)
			_put(q-V(0,.38,0),V(.77,1.02,.77),IRON,3)
			_line(q-V(0,.43,0),q-V(0,1.95,0),.08,WOOD)
		9:
			# Painted nocturne behind the loggia, with a staggered city silhouette.
			_put(p+V(0,5.36,-1.12),V(6.32,8.89,.13),Color('294c84'),0,Basis.IDENTITY,.95)
			_put(p+V(s,7.36,-.98),V(2.44,2.44,.12),tint,3,Basis.IDENTITY,1.)
			for j in 15:
				var h := rng.randf_range(1.89,5.7)
				var q := p+V((j-7)*.41,h,-.8+j*.016)
				_put(q-V(0,h/2,0),V(.47,h,.12),DARK)
				_put(q+V(0,.5,0),V(.52,1,.16),DARK,2)
				_put(q-V(0,.43,-.08),V(.088,.29,.025),FIRE,0,Basis.IDENTITY,1.)
			for h in [.22,1.66]: _put(p+V(0,h,.85),V(6.77,.22,.5),BONE)
			for j in range(-7,8):
				_put(p+V(j*.44,.95,.85),V(.29,1.41,.29),BONE,2)
				_put(p+V(j*.44,1.29,.85),V(.26,.41,.26),GOLD,3)
		10:
			for a in [-1,0,1]:
				var q := p+V(a*1.84,4.67,-.49)
				var h:float = 8.4-abs(a)*2
				_put(q,V(1.89,h,.43),EDGE,3)
				_put(q+V(0,0,.15),V(1.74,h-.27,.4),Color('91aed8'),3,Basis.IDENTITY,.74)
				_put(q+V(0,.37,.35),V(.72,1.01,.12),BONE,3)
				for b in [-1,1]: _put(q+V(b*.146,.45,.41),V(.15,.065,.06),DARK,3)
				_put(q+V(0,.13,.41),V(.14,.22,.06),DARK,3)
				for j in range(-3,4):
					_put(q+V(j*.213,-3,.85),V(.183,3.9-abs(j)*.47,.18),GOLD,1)
		11:
			for a in [-1,1]:
				for j in 9:
					var h := 8.+cos(j*.4)
					_put(p+V(a*(1.58+j*.17),10.-h*.5,.2*sin(j*2)),V(.24,h,.29),cloth.darkened(.19 if j%2 else 0.),1)
			_put(p+V(0,.27,0),V(4.1,.54,2.48),GOLD)
			_put(p+V(0,1,0),V(2.65,1.1,1.94),cloth)
			_put(p+V(0,2.81,-.72),V(2.63,4.8,.26),cloth)
			for j in range(-4,5):
				_put(p+V(j*.32,5.2,-.72),V(.32,3.38-abs(j)*.51,.32),GOLD,2)
			for a in [-1,1]:
				_put(p+V(a*1.28,1.86,0),V(.32,.8,2.04),GOLD)
				_put(p+V(a*1.28,2.47,.91),V(.5,.62,.52),EDGE,3)

func _fresco(x:float):
	var p := V(x,6.29,-12.63)
	_put(p,V(5.51,7.59,.12),cloth)
	for a in [-1,1]:
		_put(p+V(a*2.65,0,.08),V(.071,7.55,.044),GOLD)
		for j in 9:
			var root := p+V(a*.49,.37-j*.16,.106)
			_line(root,root+V(a*(1.91-j*.083),2.71-j*.18,0),.125,EDGE,.06)
		_line(p+V(a*.3,.33,.19),p+V(a*1.08,-.77,.19),.33,BONE,.08)
		_line(p+V(a*1.08,-.77,.19),p+V(a*1.96,.53,.19),.2,BONE,.08)
	for j in range(-5,6): _line(p+V(j*.063,.59,.21),p+V(j*.27,-3.38,.21),.24,cloth.lightened(.18 if j%2 else .29),.09)
	_ring(p+V(0,1.45,.13),1.08,.15,GOLD)
	_ring(p+V(0,1.45,.13),.87,.045,EDGE)
	_put(p+V(0,1.29,.23),V(1.1,1.49,.16),BONE,3)
	_put(p+V(0,1.39,.31),V(.97,.15,.05),DARK)
	for j in range(-3,4): _put(p+V(j*.16,2.11,.3),V(.16,.93-abs(j)*.16,.13),GOLD,2)

func _horse(p:Vector3,s:int):
	_put(p+V(0,.51,0),V(5.2,1.02,2.1),stone)
	_put(p+V(0,1.05,0),V(5.43,.15,2.18),GOLD)
	_put(p+V(0,3.43,0),V(3.54,1.36,1.23),BONE,3)
	for a in [-1,1]:
		_put(p+V(a*1.12,3.36,0),V(1.39,1.51,1.32),BONE,3)
		for b in [-1,1]:
			var q := p+V(a*1.12,3.31,b*.39)
			var knee := q+V(a*.27,-1.24,0)
			var foot := q+V(b*.34,-2.09,0)
			_line(q,knee,.35,BONE)
			_line(knee,foot,.19,BONE)
			_put(foot,V(.36,.26,.32),GOLD)
	_put(p+V(s*1.45,4.28,0),V(1.08,2.69,.99),BONE,3,Basis(Vector3.BACK,-s*.42))
	_put(p+V(s*2.08,5.1,0),V(1.69,.78,.83),BONE,3,Basis(Vector3.BACK,-s*.58))
	_put(p+V(s*1.98,5.22,.37),V(.15,.15,.11),DARK,3)
	for b in [-1,1]: _put(p+V(1.67*s,5.69,b*.26),V(.23,.59,.23),BONE,2)
	for j in 9:
		_put(p+V(s*(1.49-j*.09),5.15-j*.16,0),V(.43,.92,.9),EDGE,3,Basis(Vector3.BACK,-s*.48))
	_line(p+V(-s*1.51,3.7,0),p+V(-s*2.27,1.53,0),.38,EDGE)
