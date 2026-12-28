extends Node3D
## Render-only vaults. Coordinates are local; the caller owns collision and environment.
const U := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
const DARK := Color("17151d")
const IRON := Color("433940")
const BONE := Color("d1c09b")
const PALETTES := [
	[Color("595668"), Color("87808a"), Color("a16c47"), Color("ff943d")],
	[Color("385660"), Color("719495"), Color("aa9867"), Color("52f8db")],
	[Color("48574b"), Color("908965"), Color("d29a46"), Color("ffdc71")],
	[Color("503b40"), Color("806060"), Color("c45f32"), Color("ff4c13")]
]
enum { STONE, METAL, WATER, FIRE, COAL }
var _root: Node3D
var _rng := RandomNumberGenerator.new()
var _theme: int
var _rock: Color
var _trim: Color
var _brass: Color
var _fire: Color
var _batches := {}
var _frame: Transform3D
var _parts: Array
var _meshes: Array[Mesh] = []

# Grain shared across every batch; instance alpha selects finish, not opacity.
const SKIN := """
shader_type spatial;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 p;
varying flat vec4 tint;
varying vec3 box;
void vertex(){
 tint=INSTANCE_CUSTOM;
 box=VERTEX;
 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 if(tint.a==3.){
  float h=max(0.,VERTEX.y+.5);
  VERTEX.x+=h*h*.15*sin(TIME*9.+p.z*4.);
  VERTEX.y+=h*.13*sin(TIME*13.+p.x*5.);
 }
}
void fragment(){
 vec2 uv=p.xz+vec2(.73,1.13)*p.y;
 float n=texture(grain,uv*.17).r;
 float grit=texture(grain,uv*1.84).r;
 float stain=smoothstep(.32,.64,n+.12*grit);
 vec3 c=tint.rgb*(.48+.45*stain+.38*grit);
 vec3 e=abs(box);
 float edge=max(min(e.x,e.y),min(max(e.x,e.y),e.z));
 c*=1.+.26*smoothstep(.46,.5,edge)*stain;
 ALBEDO=c;
 ROUGHNESS=.62+.3*n;
 if(tint.a==1.){ METALLIC=.55; ROUGHNESS=.32+.32*grit; }
 if(tint.a==2.){
  float ripple=texture(grain,p.xz*vec2(.4,2.3)+vec2(.0,TIME*.09)).r;
  ALBEDO=c*(.38+ripple); ROUGHNESS=.13; METALLIC=.24;
  EMISSION=c*smoothstep(.68,.82,ripple)*.68;
 }
 if(tint.a>=3.){
  float pulse=.92+.08*sin(12.*TIME+4.*p.x+3.*p.z);
  EMISSION=tint.rgb*pulse*(tint.a==3.?3.6:.85);
 }else{ EMISSION+=c*.045; }
}
"""

func _prepare() -> void:
	if not _meshes.is_empty(): return
	var noise := FastNoiseLite.new()
	noise.frequency = 0.045
	noise.fractal_octaves = 5
	var img := noise.get_seamless_image(256,256)
	img.generate_mipmaps()
	var skin := ShaderMaterial.new()
	skin.shader = Shader.new()
	skin.shader.code = SKIN
	skin.set_shader_parameter("grain",ImageTexture.create_from_image(img))
	var drum := CylinderMesh.new()
	drum.radial_segments = 12
	drum.rings = 0
	drum.height = 1.0
	var flame := CylinderMesh.new()
	flame.radial_segments = 6
	flame.rings = 0
	flame.height = 1.0
	flame.top_radius = 0.0
	_meshes.assign([BoxMesh.new(),drum,flame])
	for m in _meshes: m.material = skin

func make(cells: Array, theme: int, seed_id: int) -> void:
	if is_instance_valid(_root): _root.free()
	if cells.is_empty(): return
	_prepare()
	_root = Node3D.new()
	_root.name = "Vaults"
	add_child(_root)
	_theme = clampi(theme,0,3)
	_rock = PALETTES[_theme][0]
	_trim = PALETTES[_theme][1]
	_brass = PALETTES[_theme][2]
	_fire = PALETTES[_theme][3]
	var grid := {}
	for cell in cells: grid[cell] = true
	var corners := {}
	for cell: Vector2i in grid:
		_rng.seed = hash([seed_id,cell])
		var chunk := Vector2i(floori(cell.x/4.0),floori(cell.y/4.0))
		if not _batches.has(chunk): _batches[chunk] = [[],[],[]]
		_parts = _batches[chunk]
		var center := Vector3(cell.x,0,cell.y)*8
		_frame = Transform3D(Basis.IDENTITY,center)
		_pavement()
		var walls: Array[int] = []
		for d in 4:
			var delta: Vector2i = [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT][d]
			_frame = Transform3D(Basis(U,-d*PI/2),center)
			if not grid.has(cell+delta):
				walls.append(d)
				_wall()
				for side in [-1,1]:
					var key := Vector3i((_frame*Vector3(side*4,0,-4)).round())
					if not corners.has(key):
						corners[key] = true
						_pier(side*4)
			elif d<2:
				_arc(Vector3(0,10.52,-4),3.76,.48,.62,15,_trim)
				_put(Vector3(0,14.36,-4),Vector3(.72,.88,.82),_brass,METAL)
		if not walls.is_empty():
			_frame = Transform3D(Basis(U,-walls[_rng.randi_range(0,walls.size()-1)]*PI/2),center)
			_sconce()
		elif posmod(cell.x+cell.y,2)==0:
			_put(Vector3(0,12.6,0),Vector3(.09,4.6,.09),IRON,METAL)
			_put(Vector3(0,10.54,0),Vector3(1.2,.28,1.2),_fire,COAL,1)
			_light(Vector3(0,9.9,0),14.,5.)
	_flush()

func _put(at: Vector3, size: Vector3, color: Color, finish := STONE, shape := 0, rot := Basis.IDENTITY) -> void:
	var batch: Array = _parts[shape]
	batch.append(_frame*Transform3D(rot*Basis.from_scale(size),at))
	batch.append(Color(color.srgb_to_linear(),float(finish)))

func _flush() -> void:
	for group: Array in _batches.values():
		for shape in 3:
			var data: Array = group[shape]
			if data.is_empty(): continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_custom_data = true
			mm.mesh = _meshes[shape]
			mm.instance_count = data.size() >> 1
			for i in mm.instance_count:
				mm.set_instance_transform(i,data[i*2])
				mm.set_instance_custom_data(i,data[i*2+1])
			var node := MultiMeshInstance3D.new()
			node.multimesh = mm
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_root.add_child(node)
	_parts = []
	_batches.clear()

func _pavement() -> void:
	_put(-U*.19,Vector3(8,.3,8),DARK)
	_put(U*15.1,Vector3(8,.4,8),_rock.darkened(.45))
	for z in 6:
		var shift := (z%2)*.5
		for x in range(-z%2,4):
			var left := maxf(-4,(x+shift)*2-4)
			var right := minf(4,(x+shift)*2-2)
			var shade := _rock.lerp(_trim,_rng.randf_range(.12,.69))
			_put(Vector3((left+right)*.5,-.08,(z-2.5)*8/6),Vector3(right-left-.027,.16,1.304),shade)
	for d in 4:
		var rot := Basis(U,d*PI/2)
		_put(rot*Vector3(0,.003,3.15),Vector3(6.36,.009,.067),_brass,METAL,0,rot)
		_put(rot*Vector3(3.15,.009,3.15),Vector3(.29,.015,.29),_brass,METAL,0,rot*Basis(U,PI/4))
	if _rng.randf()<.38:
		_put(U*.006,Vector3(2.1,.014,2.1),IRON,METAL,1)
		_put(U*.015,Vector3(1.83,.014,1.83),DARK,STONE,1)
		for j in range(-4,5):
			_put(Vector3(.19*j,.028,0),Vector3(.076,.024,2*sqrt(.84-pow(.19*j,2))),_brass,METAL)

func _arc(at: Vector3,r: float,w: float,depth: float,n: int,c: Color,full := false) -> void:
	var step := (TAU if full else PI)/n
	for i in n:
		var angle := (i+.5)*step
		var rot := Basis(Z,angle)
		_put(at+rot*X*r,Vector3(w,2*r*tan(step*.5)*.99,depth),c.darkened(_rng.randf()*.21),STONE,0,rot)

func _pier(x: float) -> void:
	var base := Vector3(x,0,-4)
	_put(base+U*7.45,Vector3(.75,14.9,.75),_trim)
	for h in [.34,5.6,10.38]:
		_put(base+U*h,Vector3(1.05,.46,1.05),_rock)
		_put(base+U*(h+.28),Vector3(1.08,.105,1.08),_brass,METAL)

func _wall() -> void:
	_put(Vector3(0,7.5,-4.34),Vector3(8,15,.66),DARK)
	for row in 12:
		var left := -4.
		while left<4.:
			var right := minf(4,left+_rng.randf_range(1.65,2.8))
			if right>3.25: right=4.
			_put(Vector3((left+right)*.5,row*1.25+.625,-4.07),Vector3(right-left-.035,1.215,_rng.randf_range(.26,.35)),_rock.lerp(_trim,_rng.randf()*.36))
			left=right
	for h in [.23,5.58,10.44]:
		_put(Vector3(0,h,-3.88),Vector3(8,.43,.42),_trim)
	_put(Vector3(0,5.85,-3.81),Vector3(8,.1,.36),_brass,METAL)
	_arc(Vector3(0,6.68,-3.85),3.18,.38,.43,13,_trim)
	# Break up runs of identical fronts with the occasional sealed bay.
	if _rng.randf()<.23:
		var cloth: Color = [Color("67303a"),Color("205056"),Color("263c38"),Color("701f15")][_theme]
		_put(Vector3(0,5.12,-3.56),Vector3(3.31,.112,.112),_brass,METAL)
		for j in range(-4,5):
			var length := 3.81-.18*absf(j)-_rng.randf()*.2
			_put(Vector3(j*.29,5.12-length*.5,-3.58),Vector3(.3,length,.082),cloth.darkened(.09*absf(j%2)))
		for side in [-1,1]:
			_put(Vector3(side*1.13,3.72,-3.527),Vector3(.063,2.75,.04),_brass,METAL)
			for sign_y in [-1,1]:
				_put(Vector3(side*.36,3.59+sign_y*.52,-3.5),Vector3(.094,1.31,.04),_brass,METAL,0,Basis(Z,side*sign_y*.605))
		_put(Vector3(0,3.59,-3.495),Vector3(.37,.37,.045),_fire,COAL,0,Basis(Z,PI/4))
	else:
		match _theme:
			0: _prison()
			1: _ossuary()
			2: _sluice()
			3: _furnace()
	if _theme in [1,2,3]:
		var hot := _theme==3
		_put(Vector3(0,.016,-3.39),Vector3(7.18,.026,.78),_fire.darkened(.21) if hot else Color("297575"),COAL if hot else WATER)
		_put(Vector3(0,.052,-2.99),Vector3(7.22,.1,.1),IRON,METAL)
		for j in 18:
			_put(Vector3(j*.4-3.4,.047,-3.39),Vector3(.098,.065,.81),IRON,METAL)

func _prison() -> void:
	_put(Vector3(0,2.1,-3.83),Vector3(3.4,3.6,.18),DARK)
	for i in range(-5,6):
		_put(Vector3(i*.295,2.09,-3.62),Vector3(.088,3.48,.088),IRON,METAL,1)
	for y in [.66,2.39,3.67]:
		_put(Vector3(0,y,-3.56),Vector3(3.39,.143,.12),_brass,METAL)
	for side in [-1,1]:
		_put(Vector3(side*1.78,2.19,-3.72),Vector3(.32,3.91,.52),_trim)
	_put(Vector3(0,4,-3.69),Vector3(4.17,.4,.63),_trim)
	_put(Vector3(1.13,1.73,-3.52),Vector3(.41,.55,.16),_brass,METAL)
	_put(Vector3(1.13,1.73,-3.42),Vector3(.082,.24,.06),DARK)
	for i in _rng.randi_range(5,12):
		_put(Vector3(-2.61,5.33-i*.25,-3.56),Vector3(.21,.34,.066),IRON,METAL,0,Basis(U,i*PI/2))

func _ossuary() -> void:
	for j in range(-1,2):
		var x := j*1.42
		_put(Vector3(x,2.21,-3.81),Vector3(1.24,3.34,.19),DARK)
		_arc(Vector3(x,3.86,-3.64),.64,.19,.28,7,_trim)
		for k in 3:
			var base := Vector3(x,.66+k*1.04,-3.58)
			_put(base,Vector3(1.33,.15,.58),_trim)
			if _rng.randf()<.32: continue
			_put(base+U*.22,Vector3(.31,.25,.33),BONE)
			_put(base+U*.44,Vector3(.51,.41,.46),BONE,STONE,1)
			for side in [-1,1]:
				_put(base+Vector3(.108*side,.412,.202),Vector3(.119,.13,.071),DARK)
				_put(base+Vector3(.4*side,.32,0),Vector3(.078,.51,.1),BONE,STONE,0,Basis(Z,side*.32))

func _sluice() -> void:
	var axis := Basis(X,PI/2)
	var hub := Vector3(0,2.36,-3.7)
	_put(hub,Vector3(3.42,.26,3.42),DARK,STONE,1,axis)
	_arc(hub+Z*.1,1.77,.39,.52,20,_brass,true)
	for j in range(-4,5):
		_put(hub+Vector3(j*.33,0,.16),Vector3(.091,2*sqrt(2.86-pow(.33*j,2)),.11),IRON,METAL)
	for j in range(-1,2):
		_put(hub+Vector3(j*.33,0,.33),Vector3(.18,.92-abs(j)*.31,.13),_brass,METAL,0,Basis(Z,-j*.45))
	_put(hub+Vector3(0,-.35,.33),Vector3(1.12,.18,.17),_brass,METAL)
	_put(Vector3(0,.37,-3.41),Vector3(1.54,.72,.23),Color("438989"),WATER)

func _furnace() -> void:
	_put(Vector3(0,2.52,-3.74),Vector3(3.43,4.18,.31),IRON,METAL)
	for i in range(-3,4):
		_put(Vector3(.39*i,1.42,-3.56),Vector3(.18,1.35-.1*abs(i),.06),_fire,COAL)
	for side in [-1,1]:
		_put(Vector3(side*1.69,2.52,-3.56),Vector3(.27,4.36,.38),_brass,METAL)
		for j in 6:
			_put(Vector3(side*1.69,.74+j*.7,-3.34),Vector3(.15,.15,.12),IRON,METAL)
		_put(Vector3(side*.51,3.36,-3.5),Vector3(.14,2.24,.12),_fire,COAL,0,Basis(Z,-side*.49))
	_put(Vector3(0,3.58,-3.48),Vector3(.54,.54,.15),_brass,METAL,0,Basis(Z,PI/4))

func _sconce() -> void:
	var p := Vector3(2.67,2.62,-3.2)
	_put(p+Vector3(0,-.48,-.34),Vector3(.13,.17,.98),IRON,METAL,0,Basis(X,-.59))
	_put(p-U*.22,Vector3(.5,.23,.5),_brass,METAL,1)
	for i in 3:
		_put(p+Vector3((i-1)*.118,.16,.02*i),Vector3(.24,.92-.32*abs(i-1),.28),_fire,FIRE,2,Basis(Z,(1-i)*.29))
	_light(p+Z*.57,9.6,4.3)

func _light(at: Vector3,r: float,power: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = _frame*at
	lamp.light_color = _fire.lerp(Color.WHITE,.17)
	lamp.omni_range = r
	lamp.omni_attenuation = 1.22
	lamp.light_energy = power
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 24.
	lamp.distance_fade_length = 10.
	_root.add_child(lamp)
