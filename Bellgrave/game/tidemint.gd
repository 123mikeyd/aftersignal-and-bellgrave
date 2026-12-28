extends Node3D

# One collision slab and up to three instanced silhouette batches per quay.
const DISTRICTS := ["Breakwater Guns", "Moon Engine", "The Last Broadside", "Widow Light", "Chain Foundry", "Admiralty"]
const STONE := Color("657175")
const SALT := Color("a7a497")
const IRON := Color("292e38")
const BRASS := Color("d19647")
const GREEN := Color("317572")
const OAK := Color("744231")
const RED := Color("a32e37")
const FIRE := Color("ffbd57")
const U := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
var _rng := RandomNumberGenerator.new()
var _frame := Basis.IDENTITY
var _parts := [[], [], []]
var _shapes := []

# Projected salt bloom and runoff on walls. The paving gets staggered joints,
# pools with a separate specular response, and a worn brass wind rose.
const FINISH := """
shader_type spatial;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool quay = false;
varying vec3 p;
varying vec3 n;
void vertex(){
 p = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
 n = MODEL_NORMAL_MATRIX * NORMAL;
 if(quay) p = VERTEX;
}
float band(float d,float w){
 float a=max(fwidth(d),.001);
 return 1.-smoothstep(w-a,w+a,abs(d));
}
void fragment(){
 vec2 q = abs(n.y)>.68 ? p.xz : vec2(abs(n.x)>abs(n.z)?p.z:p.x,p.y*.56);
 float wash=texture(grain,q*.039).r;
 float chip=texture(grain,q*.32).r;
 float grit=texture(grain,q*1.45).r;
 float wet=smoothstep(.49,.58,wash*.77+chip*.23);
 vec3 rock=COLOR.rgb;
 float relief=chip*.24+grit*.13;
 if(quay){
  vec2 t=q+vec2(chip-.5,grit-.5)*.065;
  t.x+=mod(floor(t.y/1.1),2.)*1.1;
  vec2 size=vec2(2.2,1.1);
  vec2 cell=floor(t/size);
  float tile=fract(dot(fract(cell*.317),vec2(7.23,17.81)));
  vec2 edge=(.5-abs(fract(t/size)-.5))*size;
  float joint=band(min(edge.x,edge.y),.023+(chip-.5)*.08);
  rock=mix(vec3(.066,.092,.11),vec3(.21,.225,.21),tile)*(1.-.72*joint);
  relief+=.13*tile-.26*joint;
  float r=length(p.xz);
  float a=atan(p.z,p.x+.00001);
  float sector=abs(fract(a*1.27324+.5)-.5);
  float ray=1.-smoothstep(.0,.03,sector*r*.785+.19*r-1.48);
  float trim=max(band(r-8.1,.085),band(r-8.55,.04));
  trim=max(trim,band(r-7.65,.22)*step(.74,cos(a*64.)));
  trim=max(trim,max(band(max(abs(p.x),abs(p.z))-31.6,.11),ray*mix(.34,1.,step(0.,sin(8.*a)))));
  rock=mix(rock,vec3(.58,.305,.09),trim*smoothstep(.26,.54,chip)*(.98-joint*.72));
  rock*=1.-.42*smoothstep(28.,33.,max(abs(p.x),abs(p.z)));
  vec3 grad=cross(dFdx(VERTEX),NORMAL)*dFdy(relief)+cross(NORMAL,dFdy(VERTEX))*dFdx(relief);
  NORMAL=normalize(NORMAL+grad*12.*(1.-wet)*clamp(16./length(VERTEX),.0,1.));
 }else{
  float tide=1.-smoothstep(.6,4.8,p.y+wash*2.);
  rock=mix(rock,rock*vec3(.23,.55,.48),tide);
  if(rock.r>.94 && rock.g>.39) EMISSION=vec3(2.7,1.04,.22);
 }
 ALBEDO=rock*(.29+wash*.53+chip*.65+grit*.31)*(1.-wet*.32);
 ROUGHNESS=mix(.77,.16,wet);
 SPECULAR=.47;
 if(quay) EMISSION=vec3(.028,.049,.065)*wet*pow(1.-max(dot(NORMAL,VIEW),0.),2.);
}
"""

func make(points:Array) -> void:
	var noise := FastNoiseLite.new()
	noise.frequency = .048
	noise.fractal_octaves = 5
	var image := noise.get_seamless_image(512,512)
	image.generate_mipmaps()
	var finish := ShaderMaterial.new()
	finish.shader = Shader.new()
	finish.shader.code = FINISH
	finish.set_shader_parameter("grain",ImageTexture.create_from_image(image))
	var slab := BoxMesh.new()
	slab.size = Vector3(66,3,66)
	slab.material = finish.duplicate()
	slab.material.set_shader_parameter("quay",true)
	_shapes = [BoxMesh.new()]
	for top in [0.5,0.0]:
		var cylinder := CylinderMesh.new()
		cylinder.radial_segments = 12
		cylinder.rings = 0
		cylinder.height = 1
		cylinder.top_radius = top
		_shapes.append(cylinder)
	for mesh in _shapes:
		mesh.material = finish
	for i in mini(6,points.size()):
		var island := StaticBody3D.new()
		island.name = DISTRICTS[i]
		island.position = points[i]
		add_child(island)
		var deck := MeshInstance3D.new()
		deck.mesh = slab
		deck.position.y = -1.5
		island.add_child(deck)
		var collision := CollisionShape3D.new()
		collision.shape = BoxShape3D.new()
		collision.shape.size = slab.size
		collision.position = deck.position
		island.add_child(collision)
		_rng.seed = 5831+i
		for side in 4:
			_frame = Basis(U,side*PI*.5)
			_ruins(-1,side,i)
			if side == 0 or side == 2:
				_landmark(i,side == 0)
			else:
				_ruins(1,side,i)
		_flush(island)

func _flush(parent:Node3D) -> void:
	for k in _parts.size():
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_colors = true
		batch.mesh = _shapes[k]
		batch.instance_count = _parts[k].size()
		for j in batch.instance_count:
			batch.set_instance_transform(j,_parts[k][j][0])
			batch.set_instance_color(j,_parts[k][j][1])
		var node := MultiMeshInstance3D.new()
		node.multimesh = batch
		parent.add_child(node)
		_parts[k].clear()

func _put(p:Vector3,s:Vector3,c:Color,b:=Basis.IDENTITY,k:=0) -> void:
	_parts[k].append([Transform3D(_frame*b*Basis.from_scale(s),_frame*p),c])

func _round(p:Vector3,r:float,h:float,c:Color,roof:=false) -> void:
	_put(p,Vector3(r*2,h,r*2),c,Basis.IDENTITY,2 if roof else 1)

func _beam(a:Vector3,b:Vector3,w:float,c:Color,depth:=0.0) -> void:
	var axis := (b-a).normalized()
	var across := axis.cross(Z if absf(axis.z)<.97 else U).normalized()
	_put((a+b)*.5,Vector3(w,a.distance_to(b),depth if depth>0 else w),c,Basis(across,axis,across.cross(axis)))

func _ring(p:Vector3,r:float,w:float,c:Color,depth:float) -> void:
	for j in 32:
		_beam(p+X.rotated(Z,j*TAU/32)*r,p+X.rotated(Z,(j+1)*TAU/32)*r,w,c,depth)

func _flag(p:Vector3,c:Color) -> void:
	_round(p+U*3,.105,6,BRASS)
	for j in 7:
		var h := 1.55 if j<5 else .87
		_put(p+Vector3(.36+j*.7,5-.065*j,.29*sin(j*1.1)),Vector3(.79,h,.085),c,Basis(U,-.4*cos(j*1.1)))

func _ruins(sign_x:int,side:int,i:int) -> void:
	# Gaps expose open ocean between fractured curtain walls.
	var tint:Color = [RED,GREEN,RED,SALT,OAK,RED][i]
	var height := _rng.randf_range(4,10)
	for j in 8:
		var p := Vector3(sign_x*(8.3+j*3.2),0,-36.5)
		if j == 4 or j == 5:
			continue
		var h := height*(1.0 if j<3 else _rng.randf_range(.15,.78))
		_put(p+U*(h*.5-1),Vector3(3.17,h+2,4.7),STONE.darkened(_rng.randf()*.34))
		_put(p+U*h,Vector3(3.19,.45,5.35),SALT)
		_put(p+U*(h*.45)+Z*2.5,Vector3(.84,h*1.1,1.1),STONE)
		if j!=3:
			_put(p+U*(h+.84)+Z*1.8,Vector3(1.65,1.48,1.25),STONE)
		if j==1:
			_put(p+U*(h-.87)+Z*3.09,Vector3(1.55,3.75,.12),tint)
			_put(p+U*(h-.6)+Z*3.18,Vector3(.77,.77,.09),BRASS,Basis(Z,.785))
	for j in 13:
		var p := Vector3(sign_x*_rng.randf_range(16,32),-.55,_rng.randf_range(-39,-35))
		_put(p,Vector3(1.6,_rng.randf_range(1,4),1.9),STONE.darkened(.33),Basis(Z,_rng.randf_range(-.65,.65)))
	if sign_x<0:
		_tower(Vector3(-41,0,-41),_rng.randf_range(10,21)+(7 if i==5 else 0),side%2==0,tint)

func _tower(p:Vector3,h:float,spire:bool,tint:Color) -> void:
	_round(p+U*(h*.5-1),5.8,h+2,STONE)
	for y in [1.,h*.58,h-.7,h]:
		_round(p+U*y,6.25,.55,SALT if y!=h-.7 else IRON)
	for j in 12:
		var b := Basis(U,j*TAU/12)
		_put(p+b*Vector3(0,h*.75,5.81),Vector3(.74,2.6,.18),IRON,b)
		if j%3!=1:
			_put(p+b*Vector3(0,h*.75,5.95),Vector3(.29,1.9,.12),FIRE,b)
		if j%5!=0:
			_put(p+b*Vector3(0,h+.97,5.29),Vector3(1.95,1.65,1.42),STONE,b)
	if spire:
		_round(p+U*(h+5),5.1,11,GREEN,true)
		_flag(p+U*(h+9),tint)

func _landmark(i:int,primary:bool) -> void:
	var p := Vector3(24,0,-41)
	match i:
		0: _guns(p)
		1: _wheel(p,primary)
		2: _ship(p)
		3:
			if primary: _beacon(p)
			else: _guns(p)
		4: _foundry(p)
		5: _palace(p,primary)

func _guns(p:Vector3) -> void:
	for j in 4:
		var a := p+X*(j-1.5)*8
		var h := 4.0+float(j%2)*2.4
		_round(a+U*(h*.5-1),4.45,h+2,STONE)
		_round(a+U*h,4.65,.55,SALT)
		_round(a+U*(h+.65),3,.97,IRON)
		for s in [-1,1]:
			_put(a+Vector3(1.6*s,h+2,0),Vector3(.7,2.7,4.3),OAK)
		var b := Basis(X,PI*.5-.19)
		var barrel := a+U*(h+2.85)
		_put(barrel+b.y*1.3,Vector3(2.8,9.4,2.8),IRON,b,1)
		for d in [-2.,0.,4.2,5.8]:
			_put(barrel+b.y*d,Vector3(3.15,.46,3.15),BRASS,b,1)
		_put(barrel+b.y*6.05,Vector3(2.12,.07,2.12),Color("090e16"),b,1)
		if j==0: _flag(a+Vector3(2,h,-2),RED)

func _wheel(p:Vector3,primary:bool) -> void:
	var r := 15.0 if primary else 11.0
	var a := p+U*(r-1)
	for s in [-1,1]:
		var face:Vector3 = a+Z*s*2.7
		_ring(face,r,1.05,GREEN,1.15)
		_ring(face,r-2,.47,BRASS,.55)
		_ring(face,4,.62,BRASS,.82)
		for j in 16:
			var dir := X.rotated(Z,j*TAU/16)
			_beam(face,face+dir*r,.66,OAK)
			_beam(face+dir*4,face+dir.rotated(Z,TAU/16)*(r-2),.32,IRON)
		for k in [-1,1]:
			_beam(p+Vector3(k*6,-1,s*5),a+Z*s*5,1.54,STONE)
	for j in 32:
		var b := Basis(Z,j*TAU/32)
		_put(a+b.x*r,Vector3(2.05,.45,6.7),OAK if j%2 else GREEN,b)
	_put(a,Vector3(4.6,12.4,4.6),IRON,Basis(X,PI*.5),1)
	_put(a+Z*6.27,Vector3(3.15,.45,3.15),BRASS,Basis(X,PI*.5),1)

func _ship(p:Vector3) -> void:
	for j in 16:
		var x := (j-7.5)*2.1
		var width := 6.2-.015*x*x
		var h := 6+.016*x*x
		var a := p+X*x
		_put(a+U*(h*.5-1),Vector3(2.13,h+2,width*2),OAK)
		for y in [1.,4.,h]:
			_put(a+U*y,Vector3(2.15,.37,width*2+.37),BRASS if y==h else IRON)
		_put(a+Vector3(0,2.6,width),Vector3(1.27,1.27,.34),IRON)
		_put(a+Vector3(0,2.6,width+.25),Vector3(.85,.76,.85),IRON,Basis(X,PI*.5),1)
	for j in 3:
		var a := p+X*(j-1)*10
		var h := 30.0 if j==1 else 23.0
		_round(a+U*h*.5,.39,h,OAK)
		_round(a+U*(h-2),1.38,1.1,IRON)
		_flag(a+U*(h-.5),RED)
		for s in [-1,1]:
			_beam(a+U*(h-1),a+Vector3(s*5,6,3),.091,IRON)
			_beam(a+U*(h-1),a+Vector3(s*5,6,-3),.091,IRON)
		for tier in 2:
			var yard := a+U*(h-4-tier*7)
			_beam(yard-X*5,yard+X*5,.32,OAK)
			for k in 9:
				var drop := 6.2 if j==1 else _rng.randf_range(2.5,5.9)
				var sail := yard+X*(k-4)
				_beam(sail,sail+Vector3(0,-drop*.57,1.36),1.02,RED if k==4 else SALT,.12)
				_beam(sail+Vector3(0,-drop*.57,1.36),sail+Vector3(0,-drop,.8),1.02,RED if k==4 else SALT,.12)

func _beacon(p:Vector3) -> void:
	for j in 7:
		var r := 7.3-j*.61
		_round(p+U*(2+j*6),r,6.1,SALT if j%2==0 else RED)
		_round(p+U*(5+j*6),r+.27,.57,IRON)
		for k in 6:
			var b := Basis(U,k*TAU/6)
			_put(p+b*Vector3(0,2+j*6,r),Vector3(.86,2.36,.14),IRON,b)
	_round(p+U*41,5.95,1.3,GREEN)
	_round(p+U*45,3.15,6,FIRE)
	for k in 12:
		var dir := Z.rotated(U,k*TAU/12)
		_round(p+U*45+dir*3.55,.22,7.7,IRON)
		_round(p+U*42.5+dir*5.44,.1,2,BRASS)
	_round(p+U*48,5,.7,BRASS)
	_round(p+U*52,5.2,8,GREEN,true)
	_round(p+U*56,.19,6,BRASS)

func _foundry(p:Vector3) -> void:
	for s in [-1,1]:
		var a:Vector3 = p+X*s*11.5
		_tower(a,23,false,OAK)
		_round(a+U*27,2.55,10,IRON)
		_round(a+U*32,2.86,.69,BRASS)
		_beam(a+U*14,p+U*26,1.15,OAK)
	_beam(p-X*16+U*26,p+X*16+U*26,1.9,OAK)
	var eye := p+Vector3(0,20,3)
	_ring(eye,2.25,.82,BRASS,1)
	_beam(eye+U*2,eye+U*6-Z*3,.88,IRON)
	_beam(eye-U*2,eye-U*17,1.85,IRON)
	_beam(eye-U*5-X*6,eye-U*5+X*6,1.55,GREEN)
	for s in [-1,1]:
		var end := eye+Vector3(8*s,-12,0)
		_beam(eye-U*17,end,1.86,IRON)
		_beam(end,end+Vector3(s,-3,0),1.14,BRASS)
		_beam(end,end-X*s*3,1.14,BRASS)
		for k in 9:
			var link := p+Vector3(10*s,25-k*2.15,6)
			_put(link,Vector3(1.1,2.64,.66),IRON if k%2==0 else BRASS,Basis(U,k*PI*.5))

func _palace(p:Vector3,primary:bool) -> void:
	var h := 23.0 if primary else 15.0
	_put(p+U*(h*.5-1),Vector3(26,h+2,8),STONE)
	for s in [-1,1]:
		_tower(p+X*s*11.5,h+6,true,RED)
		_beam(p+Vector3(s*9,h,4),p+Vector3(0,h+8,4),1.12,SALT)
		_put(p+Vector3(s*4.85,h*.5,4.76),Vector3(2.45,h*.91,.28),RED)
		_put(p+Vector3(s*4.85,h*.64,5),Vector3(1.4,1.4,.22),BRASS,Basis(Z,.785))
	_round(p+U*(h+2),6.7,5,STONE)
	_round(p+U*(h+13),6.9,18,GREEN,true)
	_flag(p+U*(h+21),RED)
	_put(p+Vector3(0,5,4.34),Vector3(6,11,.5),IRON)
	for j in 9:
		_put(p+Vector3(j*.64-2.56,5,4.7),Vector3(.18,10,.26),BRASS)
	for j in 13:
		var a := X.rotated(Z,j*PI/12)
		_put(p+Vector3(0,10,4.6)+a*3.28,Vector3(1.35,.76,1.42),SALT,Basis(Z,j*PI/12))
	var dial := p+Vector3(0,h-3,5.1)
	_ring(dial,3,.43,BRASS,.58)
	for j in 8:
		_beam(dial,dial+X.rotated(Z,j*PI/4)*2.65,.26,FIRE)
