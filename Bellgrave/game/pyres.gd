extends Node3D

# Each bay faces down local +Z. The first 31 metres belong to the player.
const INK := Color("181720")
const SLATE := Color("33313e")
const GOLD := Color("bb8446")
const BONE := Color("dfc89f")
const RED := Color("862432")
const OAK := Color("57332a")
const FLAME := Color("ff953d")
const WALL := [Color("635963"),Color("475e62"),Color("828077"),Color("574644"),Color("745048"),Color("796962")]
const GLASS := [Color("ff913d"),Color("54dfd6"),Color("b5ed83"),Color("ff3422"),Color("ffb647"),Color("ffd59b")]
const NAMES := ["Black Cortege","Drowned Reliquary","House of Physic","Red Tribunal","Bone Exchange","See of Ash"]
var _frame: Transform3D
var _parts := {}
var _meshes := []
var _mat: ShaderMaterial
var _district: Node3D
var _kind: int
var _rng := RandomNumberGenerator.new()

func make(points:Array) -> void:
	assert(points.size()==6)
	_rng.seed=8743
	_material()
	_meshes=[BoxMesh.new()]
	for tip in [1.0,0.0,0.46]:
		var m:=CylinderMesh.new()
		m.radial_segments=10
		m.height=1.0
		m.rings=0
		m.top_radius=tip*.5
		_meshes.append(m)
	var orb:=SphereMesh.new()
	orb.radial_segments=10
	orb.rings=5
	_meshes.append(orb)
	for i in 6:
		_kind=i
		_district=Node3D.new()
		_district.name=NAMES[i]
		add_child(_district)
		_district.position=points[i]
		_floor()
		for q in 4:
			for j in range(-2,3):
				var rot:=Basis(Vector3.UP,deg_to_rad(45+90*q+j*13))
				_frame=Transform3D(rot,rot*Vector3(0,0,-34.6))
				_bay(j,q)
		_flush()

func _material() -> void:
	var n:=FastNoiseLite.new()
	n.frequency=.047
	n.fractal_octaves=5
	var img:=n.get_seamless_image(256,256)
	img.generate_mipmaps()
	_mat=ShaderMaterial.new()
	_mat.shader=Shader.new()
	_mat.shader.code="""
shader_type spatial;
uniform sampler2D grit : repeat_enable, filter_linear_mipmap;
varying vec3 p;
varying vec3 norm;
varying flat float mode;
varying flat vec3 dye;
void vertex(){
 mode=INSTANCE_CUSTOM.x;
 dye=COLOR.rgb;
 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 norm=MODEL_NORMAL_MATRIX*NORMAL;
 if(mode>4.5){ p=VERTEX; }
 if(mode==2.){ VERTEX.x+=.14*sin(TIME*2.+p.y*1.8+p.x)*(1.-UV.y); }
 if(mode==3.){ VERTEX.y+=.145*sin(TIME*2.2+INSTANCE_CUSTOM.y)/length(MODEL_MATRIX[1].xyz); }
 if(mode==4.){ VERTEX.x+=.035*sin(TIME*9.+p.x)*max(VERTEX.y,0.); }
}
void fragment(){
 vec2 u=abs(norm.y)>.68?p.xz:vec2(abs(norm.x)>abs(norm.z)?p.z:p.x,p.y);
 float g=texture(grit,u*.14).r;
 float grain=texture(grit,u*1.35).r;
 float patina=.43+.68*g+.39*grain;
 vec3 a=dye*patina;
 ROUGHNESS=.89-.26*g;
 if(mode==0. || mode>4.5){
  vec2 cell=u*vec2(.9,1.95)+.038*(grain-.5);
  cell.x+=.5*mod(floor(cell.y),2.);
  vec2 edge=abs(fract(cell)-.5);
  float cut=max(edge.x,edge.y);
  float aa=max(.006,fwidth(cut)*.6);
  a*=.7+.56*texture(grit,floor(cell)*.137).r;
  a*=1.-.63*smoothstep(.476-aa,.476+aa,cut);
  a+=.032*(1.-smoothstep(.0,.027+aa,abs(cut-.445)));
  if(mode>4.5){
   float r=length(u);float t=atan(u.y,u.x);
   float ring=min(abs(r-8.),min(abs(r-8.5),abs(r-28.)));
   float star=abs(r-3.7-3.1*pow(abs(cos(8.*t)),6.));
   float seal=1.-smoothstep(.035,.055+fwidth(ring),min(ring,star));
   a=mix(a,vec3(.42,.235,.09)*patina,seal);
   a*=1.-.52*smoothstep(25.,32.,r);
   if(mode==6.){
    float wave=texture(grit,u*vec2(.09,.41)+vec2(.03,-.06)*TIME).r;
    float wet=smoothstep(.37,.55,g+.18*wave);
    a=mix(a,vec3(.018,.09,.108)*(.45+wave),wet);
    EMISSION=vec3(.07,.32,.32)*wet*smoothstep(.62,.81,wave);
    ROUGHNESS=mix(.7,.14,wet);
   }
  }else{a*=.46+.54*smoothstep(.0,4.,p.y);}
 }
 if(mode==1.){METALLIC=.55;ROUGHNESS=.39;}
 if(mode==4.){ EMISSION=dye*(1.35+.32*sin(TIME*6.+p.x*2.))*patina; }
 ALBEDO=a;
}
"""
	_mat.set_shader_parameter("grit",ImageTexture.create_from_image(img))

func _floor() -> void:
	var body:=StaticBody3D.new()
	_district.add_child(body)
	body.position.y=-.2
	var col:=CollisionShape3D.new()
	var disc:=CylinderShape3D.new()
	disc.radius=32
	disc.height=.4
	col.shape=disc
	body.add_child(col)
	var paving:=CylinderMesh.new()
	paving.radial_segments=128
	paving.rings=0
	paving.height=.4
	paving.top_radius=32
	paving.bottom_radius=32
	var floor_mesh:=MultiMesh.new()
	floor_mesh.transform_format=MultiMesh.TRANSFORM_3D
	floor_mesh.use_colors=true
	floor_mesh.use_custom_data=true
	floor_mesh.mesh=paving
	floor_mesh.instance_count=1
	floor_mesh.set_instance_transform(0,Transform3D.IDENTITY)
	floor_mesh.set_instance_color(0,WALL[_kind].darkened(.13).srgb_to_linear())
	floor_mesh.set_instance_custom_data(0,Color(6 if _kind==1 else 5,0,0))
	var view:=MultiMeshInstance3D.new()
	view.multimesh=floor_mesh
	view.material_override=_mat
	body.add_child(view)

func _put(p:Vector3,size:Vector3,c:Color,shape:=0,mode:=0,rot:=Basis.IDENTITY) -> void:
	if not _parts.has(shape): _parts[shape]=[]
	_parts[shape].append([_frame*Transform3D(rot.scaled_local(size),p),c.srgb_to_linear(),Color(mode,_frame.origin.x,0)])

func _flush() -> void:
	for shape in _parts:
		var items:Array=_parts[shape]
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_colors=true
		mm.use_custom_data=true
		mm.mesh=_meshes[shape]
		mm.instance_count=items.size()
		for k in items.size():
			mm.set_instance_transform(k,items[k][0])
			mm.set_instance_color(k,items[k][1])
			mm.set_instance_custom_data(k,items[k][2])
		var view:=MultiMeshInstance3D.new()
		view.multimesh=mm
		view.material_override=_mat
		view.visibility_range_end=158
		view.extra_cull_margin=.35
		_district.add_child(view)
	_parts.clear()

func _rod(a:Vector3,b:Vector3,w:float,c:Color,mode:=1) -> void:
	_put((a+b)*.5,Vector3(w,a.distance_to(b)+w*.3,w),c,0,mode,Basis(Quaternion(Vector3.UP,a.direction_to(b))))

func _ring(p:Vector3,r:float,w:float,c:Color,count:=20) -> void:
	var prev:=p+Vector3.RIGHT*r
	for j in range(1,count+1):
		var next:=p+Vector3(cos(TAU*j/count),sin(TAU*j/count),0)*r
		_rod(prev,next,w,c)
		prev=next

func _cross(p:Vector3,h:float,c:Color) -> void:
	_put(p,Vector3(.09,1,.09)*h,c,0,1)
	_put(p+Vector3.UP*h*.19,Vector3(.56,.08,.1)*h,c,0,1)

func _bay(j:int,q:int) -> void:
	var wall:Color=WALL[_kind].darkened(_rng.randf_range(0,.19))
	var trim:=wall.lightened(.21)
	var light:Color=GLASS[_kind]
	var h:=float([13,9,14,18,10,24][_kind])+_rng.randf_range(-1.6,1.8)
	if j==0: h+=7 if q%2==0 else 4
	if absi(j)==2: h+=3
	_put(Vector3(0,h*.5,-3.35),Vector3(7.65,h,6.7),wall)
	for y in [.36,6.3,h-.45,h]:
		_put(Vector3(0,y,-3.1),Vector3(7.8,.36,7.25),trim)
		_put(Vector3(0,y-.26,.23),Vector3(7.7,.18,.78),INK)
	# Recessed lancets, clustered piers, sloping buttresses and finials.
	for side in [-1,1]:
		var x:float=side*3.19
		_put(Vector3(x,h*.5,.48),Vector3(.84,h,1.42),wall)
		_put(Vector3(x,h*.5,1.21),Vector3(.34,h,.42),trim,1)
		_put(Vector3(x,2,1.75),Vector3(1.02,4,2.1),wall)
		_rod(Vector3(x,4,2.52),Vector3(x,8,.63),.75,trim,0)
		for y in [1.,4.,8.,h]:
			_put(Vector3(x,y,1.1),Vector3(1.02,.28,1.37),trim)
		_put(Vector3(x,h+2.6,.64),Vector3(1.35,5.3,1.35),SLATE,2)
		_put(Vector3(x,h+5.25,.64),Vector3(.26,.52,.26),GOLD,4,1)
		_put(Vector3(x,4.17,2.89),Vector3(.87,.47,.87),INK,3,1)
		for k in range(-1,2):
			_put(Vector3(x+k*.19,4.57,2.89),Vector3(.31,.88-absf(k)*.34,.3),FLAME,2,4)
	for x in [-1.72,0.,1.72]:
		var top:=h-2.8-absf(x)*.57
		_put(Vector3(x,(top+6.5)*.5,.06),Vector3(1.49,top-6.5,.23),INK)
		for side in [-1,1]:
			_put(Vector3(x+side*.25,(top+6.8)*.5,.19),Vector3(.33,top-6.8,.09),light.darkened(.24 if x==0 else .51),0,4)
			_rod(Vector3(x+side*.75,top,.3),Vector3(x,top+1.75,.3),.18,trim,0)
			_rod(Vector3(x+side*.25,top,.24),Vector3(x,top+1.,.24),.2,light,4)
		for y in range(8,int(top),2): _put(Vector3(x,y,.3),Vector3(1.45,.13,.17),INK)
	_put(Vector3(0,2.6,.15),Vector3(5.35,5.2,.47),INK)
	for side in [-1,1]:
		var prev:=Vector3(2.62*side,0,.55)
		for k in 7:
			var t:=k/6.
			var pt:=Vector3(side*2.62*(1.-t*t),3.3+2.78*t,.55)
			_rod(prev,pt,.36,trim,0)
			prev=pt
	var peak:=float([8,4,6,10,5,16][_kind])*(1.37 if j==0 else .88)
	if _kind==2 or _kind==5:
		_put(Vector3(0,h+1,-3.3),Vector3(6.6,5,6.6),Color("40655e") if _kind==2 else GOLD,4,1)
	_put(Vector3(0,h+peak*.5,-3.32),Vector3(7,peak,7),SLATE,2)
	_cross(Vector3(0,h+peak+.76,-3.32),2.25,GOLD)
	if absi(j)==1 and _kind!=0:
		_belfry(h,wall,trim)
		return
	if absi(j)==2 and _kind in [0,3,5]:
		_gate(h,trim)
		return
	match _kind:
		0: _procession()
		1: _ossuary()
		2: _physic()
		3: _tribunal()
		4: _market()
		5: _pope(j)

func _belfry(h:float,wall:Color,trim:Color) -> void:
	# Open loggia with a suspended bronze bell and a toothed parapet.
	_put(Vector3(0,6.6,1.66),Vector3(5.86,.46,2.71),wall)
	for k in range(-4,5):
		_put(Vector3(k*.62,7.15,2.82),Vector3(.34,.89,.42),trim)
	_put(Vector3(0,7.61,2.82),Vector3(5.53,.18,.49),trim)
	for side in [-1,1]:
		_rod(Vector3(side*2.65,4.42,1.76),Vector3(side*1.37,6.49,1.76),.32,OAK,0)
		_put(Vector3(side*2.38,3,1.74),Vector3(.35,6,.35),OAK)
		_put(Vector3(side*2.38,h*.5+3.3,1.6),Vector3(.61,h-6.8,.09),RED,0,2)
	_put(Vector3(0,5.39,1.82),Vector3(.24,2.55,.24),INK,1)
	_put(Vector3(0,3.72,1.82),Vector3(2.17,2.42,2.17),GOLD.darkened(.33),3,3)
	for y in [2.53,2.76,4.66]:
		var w:float=3.61-y*.48
		_put(Vector3(0,y,1.82),Vector3(w,.15,w),GOLD,1,3)
	_put(Vector3(0,2.24,1.82),Vector3(.51,.63,.51),GOLD,4,3)

func _gate(h:float,trim:Color) -> void:
	for k in range(-5,6):
		_put(Vector3(.42*k,2.42,1.04),Vector3(.11,4.76,.13),OAK,0,1)
		_put(Vector3(.42*k,4.74,1.04),Vector3(.29,.74,.29),GOLD,2,1)
	for y in [.69,3.61]: _put(Vector3(0,y,1.1),Vector3(4.95,.22,.2),GOLD,0,1)
	_put(Vector3(0,h*.5+2.1,1.2),Vector3(2.47,h-5,.11),RED,0,2)
	_cross(Vector3(0,9.1,1.39),3.6,GOLD)
	_ring(Vector3(0,9.8,1.47),.85,.08,trim)
	_skull(Vector3(0,2.24,1.49),1.34)

func _skull(p:Vector3,r:float,mode:=1) -> void:
	_put(p,Vector3(.96,1,.81)*r,BONE,4,mode)
	_put(p+Vector3(0,-.39,.15)*r,Vector3(.56,.39,.41)*r,BONE,0,mode)
	for side in [-1,1]:
		_put(p+Vector3(.193*side,.01,.344)*r,Vector3(.273,.309,.17)*r,INK,4,mode)
	_put(p+Vector3(0,-.2,.37)*r,Vector3(.14,.19,.09)*r,INK,2,mode)
	for x in [-.13,0.,.13]: _put(p+Vector3(x,-.496,.361)*r,Vector3(.024,.16,.03)*r,INK,0,mode)

func _robe(p:Vector3,c:Color,m:int) -> void:
	_put(p+Vector3.UP*.85,Vector3(1.02,1.69,.87),c,3,m)
	_put(p+Vector3.UP*1.43,Vector3(.85,.61,.66),c,4,m)
	_put(p+Vector3.UP*1.91,Vector3(.71,.94,.71),c,2,m)
	_put(p+Vector3(0,1.73,.21),Vector3(.34,.52,.32),INK,4,m)
	_cross(p+Vector3(0,1.26,.36),.37,GOLD)

func _procession() -> void:
	for x in [-1.96,-.69,.69,1.96]:
		_robe(Vector3(x,.19,2.5),Color("372638"),3)
		_put(Vector3(x+.41,1.45,2.85),Vector3(.052,2.55,.052),GOLD,1,3)
		_put(Vector3(x+.41,2.84,2.85),Vector3(.18,.43,.18),FLAME,2,4)
	_put(Vector3(0,2.66,1.46),Vector3(3.9,.8,1.37),OAK,0,3)
	for x in [-1.4,0.,1.4]: _put(Vector3(x,2.66,1.46),Vector3(.12,.89,1.46),GOLD,0,3)
	for side in [-1,1]: _put(Vector3(side*1.85,6.4,1.03),Vector3(.92,6.2,.075),RED,0,2)
	_skull(Vector3(0,4.15,1.34),1.35)

func _ossuary() -> void:
	for y in 4:
		_put(Vector3(0,.36+y*.85,1.04),Vector3(4.77,.17,1.22),SLATE)
		for k in 6: _skull(Vector3((k-2.5)*.75,.84+y*.85,1.38),.67)
	_put(Vector3(0,.35,2.03),Vector3(4.74,.69,2.52),WALL[1])
	_put(Vector3(0,.71,2.03),Vector3(4.43,.05,2.27),GLASS[1].darkened(.61),0,4)
	_skull(Vector3(0,4.68,1.84),1.95)
	for k in range(-2,3): _put(Vector3(k*.11,2.28,2.52),Vector3(.1,3.64,.08),GLASS[1].darkened(.44),1,3)

func _physic() -> void:
	for side in [-1,1]:
		var x:float=side*1.65
		_robe(Vector3(x,0,1.33),BONE,1)
		_put(Vector3(x,1.68,1.98),Vector3(.31,.77,.32),GOLD,2,1,Basis(Vector3.RIGHT,1.89))
		_put(Vector3(x,1.99,1.35),Vector3(1,.1,.96),INK,1)
		_put(Vector3(x,2.19,1.35),Vector3(.61,.47,.62),SLATE,1)
	_put(Vector3(0,.57,2.65),Vector3(4.3,1.14,.94),OAK)
	for k in 9:
		var x:=(k-4)*.46
		var y:=_rng.randf_range(.23,.56)
		_put(Vector3(x,1.16+y*.5,2.67),Vector3(.31,y,.31),GLASS[2].darkened(.31) if k%2 else RED,4,4)
		_put(Vector3(x,1.16+y,2.67),Vector3(.14,.26,.14),GOLD,1,1)
	_rod(Vector3(0,2,1),Vector3(0,6,1),.14,GOLD)
	for k in 24:
		_rod(Vector3(sin(k*.46)*.77,2.31+k*.13,1.22),Vector3(sin((k+1)*.46)*.77,2.44+k*.13,1.22),.16,BONE)

func _tribunal() -> void:
	for side in [-1,1]:
		_put(Vector3(side*1.85,7.,.94),Vector3(1.38,11.,.12),RED,0,2)
		_cross(Vector3(side*1.85,9,1.17),2.12,GOLD)
	_put(Vector3(0,5.48,2),Vector3(5.7,.42,.53),OAK)
	_put(Vector3(0,4.36,2),Vector3(.09,2,.09),GOLD,1,3)
	for y in [1.33,3.56]: _put(Vector3(0,y,2),Vector3(1.71,.17,1.71),SLATE,1,3)
	for k in 12: _put(Vector3(cos(k*PI/6)*.78,2.47,2+sin(k*PI/6)*.78),Vector3(.073,2.21,.073),GOLD,1,3)
	_robe(Vector3(0,1.39,2),RED,3)
	for x in [-1.95,1.95]:
		_put(Vector3(x,.51,2.63),Vector3(1.1,1,1.1),INK,3)
		for k in range(-2,3): _put(Vector3(x+k*.15,1.33,2.63),Vector3(.34,1.56-absf(k)*.32,.45),FLAME,2,4)

func _market() -> void:
	for x in [-2.3,2.3]: _put(Vector3(x,1.6,2.89),Vector3(.15,3.2,.15),OAK)
	for k in 11:
		var dye:=RED if k%2 else Color("bd9568")
		_put(Vector3((k-5)*.46,3.57,1.75),Vector3(.46,.1,3.15),dye,0,1,Basis(Vector3.RIGHT,.38))
		_put(Vector3((k-5)*.46,2.88,3.18),Vector3(.46,.51,.09),dye,0,2)
	_put(Vector3(0,.52,2.05),Vector3(4.8,1.03,1.49),OAK)
	for y in [.25,.97]: _put(Vector3(0,y,2.83),Vector3(4.8,.1,.1),GOLD,0,1)
	for k in 7:
		_skull(Vector3((k-3)*.63,1.38,2.43),.58)
		if k%2: _skull(Vector3((k-3)*.63,1.96,2.41),.51)
	_skull(Vector3(0,5.15,1.18),1.7,3)

func _pope(j:int) -> void:
	var p:=Vector3(0,10.4,1.33)
	_ring(p,3.04,.25,GOLD,32)
	_ring(p,2.66,.12,BONE,32)
	for k in 12:
		var v:=Vector3(cos(k*PI/6),sin(k*PI/6),0)
		_ring(p+v*1.97,.53,.088,GOLD,10)
		_rod(p+v*.59,p+v*1.47,.11,SLATE)
	_ring(p,.69,.17,GOLD)
	_put(p,Vector3(1.19,1.19,.38),RED,4,4)
	_ring(Vector3(0,4.1,1.23),1.57,.13,GOLD)
	_put(Vector3(0,1.58,1.68),Vector3(3.33,3.17,2.07),RED if j==0 else BONE,3)
	_skull(Vector3(0,3.6,1.92),1.26)
	_put(Vector3(0,4.84,1.78),Vector3(1.45,1.83,1.33),GOLD,3,1)
	for y in [4.16,4.68,5.18]: _put(Vector3(0,y,1.78),Vector3(4.69-y*.74,.12,4.69-y*.74),BONE,1,1)
	_cross(Vector3(0,6,1.79),.91,GOLD)
	for side in [-1,1]:
		_rod(Vector3(side*.68,2.68,1.78),Vector3(side*1.93,3.84,2.3),.46,BONE)
		_put(Vector3(side*1.94,4,2.3),Vector3(.4,.69,.38),GOLD,4,3)
