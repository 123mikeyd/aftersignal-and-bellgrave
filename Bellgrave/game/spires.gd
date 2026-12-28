extends Node3D
## Visual geometry only. Each bay faces local +Z, towards the island centre.
const STONE = Color("46546a")
const TRIM = Color("8494a5")
const IRON = Color("1c2332")
const GOLD = Color("cc9350")
const ICE = Color("acd7eb")
const WAX = Color("ffbc60")
const GLASS = [Color("ff2346"), Color("70d4ff"), Color("ff6522"), Color("cb8aff"), Color("ffbd66"), Color("90f5cd"), Color("97e4ff"), Color("356bff")]
const TITLES = ["Thorn Choir", "Sidereal Vigil", "Ember Casting", "Violet Pipes", "Illuminators", "Dowager Vault", "Rime Transept", "Cobalt Loggia"]
var _parts: Array[Mesh] = []
var _batch: Array = []
var _frame := Transform3D.IDENTITY
var _rng := RandomNumberGenerator.new()
var _light: Color

func _ready() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = """
shader_type spatial;
uniform sampler2D patina : repeat_enable, filter_linear_mipmap;
varying vec3 p;
varying vec3 tint;
varying vec2 floor_pos;
varying float kind;
void vertex(){
 kind=INSTANCE_CUSTOM.a;
 tint=INSTANCE_CUSTOM.rgb;
 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 floor_pos=VERTEX.xz*56.;
 if(kind>3.5 && kind<4.5){VERTEX.y+=0.06*sin(TIME*2.1+MODEL_MATRIX[3].x);}
}
void fragment(){
 vec3 n=normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz);
 vec2 uv=abs(n.y)>.71?p.xz:vec2(p.x*sign(n.z)-p.z*sign(n.x)+.23*(p.x+p.z),p.y);
 float w=texture(patina,uv*.075).r;
 float grit=texture(patina,uv*.55).r;
 float wear=.56*w+.44*grit;
 ALBEDO=tint*(.29+1.4*wear);
 ROUGHNESS=.93;
 if(kind<.5){
  vec2 tile=uv*vec2(.58,1.38);
  tile.x+=.5*mod(floor(tile.y),2.);
  float block=fract(sin(dot(floor(tile),vec2(41.7,79.3)))*415.53);
  vec2 seam=abs(fract(tile+.035*grit)-.5);
  float edge=max(seam.x,seam.y);
  ALBEDO*= (.73+.43*block)*(1.-.62*smoothstep(.465,.5,edge));
  ALBEDO=mix(ALBEDO,vec3(.48,.63,.77),smoothstep(.45,.69,wear+.15*n.y)*max(.04,n.y));
 }else if(kind<1.5){METALLIC=.63;ROUGHNESS=.32+.33*w;}
 else if(kind<2.5){ROUGHNESS=.22;ALBEDO+=.21*pow(1.-max(0.,dot(NORMAL,VIEW)),3.);}
 else if(kind<3.5){
  vec2 v=uv*1.1;vec2 lead=abs(fract(vec2(v.x+v.y,v.x-v.y))-.5);
  float pane=1.-.88*smoothstep(.43,.49,max(lead.x,lead.y));
  EMISSION=tint*pane*(.45+wear*1.48+.21*sin(TIME*1.6+p.y*.6));ALBEDO*=pane;
 }else if(kind<4.5){EMISSION=tint*(2.5+.65*sin(7.*TIME+p.x*2.));}
 else{
  float r=length(floor_pos);
  float a=atan(floor_pos.y,floor_pos.x+.00001);
  vec2 cut=vec2(r, a*max(1.,floor(r)*4.)/6.283185+floor(r)*.37);
  vec2 d=abs(fract(cut+.016*grit)-.5);
  float line=smoothstep(.468,.5,max(d.x,d.y));
  float frost=smoothstep(.39,.81,wear+.04*w);
  ALBEDO=mix(tint*(.45+wear),vec3(.29,.38,.49),frost)*(1.-.6*line);
  float band=min(abs(r-18.),min(abs(r-6.),abs(r-19.)));
  if(band<.085 || abs(r-18.5-.28*cos(a*48.))<.05){ALBEDO=vec3(.47,.27,.105)*(.65+wear);METALLIC=.48;}
  ROUGHNESS=.31+.47*frost;
 }
}
"""
	var noise := FastNoiseLite.new()
	noise.frequency = .021
	noise.fractal_octaves = 6
	var img := noise.get_seamless_image(512,512)
	img.generate_mipmaps()
	mat.set_shader_parameter("patina",ImageTexture.create_from_image(img))
	_parts.append(BoxMesh.new())
	for i in 5:
		var m := CylinderMesh.new()
		m.height = 1
		m.rings = 0
		m.radial_segments = [8,8,96,12,6][i]
		m.bottom_radius = .5
		m.top_radius = [.5,0.,.5,.32,0.][i]
		_parts.append(m)
	for mesh in _parts:
		mesh.material = mat

func make(points:Array) -> void:
	for old in get_children():
		old.free()
	for i in mini(8,points.size()):
		var district := Node3D.new()
		district.name = TITLES[i]
		district.position = points[i]
		add_child(district)
		_rng.seed = 719+i
		_light = GLASS[i]
		_batch = [[],[],[],[],[],[]]
		_frame = Transform3D.IDENTITY
		_foundation()
		for q in 4:
			var b := Basis(Vector3.UP,PI*.25+q*PI*.5)
			_frame = Transform3D(b,-25*b.z)
			_front(i,q)
		for k in _parts.size():
			var data:Array = _batch[k]
			if data.is_empty(): continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_custom_data = true
			mm.mesh = _parts[k]
			mm.instance_count = data.size() >> 1
			for j in mm.instance_count:
				mm.set_instance_transform(j,data[2*j])
				mm.set_instance_custom_data(j,data[2*j+1])
			var node := MultiMeshInstance3D.new()
			node.multimesh = mm
			district.add_child(node)
	_batch.clear()

func _put(k:int,p:Vector3,size:Vector3,c:Color,kind:=0,b:=Basis.IDENTITY) -> void:
	var col := c.srgb_to_linear()
	col.a = kind
	_batch[k].append(_frame*Transform3D(b*Basis.from_scale(size),p))
	_batch[k].append(col)

func _box(x:float,y:float,z:float,w:float,h:float,d:float,c:Color,k:=0) -> void:
	_put(0,Vector3(x,y,z),Vector3(w,h,d),c,k)

func _shaft(x:float,y:float,z:float,w:float,h:float,c:Color,k:=0,shape:=1) -> void:
	_put(shape,Vector3(x,y+h*.5,z),Vector3(w,h,w),c,k)

func _bar(a:Vector3,b:Vector3,w:float,c:Color,k:=0) -> void:
	var v := b-a
	if v.is_zero_approx(): return
	var basis := Basis(Quaternion(Vector3.UP,v.normalized()))
	_put(0,(a+b)*.5,Vector3(w,v.length()+w*.35,w),c,k,basis)

func _foundation() -> void:
	_shaft(0,-.45,0,56,.45,STONE,5,3)
	_shaft(0,-2,0,55.7,1.55,IRON,0,3)
	_shaft(0,-1,0,55.94,.15,GOLD,1,3)
	_shaft(0,-150,0,26,149,IRON)
	for i in 24:
		var b := Basis(Vector3.UP,i*TAU/24.)
		_frame = Transform3D(b,b.z*22)
		_shaft(0,-150,0,5.2,148,STONE)
		for y in [-4,-9,-31,-61,-101]:
			_shaft(0,y,0,6.2,1,TRIM)
			_shaft(0,y-.35,0,5.9,.35,GOLD,1)
		_bar(Vector3(0,-13,1),Vector3(0,-2.2,4.7),2.3,STONE)
		_box(0,-2.4,3,5.7,1,4.5,TRIM)
		_box(0,-16,2.6,.26,22,.2,_light,3)
		for j in 5:
			var h := _rng.randf_range(1.,6.)
			_put(5,Vector3(j-2,-2.8-h*.5,5.1),Vector3(.67,h,.67),ICE,2,Basis(Vector3.RIGHT,PI))

func _spire(x:float,z:float,h:float,w:float) -> void:
	_shaft(x,0,z,w,h,STONE)
	for y in [0.,1.,h*.55,h-1.,h]:
		_shaft(x,y,z,w*1.24,.34,TRIM)
		_shaft(x,y+.34,z,w*1.17,.1,ICE,2)
	for j in 8:
		var dir := Vector3(sin(j*PI/4),0,cos(j*PI/4))
		var p := Vector3(x,0,z)+dir*w*.5
		_shaft(p.x,.2,p.z,w*.14,h,IRON)
		_shaft(p.x,h,p.z,w*.21,2.3,TRIM,0,2)
		var a := p+dir*.1
		_bar(a+Vector3.UP*(h*.61),a+Vector3.UP*(h-1.3),w*.085,_light,3)
		_bar(p+Vector3.UP*(h+.4),Vector3(x,h+w*3,z),.085,TRIM,1)
	_shaft(x,h+.39,z,w*1.05,w*2.7,IRON,1,2)
	_shaft(x,h+w*2.68,z,.24,2.7,GOLD,1,2)
	_box(x,h+w*2.7+1,z,1.1,.105,.13,GOLD,1)

func _arch(x:float,y:float,z:float,r:float,h:float,w:float,c:Color) -> void:
	for side in [-1,1]:
		var prev := Vector3(x+side*r,y,z)
		for j in 6:
			var t := j*.2
			var p := Vector3(x+side*r*(1.-t*t),y+h+1.52*r*t,z)
			_bar(prev,p,w,c,1 if c==GOLD else 0)
			prev = p

func _ring(o:Vector3,r:float,w:float,c:Color,k:=1,n:=32) -> void:
	var a := o+Vector3.RIGHT*r
	for j in range(1,n+1):
		var b := o+Vector3.RIGHT.rotated(Vector3.BACK,TAU*j/n)*r
		_bar(a,b,w,c,k)
		a = b

func _front(i:int,q:int) -> void:
	var h:float = [16.,20.,13.,19.,11.,14.,24.,10.][i] - (q%2)*3.
	_box(0,.48,0,21,.96,5,STONE)
	for j in 3:
		_box(0,.15+j*.31,3.85-j*.5,10-j*.5,.3,1.3,TRIM)
	for side in [-1,1]:
		var crown:float = h+_rng.randf_range(1,5)+[0,5,-3,3,-2,0,6,-4][i]
		_spire(side*5.9,0,crown,3.25)
		_spire(side*10.3,1,h*.56,2.1)
		_arch(side*8.15,.7,1.25,1.92,h*.33,.4,TRIM)
		_bar(Vector3(side*10,h*.54,1),Vector3(side*6,h*.89,0),.72,STONE)
		for u in [5.1,6.6,10.3]:
			_shaft(side*u,0,3.55,.79,2.45,STONE)
			_shaft(side*u,2.45,3.55,.87,.31,GOLD,1,4)
			_shaft(side*u,2.76,3.55,.37,.94,WAX,4,2)
		for j in 9:
			var hh := _rng.randf_range(.3,2.1)
			_put(5,Vector3(side*(4.8+.24*j),crown-.78-hh*.5,1.62),Vector3(.29,hh,.29),ICE,2,Basis(Vector3.RIGHT,PI))
	if i not in [2,6,7]:
		_box(0,h*.5,-1.2,10,h,2.7,STONE)
		for j in 5:
			var x := (j-2)*1.75
			_box(x,3.7,.27,1.5,5.5,.18,IRON)
			_box(x,3.4,.41,.96,4.6,.12,_light,3)
			_arch(x,1,.61,.69,4.55,.17,TRIM)
			_box(x,3.45,.64,.09,5,.13,IRON)
			_box(x,4.6,.64,1.3,.12,.13,GOLD,1)
		_box(0,h,-1,10.3,.5,3.35,TRIM)
		_box(0,h+.29,-1,10.4,.15,3.4,ICE,2)
	_arch(0,.9,1.6,4.46,h-6,.53,TRIM)
	_arch(0,.9,1.93,4.14,h-6.15,.13,GOLD)
	match i:
		0,1: _dial(h,i==1)
		2: _foundry(h)
		3: _organ(h)
		4: _library()
		5: _queens()
		6: _nave(h)
		7: _balcony()

func _dial(h:float,clock:bool) -> void:
	var o := Vector3(0,h-4.8,1.1)
	_put(3,o,Vector3(8,.43,8),IRON,1,Basis(Vector3.RIGHT,PI*.5))
	o.z += .4
	_ring(o,3.89,.27,GOLD)
	_ring(o,3.53,.09,_light,3)
	_ring(o,.82,.19,GOLD)
	_ring(o,.48,.39,WAX,3,12)
	for j in 12:
		var a := j*TAU/12
		var v := Vector3.RIGHT.rotated(Vector3.BACK,a)
		var t := Vector3.UP.rotated(Vector3.BACK,a)
		if clock:
			_bar(o+v*2.87,o+v*3.42,.14,WAX,3)
			_ring(o+v*2.2,.22,.12,_light,3,8)
		else:
			for s in [-1,1]:
				var elbow:Vector3 = o+v*2.48+t*s*.47
				_bar(o+v*.85,elbow,.29,_light,3)
				_bar(elbow,o+v*3.38,.26,_light,3)
			_ring(o+v*1.64,.27,.18,GOLD,1,8)
	if clock:
		_ring(o,2.68,.09,GOLD)
		_ring(o+Vector3(.63,.43,0),1.48,.09,GOLD)
		o.z += .26
		_bar(o,o+Vector3(1.93,2.23,0),.18,GOLD,1)
		_bar(o,o+Vector3(-1.8,.7,0),.24,GOLD,1)
		_bar(o,o+Vector3(0,-5.6,0),.075,GOLD,1)
		_ring(o+Vector3(0,-5.8,0),.52,.31,WAX,3)

func _foundry(h:float) -> void:
	_box(0,h-1,0,10,.62,1.3,IRON)
	_shaft(0,h-3,0,.45,2,GOLD,1)
	_shaft(0,h-6,0,4.54,3.5,GOLD,1,4)
	_shaft(0,h-7,0,6.3,1.34,GOLD,1,4)
	_shaft(0,h-7.15,0,6.45,.24,IRON,1)
	_shaft(0,h-7.27,0,6.35,.12,_light,3)
	_shaft(0,h-8.3,0,.34,1.1,IRON,1)
	_shaft(0,h-8.5,0,.87,.63,GOLD,1)
	_shaft(0,1,0,6,1,IRON,1)
	_shaft(0,1.99,0,5.5,.14,_light,3)
	for x in [-3.4,3.4]:
		_shaft(x,1,-1.8,1.35,h*.6,STONE)
		_shaft(x,h*.6+1,-1.8,1.,2.5,_light,4,2)

func _organ(h:float) -> void:
	for j in range(-7,8):
		var y := h-4+3.5*cos(j*.84)
		var x := j*.535
		_shaft(x,1,1,.51,y,ICE,2)
		_box(x,y*.5+.59,1.27,.075,y-1.2,.05,_light,3)
		_shaft(x,y+.77,1,.56,.24,GOLD,1)
		_box(x,y-.4,1.255,.31,.65,.08,IRON,1)
		_box(x,y-.72,1.31,.34,.12,.06,_light,3)
	for j in 29:
		_box((j-14)*.23,1.58,2.41,.216,1.,1,TRIM if j%7 in [0,2,4,6] else IRON,1)

func _library() -> void:
	for j in 5:
		var y := 1+j*1.31
		_box(0,y,1.4,8.2,.17,1.4,IRON,1)
		for k in 25:
			var h := _rng.randf_range(.66,1.14)
			var x := (k-12)*.31
			_box(x,y+h*.5,1.52,.29,h,.74,[Color("863a30"),Color("285451"),Color("593b34"),GOLD][_rng.randi_range(0,3)],1)
			_box(x,y+h-.14,1.91,.24,.055,.04,GOLD,1)
	for s in [-1,1]:
		_put(0,Vector3(s*.87,2.45,3.2),Vector3(1.81,2.26,.17),WAX,3,Basis(Vector3.UP,s*.3))
		for j in 7:
			_put(0,Vector3(s*.92,1.73+.23*j,3.31),Vector3(1.23,.055,.04),IRON,1,Basis(Vector3.UP,s*.3))
	_shaft(0,.8,3.2,.6,1,IRON)

func _queens() -> void:
	for j in range(-1,2):
		var x := j*2.57
		var y := 5.8-absf(j)*1.2
		_shaft(x,1,2,2.3,y-1,TRIM,0,4)
		_shaft(x,y,2,1.68,1.68,ICE,2)
		_box(x,y+.23,2.79,.94,.48,.32,TRIM)
		for s in [-1,1]:
			_box(x+s*.38,y+.87,2.75,.46,.43,.24,IRON,1)
			_box(x+s*.38,y+.89,2.9,.13,.14,.11,_light,3)
		_shaft(x,y+1.54,2,2,.38,GOLD,1)
		for k in 8:
			_shaft(x+.86*sin(k*PI/4),y+1.9,2+.86*cos(k*PI/4),.36,1.35-.5*(k%2),GOLD,1,2)
		_ring(Vector3(x,y+1.5,1),1.45,.12,_light,3)

func _nave(h:float) -> void:
	for z in [-3.,-.7,3.]:
		_arch(0,0,z,4.21,h-6,.59,ICE)
		for s in [-1,1]:
			_shaft(s*4.19,0,z,1,h-5,TRIM)
			_bar(Vector3(s*4.2,h-5,z),Vector3(0,h,.1),.36,ICE,2)
	for j in range(-4,5):
		var l := h-2.8-absf(j)*1.1
		_box(j*.84,l*.5,-3.5,.76,l,.21,_light,3)
		_box(j*.84,l*.47,-3.3,.1,l*.94,.13,IRON)
		_put(5,Vector3(j*.78,l-1,2.9),Vector3(.54,4,.54),ICE,2,Basis(Vector3.RIGHT,PI))
	_ring(Vector3(0,h*.6,1),3.1,.38,TRIM)
	for j in 8:
		var v := Vector3.RIGHT.rotated(Vector3.BACK,j*PI/4)
		_bar(Vector3(0,h*.6,1),Vector3(0,h*.6,1)+3.1*v,.2,GOLD,1)

func _balcony() -> void:
	_box(0,2.65,1,9,.49,6.6,TRIM)
	_box(0,4.58,4,9,.22,.43,ICE,2)
	for j in range(-8,9):
		_shaft(.51*j,2.87,4,.31,1.68,GOLD,1,4)
		_shaft(.51*j,4.68,4,.25,.56,_light,3,2)
	for j in range(-3,4):
		var h := 11.-absf(j)*2.1
		_shaft(j,2.9,-.5,1.24,h,_light,3,2)
		_shaft(j,2.9,.1,.63,h*.68,ICE,2,2)
	_ring(Vector3(0,9,-1.4),4.17,.19,GOLD)
