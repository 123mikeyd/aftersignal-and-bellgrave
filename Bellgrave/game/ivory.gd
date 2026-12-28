extends Node3D

const NAMES := ["Fallen Lovers Square", "Royal Opera", "Underground Rose Arbor", "Burnt Libraries", "Armored Palace", "Hall of Empty Masks"]
const GOLD := Color("c79a57")
const BONE := Color("e8dabe")
const INK := Color("171521")
const SLATE := Color("343645")
const LEAF := Color("347056")
const ROSE := Color("bb173f")
const WALL := [Color("aa9193"),Color("876265"),Color("465953"),Color("493e40"),Color("546478"),Color("433854")]
const GLASS := [Color("db7957"),Color("e6a659"),Color("60bdac"),Color("ff591b"),Color("7397b9"),Color("64779e")]
const UP := Vector3.UP
var rng := RandomNumberGenerator.new()
var frame := Basis.IDENTITY
var shapes := []
var groups := {}
var district: StaticBody3D
var kind: int
var stone: Color
var light: Color

# Alpha of instance data selects ashlar, plain, gilt or lit glass. World-space
# stone courses continue across independently scaled architectural pieces.
const SURFACE := """
shader_type spatial;
uniform sampler2D patina : repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool pavement = false;
uniform vec3 enamel : source_color;
varying vec3 p;
varying vec3 n;
varying vec4 pigment;
void vertex(){
 p = pavement ? VERTEX : (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 n = normalize(MODEL_NORMAL_MATRIX*NORMAL);
 pigment = INSTANCE_CUSTOM;
}
float band(float d,float w){return 1.-smoothstep(w,w+max(fwidth(d),.003),abs(d));}
void fragment(){
 vec2 uv = abs(n.y)>.65 ? p.xz : vec2(dot(p.xz,normalize(vec2(n.z,-n.x)+vec2(.00001))),p.y);
 bool carving=!pavement && pigment.a>.4 && pigment.a<.49;
 if(carving){uv=UV+MODEL_MATRIX[3].xz;}
 float g = texture(patina,uv*.105).r;
 float grit = texture(patina,uv*.81).r;
 float vein = smoothstep(.42,.5,abs(fract(g*2.+grit*.14)-.5));
 vec3 base = pigment.rgb;
 float metal = 0.;
 float runoff=texture(patina,uv*vec2(.57,.044)+grit*.034).r;
 float crust=smoothstep(.49,.68,.56*runoff+.25*g+.19*grit);
 float shade = (.32+.72*g+.45*grit-.21*vein)*(1.-.55*crust);
 if(carving){base*=COLOR.rgb;shade*=.68+max(0.,n.y)*.89;}
 vec2 block = uv*vec2(.74,1.64);
 if(pavement){
  float r=length(uv);
  float a=atan(uv.y,uv.x+.0001);
  float star=abs(cos(8.*a));
  float petal=r-5.-star*6.;
  float lace=r-17.-2.4*cos(16.*a);
  float gold=max(max(band(petal,.075),band(lace,.055)),band(abs(r-13.)-.38,.065));
  gold=max(gold,max(band(r-29.,.09),band(abs(r-23.)-.65,.07)));
  gold=max(gold,band(min(abs(uv.x),abs(uv.y))-3.7,.05)*step(14.,r));
  block=vec2(uv.x+uv.y,uv.x-uv.y)*.93;
  vec2 tile=floor(block);
  base=mix(vec3(.026,.032,.052),vec3(.063,.073,.097),mod(tile.x+tile.y,2.));
  if(petal<0. || abs(lace)<.46 || abs(r-13.)<.38 || abs(r-23.)<.65){base=enamel*.19+vec3(.009);}
  float rib=band(petal+.41,.028)+band(abs(lace)-.74,.036);
  float braid=band(abs(r-13.+.19*sin(72.*a))-.2,.028);
  gold=max(gold,.8*clamp(rib+braid,0.,1.));
  base=mix(base,vec3(.64,.34,.106),gold);metal=gold*.6;
 }else if(pigment.a>.94){EMISSION=base*(1.1+g*1.2);}
 else if(pigment.a>.8){
  vec2 pane=vec2(uv.x*1.6+p.y,uv.x*1.6-p.y);
  vec2 lead=abs(fract(pane)-.5);
  float lattice=smoothstep(.012,.09,min(lead.x,lead.y));
  base*=mix(.09,1.,lattice)*(.32+g*.56)*(.4+.6*smoothstep(2.,9.,p.y));
  EMISSION=base*(.28+grit)*(1.-.8*crust);
 }
 else if(pigment.a>.5){metal=.58;}
 if(metal>.1){
  float oxide=smoothstep(.44,.67,crust*.34+.66*grit);
  base=mix(base,vec3(.021,.063,.058),oxide*.91);
  metal*=1.-oxide*.8;
 }
 if(pavement || pigment.a<.15){
  if(!pavement){block.x+=mod(floor(block.y),2.)*.5;}
  vec2 edge=.5-abs(fract(block+.013*(grit-.5))-.5);
  float seam=min(edge.x,edge.y);
  shade*=.36+.64*smoothstep(.003,.024,seam);
  shade*=.78+.32*fract(sin(dot(floor(block),vec2(23.17,75.3)))*4123.);
  shade+=.17*band(seam-.028,.004);
  if(pavement){shade*=1.-.48*smoothstep(25.,32.,length(uv));}
  else{shade*=.55+.45*smoothstep(0.,4.,p.y);}
 }
 ALBEDO=base*shade;
 METALLIC=metal;
 ROUGHNESS=clamp((pavement ? .32 : .71)+.36*(grit-.5)-metal*.45,.2,.94);
}
"""

func make(points:Array) -> void:
 var noise := FastNoiseLite.new()
 noise.frequency = .021
 noise.fractal_octaves = 6
 var image := noise.get_seamless_image(512,512)
 image.generate_mipmaps()
 var mat := ShaderMaterial.new()
 mat.shader = Shader.new()
 mat.shader.code = SURFACE
 mat.set_shader_parameter("patina",ImageTexture.create_from_image(image))
 var shaft := CylinderMesh.new()
 shaft.radial_segments = 10
 shaft.rings = 0
 shaft.height = 1
 var tip := shaft.duplicate() as CylinderMesh
 tip.top_radius = 0
 var oval := SphereMesh.new()
 oval.radial_segments = 10
 oval.rings = 5
 shapes = [BoxMesh.new(),shaft,tip,oval]
 for mesh in shapes: mesh.material = mat
 for grief in [.055,.21,.39]:
  var relief := _carve(grief)
  relief.surface_set_material(0,mat)
  shapes.append(relief)
 for i in mini(points.size(),6):
  kind = i
  stone = WALL[i]
  light = GLASS[i]
  rng.seed = 40612+i
  district = StaticBody3D.new()
  district.name = NAMES[i]
  district.position = points[i]
  add_child(district)
  var floor_mat := mat.duplicate() as ShaderMaterial
  floor_mat.set_shader_parameter("pavement",true)
  floor_mat.set_shader_parameter("enamel",light)
  var disc := MeshInstance3D.new()
  var slab := CylinderMesh.new()
  slab.top_radius = 32
  slab.bottom_radius = 32
  slab.height = 1.6
  slab.radial_segments = 160
  slab.material = floor_mat
  disc.mesh = slab
  disc.position.y = -.8
  district.add_child(disc)
  var hit := CollisionShape3D.new()
  hit.shape = CylinderShape3D.new()
  hit.shape.radius = 32
  hit.shape.height = 1.6
  hit.position = disc.position
  district.add_child(hit)
  for q in 4:
   for bay in range(-2,3):
    frame = Basis(UP,deg_to_rad(45+90*q+12*bay))
    _facade(bay,q)
  _flush()

func _put(shape:int, pos:Vector3, size:Vector3, color:Color, mode:float=.3, rot:Basis=Basis.IDENTITY) -> void:
 if not groups.has(shape): groups[shape]=[]
 var tint := color.srgb_to_linear()
 tint.a = mode
 groups[shape].append(Transform3D(frame*rot.scaled_local(size),frame*pos))
 groups[shape].append(tint)

func _flush() -> void:
 for index in groups:
  var data:Array = groups[index]
  var mm := MultiMesh.new()
  mm.transform_format = MultiMesh.TRANSFORM_3D
  mm.use_custom_data = true
  mm.mesh = shapes[index]
  mm.instance_count = data.size() >> 1
  for j in mm.instance_count:
   mm.set_instance_transform(j,data[j*2])
   mm.set_instance_custom_data(j,data[j*2+1])
  var batch := MultiMeshInstance3D.new()
  batch.multimesh = mm
  batch.visibility_range_end = 162
  district.add_child(batch)
 groups.clear()

func _box(x:float,y:float,z:float,w:float,h:float,d:float,c:Color,m:float=.3) -> void:
 _put(0,Vector3(x,y,z),Vector3(w,h,d),c,m)

func _rod(a:Vector3,b:Vector3,width:float,c:Color,m:float=.3) -> void:
 var axis := b-a
 _put(0,(a+b)*.5,Vector3(width,axis.length()+.025,width),c,m,Basis(Quaternion(UP,axis.normalized())))

func _ring(p:Vector3,r:float,w:float,c:Color) -> void:
 var last := p+Vector3.RIGHT*r
 for j in range(1,25):
  var angle := TAU*j/24
  var v := p+Vector3(cos(angle),sin(angle),0)*r
  _rod(last,v,w,c,.62)
  last=v

func _arch(y:float,z:float,r:float,rise:float,w:float,c:Color) -> void:
 for sign_x in [-1,1]:
  var prev := Vector3(sign_x*r,y,z)
  for j in range(1,9):
   var t := j/8.0
   var pt := Vector3(sign_x*r*(1.-t*t),y+rise*t,z)
   _rod(prev,pt,w,c,.62 if c==GOLD else .3)
   prev=pt

func _facade(bay:int,q:int) -> void:
 var peak := bay==0
 var h:float = [16.,21.,12.,15.,25.,22.][kind]+(6 if peak else -abs(bay)*2)+rng.randf_range(-.8,.8)
 if kind==3: h+=rng.randf_range(-4,4)
 var style := posmod(q+bay+kind,3)
 stone = WALL[kind].darkened(.12+.09*style)
 var trim := stone.lightened(.14+.04*style)
 _box(0,-.5,36.2,7.65,1,9.8,stone,0)
 _box(0,h*.5,37.8,8.05,h,6.6,stone,0)
 for k in 4:
  _box(0,.15+k*.28,33.3+.3*k,7.1,.3,4.-.6*k,trim if k==3 else stone,0)
 for y in [1.2,h-.6,h]:
  _box(0,y,37,8.1,.36,7.5,trim)
  _box(0,y+.22,37,8.14,.085,7.6,GOLD,.62)
 for side in [-1,1]:
  var x:float = side*3.22
  var tower := h+rng.randf_range(.5,2.8)
  _box(x,tower*.5,34.2,.87,tower,2.6,stone,0)
  _put(1,Vector3(x,h*.5,32.8),Vector3(.65,h,.65),trim)
  for y in [1.6,6.2,h-.8,tower]:
   _box(x,y,33.65,1.24,.42,2.65,trim)
   _box(x,y+.29,33.65,1.27,.13,2.7,GOLD,.62)
  _put(2,Vector3(x,tower+2.55,33.65),Vector3(1.45,4.8,1.45),SLATE)
  _put(2,Vector3(x,tower+5,33.65),Vector3(.23,1.8,.23),GOLD,.62)
  _put(3,Vector3(x,3.6,32.16),Vector3(.31,.85,.31),Color("e59756") if kind>=4 else light,1)
  for flute in range(-2,3):
   _box(x+.115*flute,4.,32.48+.023*flute*flute,.047,4.32,.052,SLATE)
  for tooth in range(-2,3):
   _box(x+tooth*.23,5.88,32.41,.15,.31,.19,GOLD,.62)
  for y in [2.97,4.23]: _box(x,y,32.48,.68,.19,1.24,GOLD,.62)
 var spring := minf(8.,h*.49)
 _box(0,spring*.5+.5,34.44,5.46,spring-.6,.2,INK)
 var rise := [4.4,3.15,5.1][style] as float
 _arch(spring,33.75,2.81,rise,.49,trim)
 _arch(spring,33.41,2.74,rise,.12,GOLD)
 if style==1:
  for s in [-1,1]:
   _rod(Vector3(s*3.1,spring+2.,33.1),Vector3(0,spring+4.7,33.1),.34,trim)
   _rod(Vector3(s*3.1,spring+2.3,33.),Vector3(0,spring+5.,33.),.1,GOLD,.62)
 elif style==2:
  for s in [-1,1]:
   _put(1,Vector3(2.56*s,spring*.5+.7,33.25),Vector3(.39,spring-1.,.39),SLATE)
   _put(2,Vector3(2.56*s,spring+1.,33.25),Vector3(.56,2.1,.56),GOLD,.62)
 _arch(spring,33.69,2.41,3.77,.18,SLATE)
 for k in range(-3,4):
  var tall := spring+3.32*sqrt(1.-absf(k)/3.4)-1.2
  var lit := kind!=3 and posmod(k*3+bay+q,7)!=0
  _box(k*.68,1.2+tall*.5,34.23,.56,tall,.17,light if lit else INK,.92 if lit else .3)
  _box(k*.68,1.2+tall*.5,34.06,.09,tall,.18,SLATE)
 if h>spring+7.7 and (peak or kind==4 or kind==5):
  var center := Vector3(0,(h+spring+3.7)*.5,33.92)
  _put(3,center+Vector3.BACK*.25,Vector3(4.9,4.9,.45),INK)
  _ring(center,2.48,.21,trim)
  _ring(center,2.22,.09,GOLD)
  var spokes := 8+style*4
  for j in spokes:
   var a := j*TAU/spokes
   var ray := Vector3(-sin(a),cos(a),0)
   _rod(center+ray*.42,center+ray*2.22,.095,GOLD,.62)
   _ring(center+ray*1.64,.55-style*.095,.079,trim)
   _put(3,center+ray*1.64,Vector3(.55,.75,.2),light,.9,Basis(Vector3.BACK,a))
  _put(3,center,Vector3(.84,.84,.4),GOLD,.62)
 elif h>spring+5.:
  for j in range(-2,3):
   var sill := spring+4.35
   var length := maxf(.55,h-sill-1.3-absi(j)*.4)
   _box(j*1.03,sill+length*.5,34.24,.64,length,.56,SLATE)
   _box(j*1.03,sill+length*.5,33.92,.31,length*.88,.12,light,.9)
 if kind in [0,1,5]:
  var roof := 10. if peak else 5.
  _put(2,Vector3(0,h+roof*.5,37),Vector3(7.72,roof,7.72),SLATE)
  _put(2,Vector3(0,h+roof,37),Vector3(.41,3.7,.41),GOLD,.62)
 match kind:
  0:
   if absi(bay)!=1: _lovers(bay)
   else:
    for j in 3:
     _put(1,Vector3(0,1.65+j*1.4,32.85),Vector3(2.95-j*.7,.35,2.95-j*.7),BONE)
     _put(1,Vector3(0,2.2+j*1.4,32.85),Vector3(.45,1.4,.45),GOLD,.62)
    _put(3,Vector3(0,5.68,32.85),Vector3(.7,1.6,.7),light,1)
  1: _opera(h,peak)
  2: _arbor(h)
  3: _books(h)
  4:
   _palace(h)
   _ring(Vector3(0,7.65,31.59),1.21,.098,GOLD)
   for i in 16:
    var a := TAU*i/16
    var ray := Vector3(cos(a),sin(a),0)
    var crest := Vector3(0,7.65,31.59)
    _rod(crest+ray*.84,crest+ray*(1.46+.27*(i%2)),.085,GOLD,.62)
   if style!=1:
    _put(4+style,Vector3(0,7.65,31.59),Vector3(.34,.35,.22),BONE,.44)
  5: _masks(h,q,bay)

func _lovers(bay:int) -> void:
 # The broken nimbus spans two funerary effigies reaching across a gap.
 _box(0,1.6,32.85,5.1,1.15,2.7,SLATE,0)
 _box(0,2.24,32.85,5.35,.24,2.92,BONE)
 _ring(Vector3(0,5.45,33.44),2.5,.16,GOLD)
 for s in [-1,1]:
  var marble := BONE if s==1 else Color("87a4a2")
  var hip := Vector3(1.26*s,4.23,32.45)
  var shoulder := Vector3(1.03*s,5.65,32.45)
  _put(2,hip-Vector3.UP*.32,Vector3(1.95,3.25,1.52),marble)
  _put(3,hip.lerp(shoulder,.54),Vector3(1.02,2.22,.91),marble,.3,Basis(Vector3.BACK,s*.16))
  _put(3,Vector3(.76*s,6.55,32.35),Vector3(.88,1.24,.94),marble,.3,Basis(Vector3.BACK,s*.45))
  _ring(Vector3(.83*s,6.72,32.98),.83,.07,GOLD)
  for j in 6:
   var t := j/5.
   _rod(shoulder,Vector3(s*(2.67-.7*t),7.8-t*3.4,32.94),.29,marble)
   _rod(hip,Vector3(s*(.55+t*1.49),2.4,32.02),.17,marble)
  var elbow := Vector3(.73*s,5.14,31.96)
  _rod(shoulder,elbow,.34,marble)
  _rod(elbow,Vector3(.12*s,5.72+.2*s*bay,31.93),.24,marble)
 for j in 20:
  var x := rng.randf_range(-2.4,2.4)
  var y := rng.randf_range(.17,.7)
  _put(1,Vector3(x,2.36+y*.5,31.6),Vector3(.14,y,.14),BONE)
  _put(3,Vector3(x,2.43+y,31.6),Vector3(.08,.24,.08),light,1)

func _opera(h:float,peak:bool) -> void:
 for level in [1.4,8.3,h-1.55]:
  _box(0,level,32.98,6.12,.47,3.28,ROSE)
  for rise in [.27,1.24]: _box(0,level+rise,31.43,6.18,.13,.19,GOLD,.62)
  for j in range(-9,10):
   _put(3,Vector3(j*.32,level+.76,31.46),Vector3(.18,1.06,.18),GOLD,.62)
 for s in [-1,1]:
  for j in 9:
   var x := .16+j*.32
   var end := Vector3(s*(1.82+.12*j),4.8,32.58)
   var cloth := ROSE.darkened(.18 if j%2==0 else .46)
   _rod(Vector3(x*s,8.3,32.67),end,.45,cloth)
   _rod(end,Vector3((1.25+.2*j)*s,1.58,32.71),.45,cloth)
   _put(3,end,Vector3(.54,.35,.55),GOLD,.62)
 if peak:
  _put(3,Vector3(0,h+1,37),Vector3(7.82,7.8,7.82),GOLD,.62)
 for j in range(-5,6):
  var length := 1.32+.88*cos(j*.9)
  _rod(Vector3(j*.42,8.2,31.92),Vector3(j*.42,8.2-length,31.92),.055,GOLD)
  _put(3,Vector3(j*.42,8.-length,31.92),Vector3(.23,.59,.23),light,1)

func _arbor(h:float) -> void:
 _box(0,h+.93,36.5,7.74,1.63,8.9,stone,0)
 for j in 13:
  var length := rng.randf_range(1.,5.)
  _put(2,Vector3(rng.randf_range(-3.2,3.2),h-length*.5,32.65),Vector3(1.,length,1.),stone,.3,Basis(Vector3.RIGHT,PI))
 for s in [-1,1]:
  var prev := Vector3(s*2.2,0,32)
  for j in 1+24:
   var t := j/24.
   var pt := Vector3(s*(2.47*(1.-pow(t,5.))+.28*sin(j)),.35+9.*t,32.1+.37*cos(j))
   _rod(prev,pt,.32,Color("493629"))
   prev=pt
   for k in 3:
    var bud := pt+Vector3(rng.randf_range(-.62,.62),rng.randf_range(-.48,.48),-.19)
    _put(3,bud,Vector3(.8,.35,.39),LEAF.darkened(rng.randf()*.45),.3,Basis(Vector3.BACK,rng.randf_range(-1.,1.)))
    if k==0:
     for l in 5:
      var a := TAU*l/5
      _put(3,bud+Vector3(.15*cos(a),.15*sin(a),-.21),Vector3(.32,.32,.22),ROSE.lightened(.065*l))
     _put(3,bud+Vector3(0,0,-.33),Vector3(.16,.16,.13),Color("ff6355"),1)

func _books(h:float) -> void:
 for j in range(-3,4):
  var top := h+rng.randf_range(-2.,6.)
  _rod(Vector3(j*.82,h-3,33.62),Vector3(j*.94+rng.randf_range(-.94,.94),top,33),.48,INK)
 for j in 7:
  var y := 1.33+j*.97
  _box(0,y,33.1,5.74,.17,1.23,Color("38231f"))
  for k in range(-9,10):
   if rng.randf()<.17: continue
   var height := rng.randf_range(.48,.86)
   var x := k*.283
   var spine:Color = [Color("81382e"),Color("82573b"),INK,Color("364953")][rng.randi()%4]
   _box(x,y+.08+height*.5,33,.26,height,.75,spine)
   _box(x,y+.22,32.61,.25,.04,.04,GOLD,.6)
 for j in 18:
  var x := rng.randf_range(-2.7,2.7)
  var height := rng.randf_range(.4,2.3)
  _put(3,Vector3(x,.77,31.95),Vector3(.68,.56,.61),INK)
  _put(2,Vector3(x,.83+height*.26,31.93),Vector3(.51,height*.66,.49),light.darkened(.26),1,Basis(Vector3.BACK,rng.randf_range(-.38,.38)))
  _put(3,Vector3(x,1.+height*.11,31.72),Vector3(.19,height*.39,.2),Color("ffbe4f"),1)
  _put(3,Vector3(x,1.4+height*1.6,31.68),Vector3(.06,.13,.06),light,1)
  _put(0,Vector3(x,rng.randf_range(1.,10.),31.87),Vector3(.36,.025,.54),BONE.darkened(rng.randf()*.55),.3,Basis.from_euler(Vector3(j,j*.8,j*.45)))

func _palace(h:float) -> void:
 for j in range(-3,4):
  _box(j*1.08,h+1,34.18,.74,2.,1.7,stone,0)
  _put(2,Vector3(j*1.08,h+3,34.18),Vector3(.74,3,.74),GOLD,.62)
 for tier in 5:
  var w := 5.3-tier*.78
  _box(0,8.6-tier*1.27,32.82,w,1.65,1.16,SLATE,.61)
  _box(0,7.8-tier*1.27,32.17,w,.14,.26,GOLD,.62)
  for s in [-1,1]:
   _put(3,Vector3(s*(w*.5-.28),8.44-tier*1.27,32.19),Vector3(.29,.29,.25),GOLD,.62)
 _put(3,Vector3(0,7.65,32.03),Vector3(2.44,2.44,.76),GOLD,.62)
 _put(3,Vector3(0,7.65,31.81),Vector3(1.62,1.62,.46),INK)
 for s in [-1,1]:
  _rod(Vector3(s*2.7,1.3,31.79),Vector3(-s*2.65,11.,31.79),.16,GOLD,.62)
  _put(2,Vector3(-s*2.95,11.62,31.79),Vector3(.69,2.2,.46),BONE,.6,Basis(Vector3.BACK,s*.5))

func _masks(h:float,q:int,bay:int) -> void:
 var y := 6.25+.67*sin(q+bay)
 var style := posmod(q+bay,3)
 var center := Vector3(0,y,33.34)
 var tilt := Basis(Vector3.BACK,.17*sin(2.*bay+q))*Basis(Vector3.RIGHT,-.12)
 var marble:Color = [Color("c5bda6"),Color("a8b2ad"),Color("d3c3a6")][style]
 _put(3,center+Vector3.BACK*.26,Vector3(5.42,7.39,.84),INK)
 _put(4+style,center,Vector3(.97+.04*style,1.06,.92),marble,.44,tilt)
 for s in [-1,1]:
  var prev := center+UP*3.69
  for i in range(1,29):
   var a := PI*i/28.
   var pt := center+Vector3(s*2.71*sin(a),3.69*cos(a),-.13)
   _rod(prev,pt,.13,GOLD,.62)
   if i<10:
    var ray := Vector3(s*sin(a),cos(a),0)
    _put(2,pt+ray*.61,Vector3(.25,1.35+.68*(i%2),.18),GOLD,.62,Basis(Vector3.BACK,-s*a))
   elif i>14:
    _put(3,pt,Vector3(.21,.65,.22),GOLD,.62,Basis(Vector3.BACK,s*(a-1.05)))
   prev=pt
  for j in 3:
   var x:float = s*(2.28+.22*j)
   var bottom := 1.86+.5*j+.4*style
   _rod(Vector3(x,h-1.,32.88),Vector3(x,bottom,32.88),.045,GOLD,.62)
   _put(2,Vector3(x,bottom,32.88),Vector3(.24,1.07,.24),GOLD,.62,Basis(Vector3.RIGHT,PI))

func _hill(x:float,y:float) -> float:
 return exp(-x*x-y*y)

# Continuous relief with cavity shading baked into the eyelids and lips.
func _carve(grief:float) -> ArrayMesh:
 var st := SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 const W = 80
 const H = 112
 for row in H+1:
  var v := (row/float(H)*2.-1.)*.999
  var y := v*3.
  var width := sqrt(1.-v*v)*(2.16+.18*v-.27*smoothstep(.2,.77,-v))
  for col in W+1:
   var u := col/float(W)*2.-1.
   var x := absf(u)*width
   var d := 1.23*sqrt((1.-u*u)*(1.-v*v))
   var ex := (x-.91)/.62
   var eye := y-.31+.16*ex+.09*ex*ex
   var socket := _hill(ex,eye/.43)
   var lid := _hill(ex*1.08,(eye+.09-.1*ex*ex)/.102)
   var brow := y-1.02+.31*ex+.15*ex*ex
   d+=.29*_hill(ex*.8,brow/.23)-.38*socket-.19*lid
   d+=.21*_hill(ex*1.14,(eye-.08)/.2)+.1*_hill(ex,(eye+.24)/.11)
   d-=.11*_hill((x-.18-.08*y)/.085,(y-1.18)/.53)
   d+=.28*_hill((x-1.21)/.64,(y+.42)/.43)-.18*_hill((x-1.42)/.4,(y+1.18)/.58)
   var nostril := _hill((x-.32)/.145,(y+.86-.12*x)/.095)
   d+=.46*_hill(x/.27,(y+.05)/.94)+.56*_hill(x/.32,(y+.66)/.28)
   d+=.29*_hill((x-.4)/.17,(y+.74)/.18)-.24*nostril
   d-=.11*_hill((x-.55+.38*(y+.8))/.09,(y+1.23)/.53)
   var mx := x/.83
   var lip := y+1.52+.32*mx*mx+.041*cos(11.*x)
   var gap := grief*maxf(.04,1.-mx*mx)
   var mouth := _hill(mx*mx,lip/(.065+gap))
   d+=.18*_hill(mx,(y+1.46)/.57)-.35*mouth
   d+=.17*_hill(mx*mx,(lip-gap-.11)/.105)+.23*_hill(mx*mx,(lip+gap+.16)/.14)
   d+=.31*_hill(x/.72,(y+2.48)/.34)
   var tear := _hill((x-.69-.044*sin(6.*y))/.046,(y+.57)/.75)*smoothstep(-.22,.02,-y)
   var ao := clampf(1.-.79*socket-.96*lid-.98*mouth-.88*nostril-.62*tear,.015,1.)
   st.set_color(Color(ao,ao,ao))
   st.set_uv(Vector2(u*width,y))
   st.add_vertex(Vector3(u*width,y,-d))
   if col and row:
    var k := row*(W+1)+col
    for idx in [k-W-2,k-W-1,k,k-W-2,k,k-1]:st.add_index(idx)
 st.generate_normals()
 return st.commit()
