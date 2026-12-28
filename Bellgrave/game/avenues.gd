extends Node3D

# One frame per street: +Z follows the link. Pieces are batched locally so
# neighboring streets can leave the frustum independently.
const ASH := Color("545158")
const RIB := Color("847969")
const IRON := Color("292530")
const VOID := Color("100f18")
const COAL := Color("ff8032")
const SLATE := Color("343542")
var _rng := RandomNumberGenerator.new()
var _meshes: Array[Mesh] = []
var _batches := {}
var _frame: Transform3D
var _body: StaticBody3D
var _generated: Node3D

func make(points: Array, links: Array) -> void:
	if is_instance_valid(_generated):
		_generated.free()
	_generated = Node3D.new()
	add_child(_generated)
	_rng.seed = 57189
	_prepare()
	var open := {}
	for edge: Vector2i in links:
		var a := _point(points[edge.x])
		var b := _point(points[edge.y])
		var d := (b-a).normalized()
		if open.has(a+d):
			continue
		open[a+d] = true
		open[b-d] = true
		_begin((a+b)*0.5,d)
		_street()
		_flush(175)
	for v in points:
		var p := _point(v)
		for d: Vector3 in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
			if not open.has(p+d):
				_begin(p+d*31,d)
				_seal()
				_flush(165)
	for d: Vector3 in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
		var extent := 225 if d.x != 0 else 135
		_begin(Vector3(225,0,-135)+d*(extent+69),d)
		_horizon(360-extent+80)
		_flush(0)

func _point(p) -> Vector3:
	return Vector3(p.x,0,p.z if p is Vector3 else p.y)

func _prepare() -> void:
	var stone := ShaderMaterial.new()
	stone.shader = Shader.new()
	stone.shader.code = """
shader_type spatial;
varying vec3 pos;
varying vec3 n;
float hash(vec2 p){
 vec3 q=fract(p.xyx*vec3(.1031,.1030,.0973));
 q+=dot(q,q.yzx+33.33);
 return fract((q.x+q.y)*q.z);
}
float noise(vec2 p){
 vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
 return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void vertex(){pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;n=normalize(MODEL_NORMAL_MATRIX*NORMAL);}
void fragment(){
 bool road=COLOR.a<.5;
 vec2 p=abs(n.y)>.7?pos.xz:vec2(abs(n.x)>.7?pos.z:pos.x,pos.y);
 float stain=noise(p*.74)+.44*noise(p*4.7);
 float grit=noise(p*37.);
 vec2 cell=p*(road?vec2(1.85,3.1):vec2(.95,2.1))+.085*stain+.038*grit;
 cell.x+=hash(vec2(floor(cell.y),1.));
 vec2 gap=min(fract(cell),1.-fract(cell));
 float seam=min(gap.x*1.65,gap.y);
 float tile=smoothstep(.012,.074,seam);
 float wet=road?smoothstep(.59,.87,stain):.0;
 float face=mix(.38,1.,tile)*(.69+hash(floor(cell))*.49);
 float detail=1.-smoothstep(26.,64.,length(VERTEX));
 vec3 c=COLOR.rgb*mix(.87,face*(.54+.46*stain+.24*grit),detail);
 ALBEDO=c*(1.-.38*wet);
 ROUGHNESS=mix(road?.41:.83,.105,wet);
 float relief=(tile*.012+grit*.003+stain*.009)*(1.-wet*.94);
 vec3 a=dFdx(VERTEX),b=dFdy(VERTEX);
 vec3 r=cross(b,NORMAL),s=cross(NORMAL,a);
 float det=dot(a,r);
 NORMAL=normalize(NORMAL-sign(det)*(dFdx(relief)*r+dFdy(relief)*s)*detail/max(.000001,abs(det)));
 if(road){
  float glint=pow(1.-max(0.,dot(NORMAL,VIEW)),3.);
  EMISSION=vec3(.11,.16,.22)*glint*(.1+wet)*detail;
 }
}
"""
	var cube := BoxMesh.new()
	cube.material = stone
	var spire := CylinderMesh.new()
	spire.top_radius = 0
	spire.bottom_radius = .5
	spire.height = 1
	spire.radial_segments = 6
	spire.rings = 0
	spire.material = stone
	var fire := SphereMesh.new()
	fire.radial_segments = 6
	fire.rings = 3
	var glow := StandardMaterial3D.new()
	glow.vertex_color_use_as_albedo = true
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.emission_enabled = true
	glow.emission = Color("ffae52")
	glow.emission_energy_multiplier = 3.2
	fire.material = glow
	_meshes = [cube,spire,fire]

func _begin(p: Vector3,d: Vector3) -> void:
	_frame = Transform3D(Basis(Vector3.UP.cross(d),Vector3.UP,d),p)
	_body = null

func _block(p: Vector3,size: Vector3,c: Color,rot := Vector3.ZERO,kind := 0) -> void:
	if not _batches.has(kind):
		_batches[kind] = []
	var basis := Basis.from_euler(rot).scaled_local(size)
	_batches[kind].append(Transform3D(basis,p))
	_batches[kind].append(c.srgb_to_linear())

func _solid(p: Vector3,size: Vector3) -> void:
	if not _body:
		_body = StaticBody3D.new()
		_body.transform = _frame
		_generated.add_child(_body)
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	col.shape = box
	col.position = p
	_body.add_child(col)

func _flush(distance: float) -> void:
	for kind in _batches:
		var data: Array = _batches[kind]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = _meshes[kind]
		mm.instance_count = data.size() >> 1
		for i in mm.instance_count:
			mm.set_instance_transform(i,data[i*2])
			mm.set_instance_color(i,data[i*2+1])
		var batch := MultiMeshInstance3D.new()
		batch.transform = _frame
		batch.multimesh = mm
		batch.visibility_range_end = distance
		if kind == 2 or distance == 0:
			batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_generated.add_child(batch)
	_batches.clear()

func _street() -> void:
	_solid(Vector3(0,-.5,0),Vector3(10,1,30))
	_block(Vector3(0,-.994,0),Vector3(10,2,30),Color("58596300"))
	for side in [-1.0,1.0]:
		_solid(Vector3(side*6,6,0),Vector3(2,14,30))
		for i in 5:
			_bay(side,i*6.-12.)
		for z in [-9.,9.]:
			_torch(side,z)
		for i in 54:
			var r := _rng.randf_range(.06,.56)
			var x := 4.95-pow(_rng.randf(),2)*1.65
			_block(Vector3(side*x,r*.2,_rng.randf_range(-14.8,14.8)),Vector3(r,r*.63,r*1.36),ASH.lerp(RIB,_rng.randf()),Vector3(_rng.randf(),_rng.randf()*5,.4))
		for i in 15:
			_block(Vector3(side*4.55,.044,i*2.-14),Vector3(.83,.16,1.975),ASH)

func _bay(side: float,z: float) -> void:
	var h := _rng.randf_range(14,28)
	var stone := ASH.lerp(SLATE,_rng.randf())
	_block(Vector3(side*8.68,h*.5-1,z),Vector3(6,h+2,5.997),stone)
	for y in [.38,5.6,11.2,h-.46]:
		_block(Vector3(side*5.49,y,z),Vector3(.59,.31,5.99),RIB)
		_block(Vector3(side*5.58,y-.24,z),Vector3(.42,.16,5.99),IRON)
	for k in [-1.,1.]:
		var x: float = side*5.53
		var t: float = z+k*2.61
		_block(Vector3(x,h*.5,t),Vector3(.92,h,.64),ASH)
		for y in [1.,4.9,10.6,h]:
			_block(Vector3(x,y,t),Vector3(1.1,.44,.82),RIB)
		_block(Vector3(x,h+1.95,t),Vector3(.93,3.6,.93),SLATE,Vector3.ZERO,1)
		for i in 5:
			var angle: float = (i+.5)*.213
			_block(Vector3(side*5.39,2.25+3.6*sin(angle),z+k*(3.6*cos(angle)-1.53)),Vector3(.5,.76,.39),RIB,Vector3(-k*angle,0,0))
		_block(Vector3(side*5.4,1.14,z+k*2.07),Vector3(.48,2.28,.4),RIB)
		_block(Vector3(side*5.35,2.23,z+k*2.07),Vector3(.63,.27,.63),ASH)
	_block(Vector3(side*5.65,1.74,z),Vector3(.12,3.48,3.69),VOID)
	if _rng.randf()<.33:
		# Torn funeral colors with a gilded split staff.
		_block(Vector3(side*5.02,10.8,z),Vector3(.29,.16,2.42),IRON)
		for strip in 9:
			var drop := 4.8-absf(strip-4)*.34-_rng.randf_range(0,.7)
			var dye := Color("792331") if strip not in [0,8] else Color("b1834b")
			_block(Vector3(side*5.02,10.8-drop*.5,z+(strip-4)*.21),Vector3(.07,drop,.209),dye)
		_block(Vector3(side*4.97,8.89,z),Vector3(.05,2.7,.1),Color("d4a863"))
		for k in [-1.,1.]:
			_block(Vector3(side*4.97,9.45,z+k*.23),Vector3(.06,.75,.096),Color("d4a863"),Vector3(k*.7,0,0))
	for k in 9:
		_block(Vector3(side*5.56,1.71,z+(k-4)*.405),Vector3(.1,3.42,.089),IRON)
	for y in [.8,2.71]:
		_block(Vector3(side*5.49,y,z),Vector3(.12,.14,3.83),ASH)
	for floor_y in [6.,11.7,17.4,23.1]:
		if floor_y+4.6>h: break
		for k in [-1.,0.,1.]:
			var t: float = z+k*1.39
			var lit := _rng.randf()<.13
			_block(Vector3(side*5.65,floor_y+1.59,t),Vector3(.16,3.14,.91),VOID)
			for j in [-1.,1.]:
				_block(Vector3(side*5.53,floor_y+1.59,t+j*.5),Vector3(.24,3.15,.14),RIB)
				_block(Vector3(side*5.53,floor_y+3.59,t+j*.25),Vector3(.25,1.16,.16),RIB,Vector3(-j*.48,0,0))
			_block(Vector3(side*5.5,floor_y+1.53,t),Vector3(.14,3.1,.1),ASH)
			if lit:
				_block(Vector3(side*5.54,floor_y+.92,t+.2),Vector3(.04,1.7,.17),COAL,Vector3.ZERO,2)
	for i in 7:
		var r := _rng.randf_range(.25,2.6)
		_block(Vector3(side*6.3,h+r*.35,z+i*.74-2.22),Vector3(1.3,r,.7),stone,Vector3(_rng.randf_range(-.19,.19),0,0))
	if _rng.randf()<.45:
		_block(Vector3(side*8.65,h+4,z),Vector3(6.7,10,6.7),SLATE,Vector3.ZERO,1)

func _torch(side: float,z: float) -> void:
	var p := Vector3(side*4.42,2.65,z)
	_block(p+Vector3(side*.49,-.53,0),Vector3(1.25,.14,.15),IRON,Vector3(0,0,-side*.64))
	_block(p-Vector3.UP*.18,Vector3(.54,.41,.54),IRON,Vector3(PI,0,0),1)
	for i in 4:
		_block(p+Vector3(.04*i,.15,.08*i-.12),Vector3(.2,_rng.randf_range(.41,.86),.2),COAL,Vector3(.15*i,0,.17),2)
	var light := OmniLight3D.new()
	light.position = _frame*(p+Vector3(-side*.42,.22,0))
	light.light_color = Color("ff9b50")
	light.light_energy = 5.5
	light.omni_range = 8.2
	light.omni_attenuation = 1.38
	light.distance_fade_enabled = true
	light.distance_fade_begin = 30
	light.distance_fade_length = 13
	_generated.add_child(light)

func _seal() -> void:
	var wall := Vector3(0,4,.95)
	var size := Vector3(15,10,1.9)
	_solid(wall,size)
	_block(wall,size,ASH)
	for x in [-6.,-3.,0.,3.,6.]:
		_block(Vector3(x,4.7,-.28),Vector3(1.2,10,.91),SLATE)
		_block(Vector3(x,9.6,-.28),Vector3(1.48,.52,1.2),RIB)
		_block(Vector3(x,11.1,-.28),Vector3(1.4,3,1.3),ASH,Vector3.ZERO,1)
	for y in [1.,7.8,8.8]:
		_block(Vector3(0,y,-.19),Vector3(15,.38,.53),RIB)
	for i in 14:
		_block(Vector3(i-6.5,9,.63),Vector3(.92,_rng.randf_range(.2,3.9),1.28),ASH)

func _horizon(span: int) -> void:
	for x in range(-span,span,8):
		var h := _rng.randf_range(6,25)
		_block(Vector3(x,h*.5-24,0),Vector3(16,h+53,30),SLATE,Vector3(.1,_rng.randf(),_rng.randf_range(-.2,.2)))
		var height := _rng.randf_range(17,63)
		var z := _rng.randf_range(9,37)
		_block(Vector3(x,height*.5-8,z),Vector3(10,height+16,12),ASH)
		for k in [-4.,0.,4.]:
			_block(Vector3(x+k,height-2,z-5),Vector3(2.6,_rng.randf_range(5,19),3),SLATE)
		if _rng.randf()<.52:
			_block(Vector3(x,height+10,z),Vector3(14,24,14),IRON,Vector3.ZERO,1)
