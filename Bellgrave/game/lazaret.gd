extends Node3D
## The tide is supplied by the world. All masonry is outside the fighting floor.
const STONE := Color("70736a")
const LIME := Color("b4b19a")
const IRON := Color("273133")
const TAR := Color("171b1d")
const OAK := Color("614235")
const RUST := Color("995139")
const BONE := Color("d2c29e")
const BLOOD := Color("812323")
const FIRE := Color("ff712b")
const BRINE := Color("64cab7")
const TITLES := ["SaltBath", "CoffinCanal", "QuarantineFleet", "AshFurnaces", "Hospital", "BoneTheatre"]
const PAVING := [Color("718583"), Color("525e58"), Color("725c4b"), Color("594c49"), Color("858678"), Color("706459")]

# A shared, mipmapped noise field drives salt blooms, runoff and chipped mortar.
const SURFACE := """
shader_type spatial;
uniform sampler2D patina : repeat_enable, filter_linear_mipmap;
uniform bool pavement = false;
uniform vec3 tint : source_color;
uniform float ward;
varying vec3 place;
varying float lamp;
void vertex(){
 place = pavement ? VERTEX : (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
 lamp = INSTANCE_CUSTOM.x;
}
float grain(vec2 p){return texture(patina,p).r;}
void fragment(){
 vec2 p = place.xz + place.y * vec2(.54,.27) + vec2(ward*11.1,ward*7.3);
 float cloud = grain(p*.007);
 float wear = grain(p*.062);
 float grit = grain(p*.39);
 float salt = smoothstep(.55,.77,cloud*.55+wear*.3+grit*.15);
 vec3 base = COLOR.rgb;
 if (!OUTPUT_IS_SRGB) {base = pow(base,vec3(2.2));}
 ROUGHNESS = .83;
 if(pavement){
  vec2 q = p + vec2(wear,grit)*.042;
  vec2 size = ward==2. ? vec2(3.9,.36) : (ward==4. ? vec2(.85) : vec2(1.78,1.04));
  q /= size;
  q.x += .5*mod(floor(q.y),2.);
  vec2 edge = (.5-abs(fract(q)-.5))*size;
  float seam = min(edge.x,edge.y);
  float tile = fract(sin(dot(floor(q),vec2(41.73,16.5)))*4375.32);
  float bevel = smoothstep(.003,.034+salt*.052,seam);
  bevel = mix(bevel,.91,smoothstep(.23,.68,length(fwidth(q))));
  base = tint * (.67+.46*tile) * (.29+.71*bevel);
  float radius = length(place.xz);
  float ring = min(abs(radius-8.),abs(radius-8.46));
  float border = abs(max(abs(place.x),abs(place.z))-31.6);
  float inlay = 1.-smoothstep(.045,.105,min(border,ring));
  float scar = smoothstep(.59,.71,grain(p*vec2(.036,.009))*.7+grit*.3);
  base = mix(base,vec3(.27,.032,.016),scar*.79);
  base = mix(base,vec3(.57,.44,.23),inlay*bevel*wear);
  float wet = 1.-smoothstep(.32,.45,.72*cloud+.28*wear);
  base *= 1.-.47*wet;
  ROUGHNESS = mix(.86,.17,wet);
  NORMAL = normalize(NORMAL+vec3((grit-.5)*.18,0.,(wear-.5)*.19)*(1.-wet));
 } else {
  base *= .56+.44*smoothstep(-.15,3.7,place.y+wear);
 }
 ALBEDO = base*(.23+.64*wear+.59*grit+.28*cloud)+salt*.085;
 EMISSION = pavement ? vec3(0.) : COLOR.rgb*lamp;
}
"""

var _rng := RandomNumberGenerator.new()
var _frame := Transform3D.IDENTITY
var _bins := [[], [], [], []]

func make(points: Array) -> void:
	_rng.seed = 71509
	var field := FastNoiseLite.new()
	field.frequency = 0.044
	field.fractal_octaves = 5
	var tex := NoiseTexture2D.new()
	tex.seamless = true
	tex.noise = field
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = SURFACE
	mat.set_shader_parameter("patina", tex)
	var tube := CylinderMesh.new()
	tube.radial_segments = 12
	tube.rings = 0
	tube.height = 1.0
	var spire := tube.duplicate() as CylinderMesh
	spire.top_radius = 0.013
	var orb := SphereMesh.new()
	orb.radial_segments = 10
	orb.rings = 5
	var kit := [BoxMesh.new(), tube, spire, orb]
	for i in mini(6, points.size()):
		var sector := Node3D.new()
		sector.name = TITLES[i]
		sector.position = points[i]
		add_child(sector)
		var slab := MeshInstance3D.new()
		slab.name = "Floor"
		var block := BoxMesh.new()
		block.size = Vector3(66, 3, 66)
		slab.mesh = block
		slab.position.y = -1.5
		var paving := mat.duplicate() as ShaderMaterial
		paving.set_shader_parameter("pavement", true)
		paving.set_shader_parameter("ward", float(i))
		paving.set_shader_parameter("tint", PAVING[i])
		slab.material_override = paving
		sector.add_child(slab)
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = block.size
		body.add_child(shape)
		slab.add_child(body)
		for side in 4:
			# Each frontage faces -Z. Leave both axial causeways open.
			var turn := Basis(Vector3.UP, side * PI/2.0)
			_frame = Transform3D(turn, turn * Vector3(20,0,40))
			match i:
				0: _bath(side)
				1: _canal(side)
				2: _ship(side)
				3: _kilns(side)
				4: _ward(side)
				5: _theatre(side)
			_frame.origin = turn * Vector3(-20,0,40)
			_wharf(i, side)
			_frame.origin = turn * Vector3(41,0,41)
			_beacon(side, i)
		for k in kit.size():
			var batch: Array = _bins[k]
			if batch.is_empty(): continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.use_custom_data = true
			mm.mesh = kit[k]
			mm.instance_count = batch.size()
			for j in batch.size():
				mm.set_instance_transform(j, batch[j][0])
				mm.set_instance_color(j, batch[j][1])
				mm.set_instance_custom_data(j, Color(batch[j][2],0,0))
			var chunks := MultiMeshInstance3D.new()
			chunks.multimesh = mm
			chunks.material_override = mat
			sector.add_child(chunks)
			batch.clear()

func _part(p: Vector3, size: Vector3, c: Color, kind := 0, rot := Basis.IDENTITY, glow := 0.0) -> void:
	_bins[kind].append([_frame * Transform3D(rot * Basis.from_scale(size),p),c,glow])

func _beam(a: Vector3, b: Vector3, w: float, c: Color) -> void:
	var axis := (b-a).normalized()
	var facing := Vector3.FORWARD if absf(axis.z) < .95 else Vector3.RIGHT
	var right := axis.cross(facing).normalized()
	_part((a+b)*.5,Vector3(w,a.distance_to(b),w),c,0,Basis(right,axis,right.cross(axis)))

func _arch(p: Vector3, r: float, w: float, c: Color) -> void:
	var last := p+Vector3.RIGHT*r
	for j in range(1,11):
		var next := p+Vector3(cos(j*PI/10),sin(j*PI/10),0)*r
		_beam(last,next,w,c)
		last = next
	_part(p+Vector3.UP*r,Vector3(w*1.4,w*1.7,w*1.3),LIME)

func _cross(p: Vector3, s: float, c: Color) -> void:
	_part(p,Vector3(.16,1,.13)*s,c)
	_part(p+Vector3.UP*.18*s,Vector3(.69,.15,.14)*s,c)

func _beacon(side: int, i: int) -> void:
	var h := 7.0 + (side*7+i*3)%9
	_part(Vector3(0,h*.5-2,0),Vector3(8,h+4,8),IRON,1)
	for y in [1.0,h-.8,h,h+3]:
		_part(Vector3(0,y,0),Vector3(9,.46,9),STONE,1)
	for j in 8:
		var a := j*PI/4
		_part(Vector3(cos(a)*3.3,h+1.5,sin(a)*3.3),Vector3(.55,3,.55),TAR)
	_part(Vector3(0,h+1.5,0),Vector3(2,2.6,2),FIRE if i%2 else BRINE,3,Basis.IDENTITY,1.2)
	_part(Vector3(0,h+6,0),Vector3(9.6,6,9.6),IRON,2)
	_cross(Vector3(0,h+9,0),3.5,RUST)

func _wharf(i: int, side: int) -> void:
	var z := -2.3+side*.62
	_part(Vector3(0,.65,z),Vector3(24,.5,5),OAK)
	for j in 9:
		var x := j*2.8-11.2
		var h := _rng.randf_range(1.4,3.8)
		_part(Vector3(x,h*.5-2,z-2.5),Vector3(.61,h+4,.61),OAK,1)
		_part(Vector3(x,h-.3,z-2.5),Vector3(.7,.22,.7),RUST,1)
		if j>0: _beam(Vector3(x-2.8,-1,z-2.4),Vector3(x,.58,z-2.4),.24,TAR)
		if j%3==0:
			_part(Vector3(x,h+.33,z-2.5),Vector3(.32,.62,.32),FIRE,1,Basis.IDENTITY,1.2)
		if i==1 or i==4:
			_coffin(Vector3(x,1.25,z))
		elif i==5:
			_skull(Vector3(x,1.8,z),1.65)
		else:
			_part(Vector3(x,1.77,z),Vector3(1.35,1.72,1.35),OAK,1)
			for y in [1.26,2.29]: _part(Vector3(x,y,z),Vector3(1.44,.16,1.44),IRON,1)
	for x in [-8,8]:
		var h := _rng.randf_range(7,12)
		_part(Vector3(x,h*.5,z+1),Vector3(.56,h,.56),TAR)
		_part(Vector3(x,h-.55,z+1),Vector3(6,.42,.42),OAK)
		_beam(Vector3(x,h-3,z+1),Vector3(x+2.5,h-.55,z+1),.26,OAK)
		for j in [-2,-1,1,2]:
			var y := h-_rng.randf_range(2,4)
			_beam(Vector3(x+j,h-.55,z+1),Vector3(x+j,y,z+1),.055,TAR)
			_shroud(Vector3(x+j,y,z+1))

func _shroud(p: Vector3) -> void:
	_part(p-Vector3.UP*.22,Vector3(.42,.49,.45),LIME,3)
	_part(p-Vector3.UP*1.24,Vector3(.68,1.84,.56),LIME,3)
	for j in 3:
		_part(p-Vector3.UP*(.78+j*.45),Vector3(.68,.094,.58),BLOOD,1)

func _bath(side: int) -> void:
	_part(Vector3(0,-1,1),Vector3(26,3,13),STONE)
	for x in [-10,-5,0,5,10]:
		_part(Vector3(x,5,3),Vector3(1.48,9,1.48),LIME,1)
		for y in [.9,8.9,9.5]: _part(Vector3(x,y,3),Vector3(2,.54,2),STONE)
		if x<10 and (side+x)%4!=0: _arch(Vector3(x+2.5,9.5,3),2.5,1.02,STONE)
	if side%2==0:
		_part(Vector3(0,12.25,4),Vector3(20,.7,8),STONE)
		_part(Vector3(0,12.5,4),Vector3(12,9,9),Color("396660"),3)
		_part(Vector3(0,11.8,4),Vector3(12.4,2.1,9.4),STONE,1)
		_part(Vector3(0,13,4),Vector3(12.9,.45,9.8),RUST,1)
		_part(Vector3(0,17.5,4),Vector3(.62,3,.62),RUST,2)
	for x in [-8,0,8]:
		_part(Vector3(x,1.32,-1.4),Vector3(7,1.7,7),LIME,1)
		_part(Vector3(x,2.19,-1.4),Vector3(6.4,.09,6.4),BRINE,1,Basis.IDENTITY,.36)
		for j in 12:
			var a := j*TAU/12
			var p := Vector3(x+3.31*cos(a),2.22,-1.4+3.31*sin(a))
			_part(p,Vector3(.52,.52,1.71),STONE,0,Basis(Vector3.UP,-a))
			if j%3==0: _part(p+Vector3.UP*.64,Vector3(.62,1.65,.64),BONE,2,Basis(Vector3.RIGHT,.26))
		_part(Vector3(x,3,-1.4),Vector3(.72,1.7,.72),STONE,1)
		_part(Vector3(x,3.8,-1.4),Vector3(2.4,.32,2.4),LIME,1)
		for dx in [-1,1]: _part(Vector3(x+dx,3,-1.4),Vector3(.14,1.6,.16),BRINE,1,Basis.IDENTITY,.45)

func _coffin(p: Vector3) -> void:
	_part(p,Vector3(1.09,.61,2.6),OAK)
	_part(p+Vector3.UP*.33,Vector3(1.19,.15,2.73),TAR)
	for dz in [-.88,.88]: _part(p+Vector3(0,.04,dz),Vector3(1.21,.75,.14),RUST)
	_part(p+Vector3.UP*.42,Vector3(.13,.06,1.36),BONE)
	_part(p+Vector3(0,.42,-.29),Vector3(.67,.06,.12),BONE)

func _canal(side: int) -> void:
	for x in [-11,0,11]:
		_part(Vector3(x,1,5),Vector3(3,9,5),STONE)
		_part(Vector3(x,5.45,5),Vector3(3.6,.6,5.6),LIME)
		_cross(Vector3(x,12,5),3.7,TAR)
		if x<11: _arch(Vector3(x+5.5,5.6,4),5.5,1.52,STONE)
	_part(Vector3(0,11,5),Vector3(25,1,4),IRON)
	for j in 14:
		var x := j*1.78-11.6
		_coffin(Vector3(x,.04+_rng.randf_range(-.13,.12),-4+_rng.randf_range(-.7,.7)))
		if j%3!=side%3:
			var p := Vector3(x,_rng.randf_range(1.1,5.8),1)
			_coffin(p)
			for dz in [-.88,.88]: _beam(p+Vector3(0,0,dz),Vector3(x,11,3.4),.064,TAR)
			_part(p+Vector3(0,.66,0),Vector3(.18,.51,.18),BRINE,1,Basis.IDENTITY,1.5)

func _ship(side: int) -> void:
	for j in 8:
		var w := 16.0+j*1.45
		_part(Vector3(0,-1.4+j*.7,0),Vector3(w,.73,4+j*.58),OAK if j%3 else TAR)
	for x in [-10,-7,-4,-1,2,5,8,11]:
		_part(Vector3(x,2.66,-3.84),Vector3(1,.84,.22),TAR)
		_part(Vector3(x,2.66,-3.98),Vector3(.58,.44,.08),FIRE,0,Basis.IDENTITY,.65)
	_part(Vector3(9,5.53,0),Vector3(6,3.6,7.6),OAK)
	_part(Vector3(9,7.36,0),Vector3(7,.4,8),TAR)
	for x in [-5,4]:
		var h: float = 18.0+side*1.15+x*.44
		_part(Vector3(x,h*.5,0),Vector3(.46,h,.46),OAK,1)
		for dx in [-6,6]:
			_beam(Vector3(x,h,0),Vector3(x+dx,4,-3.9),.086,TAR)
			_beam(Vector3(x,h,0),Vector3(x+dx,4,3.9),.086,TAR)
		for level in 2:
			var y := h-2-level*5.6
			_part(Vector3(x,y,0),Vector3(9,.26,.26),OAK)
			for j in 13:
				var dx := (j-6)*.62
				var length := _rng.randf_range(3.4,5.3) if j%4 else _rng.randf_range(1,3)
				_part(Vector3(x+dx,y-length*.5,-1+dx*dx*.054),Vector3(.64,length,.36),LIME if level else BLOOD)
			_cross(Vector3(x,y-1.95,-1.25),2.84,BLOOD if level else BONE)
		_part(Vector3(x+1.7,h-.4,0),Vector3(3.4,1.2,.1),Color("d7aa43"))

func _kilns(side: int) -> void:
	for x in [-8,0,8]:
		var h := _rng.randf_range(13,21)+side
		_part(Vector3(x,2,1),Vector3(7.8,9,9),Color("633934"))
		_part(Vector3(x,6.5,1),Vector3(8,.7,9.5),IRON)
		_part(Vector3(x,h*.5+3,1),Vector3(4.3,h-6,4.3),IRON,1)
		for y in [7.5,h-3,h-.65,h]: _part(Vector3(x,y,1),Vector3(4.83,.42,4.83),RUST,1)
		_part(Vector3(x,1.47,-3.6),Vector3(4.9,3.5,.28),TAR)
		_part(Vector3(x,2.95,-3.61),Vector3(4.85,4.7,.3),TAR,3)
		_arch(Vector3(x,3,-3.92),2.6,.64,RUST)
		_part(Vector3(x,1.7,-3.88),Vector3(4.5,3.66,.16),BLOOD,0,Basis.IDENTITY,.94)
		for j in range(-5,6):
			_part(Vector3(x+j*.39,1.72,-4.14),Vector3(.52,_rng.randf_range(2,5),.56),FIRE,2,Basis.IDENTITY,1.5)
			_part(Vector3(x+j*.41,1.97,-4.57),Vector3(.13,4.76,.16),TAR)
		for y in [.4,3.3]: _part(Vector3(x,y,-4.65),Vector3(5,.24,.2),IRON)
		for j in 16:
			_part(Vector3(x+_rng.randf_range(-1.7,1.7),h+_rng.randf_range(0,4),1),Vector3(.08,.26,.08),FIRE,0,Basis.IDENTITY,2.0)

func _ward(side: int) -> void:
	var floors := 3+side%2
	var h := floors*4.5
	_part(Vector3(0,h*.5-2,2),Vector3(25,h+4,10),STONE)
	for row in floors:
		var y := row*4.5
		_part(Vector3(0,y,-3.4),Vector3(26,.4,3.7),IRON)
		for j in 8:
			var x := j*3.1-10.85
			_part(Vector3(x,y+2.4,-3.1),Vector3(2,3,.28),TAR)
			if _rng.randf()>.41: _part(Vector3(x,y+2.4,-3.27),Vector3(1.72,2.68,.13),FIRE,0,Basis.IDENTITY,.61)
			_part(Vector3(x,y+2.4,-3.4),Vector3(.13,3,.2),IRON)
			_part(Vector3(x,y+2.68,-3.4),Vector3(2,.12,.21),IRON)
			if j%3==0:
				_beam(Vector3(x-1,y+1.2,-3.59),Vector3(x+1,y+3.3,-3.59),.31,OAK)
				_beam(Vector3(x+1,y+1.2,-3.61),Vector3(x-1,y+3.3,-3.61),.27,OAK)
			_part(Vector3(x-1.53,y+2.25,-4.85),Vector3(.29,4.5,.29),IRON)
			if j%4==1: _shroud(Vector3(x,y+3.15,-4.27))
		_part(Vector3(0,y+1,-4.85),Vector3(25,.14,.16),IRON)
	_part(Vector3(0,h,2),Vector3(26,.68,12),TAR)
	for sign_x in [-1,1]:
		_part(Vector3(sign_x*9,h+2,2),Vector3(3,5,3),IRON,1)
		_part(Vector3(sign_x*9,h+6,2),Vector3(4,4,4),TAR,2)
	_part(Vector3(0,h-2,-5.3),Vector3(4.5,7,.2),LIME)
	_cross(Vector3(0,h-1.7,-5.49),4.3,BLOOD)

func _skull(p: Vector3, s: float) -> void:
	_part(p,Vector3(1,.95,.8)*s,BONE,3)
	for dx in [-.2,.2]: _part(p+Vector3(dx,-.07,-.35)*s,Vector3(.3,.34,.18)*s,TAR,3)
	_part(p+Vector3(0,-.25,-.39)*s,Vector3(.12,.19,.1)*s,TAR,2)
	_part(p+Vector3(0,-.34,-.18)*s,Vector3(.65,.28,.38)*s,LIME,3)
	for j in range(-2,3): _part(p+Vector3(.105*j,-.45,-.24)*s,Vector3(.085,.16+.024*(j%2),.18)*s,BONE)

func _theatre(side: int) -> void:
	for row in 5:
		for j in range(-5,6):
			var p := Vector3(j*2.28,row*1.26,-2.6+row*2.1-j*j*.071)
			_part(p-Vector3.UP*4,Vector3(2.29,8,2.26),IRON if row%2 else STONE)
			if abs(j)>1 and _rng.randf()>.2: _skull(p+Vector3.UP*.69,1.05)
	for sign_x in [-1,1]:
		for j in 6:
			var x: float = sign_x*(5.3+j*1.21)
			var h := 14-j*1.35+side*.4
			var p := Vector3(x,3,2)
			var last := p
			for k in range(1,9):
				var a := k*.31
				var next := p+Vector3(sign_x*1.9*sin(a),h*(1-cos(a))*.55,2.6*sin(a))
				_beam(last,next,.68-k*.05,BONE)
				last = next
	_part(Vector3(0,6,4),Vector3(4,13,3),TAR)
	_skull(Vector3(0,11,2),8.5)
	for j in range(-4,5):
		var a := j*.32
		_beam(Vector3(0,11,2),Vector3(8*sin(a),11+8*cos(a),2),.22,RUST)
	_part(Vector3(0,2,-3.7),Vector3(5.5,.48,2.4),LIME)
	for x in [-2,2]: _part(Vector3(x,.96,-3.7),Vector3(.7,2,.7),STONE,1)
	_part(Vector3(0,2.31,-3.7),Vector3(3.8,.17,1.55),BLOOD,3)
