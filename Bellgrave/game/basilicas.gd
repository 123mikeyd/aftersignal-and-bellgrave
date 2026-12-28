extends Node3D
## The six drowned sees. No water mesh: the tide belongs to the caller.
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const INK := Color('18202c')
const ROCK := Color('455160')
const RIM := Color('83959b')
const BONE := Color('d6c9aa')
const BRASS := Color('ad8052')
const BLOOD := Color('8d3141')
const TINT := [Color('ff624b'), Color('92ffe4'), Color('2199ff'), Color('ff4925'), Color('ffd878'), Color('42ffd2')]
const NAMES := ['Coral Cloister','Shell Font','Sapphire Vault','The Fouled Cross','Shattered Nave','Organ of the Deep']
var _rng := RandomNumberGenerator.new()
var _forms: Array[Mesh]
var _parts := [[],[],[],[]]
var _rot := Basis.IDENTITY
var _district := 0
var _glow: Color

# One noise field supplies stone grain, runnels and the low pools in the paving.
const SURFACE := """
shader_type spatial;
uniform sampler2D salt : repeat_enable, filter_linear_mipmap;
uniform bool pavement = false;
uniform vec3 accent : source_color;
varying vec3 p;
void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; if(pavement){p=VERTEX;}}
float n(vec2 v){return texture(salt,v).r;}
float stroke(float x,float width){return 1.-smoothstep(width,width+max(fwidth(x),.002),abs(x));}
void fragment(){
 vec2 uv=p.xz+vec2(.41,.73)*p.y;
 float grain=n(uv*.34);
 float s=n(uv*.034);
 if(pavement && abs(p.y-.6)<.01){
  vec2 v=p.xz;
  float r=length(v), a=atan(v.y,v.x+.00001);
  vec2 t=v/vec2(2.75,1.375);
  t.x+=.5*mod(floor(t.y),2.);
  vec2 g=abs(fract(t)-.5);
  float seam=smoothstep(.458,.5,max(g.x,g.y)+.026*(grain-.5));
  float slab=fract(52.982*fract(dot(floor(t),vec2(.06711,.00584))));
  float pool=1.-smoothstep(.425,.456,s+.13*(grain-.5));
  float vein=stroke(n(v*.09)+.09*grain-.52,.002);
  float edge=max(abs(v.x),abs(v.y));
  float aisle=min(abs(v.x),abs(v.y));
  float gilt=stroke(aisle-4.,.048)+stroke(aisle-4.26,.024)+stroke(edge-32.,.09);
  float lace=stroke(r-7.,.07)+stroke(r-7.4,.034)+stroke(r-3.8,.047)+stroke(r-4.9-1.75*cos(12.*a),.047);
  lace+=stroke(r-2.-1.6*abs(cos(4.*a)),.067)+stroke(r-6.05-.33*sin(36.*a),.024);
  vec3 c=mix(vec3(.027,.048,.061),vec3(.185,.213,.221),.37*slab+.48*grain+.15*s);
  c*=1.-.68*seam-.29*vein;
  c=mix(c,vec3(.31,.225,.105),clamp(gilt+lace,0.,1.)*smoothstep(.22,.58,grain));
  c=mix(c,vec3(.015,.057,.062),smoothstep(26.,34.,edge+4.*s)*.8);
  ALBEDO=c*(1.-.49*pool);
  ROUGHNESS=mix(.53,.093,pool); METALLIC=.17+.2*pool;
  float sheen=pow(1.-max(dot(VIEW,NORMAL),0.),4.);
  EMISSION=accent*(.065*lace+.17*pool*sheen)+vec3(.043,.088,.11)*pool*sheen;
  NORMAL_MAP=vec3(.5+(grain-.5)*.12,.5+(s-.5)*.13,1.);
 }else{
  float drip=n((p.xz+vec2(.053,.017)*p.y)*.14);
  vec3 base=pavement?vec3(.026,.04,.055):COLOR.rgb;
  float lit=pavement?0.:1.-COLOR.a;
  ALBEDO=base*(.32+.53*grain+.56*drip)*mix(.41,1.,smoothstep(.5,5.,p.y+s*3.));
  ROUGHNESS=.35+.42*drip;
  EMISSION=lit*base*(1.55+grain);
 }
}
"""

func make(points: Array) -> void:
 for child in get_children():
  if child.has_meta(&"drowned_see"):
   remove_child(child)
   child.queue_free()
 var noise := FastNoiseLite.new()
 noise.frequency = .057
 noise.fractal_octaves = 5
 var image := noise.get_seamless_image(256,256)
 image.generate_mipmaps()
 var mat := ShaderMaterial.new()
 mat.shader = Shader.new()
 mat.shader.code = SURFACE
 mat.set_shader_parameter('salt',ImageTexture.create_from_image(image))
 var column := CylinderMesh.new()
 column.radial_segments = 8
 column.rings = 0
 column.height = 1
 var needle := column.duplicate() as CylinderMesh
 needle.top_radius = 0
 var orb := SphereMesh.new()
 orb.radial_segments = 12
 orb.rings = 6
 _forms = [BoxMesh.new(),column,needle,orb]
 var slab := BoxMesh.new()
 slab.size = Vector3(66,1.2,66)
 var shape := BoxShape3D.new()
 shape.size = slab.size
 for i in mini(6,points.size()):
  _district = i
  _rng.seed = 7081+i
  _glow = TINT[i]
  _glow.a = 0
  var sector := StaticBody3D.new()
  sector.name = NAMES[i]
  sector.set_meta(&"drowned_see",true)
  sector.position = points[i]
  add_child(sector)
  var floor_mesh := MeshInstance3D.new()
  floor_mesh.mesh = slab
  floor_mesh.position.y = -.6
  var paving := mat.duplicate() as ShaderMaterial
  paving.set_shader_parameter('pavement',true)
  paving.set_shader_parameter('accent',TINT[i])
  floor_mesh.material_override = paving
  sector.add_child(floor_mesh)
  var collision := CollisionShape3D.new()
  collision.shape = shape
  collision.position.y = -.6
  sector.add_child(collision)
  for side in 4:
   _rot = Basis(Y,side*PI*.5)
   _facade(side)
  for k in _forms.size():
   var batch: Array = _parts[k]
   if batch.is_empty(): continue
   var mm := MultiMesh.new()
   mm.transform_format = MultiMesh.TRANSFORM_3D
   mm.use_colors = true
   mm.mesh = _forms[k]
   mm.instance_count = batch.size() >> 1
   for j in mm.instance_count:
    mm.set_instance_transform(j,batch[j*2])
    mm.set_instance_color(j,batch[j*2+1])
   var view := MultiMeshInstance3D.new()
   view.multimesh = mm
   view.material_override = mat
   view.visibility_range_end = 180
   view.visibility_range_end_margin = 12
   sector.add_child(view)
   batch.clear()

func _put(k:int, p:Vector3, size:Vector3, c:Color, b:=Basis.IDENTITY) -> void:
 _parts[k].append(Transform3D(_rot*b.scaled_local(size),_rot*p))
 _parts[k].append(c.srgb_to_linear())

func _bar(a:Vector3,b:Vector3,w:float,c:Color,k:=0,depth:=1.0) -> void:
 var d := b-a
 _put(k,(a+b)*.5,Vector3(w,d.length()+.025,w*depth),c,Basis(Quaternion(Y,d.normalized())))

func _ring(p:Vector3,r:float,w:float,c:Color,steps:=24,axis:=X,up:=Y) -> void:
 var a := p+axis*r
 for j in range(1,steps+1):
  var t := TAU*j/steps
  var b := p+(axis*cos(t)+up*sin(t))*r
  _bar(a,b,w,c)
  a=b

func _pier(p:Vector3,h:float,w:float,broken:=false) -> void:
 _put(1,p+Y*(h*.5-1),Vector3(w,h+2,w),ROCK)
 for d in [X,-X,Z,-Z]:
  var a:Vector3 = p+d*w*.45
  _bar(a-Y,a+Y*h,w*.26,RIM if d==Z else ROCK,1)
 for f in [0.,.14,.74,.96,1.]:
  _put(1,p+Y*h*f,Vector3(w*1.48,.37,w*1.48),BRASS if f==.96 else INK)
 if broken:
  for j in 6:
   var off := X.rotated(Y,j*PI/3)*w*.34
   _bar(p+off+Y*h,p+off*1.4+Y*(h+_rng.randf_range(.3,3)),w*.47,ROCK,2)
 else:
  _put(2,p+Y*(h+w*1.8),Vector3(w*1.28,w*3.7,w*1.28),INK)
  _bar(p+Y*(h+3*w),p+Y*(h+4*w),.13,BRASS)
  _bar(p+Y*(h+3.65*w)-X*.54,p+Y*(h+3.65*w)+X*.54,.13,BRASS)

func _arch(p:Vector3,r:float,h:float,w:float,broken:=false) -> void:
 for signum in [-1,1]:
  var a:Vector3 = p+X*r*signum
  var end := 8 if not broken else _rng.randi_range(2,6)
  for j in range(1,end+1):
   var t := j/8.
   var b:Vector3 = p+X*signum*r*(1.-t*t)+Y*h*t
   _bar(a,b,w,ROCK,0,1.45)
   var edge := Z*w*.79-Y*w*.36
   _bar(a+edge,b+edge,w*.21,RIM)
   a=b

func _facade(side:int) -> void:
 var h:float = [10,14,28,18,11,23][_district]
 var ruin := _district==4
 var altar := Vector3(20,0,-39)
 for s in [-1,1]:
  _put(0,Vector3(20*s,-.75,-39),Vector3(26,2.3,10),INK)
  for j in 20:
   var a := Vector3(s*_rng.randf_range(8,32),.1,-35)
   _put(0,a,Vector3(_rng.randf_range(.5,1.7),_rng.randf_range(.6,3.6),1.4),ROCK,Basis(Z,_rng.randf_range(-.6,.6)))
 # Deep choir behind the relic; narrow aisle opposite.
 for j in 5:
  var p := Vector3(-32+6*j,0,-37)
  var height := h if not ruin else _rng.randf_range(3,17)
  _pier(p,height,1.65,ruin)
  if j<4:
   _arch(p+X*3+Y*minf(height,h),3,5.5,.74,ruin)
   if not ruin:
    for k in 3:
     var foot := p+X*(1.6+1.4*k)-Z*6
     _bar(foot,foot+Y*(h+2-absf(k-1)*2),.51,_glow,2)
    _arch(p+X*3+Y*(h*.55),3,4,.43)
    _bar(p+Y*(h*.55),p+Y*(h+5)-Z*8,.78,ROCK)
   if _district==0: _coral(p+X*3+Z,6.,4)
 for s in [-1,1]:
  var p:Vector3 = altar+X*s*11.5
  _pier(p,h+4 if not ruin else _rng.randf_range(6,21),2.35,ruin)
  if not ruin:
   _bar(p+Y*(h+3),p+Y*(h+9)-Z*8,1.15,ROCK)
   _pier(p-Z*8,h+10,2.5)
   for j in 3:
    _bar(p+Y*(4+j*2)+Z*1.36,p+Y*(5+j*2)+Z*1.36,.24,_glow,2)
 _arch(altar+Y*(h+4),11.5,13,1.5,ruin)
 if not ruin:
  _arch(altar+Y*(h+10)-Z*8,11.5,13,1.4)
  # Recessed choir screens keep the silhouette readable against bright skies.
  for j in range(-7,8):
   var ht := h+14.-absf(j)*1.32
   var foot := altar+X*j*1.41-Z*8
   _put(0,foot+Y*ht*.5,Vector3(1.35,ht,1.4),INK)
   _bar(foot+Z*.82,foot+Y*ht+Z*.82,.23,ROCK,1)
   _bar(foot+Y*ht,foot+Y*(ht+5),1.38,ROCK,2)
   if j%2==0: _bar(foot+Y*(ht-5)+Z*.99,foot+Y*ht+Z*.99,.19,_glow,2)
  for j in 4:
   var foot := Vector3(-29+6*j,0,-45)
   _put(0,foot+Y*h*.5,Vector3(5.9,h+4,1.8),INK)
   _arch(foot+Y*(h-2)+Z*1.3,2.56,5,.53)
   for s in [-1,1]:
    var jamb:Vector3 = foot+X*2.56*s+Z*1.3
    _bar(jamb,jamb+Y*(h-2),.55,ROCK)
  if _district==2:
   for j in range(-3,4):
    var foot := altar+X*j*2-Z*.85
    _bar(foot,foot+Y*12,.55,ROCK,1)
   for s in [-1,1]:
    _bar(altar+X*11.5*s+Y*18,altar+X*9*s+Y*18,1.2,BRASS)
 var tower := Vector3(41,0,-41)
 _pier(tower,h+_rng.randf_range(4,15),5.,ruin)
 for j in 4:
  _pier(tower+X.rotated(Y,j*PI*.5)*4,h*.8+_rng.randf_range(0,6),1.9,ruin)
 match _district:
  0:
   for j in 5: _coral(altar+X*(j-2)*3.8+Z*_rng.randf_range(-1,2),10.-absf(j-2)*2.,5)
   _angel(altar+Y*8+Z*3)
  1: _font(altar)
  2: _rose(altar+Y*18)
  3: _anchor(altar)
  4:
   for j in 13:
    var p := altar+X*_rng.randf_range(-8,8)+Z*_rng.randf_range(-2,2)
    _bar(p,p+Vector3(_rng.randf_range(-3,3),_rng.randf_range(2,10),1),_rng.randf_range(.7,2),ROCK,1)
   _ring(altar+Y*12,5,.18,_glow,18,X,(Y+Z*.55).normalized())
   _angel(altar+Y*10+Z*3)
   for j in 12:
    var p := altar+Vector3(_rng.randf_range(-10,10),_rng.randf_range(13,25),_rng.randf_range(-4,3))
    _put(2,p,Vector3(.8,3,.7),RIM,Basis(Z,j+side))
  5: _organ(altar)

func _coral(p:Vector3,h:float,n:int,lean:=0.) -> void:
 var q := p+Vector3(sin(lean),cos(lean),_rng.randf_range(-.18,.18))*h*.54
 _bar(p,q,h*.14,BLOOD if n>2 else Color('ec684d'),1)
 if n==1:
  _bar(q,q+Y*.68,.25,_glow,2)
  return
 for s in [-1,1]:
  _coral(q,h*_rng.randf_range(.56,.81),n-1,lean*.54+s*_rng.randf_range(.26,1.06))

func _angel(p:Vector3) -> void:
 _ring(p+Y*2.1,1.72,.14,_glow)
 _put(3,p+Y*1.3+Z*.6,Vector3(1.43,1.9,1.52),BONE)
 _bar(p+Y*.7,p-Y*3,2.2,BONE,2)
 _bar(p-Y*7,p-Y*1.6,3.2,RIM,2)
 for s in [-1,1]:
  var wrist:Vector3=p+X*s*6+Y*1.2
  _bar(p,wrist,.62,BONE,1)
  _bar(wrist-Z,wrist+Z,.25,INK)
  for j in 11:
   var a:Vector3=p+X*s*(1+j*.29)-Z*.7-Y*.17*j
   var b:Vector3=p+X*s*(9.-j*.36)+Y*(5.-j*1.08)-Z*1.2
   _bar(a,b,1.18,BONE if j%2==0 else RIM,2,.58)

func _font(p:Vector3) -> void:
 _put(1,p+Y,Vector3(10,2,10),INK)
 _bar(p+Y*6,p,6,BRASS,2)
 for j in range(-10,11):
  var d := Y.rotated(Z,j*.099)
  var tip := p+Y*3+d*(14.5+.45*cos(j*PI))-Z*2
  _bar(tip,p+Y*2,1.58,BONE if j%2==0 else RIM,2)
  _bar(p+Y*3,tip+Z*.76,.13,BRASS)
 for j in 24:
  var d := X.rotated(Y,TAU*j/24)
  var tip := p+Y*5+d*Vector3(8,0,4.7)
  _bar(tip,p+Y*2,1.86,BONE,2)
 _ring(p+Y*5,7.8,.23,BRASS,32,X,Z*.6)
 _put(3,p+Y*7+Z,Vector3.ONE*5.6,_glow)
 _ring(p+Y*7+Z,3.4,.11,BRASS)

func _rose(p:Vector3) -> void:
 _put(1,p-Z*.75,Vector3(20.2,1,20.2),INK,Basis(X,PI/2))
 for r in [2.,7.8,9.6,10.2]: _ring(p,r,.3,BRASS if r==9.6 else RIM,48)
 for j in 16:
  var d := X.rotated(Z,TAU*j/16)
  var tangent := d.rotated(Z,PI/2)
  var blue := _glow if j%2==0 else Color('1545e900')
  _put(3,p+d*5,Vector3(5.85,1.78,.39),blue,Basis(Z,TAU*j/16))
  _ring(p+d*5+Z*.24,1.,.14,INK,12,d*3,tangent)
  _put(3,p+d*8.71,Vector3(1.42,1.42,.6),Color('6feaff00'))
  _bar(p+d*2+Z*.28,p+d*7.8+Z*.28,.095,BONE)
  _bar(p+d*9.9,p+d*10.86,.28,BRASS,2)
 _put(3,p,Vector3(3.7,3.7,.7),Color('acfaff00'))
 for j in 7:
  var a := p+X*(j-3)*2-Y*17
  _bar(a,a+Y*(6+absf(j-3)*.75),.82,_glow,2)

func _anchor(p:Vector3) -> void:
 _ring(p+Y*22,3,.9,BRASS)
 _bar(p+Y*2,p+Y*20,2,INK)
 _bar(p+Y*14-X*9,p+Y*14+X*9,1.55,BRASS)
 for j in 38:
  var a:=p+Y*(2+j*.46)+X.rotated(Y,j*.45)*1.08
  _bar(a,a+Y*.5+Z.rotated(Y,j*.45)*-.5,.42,BLOOD,1)
 for s in [-1,1]:
  var elbow:Vector3=p+Y*3+X*s*6
  var hook:Vector3=p+Y*9+X*s*9
  _bar(p+Y*1.6,elbow,1.5,BRASS)
  _bar(elbow,hook,1.5,BRASS)
  _bar(hook-Y*2,hook+Y*2-X*s,3.6,INK,2)
 _angel(p+Y*12.9+Z*2.4)

func _organ(p:Vector3) -> void:
 for j in range(-9,10):
  var a := p+X*j-Z*2
  var h := 16.+11.*absf(cos(j*.35))+j%2
  _bar(a,a+Y*h,.94,BRASS if j%2 else RIM,1)
  _bar(a+Y*(h-3)+Z*.48,a+Y*(h-.5)+Z*.48,.32,INK)
  _put(1,a+Y*h,Vector3(1.09,.44,1.09),BRASS)
 _put(3,p+Y*9,Vector3(15,12,7),ROCK)
 _put(3,p+Y*7+Z*2.2,Vector3(11,9,4),INK)
 for s in [-1,1]:
  for j in 9:
   var t:=j/8.
   var a:Vector3=p+X*s*t*5+Y*7+Z*(4.-t*t)
   for k in [-1,1]:
    var b:Vector3=a+Y*k*4*sqrt(1.-t*t)
    _bar(b,b-Y*k*(1.2+1.6*absf(sin(j*2.))),.67,BONE,2)
  _put(3,p+X*s*4+Y*12+Z*2.5,Vector3(2.4,.71,1),_glow,Basis(Z,s*.43))
  _bar(p+X*s*5+Y*11,p+X*s*9+Y*21,3,BONE,2)
  for j in 17:
   var t:=j/16.
   var a:Vector3=p+X*s*(10.-t*14)+Y*(19.-t*12.-3*sin(t*PI))+Z*4.65
   _ring(a,.75,.21,BRASS if j%2 else ROCK,8,Vector3(.65*s,-.76,0),Vector3(.76,.65*s,0)*(.29 if j%2 else .68))
