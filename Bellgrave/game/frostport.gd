extends Node3D

const STONE := Color("59606a")
const TAR := Color("222632")
const OAK := Color("704633")
const ROPE := Color("b08c60")
const BRASS := Color("cc8a42")
const SNOW := Color("d6e6ea")
const ICE := Color("82bfd1")
const BLOOD := Color("982838")
const LAMP := Color("ffab44")
const BONE := Color("e4d3aa")
const UP := Vector3.UP
const NAMES := ["Last Light", "Graving Dock", "Baleen Exchange", "Salt Bond", "Keel Yard", "Crown Customs", "Hangman's Quay", "Ice Locks"]
var _rng := RandomNumberGenerator.new()
var _frame := Transform3D.IDENTITY
var _groups := {}
var _meshes := {}
var _body: StaticBody3D
var _cloth: Color

# Each island owns its batches so off-camera districts can be culled independently.
func make(points:Array) -> void:
	_resources()
	for i in mini(8,points.size()):
		_rng.seed = 71681 + i
		_body = StaticBody3D.new()
		_body.name = NAMES[i]
		_body.position = points[i]
		add_child(_body)
		_cloth = [BLOOD,Color("277277"),BLOOD,Color("507693"),Color("ba642b"),Color("502b60"),Color("4a1923"),Color("176568")][i]
		_frame = Transform3D.IDENTITY
		_foundation()
		for q in 4:
			# Tangential x, outward z. All four work sites face the square.
			var basis := Basis(UP,PI/4+q*PI/2)
			_frame = Transform3D(basis,basis.z*24.5)
			_quay(q)
			match i:
				0:
					if q == 2: _beacon()
					elif q == 0: _crane(9)
					else: _hall(5+q,8)
				1:
					if q%2: _crane(12+q)
					else: _keel(true)
				2: _market(q)
				3:
					if q != 0: _hall(8+q,14)
					else: _salt()
				4:
					if q == 3: _crane(17)
					else: _keel(false,q)
				5:
					_hall(13 if q == 2 else 7,14 if q%2 == 0 else 10)
					if q == 2: _clock()
					else: _scales()
				6:
					if q == 1: _hall(9,10)
					else: _gibbet(q)
				7: _lock(q)
		_flush()
	_groups.clear()
	_body = null

func _resources() -> void:
	if not _meshes.is_empty(): return
	var noise := FastNoiseLite.new()
	noise.frequency = .055
	noise.fractal_octaves = 5
	var img := noise.get_seamless_image(256,256)
	img.generate_mipmaps()
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = """
shader_type spatial;
uniform sampler2D patina : repeat_enable, filter_linear_mipmap;
varying vec3 p;
varying vec2 deck;
varying flat float mode;
void vertex(){
 mode=INSTANCE_CUSTOM.x;
 deck=VERTEX.xz*56.0;
 if(mode==2.0){
  float hem=0.5-VERTEX.y;
  VERTEX.z+=hem*(2.4*sin(TIME*3.7+VERTEX.x*4.0+MODEL_MATRIX[3].x)+1.8);
  VERTEX.x+=hem*0.13*sin(TIME*2.4+MODEL_MATRIX[3].z);
 }
 p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
void fragment(){
 vec3 n=INV_VIEW_MATRIX[0].xyz*NORMAL.x+INV_VIEW_MATRIX[1].xyz*NORMAL.y+INV_VIEW_MATRIX[2].xyz*NORMAL.z;
 vec2 uv=p.xz+vec2(p.y*.41,p.y*.83);
 float wear=texture(patina,uv*.092).r;
 float grain=texture(patina,uv*vec2(.32,1.4)).r;
 vec3 c=COLOR.rgb*(.44+wear*.75+grain*.36);
 ROUGHNESS=.84;
 if(mode==3.0 || mode==4.0){
  vec2 b=(mode==3.0 ? p.xz : vec2(p.x+p.z,p.y))/vec2(1.65,.77);
  b.x+=.5*mod(floor(b.y),2.0);
  vec2 seam=abs(fract(b)-.5);
  float edge=max(seam.x,seam.y);
  c*=.68+.54*fract(sin(dot(floor(b),vec2(7.23,13.81)))*822.5);
  c*=1.0-.65*smoothstep(.447,.495,edge);
  if(mode==3.0){
   float drift=texture(patina,p.xz*.012).r;
   float road=min(abs(deck.x),abs(deck.y));
   float frost=smoothstep(.34,.82,drift+.26*(wear-.5))*(.32+.68*smoothstep(2.0,5.5,road));
   c=mix(c,vec3(.61,.78,.87),frost*.77);
   c=mix(c,vec3(.28,.19,.105),.72*(1.0-smoothstep(.02,.12,abs(road-4.2))));
   ROUGHNESS=.26+frost*.52;
  }
 }
 if(mode==1.0 || mode==5.0){
  float sweep=pow(max(0.0,dot(n.xz,vec2(cos(TIME*1.6),sin(TIME*1.6)))),8.0);
  EMISSION=COLOR.rgb*(mode==5.0 ? .7+sweep*8.0 : 1.6+.25*sin(TIME*6.0+p.x));
 }
 ALBEDO=c;
}
"""
	mat.set_shader_parameter("patina",ImageTexture.create_from_image(img))
	_meshes[0] = BoxMesh.new()
	for k in [1,2,3]:
		var mesh := CylinderMesh.new()
		mesh.radial_segments = 128 if k == 3 else 12
		mesh.rings = 1
		mesh.height = 1
		mesh.top_radius = 0 if k == 2 else .5
		mesh.bottom_radius = .5
		_meshes[k] = mesh
	for mesh in _meshes.values(): mesh.material = mat

func _put(k:int,p:Vector3,s:Vector3,c:Color,mode:=0,b:=Basis.IDENTITY) -> void:
	if not _groups.has(k): _groups[k] = []
	_groups[k].append([_frame*Transform3D(b.scaled_local(s),p),c.srgb_to_linear(),Color(mode,0,0,0)])

func _flush() -> void:
	for k in _groups:
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_colors = true
		batch.use_custom_data = true
		batch.mesh = _meshes[k]
		var items:Array = _groups[k]
		batch.instance_count = items.size()
		for j in items.size():
			batch.set_instance_transform(j,items[j][0])
			batch.set_instance_color(j,items[j][1])
			batch.set_instance_custom_data(j,items[j][2])
		var node := MultiMeshInstance3D.new()
		node.multimesh = batch
		_body.add_child(node)
	_groups.clear()

func _box(p:Vector3,s:Vector3,c:Color,mode:=0) -> void:
	_put(0,p,s,c,mode)

func _round(p:Vector3,r:float,h:float,c:Color,mode:=0) -> void:
	_put(1,p,Vector3(2*r,h,2*r),c,mode)

func _spire(p:Vector3,r:float,h:float,c:Color) -> void:
	_put(2,p+UP*h*.5,Vector3(r*2,h,r*2),c)

func _bar(a:Vector3,b:Vector3,w:float,c:Color,depth:=0.0) -> void:
	var v := b-a
	_put(0,(a+b)*.5,Vector3(w,v.length(),depth if depth>0 else w),c,0,Basis(Quaternion(UP,v.normalized())))

func _block(p:Vector3,s:Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = s
	_collider(p,shape)

func _collider(p:Vector3,shape:Shape3D) -> void:
	var node := CollisionShape3D.new()
	node.shape = shape
	node.transform = _frame*Transform3D(Basis.IDENTITY,p)
	_body.add_child(node)

func _foundation() -> void:
	var floor_shape := CylinderShape3D.new()
	floor_shape.radius = 28
	floor_shape.height = 3
	_collider(Vector3.DOWN*1.5,floor_shape)
	_put(3,Vector3.DOWN*1.5,Vector3(56,3,56),STONE,3)
	_put(3,Vector3.DOWN*41,Vector3(29,78,29),TAR,4)
	for y in [-3,-8,-24,-46,-69]:
		var diameter := 55 if y == -3 else 44
		_put(3,UP*y,Vector3(diameter,1.2,diameter),STONE,4)
	for j in 24:
		_frame = Transform3D(Basis(UP,j*TAU/24),Vector3.ZERO)
		var next := Vector3(0,0,21).rotated(UP,TAU/24)
		_round(Vector3(0,-41,21),1.52,78,STONE,4)
		_bar(Vector3(0,-17,21),Vector3(0,-2,27),1.25,TAR)
		_box(Vector3(0,-1.55,27.88),Vector3(7.32,2.75,.56),OAK)
		for y in [-.34,-2.75]: _box(Vector3(0,y,28.17),Vector3(7.35,.31,.3),TAR)
		for y in [-8,-24,-46,-69]:
			_round(Vector3(0,y,21),1.94,1.65,TAR)
			_round(Vector3(0,y+.68,21),2,.18,BRASS)
			if y != -69:
				var low:int = -24 if y == -8 else y-22
				_bar(Vector3(0,y,21),next+UP*low,.51,OAK)
				_bar(Vector3(0,low,21),next+UP*y,.51,OAK)
		for x in [-3,-1,1,3]:
			_box(Vector3(x,-1.55,28.28),Vector3(.25,2.7,.24),TAR)
			_box(Vector3(x,-1.2,28.42),Vector3(.17,.17,.08),BRASS)
			var h := _rng.randf_range(1,6)
			_put(2,Vector3(x,-2.8-h*.5,28.15),Vector3(.65,h,.65),ICE,0,Basis(Vector3.RIGHT,PI))
		_box(Vector3(0,-5.3,21.96),Vector3(.6,1.45,.25),LAMP,1)
		for r in [5.0,18.6]:
			_box(Vector3(0,.008,r),Vector3(r*.264,.016,.13),BRASS if r<10 else TAR)
		_box(Vector3(0,.015,4.35),Vector3(.18,.02,1.25 if j%3 else 3.2),_cloth)

func _quay(q:int) -> void:
	# Flush grates, rope coils and windblown crust have no collision lips.
	for j in 16:
		var x := _rng.randf_range(-3.6,3.6)
		var z := _rng.randf_range(-13,-6.6)
		_round(Vector3(x,.014,z),_rng.randf_range(.2,.86),.036,ICE if j%3 else SNOW)
	for j in 9: _box(Vector3(j*.23-1,.024,-9),Vector3(.14,.035,1.65),TAR)
	for j in 16:
		var a := j*TAU/16
		_bar(Vector3(3,.055,-8)+Vector3(sin(a),0,cos(a))*.68,Vector3(3,.055,-8)+Vector3(sin(a+TAU/16),0,cos(a+TAU/16))*.68,.09,ROPE)
	for side in [-1,1]:
		var p := Vector3(10*side,0,-2)
		_round(p+UP*2.5,.17,5,OAK)
		_round(p+UP*4.6,.46,.87,LAMP,1)
		_spire(p+UP*5,.66,.85,TAR)
		_bar(p+UP*4,p+UP*4+Vector3(side*1.8,0,0),.14,BRASS)
		_box(p+Vector3(side*.92,2.74,0),Vector3(1.35,2.5,.075),_cloth,2)
		for j in 3:
			var b := Vector3((8.6+j*1.15)*side,0,.3-j*.54)
			_round(b+UP*.72,.53,1.44,OAK)
			for y in [.18,1.22]: _round(b+UP*y,.56,.13,TAR)
			_round(b+UP*1.46,.52,.08,SNOW)
		_block(Vector3(side*9.8,.75,-.87),Vector3(3.5,1.5,3.1))
		for j in 5:
			var b := Vector3((7.9+j*1.05)*side,0,1.8-j*.4)
			_round(b+UP*.68,.21,1.36,TAR)
			_round(b+UP*1.38,.28,.12,SNOW)
			if j: _bar(b+UP,b+Vector3(-1.05*side,1,.4),.12,ROPE)
	if q%2: _box(Vector3(0,.022,-10.1),Vector3(2,.02,.17),BRASS)

func _hall(h:float,w:float) -> void:
	var center := Vector3(0,h*.5,.4)
	_box(center,Vector3(w,h,5.8),STONE,4)
	_block(center,Vector3(w,h,5.8))
	for s in [-1,1]:
		_bar(Vector3(0,h+4,.4),Vector3(s*(w*.5+.5),h-.2,.4),.54,TAR,7.4)
		_bar(Vector3(0,h+4.28,.4),Vector3(s*(w*.5+.5),h+.08,.4),.17,SNOW,7.45)
		for j in 8:
			var x := (j+.5)*w/16
			var rise := 4*(1-x/(w*.5+.5))
			_box(Vector3(x*s,h+rise*.5,.4),Vector3(w/16,rise,5.7),OAK)
		_bar(Vector3(0,h+4,-3.32),Vector3(s*(w*.5+.5),h,-3.32),.33,OAK)
		for j in 3:
			var x:float = s*(1.48+j*(w*.5-1.48)/2)
			_box(Vector3(x,h*.5,-2.59),Vector3(.28,h,.32),OAK)
			if j == 2: continue
			for level in range(2,int(h),3):
				var win := Vector3(x+s*(w*.5-1.48)/4,level,-2.59)
				_box(win,Vector3(.94,1.7,.16),TAR)
				for f in [-.18,.18]: _box(win+Vector3(f,0,-.1),Vector3(.26,1.38,.08),LAMP,1)
	for y in range(0,int(h),3): _box(Vector3(0,y+.23,-2.6),Vector3(w+.4,.31,.39),OAK)
	_box(Vector3(0,1.9,-2.84),Vector3(2.8,3.8,.34),TAR)
	for j in 7: _box(Vector3((j-3)*.37,1.86,-3.04),Vector3(.33,3.65,.15),OAK)
	for y in [.68,2.88]: _box(Vector3(0,y,-3.14),Vector3(2.7,.21,.11),BRASS)
	_box(Vector3(0,h+1.26,-2.59),Vector3(1.6,2.34,.09),_cloth,2)
	_box(Vector3(.26*w,h+2,1.6),Vector3(1.2,6,1.2),STONE,4)
	_box(Vector3(.26*w,h+5,1.6),Vector3(1.5,.45,1.5),TAR)

func _beacon() -> void:
	_round(UP*5,4,10,STONE,4)
	_round(UP*15,3.35,10,BONE,4)
	_round(UP*23,2.8,6,BLOOD,4)
	_block(UP*12,Vector3(6.5,24,6.5))
	for y in [1,9,18,26]:
		_round(UP*y,4.25,.62,TAR)
		_round(UP*(y+.36),4.26,.14,SNOW)
	for j in 16:
		var v := Vector3.BACK.rotated(UP,j*TAU/16)
		_round(v*4+UP*26.9,.075,1.5,BRASS)
		_bar(v*4+UP*27.5,v.rotated(UP,TAU/16)*4+UP*27.5,.1,TAR)
		_round(v*2.5+UP*28,.12,4,TAR)
		if j%2 == 0:
			for y in [6,14,22]: _round(v*(4.0-(y-6)*.075)+UP*y,.32,1.8,LAMP,1)
	_round(UP*28.1,2.45,3.6,LAMP,5)
	_spire(UP*30,3.6,5,Color("286367"))
	_round(UP*35,.13,4,BRASS)
	_box(Vector3(1.42,35.7,0),Vector3(2.8,1.45,.08),BLOOD,2)
	var light := SpotLight3D.new()
	_body.add_child(light)
	light.position = _frame*(UP*28)
	light.light_color = LAMP
	light.spot_range = 64
	light.spot_angle = 13
	light.light_energy = 17
	light.rotation.x = -.67
	light.create_tween().set_loops().tween_property(light,"rotation:y",TAU,3.927).from(0.0)

func _crane(h:float) -> void:
	_round(UP*.75,2.4,1.5,STONE,4)
	_block(UP*2,Vector3(4,4,4))
	for s in [-1,1]:
		_bar(Vector3(s*2,0,0),UP*h,.7,OAK)
		_bar(Vector3(0,h,0),Vector3(s*7,h-4,0),.13,ROPE)
		_bar(Vector3(0,h-7,0),Vector3(s*5,h-4,0),.43,OAK)
	_box(UP*(h-4),Vector3(15,.72,.83),OAK)
	_box(Vector3(-6,h-5,0),Vector3(2,1.8,1.55),TAR)
	for x in [5.95,6.6]: _bar(Vector3(x,h-4,0),Vector3(x,3.4,0),.11,ROPE)
	_box(Vector3(6.27,2.62,0),Vector3(2,1.78,2),OAK)
	for y in [2,3.24]: _box(Vector3(6.27,y,0),Vector3(2.13,.16,2.13),TAR)
	for j in 14:
		var v := UP.rotated(Vector3.BACK,j*TAU/14)
		var c := Vector3(0,3,1.12)
		_bar(c+v*2.2,c+v.rotated(Vector3.BACK,TAU/14)*2.2,.31,BRASS)
		if j%2 == 0: _bar(c,c+v*2.2,.16,OAK)

func _keel(planked:bool,stage:=0) -> void:
	_block(UP*1.9,Vector3(15,3.8,4.6))
	_box(UP*.65,Vector3(16,.58,.65),TAR)
	for j in range(-7,8):
		var width := 2.92-.045*j*j
		var rise := .04*j*j
		_box(Vector3(j,.48,0),Vector3(.4,.95,6.7),OAK)
		for s in [-1,1]:
			var knee := Vector3(j,2+rise,width*s*.83)
			var rim := Vector3(j,4.5+rise,width*s)
			_bar(Vector3(j,.88+rise,0),knee,.28,ROPE)
			_bar(knee,rim,.27,ROPE)
			_bar(Vector3(j,0,3.23*s),knee,.22,OAK)
			if j == 7: continue
			var end := Vector3(j+1,4.5+.04*(j+1)*(j+1),(2.92-.045*(j+1)*(j+1))*s)
			_bar(rim,end,.28,SNOW)
			if planked or j<stage*4-5:
				for k in 6:
					var shift := Vector3(0,-.42*k,-.08*s*k)
					_bar(rim+shift,end+shift,.41,TAR if k%3 == 0 else OAK)
	if planked or stage == 2:
		_round(UP*8,.22,16,OAK)
		_box(UP*12,Vector3(9,.22,.23),OAK)
		for s in [-1,1]: _bar(UP*15,Vector3(7*s,6.4,0),.09,ROPE)
		_box(Vector3(1.63,15,0),Vector3(3.2,1.35,.08),_cloth,2)

func _market(q:int) -> void:
	for x in [-5,0,5]:
		for s in [-1,1]:
			_round(Vector3(x+s*2.25,2,1),.15,4,OAK)
			_bar(Vector3(x,5.6,1),Vector3(x+2.5*s,4,1),.18,_cloth if s<0 else BONE,5.4)
		_box(Vector3(x,.65,-1.54),Vector3(4.6,1.3,1.6),OAK)
		_box(Vector3(x,1.33,-1.54),Vector3(4.7,.13,1.65),ICE)
		for j in 6:
			var p := Vector3(x-1.8+j*.7,1.56,-1.6)
			_box(p,Vector3(.33,.3,1.15),STONE if j%2 else BLOOD)
			_box(p+Vector3(0,0,.59),Vector3(.52,.14,.21),TAR)
		_round(Vector3(x,3.43,-1.6),.29,.72,LAMP,1)
	_block(Vector3(0,1,.3),Vector3(14.8,2,5.6))
	# Reconstructed whale spine, curving ribs and split flukes above the stalls.
	for j in range(-7,8):
		var p := Vector3(j,9+.032*j*j,0)
		_round(p,.56,.8,BONE)
		if j%5 == 0: _bar(p,Vector3(j,3,0),.2,TAR)
		for s in [-1,1]:
			var elbow := p+Vector3(0,-1.5,s*(3.1-.05*j*j))
			_bar(p,elbow,.26,BONE)
			_bar(elbow,elbow+Vector3(.25,-1.9,-s*.65),.17,BONE)
			if j == 7: _bar(p,p+Vector3(1.3,s*1.8,0),.52,BONE)
			if j == -7: _bar(p+Vector3(1,-1,s),p+Vector3(-1.6,-.77,0),.6,BONE)
	if q%2:
		_bar(Vector3(0,7.8,-3.15),Vector3(0,9,0),.13,BRASS)
		_box(Vector3(0,7.8,-3.15),Vector3(2.2,.12,.12),BRASS)
		_box(Vector3(0,6.3,-3.15),Vector3(2,3,.08),_cloth,2)

func _salt() -> void:
	for j in 5:
		var p := Vector3((j-2)*3,0,1)
		_spire(p,2.25,_rng.randf_range(3.7,6.2),SNOW)
		for k in 3:
			var c := p+Vector3(k-1,.6,-3)
			_round(c,.53,1.2,BONE)
			_round(c+UP*.53,.38,.15,ROPE)
	_box(Vector3(0,.6,3),Vector3(16,1.2,.3),OAK)
	_block(Vector3(0,1,0),Vector3(15,2,5.8))

func _clock() -> void:
	_box(UP*17,Vector3(5,9,5),STONE,4)
	_spire(UP*21.5,3.9,8,TAR)
	var c := Vector3(0,18.75,-2.73)
	_put(1,c,Vector3(4,.35,4),BONE,1,Basis(Vector3.RIGHT,PI/2))
	for j in 12:
		var v := UP.rotated(Vector3.BACK,j*TAU/12)
		_bar(c+v*1.48+Vector3.FORWARD*.23,c+v*1.86+Vector3.FORWARD*.23,.13,TAR)
	for v in [Vector3(-.8,.6,0),Vector3(.54,1.32,0)]: _bar(c+Vector3.FORWARD*.26,c+v+Vector3.FORWARD*.26,.15,TAR)

func _scales() -> void:
	var c := Vector3(0,5.4,-3.63)
	_bar(c,c+Vector3.BACK*1.2,.19,BRASS)
	_box(c,Vector3(4,.16,.15),BRASS)
	for s in [-1,1]:
		var p := c+Vector3(1.8*s,0,0)
		for x in [-.57,.57]: _bar(p,p+Vector3(x,-1,0),.055,BRASS)
		_round(p-UP,.62,.15,BRASS)

func _gibbet(q:int) -> void:
	_box(UP*.81,Vector3(14,1.62,5),OAK)
	_block(UP*.81,Vector3(14,1.62,5))
	for s in [-1,1]:
		_box(Vector3(6*s,5,0),Vector3(.74,10,.74),OAK)
		_bar(Vector3(6*s,6,0),Vector3(3*s,9,0),.52,OAK)
		for y in [2,5,8]: _box(Vector3(6*s,y,0),Vector3(.84,.32,.84),TAR)
		_spire(Vector3(6*s,10,0),.6,1.52,TAR)
	_box(UP*9,Vector3(15,.73,.8),OAK)
	_box(UP*9.44,Vector3(15,.17,.8),SNOW)
	for j in 3:
		var p := Vector3(3.3*(j-1),4.7+.39*((j+q)%3),0)
		_bar(p,p+UP*(9.4-p.y),.12,ROPE)
		_round(p,.21,.5,ROPE)
		for k in 12:
			var a := k*TAU/12
			_bar(p+Vector3(.48*sin(a),.77*(cos(a)-1),0),p+Vector3(.48*sin(a+PI/6),.77*(cos(a+PI/6)-1),0),.105,ROPE)
		_box(Vector3(p.x,1.65,0),Vector3(2,.1,2),TAR)
		_box(Vector3(p.x,.85,-2.56),Vector3(1.56,1.68,.08),BLOOD,2)

func _lock(q:int) -> void:
	var h := 13.0+q%2*4
	for s in [-1,1]:
		var p := Vector3(5.9*s,0,0)
		_round(p+UP*h*.5,2.85,h,STONE,4)
		_block(p+UP*h*.5,Vector3(5,h,5))
		for y in [1,h-4,h]: _round(p+UP*y,3.08,.64,TAR)
		for j in 10:
			var v := Vector3.BACK.rotated(UP,j*TAU/10)
			_round(p+v*2.55+UP*(h+.63),.49,1.45,STONE,4)
			_round(p+v*2.8+UP*(h-2),.2,1.44,LAMP,1)
		_spire(p+UP*h,2.43,5,_cloth)
		_round(p+UP*(h+5),.1,3,BRASS)
		_box(p+Vector3(1,h+5.8,0),Vector3(2,1.25,.075),_cloth,2)
		_bar(Vector3(3.6*s,5,0),Vector3(0,10,0),1.12,STONE,3.6)
	_box(UP*10.5,Vector3(10,2.36,4),STONE,4)
	for j in range(-4,5):
		_box(Vector3(j*.75,7,0),Vector3(.22,7,.24),TAR)
		_put(2,Vector3(j*.75,3,0),Vector3(.47,1.22,.47),BRASS,0,Basis(Vector3.RIGHT,PI))
	for y in [4,6,8]: _box(UP*y,Vector3(7,.26,.31),TAR)
	_box(Vector3(0,9.46,-2.11),Vector3(2.32,4.48,.09),_cloth,2)
