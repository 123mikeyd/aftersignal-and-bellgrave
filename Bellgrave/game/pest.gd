extends Node3D
## The six wards after the betrayal. Local +Z faces the square in each frontage.
const WARDS = ["Blood Ditch", "Burnt Barns", "Tanners", "Low Quay", "Pest House", "Drowned Court"]
const WOOD = Color("684631")
const COAL = Color("292324")
const IRON = Color("393638")
const STONE = Color("82786a")
const TRIM = Color("b1a38a")
const PITCH = Color("130f13")
const RED = Color("87282a")
const BRASS = Color("c49851")
const HEAT = Color("ff9a42")
const SLATE = Color("434950")
const GREEN = Color("41615a")
const UP = Vector3.UP
const X = Vector3.RIGHT
const Z = Vector3.BACK
var rng := RandomNumberGenerator.new()
var frame := Transform3D.IDENTITY
var batches := [[],[],[],[]]
var meshes := []
var skin := ShaderMaterial.new()
var ward: StaticBody3D
var k: int

# Project in metres, not normalized mesh UVs. Custom data selects the surface:
# lime, ashlar, oak, slate, lantern, metal, liquid, then the six paving recipes.
func _materials():
	var noise := FastNoiseLite.new()
	noise.seed = 491
	noise.frequency = .026
	noise.fractal_octaves = 6
	noise.fractal_gain = .62
	var im := noise.get_seamless_image(512,512)
	im.generate_mipmaps()
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
uniform sampler2D grit : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 pavement=vec4(0.);
varying vec3 p;
varying vec3 pos;
varying flat float id;
varying flat vec3 face;
void vertex(){
 p=VERTEX*vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
 pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 face=abs(NORMAL); id=INSTANCE_CUSTOM.r;
 if(pavement.a>0.){id=pavement.a; COLOR=vec4(pavement.rgb,1.);}
}
float n(vec2 v){return texture(grit,v).r;}
void fragment(){
 vec2 v=face.y>.7?p.xz:(face.x>.7?p.zy:p.xy);
 vec3 c=COLOR.rgb;
 float broad=n(pos.xz*.041+pos.yy*vec2(.016,.062));
 float gritval=n(v*.57+pos.xz*.11);
 float f=n(v*2.4);
 float h=.35*gritval+.12*f;
 float wet=0.;
 float rough=.87;
 if(id==1. || id==3. || id>=7.){
  vec2 cell=v/(id==1.?vec2(.83,.39):id==3.?vec2(.29,.23):id==12.?vec2(1.4,.96):vec2(.51,.34));
  cell+=(gritval-.5)*.17+(f-.5)*.063;
  cell.x+=floor(cell.y)*.5;
  vec2 uv=abs(fract(cell)-.5);
  float joint=smoothstep(.39,.49,max(uv.x,uv.y));
  float tile=fract(sin(dot(mod(floor(cell),100.),vec2(41.73,39.42)))*472.73);
  c*=.66+.53*tile;
  c*=1.-joint*.62;
  h+=.22*tile-.46*joint;
  if(id==3.) c*=.62+.48*fract(cell.y);
  if(id>=7.){
   float d=length(p.xz);
   float road=min(abs(p.x),abs(p.z));
   float pool=smoothstep(.45,.59,broad+.17*(gritval-.5));
   wet=pool*.74;
   if(id==7.){wet=max(wet*.45,(1.-smoothstep(.7,2.7,abs(d-24.+3.*broad)+2.*gritval))*smoothstep(5.,8.,road));c=mix(c,vec3(.128,.009,.008),wet);}
   if(id==8.){c*=.32+broad;wet*=.3;}
   if(id==9.) c=mix(c,vec3(.22,.089,.019),pool*.54);
   if(id==10. || id==12.){
    wet=max(wet*.55,smoothstep(18.,21.,d+broad*9.+gritval*2.)*smoothstep(4.,7.,road+broad*3.));
    c=mix(c,vec3(.029,.065,.065),wet);
   }
   if(id==12.) c+=vec3(.31,.18,.048)*(1.-smoothstep(.04,.13,abs(mod(d+2.,6.)-3.)))*(1.-wet);
   c*=.72+.32*smoothstep(.1,1.,abs(road-2.1));
  }
 }else if(id==2.){
  vec2 grain=v*vec2(.88,.053);
  float g=n(grain+.019*broad);
  c*=.36+1.14*g;h+=g*.35;
 }else if(id==5.){METALLIC=.65;rough=.39;}
 else if(id==6.) wet=1.;
 c*=.24+.73*broad+.61*gritval+.29*f;
 if(id<7.) c*=.5+.53*smoothstep(.1,2.9,pos.y+gritval*.88);
 if(id==4.) EMISSION=COLOR.rgb*3.2;
 if(wet>0.){
  float ripple=n(v*vec2(.12,1.4)+vec2(.0,TIME*.024));
  if(id==10. || id==12. || id==6.){
   float crest=smoothstep(.61,.79,ripple+.18*(broad-.5));
   float sky=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),4.);
   c+=wet*vec3(.16,.21,.23)*sky*(.19+crest*1.7);
  }
  h=mix(h,.14*ripple,wet);c*=1.-wet*.29+wet*ripple*.34;
  rough=mix(rough,.14+.16*ripple,wet);
 }
 ALBEDO=c;ROUGHNESS=rough;
 vec3 a=dFdx(VERTEX), b=dFdy(VERTEX);
 vec3 u=cross(b,NORMAL),w=cross(NORMAL,a);
 float det=dot(a,u);
 NORMAL=normalize(NORMAL-.035*sign(det)*(dFdx(h)*u+dFdy(h)*w)/max(abs(det),.000001));
}
"""
	skin.shader = shader
	skin.set_shader_parameter("grit",ImageTexture.create_from_image(im))
	var box := BoxMesh.new()
	var round_post := CylinderMesh.new()
	round_post.radial_segments=12
	round_post.rings=1
	var spike := CylinderMesh.new()
	spike.radial_segments=8
	spike.top_radius=0
	spike.rings=1
	var gable := PrismMesh.new()
	for m in [round_post,spike]: m.height=1
	meshes=[box,round_post,spike,gable]

func _part(p:Vector3,s:Vector3,c:Color,mat:int=0,shape:int=0,b:=Basis.IDENTITY):
	batches[shape].append([frame*Transform3D(b.scaled_local(s),p),c.srgb_to_linear(),Color(mat,0,0)])

func _beam(a:Vector3,b:Vector3,w:float,c:=WOOD,mat:=2,depth:=0.0):
	var y := (b-a).normalized()
	var x := y.cross(Z if absf(y.z)<.98 else X).normalized()
	_part((a+b)*.5,Vector3(w,a.distance_to(b),depth if depth>0 else w),c,mat,0,Basis(x,y,x.cross(y)))

func _flush():
	for j in batches.size():
		var items:Array=batches[j]
		if items.is_empty(): continue
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_colors=true
		mm.use_custom_data=true
		mm.mesh=meshes[j]
		mm.instance_count=items.size()
		for i in items.size():
			mm.set_instance_transform(i,items[i][0])
			mm.set_instance_color(i,items[i][1])
			mm.set_instance_custom_data(i,items[i][2])
		var node:=MultiMeshInstance3D.new()
		node.multimesh=mm
		node.material_override=skin
		node.visibility_range_end=180
		ward.add_child(node)
		items.clear()

func _solid(shape:Shape3D,tr:Transform3D):
	var col:=CollisionShape3D.new()
	col.shape=shape
	col.transform=tr
	ward.add_child(col)

func make(points:Array):
	if meshes.is_empty(): _materials()
	for old in get_children():
		if old==ward or old.has_meta("pest_ward"): old.free()
	for i in mini(6,points.size()):
		k=i
		rng.seed=3627+91*i
		ward=StaticBody3D.new()
		ward.name=WARDS[i]
		ward.set_meta("pest_ward",true)
		add_child(ward)
		ward.position=points[i]
		var ground:=CylinderMesh.new()
		ground.radial_segments=128
		ground.top_radius=32
		ground.bottom_radius=32
		ground.height=.32
		var floor_node:=MeshInstance3D.new()
		floor_node.mesh=ground
		floor_node.position.y=-.16
		var floor_skin:=skin.duplicate() as ShaderMaterial
		var paving:Vector3=[Vector3(.17,.13,.109),Vector3(.14,.12,.107),Vector3(.21,.156,.10),Vector3(.115,.126,.12),Vector3(.135,.143,.126),Vector3(.26,.25,.217)][k]
		floor_skin.set_shader_parameter("pavement",Vector4(paving.x,paving.y,paving.z,7+k))
		floor_node.material_override=floor_skin
		ward.add_child(floor_node)
		var disc:=CylinderShape3D.new()
		disc.radius=32
		disc.height=.32
		_solid(disc,floor_node.transform)
		for q in 4:
			for j in 4:
				var rot:=Basis(UP,deg_to_rad(21.+16*j+90*q))
				frame=Transform3D(rot,rot*Vector3(0,0,-36))
				var block:=BoxShape3D.new()
				block.size=Vector3(8.7,6,9.6)
				_solid(block,frame*Transform3D(Basis.IDENTITY,UP*3))
				_part(Vector3(0,-.22,0),Vector3(9.3,.44,9.9),STONE,1)
				var slot:=q*4+j
				match k:
					0: _ditch(slot)
					1: _barn(slot)
					2,3: _tenement(slot)
					4,5: _court(slot)
				for r in 18:
					_part(Vector3(rng.randf_range(-4,4),.06,rng.randf_range(3.8,4.62)),Vector3(rng.randf_range(.09,.39),rng.randf_range(.1,.4),.24),STONE.darkened(rng.randf()*.5),0,0,Basis(UP,rng.randf()*PI))
		_flush()

func _light(p:Vector3):
	_part(p,Vector3(.32,.55,.32),HEAT,4,1)
	for s in [-1,1]:
		_part(p+UP*.3*s,Vector3(.46,.1,.46),IRON,5,1)
		_part(p+X*.13*s+Z*.1,Vector3(.035,.62,.04),IRON,5)
	_part(p+UP*.48,Vector3(.45,.32,.45),COAL,5,2)

func _banner(p:Vector3,h:float,c:Color):
	_beam(p-X*1.2,p+X*1.2,.105,BRASS,5)
	for j in 9:
		var l:=h-.55*absf(j-4)*.25-rng.randf_range(0,.53)
		_part(p+Vector3((j-4)*.2,-l*.5,.06*sin(j*1.8)),Vector3(.206,l,.07),c.darkened(.1*sin(j*1.8)),0)
	for s in [-1,1]:
		_beam(p+Vector3(-.51,-1.1+s*.65,.13),p+Vector3(.51,-1.1-s*.65,.13),.115,TRIM,0)

func _arch(p:Vector3,r:float,h:float,barred:bool):
	_part(p+UP*h*.5,Vector3(r*2,h,.12),PITCH)
	for s in [-1,1]:
		_part(p+Vector3((r+.11)*s,h*.5,0),Vector3(.24,h,.36),STONE,1)
		_part(p+Vector3((r+.11)*s,h,0),Vector3(.42,.22,.5),TRIM)
		var prev:=p+Vector3(s*r,h,0)
		for i in range(1,9):
			var t:=i/8.0
			var end:=p+Vector3(s*r*(1-t*t),h+r*1.35*t,0)
			_beam(prev,end,.24,TRIM.darkened(rng.randf()*.27),0,.34)
			var span:=absf(prev.x-p.x)+.015
			_part(Vector3(p.x+s*span*.5,end.y-r*.087,p.z-.04),Vector3(span,r*.18,.09),PITCH)
			prev=end
	if barred:
		for i in range(-3,4):
			var height:=h+r*1.35*sqrt(1-absf(i)*.25)
			_part(p+Vector3(i*r*.25,height*.5,.09),Vector3(.067,height,.075),IRON,5)
		for y in [.25,.75]: _part(p+Vector3(0,y*h,.12),Vector3(2*r,.085,.08),IRON,5)

func _ditch(slot:int):
	var h:=rng.randf_range(4,7)
	_part(Vector3(0,h*.5,-1.2),Vector3(9.35,h,6.6),STONE.darkened(.27),1)
	_part(Vector3(0,h,-1.2),Vector3(9.6,.4,6.95),STONE,1)
	for j in 6:
		if rng.randf()>.24: _part(Vector3(j*1.55-3.87,h+.64,1.75),Vector3(.96,1,.82),STONE,1)
	_arch(Vector3(0,0,2.18),1.62,1.8,true)
	if slot%3==0:
		_tower(Vector3(0,h,-1),5.9,6.1,false)
	else:
		for s in [-1,1]:
			_beam(Vector3(s*2.7,h,1.4),Vector3(s*2.7,h+4.5,1.4),.31,COAL)
			_beam(Vector3(s*2.7,h+2.45,1.4),Vector3(s*1.1,h+4.2,1.4),.21)
		_beam(Vector3(-3.4,h+4.2,1.4),Vector3(3.4,h+4.2,1.4),.34,COAL)
		for j in 3:
			var p:=Vector3(j*1.7-1.7,h+4.2,1.42)
			_beam(p,p-UP*1.72,.055,TRIM)
			for a in 10:
				var t:=a*TAU/10
				_beam(p+Vector3(.21*sin(t),.38*cos(t)-2.1,0),p+Vector3(.21*sin(t+TAU/10),.38*cos(t+TAU/10)-2.1,0),.055,TRIM)
	_part(Vector3(0,.08,3.54),Vector3(8.7,.18,2.4),RED.darkened(.36),6)
	for j in 18:
		var x:=j*.48-4.08
		var p:=Vector3(x,rng.randf_range(.55,1.8),4.18)
		_beam(Vector3(x,0,3.56),p,.17,COAL)
		_part(p,Vector3(.19,.53,.19),WOOD,2,2)
	for s in [-1,1]: _banner(Vector3(3.29*s,h-.15,2.48),h*.72,RED)

func _barn(slot:int):
	var h:=rng.randf_range(4.1,6.4)
	var peak:=h+rng.randf_range(3.2,5.35)
	_part(Vector3(0,h*.5,-4),Vector3(8.3,h,.5),COAL,1)
	_part(Vector3(-2.6,h*.72,-2),Vector3(1.46,h*1.44,1.42),STONE.darkened(.51),1)
	for i in 6:
		var z:=3.52-1.51*i
		for s in [-1,1]:
			var foot:=Vector3(3.9*s,0,z)
			var end:=foot+UP*h
			_beam(foot,end,.31,COAL)
			_beam(end,Vector3(0,peak,z) if rng.randf()>.28 else end+Vector3(-1.34*s,1.34,.2),.26,COAL)
			_beam(end-UP*1.97,end-X*s*1.73,.21,WOOD.darkened(.43))
			if i<5 and rng.randf()>.47:
				_beam(end+Z*.05,Vector3(0,peak,z+.05),.16,Color("4c372d"),3,1.56)
			for j in 4:
				var l:=rng.randf_range(.35,h)
				_part(foot+Vector3(0,l*.5,j*-.37),Vector3(.14,l,.35),WOOD.darkened(rng.randf_range(.25,.75)),2)
		_beam(Vector3(-4.3,h,z),Vector3(4.3,h,z),.24,COAL)
	for i in 23:
		var p:=Vector3(rng.randf_range(-2.6,2.6),rng.randf_range(.08,.48),rng.randf_range(-2.5,3.7))
		_beam(p,p+Vector3(rng.randf_range(-1.4,1.4),rng.randf_range(.08,1.25),.49),.22,COAL)
		_part(p+UP*.14,Vector3(.24,.036,.12),HEAT,4)
	if slot%2:
		_beam(Vector3(-3.9,h,3.76),Vector3(1.2,.24,4),.25,WOOD.darkened(.37))
		_banner(Vector3(2,h,3.8),3,Color("794234"))

func _tenement(slot:int):
	var quay:=k==3
	var levels:=rng.randi_range(2,4) if quay else rng.randi_range(1,3)
	var base:=1.55 if quay else 0.0
	var plaster:=Color("a39980").darkened(rng.randf_range(.0,.35))
	if quay:
		_part(Vector3(0,.06,0),Vector3(9.1,.14,9.67),GREEN.darkened(.5),6)
		for x in [-3.7,-2,0,2,3.7]:
			_part(Vector3(x,1.1,3.37),Vector3(.42,2.2,.42),COAL,2,1)
			_beam(Vector3(x,.16,3.34),Vector3(x+1,1.55,3.34),.17)
		for j in 13: _part(Vector3(0,base,1.51+j*.22),Vector3(8.85,.2,.207),WOOD.darkened(rng.randf()*.32),2)
	var front:=1.7
	for level in levels:
		var y:=base+level*3.15
		front+=.24
		_part(Vector3(0,y+1.58,front-3.33),Vector3(8.2,3.16,6.66),plaster if level or quay else STONE,0 if level or quay else 1)
		_part(Vector3(0,y+.1,front-3.26),Vector3(8.63,.31,7.1),COAL,2)
		for j in 5:
			var p:=Vector3(-4+j*2,y,front+.09)
			_beam(p,p+UP*3.16,.2,COAL)
			if j==4: continue
			if level==0 and j==slot%4:
				var door:=p+Vector3(1,1.23,.11)
				_part(door,Vector3(1.62,2.46,.17),PITCH)
				for a in 6:
					_part(door+Vector3((a-2.5)*.24,0,.11),Vector3(.224,2.36,.09),WOOD.darkened(.08*(a%3)),2)
				for a in [-1,1]: _part(door+Vector3(0,a*.74,.17),Vector3(1.36,.11,.065),IRON,5)
				_part(door+Vector3(.46,-.1,.22),Vector3(.13,.13,.13),BRASS,5)
				continue
			if (j==0 or j==3) and level:
				_beam(p+UP*.21,p+Vector3(2,3.12,0),.16,COAL)
				continue
			var pane:=p+Vector3(1,1.74,.04)
			var lit:=rng.randf()<.26
			_part(pane,Vector3(1.02,1.47,.1),HEAT if lit else PITCH,4 if lit else 0)
			for a in [-1,0,1]: _part(pane+Vector3(a*.48,0,.09),Vector3(.09,1.62,.1),COAL,2)
			for a in [-1,0,1]: _part(pane+Vector3(0,a*.75,.11),Vector3(1.24,.12,.2),WOOD,2)
			if not lit and (slot+j+level)%3:
				var lean:=1 if j%2 else -1
				_beam(pane+Vector3(-.64,-.58*lean,.22),pane+Vector3(.66,.38*lean,.22),.2,WOOD)
	var h:=base+levels*3.15
	var rise:=rng.randf_range(3.3,5.7)
	_part(Vector3(0,h+rise*.5,front-3.33),Vector3(8.23,rise,6.66),plaster,0,3)
	for s in [-1,1]:
		_beam(Vector3(4.56*s,h-.32,front+.51),Vector3(0,h+rise+.21,front+.51),.27,COAL)
		_beam(Vector3(4.56*s,h-.32,front-3.2),Vector3(0,h+rise+.21,front-3.2),.23,SLATE if quay else Color("743e30"),3,7.35)
	_beam(Vector3(0,h,front+.14),Vector3(0,h+rise,front+.14),.21,COAL)
	_beam(Vector3(-4.35,h,front+.18),Vector3(4.35,h,front+.18),.27,COAL)
	if slot%3:
		for a in [-1,1]:
			_beam(Vector3(a*2.92,h,front+.12),Vector3(a*.07,h+rise*.65,front+.12),.15,COAL)
	else:
		_arch(Vector3(0,h+.18,front+.31),.63,1.04,true)
	_part(Vector3(2.3,h+rise*.58,-2),Vector3(.9,rise*1.16,.99),STONE,1)
	_part(Vector3(2.3,h+rise*1.16,-2),Vector3(1.16,.31,1.27),COAL,1)
	for s in [-1,1]: _beam(Vector3(s*3.74,base,3.98),Vector3(s*3.74,base+4,3.98),.16)
	for j in 10:
		var p:=Vector3((j-5)*.75,base+3.29+.027*(j-5)*(j-5),3.97)
		_beam(p,p+Vector3(.75,.027*(2*j-9),0),.042,TRIM)
		if j%3==1: continue
		var l:=rng.randf_range(.66,1.8)
		var dye:Color=[GREEN,TRIM,RED,SLATE][(j+slot)%4] if quay else [Color("a65c32"),Color("70311d"),Color("c29061")][j%3]
		_part(p+Vector3(.38,-l*.5,0),Vector3(.69,l,.05),dye)
		if not quay:
			for a in [-1,1]: _part(p+Vector3(.38+.25*a,-l,0),Vector3(.18,.53,.05),dye)
	if not quay:
		for j in 4:
			var p:=Vector3(-3+j*1.97,.55,3.23)
			_part(p,Vector3(1.54,1.1,1.54),WOOD,2,1)
			for y in [-.35,.41]: _part(p+UP*y,Vector3(1.61,.095,1.61),IRON,5,1)
			_part(p+UP*.56,Vector3(1.39,.024,1.39),Color("592317"),6,1)
	_light(Vector3(-3.74,base+2.57,4.19))

func _tower(p:Vector3,w:float,h:float,spire:bool):
	_part(p+UP*h*.5,Vector3(w,h,w),STONE.darkened(.19),1,1)
	for y in [.13,.82,1.]: _part(p+UP*h*y,Vector3(w+.48,.42,w+.48),TRIM,1,1)
	for j in 12:
		var rot:=Basis(UP,j*TAU/12)
		_part(p+rot*Vector3(0,h+.65,w*.46),Vector3(w*.143,1.14,.67),STONE,1,0,rot)
		_part(p+rot*Vector3(0,h*.62,w*.502),Vector3(.36,1.6,.13),PITCH,0,0,rot)
	if spire:
		_part(p+UP*(h+w*.77),Vector3(w,w*1.54,w),GREEN,3,2)
		_part(p+UP*(h+w*1.54),Vector3(.24,2.68,.24),BRASS,5,2)

func _court(slot:int):
	var royal:=k==5
	var h:=rng.randf_range(11,16) if royal else rng.randf_range(7,10)
	var stone:=Color("aaa28d") if royal else Color("645f55")
	_part(Vector3(0,h*.5,-1.22),Vector3(9.41,h,7.5),stone,1)
	for y in [.3,h*.49,h-.4,h]: _part(Vector3(0,y,-1.14),Vector3(9.77,.3,7.91),TRIM if royal else STONE,1)
	for j in 3:
		var x:=3.03*(j-1)
		_arch(Vector3(x,0,2.72),1.12,h*.46-1.54,true)
		_arch(Vector3(x,h*.53,2.72),.88,h*.33-1.08,not royal)
		if royal:
			for a in [-1,1]: _part(Vector3(x+a*.34,h*.68,2.84),Vector3(.12,h*.31,.14),BRASS,5)
		else:
			for a in [-1,1]: _beam(Vector3(x-.92,1.75+a,3.01),Vector3(x+.92,1.75-a,3.01),.24,RED,0)
	for j in 4:
		var x:=j*3.01-4.515
		_part(Vector3(x,h*.5,3.09),Vector3(.53,h,.91),stone,1)
		for y in [.5,h*.49,h]: _part(Vector3(x,y,3.09),Vector3(.81,.42,1.14),TRIM,1)
		if royal: _part(Vector3(x,h+1.7,3.09),Vector3(.91,3.45,.91),TRIM,1,2)
	if slot%3==1 or (royal and slot%4==2):
		_tower(Vector3(0,h,-1.23),6.78,rng.randf_range(4.6,10.1),royal)
	elif royal:
		_part(Vector3(0,h+2.5,-1.18),Vector3(9.52,5.,7.66),GREEN,3,3)
	else:
		for j in 8: _part(Vector3(j*1.22-4.25,h+.6,2.31),Vector3(.78,.99,.92),STONE,1)
	if royal:
		_part(Vector3(0,.21,3.75),Vector3(9.4,.41,2.28),GREEN.darkened(.4),6)
		for j in 9:
			_part(Vector3((j-4)*1.05,.6,4.25),Vector3(.66,rng.randf_range(.63,1.5),.66),STONE,1,1)
		_banner(Vector3(0,h+.2,3.14),h*.47,Color("4d223a"))
	else:
		_banner(Vector3(0,h+.23,3.14),h*.46,RED)
		for j in 12:
			var p:=Vector3(j*.75-4.1,0,4.23)
			_beam(p,p+UP*2.1,.087,IRON,5)
			_part(p+UP*2.24,Vector3(.19,.47,.19),IRON,5,2)
		for y in [.47,1.8]: _beam(Vector3(-4.31,y,4.23),Vector3(4.31,y,4.23),.1,IRON,5)
	for x in [-1.5,1.5]: _light(Vector3(x,2.84,3.73))
