extends Node3D
## The Cinder Company. Local +Z faces into the clearing at every station.
const U = Vector3.UP
const X = Vector3.RIGHT
const Z = Vector3.BACK
const O = Vector3.ZERO
const TIMBER = Color("583827")
const IRON = Color("373745")
const STEEL = Color("a4a7af")
const BRASS = Color("ca9446")
const WINE = Color("882131")
const FLAX = Color("d4ac78")
const COAL = Color("20191b")
const LIT = Color("ffad42")
var dice := RandomNumberGenerator.new()
var frame := Transform3D.IDENTITY
var batch := SurfaceTool.new()
var body := StaticBody3D.new()
var blaze: OmniLight3D
var time := 0.0

const NOISE = """
float hash(vec2 x){vec3 p=fract(x.xyx*.1031);p+=dot(p,p.yzx+33.33);return fract((p.x+p.y)*p.z);}
float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);}
float fb(vec2 p){return .52*n(p)+.28*n(p*2.13)+.14*n(p*4.4)+.06*n(p*9.1);}
"""
const SOIL = """
shader_type spatial;
varying vec2 earth;
void vertex(){earth=VERTEX.xz;}
""" + NOISE + """
void fragment(){
 vec2 p=earth;float r=length(p);float grain=fb(p*41.);float grit=n(p*122.);
 float mud=fb(p*.85)+.34*(grain-.5);float patch=fb(p*.27+mud);
 float track=abs(r-9.+.32*(mud-.5));float lane=abs(sin(atan(p.y,p.x)*4.))*r*.25;
 float moss=smoothstep(.44,.69,patch+.15*mud)*smoothstep(.65,1.9,min(track,lane))*smoothstep(3.,6.,r);
 vec3 c=mix(vec3(.027,.019,.019),vec3(.21,.135,.077),mud);
 c=mix(c,vec3(.039,.063,.041),moss);
 c*=.52+.73*grain+.4*grit;
 float rut=min(abs(track-.68),abs(track-.51));
 c*=.64+.36*smoothstep(.025,.086,rut);
 c*=.23+.77*smoothstep(1.,3.5,r+mud-.5);
 float wet=1.-smoothstep(.29,.42,mud+.14*patch);
 ALBEDO=c*(1.-wet*.48);ROUGHNESS=.92-.48*wet;SPECULAR=.25;
 NORMAL_MAP=vec3(.5+.34*(grain-.5),.5+.22*(grit-.5),1.);
}
"""
const INK = """
shader_type spatial;
render_mode cull_disabled;
varying vec3 pt;
void vertex(){pt=VERTEX;}
""" + NOISE + """
void fragment(){
 if(!FRONT_FACING){NORMAL=-NORMAL;}
 vec2 q=pt.xz+pt.y*vec2(.67,.87);
 float s=fb(q*3.4);float scratch=n(q*vec2(110.,20.));
 vec3 c=COLOR.rgb;
 ALBEDO=c*(.49+.7*s+.36*scratch)*mix(.45,1.,smoothstep(0.,.38,pt.y));
 ROUGHNESS=.87-.39*step(.28,c.b);
 if(c.r>.99 && c.b<.09){EMISSION=c*4.;}
}
"""

func _ready() -> void:
 dice.seed=76341
 add_child(body)
 var floor_mesh=PlaneMesh.new()
 floor_mesh.size=Vector2(160,160)
 _display(floor_mesh,SOIL,"Churned earth")
 _disc(26.,-.25,.5)
 _disc(1.6,.48,.96)
 batch.begin(Mesh.PRIMITIVE_TRIANGLES)
 batch.set_smooth_group(-1)
 _firepit()
 for i in 16:
  var angle=i*TAU/16
  frame=Transform3D(Basis(U,angle),-Z.rotated(U,angle)*23.4)
  if i%4==2:
   _wagon()
   _block(Vector3(0,1,0),Vector3(4.4,2,2.5))
  else:
   _tent(i)
   _block(Vector3(0,1,-1),Vector3(5.3,2,2.6))
  if i%4==0:
   _table(i%8==0)
   _block(Vector3(0,.5,1.95),Vector3(4,1,2.1))
  elif i%4==1:
   _armour()
   _block(Vector3(-1.6,1,1.95),Vector3(1,2,.8))
  _standard(i)
  _lantern(Vector3(2.48,1.68,1.96))
  _barrel(Vector3(2.92,0,.94))
 frame=Transform3D.IDENTITY
 _woods()
 _keep()
 batch.generate_normals()
 _display(batch.commit(),INK,"The Cinder Company")
 batch.clear()
 _effects()
 _night.call_deferred()

# Chapter zero's default is sunset. Use the external rig's own lunar pass,
# without creating a second environment or altering the chapter number.
func _night() -> void:
 for sibling in get_parent().get_children():
  if sibling.get_script()!=preload("res://sky.gd") or sibling.chapter!=0: continue
  for node in sibling.get_children():
   if node is WorldEnvironment:
    var env:Environment=node.environment
    env.sky.sky_material.set_shader_parameter("scene_id",1)
    env.ambient_light_color=Color("849ed4")
    env.ambient_light_energy=.48
    env.fog_light_color=Color("6488af")
    env.fog_light_energy=.46
    env.fog_density=.007
    env.glow_intensity=.66
   elif node is DirectionalLight3D:
    node.light_color=Color("a4ccff")
    node.light_energy=1.85 if node.name=="CelestialKey" else .29

func _display(mesh:Mesh,code:String,label:String) -> MeshInstance3D:
 var m=MeshInstance3D.new()
 var mat=ShaderMaterial.new()
 mat.shader=Shader.new()
 mat.shader.code=code
 m.name=label
 m.mesh=mesh
 m.material_override=mat
 add_child(m)
 return m

func _disc(radius:float,y:float,h:float):
 var c=CollisionShape3D.new()
 var d=CylinderShape3D.new()
 d.radius=radius
 d.height=h
 c.shape=d
 c.position=U*y
 body.add_child(c)

func _block(p:Vector3,size:Vector3):
 var c=CollisionShape3D.new()
 var b=BoxShape3D.new()
 b.size=size
 c.shape=b
 c.transform=frame*Transform3D(Basis.IDENTITY,p)
 body.add_child(c)

func _rand(a:float,b:float)->float:
 return dice.randf_range(a,b)

func _tri(a:Vector3,b:Vector3,c:Vector3,col:Color):
 batch.set_color(col.srgb_to_linear())
 batch.add_vertex(frame*a)
 batch.add_vertex(frame*b)
 batch.add_vertex(frame*c)

func _quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color):
 _tri(a,b,c,col)
 _tri(c,d,a,col)

func _rod(a:Vector3,b:Vector3,r:float,col:Color,t:float=-1.,sides:int=7):
 var axis=(b-a).normalized()
 var v=axis.cross(X if absf(axis.x)<.9 else Z).normalized()
 if t<0: t=r
 for k in sides:
  var w=v.rotated(axis,TAU/sides)
  _tri(a+r*v,b+t*v,a+r*w,col)
  if t>0:
   _tri(b+t*v,b+t*w,a+r*w,col)
   _tri(b,b+t*w,b+t*v,col)
  v=w

func _box(p:Vector3,size:Vector3,col:Color):
 var a=X*size.x*.5
 var b=U*size.y*.5
 var c=Z*size.z*.5
 for j in 3:
  for signum in [-1,1]:
   var h=p+c*signum
   _quad(h-a-b,h+a-b,h+a+b,h-a+b,col)
  var temp=a
  a=b
  b=c
  c=temp

func _lamp(p:Vector3,reach:float,power:float)->OmniLight3D:
 var l=OmniLight3D.new()
 l.position=frame*p
 l.light_color=Color("ff893d")
 l.omni_range=reach
 l.light_energy=power
 l.omni_attenuation=1.22
 add_child(l)
 return l

func _lantern(p:Vector3):
 _rod(p-U*p.y,p+U*.45,.065,TIMBER)
 p+=Z*.25
 _rod(p+U*.42-Z*.36,p+U*.42+Z*.1,.045,IRON)
 _rod(p-U*.18,p+U*.18,.132,LIT)
 for j in 4:
  var w=X.rotated(U,j*PI/2)*.136
  _rod(p+w-U*.2,p+w+U*.2,.018,IRON)
 _rod(p+U*.16,p+U*.41,.2,IRON,.036)
 _rod(p-U*.23,p-U*.16,.13,BRASS,.18)
 _lamp(p+Z*.18,6.6,5.)

func _firepit():
 blaze=_lamp(U*.79,17.,17.)
 for i in 22:
  var center=Z.rotated(U,i*TAU/22)*1.37
  var h=_rand(.22,.42)
  var lean=center*.046*sin(i*17.)+center.cross(U)*.042
  _rod(center-U*.02,center+lean+U*h*.83,.226,Color("696066").darkened(_rand(0,.38)),.16+.035*cos(i*6.9),6)
 for i in 110:
  var p=X.rotated(U,_rand(0,TAU))*_rand(.18,1.12)
  _rod(p,p+U*_rand(.08,.24),.13,Color("ff5c1c") if i%3==0 else COAL,.08,5)
 for i in 14:
  var v=Z.rotated(U,i*TAU/14)
  var a=v*1.12+U*.22
  var b=-v*.32+U*_rand(.32,.55)+v.cross(U)*.33
  _rod(a,b,.134,COAL,.081,9)
  _rod(a,a-v*.042,.117,TIMBER)
  for j in 3:
   var offset=v.cross(U)*_rand(-.095,.095)+U*.102
   _rod(a.lerp(b,_rand(.1,.45))+offset,a.lerp(b,.72)+offset,.009,LIT,.001)
 # Angle the rail into the gap between the seated pair in the opening wide.
 var saved=frame
 frame=frame.rotated_local(U,-.36)
 _kettle()
 frame=saved

# The whole rig sits inside the old stone ring. Keep the crossbar below eye level.
func _kettle():
 var rail=U*1.54
 _rod(rail-X*1.34,rail+X*1.34,.038,IRON)
 for side in [-1,1]:
  var joint=rail+X*side*1.14
  for foot in [-1,1]:
   _rod(X*side*1.14+Z*foot*.47,joint+U*.13-Z*foot*.04,.049,TIMBER,.036)
  for j in 3:
   var tie=joint-U*(.035+j*.026)
   _rod(tie,tie+U*.022,.082,FLAX)
  var lug=U*1.03+X*side*.411
  _rod(lug-Z*.052,lug+Z*.052,.05,BRASS)
  _rod(lug,U*1.36+X*side*.24,.021,IRON)
  _rod(U*1.36+X*side*.24,rail,.021,IRON)
 _rod(U*.67,U*.81,.235,COAL,.438,16)
 _rod(U*.81,U*1.055,.438,IRON,.39,16)
 _rod(U*1.055,U*1.094,.39,COAL,.428,16)
 _rod(U*1.094,U*1.12,.44,Color("996139"),.44,16)
 _rod(U*1.12,U*1.124,.396,Color("482119"),.396,16)
 _rod(U*1.11+Z*.16,U*1.39+Z*.45-X*.11,.022,TIMBER)

func _barrel(p:Vector3):
 _rod(p,p+U*.49,.36,TIMBER,.44,12)
 _rod(p+U*.49,p+U,.44,TIMBER,.36,12)
 for y in [.09,.39,.63,.92]:
  _rod(p+U*y,p+U*(y+.05),.395 if y<.2 or y>.8 else .45,IRON,.39 if y<.2 or y>.8 else .45,12)

func _tent(i:int):
 var h=4.65 if i%4==0 else _rand(3.1,3.9)
 var cloth=[WINE,Color("8a7762"),Color("46465a"),Color("627176")][i%4]
 for side in [-1,1]:
  var peak=U*h
  var foot=X*side*2.82
  var edge=foot+U*1.03
  _quad(foot-Z*2,edge-Z*2,edge+Z*1.45,foot+Z*1.45,cloth.darkened(.34))
  for k in 9:
   var a=Z*(-2+k*.4)
   var b=a+Z*.4
   var mid=edge*.51+peak*.49-U*.27
   var dye=cloth.darkened(_rand(0,.15)) if k!=8 else BRASS
   _quad(peak+a,peak+b,mid+b,mid+a,dye)
   _quad(mid+a,mid+b,edge+b,edge+a,dye)
   _tri(edge+a,edge+b,edge+(a+b)*.5-U*.28,dye)
   if k%4==0:
    _rod(peak+a,mid+a,.024,TIMBER)
    _rod(mid+a,edge+a,.024,TIMBER)
    _rod(edge+a,foot*1.32+a,.019,FLAX)
  _tri(peak-Z*2,edge-Z*2,foot-Z*2,cloth)
  _tri(peak-Z*2,foot-Z*2,-Z*2,cloth)
  var f=Z*1.43
  var gathered=X*side*1.98+U*1.14+f+Z*.16
  var hem=X*side*1.65+f
  _tri(peak+f,edge+f,gathered,cloth.darkened(.19))
  _quad(gathered,edge+f,foot+f,hem,cloth.darkened(.32))
  _rod(peak+f,gathered,.038,BRASS)
  _rod(gathered,hem,.032,BRASS)
  _rod(gathered,edge+f,.046,FLAX)
  _rod(gathered,gathered-U*.39+X*side*.16,.02,FLAX)
  _rod(foot+f,edge+f,.068,TIMBER)
  var cot=X*side*1.23-Z*.62
  _box(cot+U*.41,Vector3(.85,.16,2.16),TIMBER)
  _box(cot+U*.54,Vector3(.82,.16,2.1),FLAX)
  _box(cot+U*.64+Z*.36,Vector3(.86,.11,1.31),cloth)
  _box(cot+U*.7-Z*.74,Vector3(.67,.18,.36),FLAX)
  var roll=cot+U*.82+Z*(.68+.06*sin(i+side))
  _rod(roll-X*.38,roll+X*.38,.143,Color("998267"),.143,10)
  for x in [-.26,.23]:
   _rod(roll+X*x,roll+X*(x+.048),.151,TIMBER,.151,10)
  _box(cot+U*.58+Z*.94,Vector3(.865,.31,.085),cloth)
  _box(cot+U*.5+Z*.985,Vector3(.865,.036,.01),FLAX)
  for z in [-.83,.83]: _box(cot+U*.19+Z*z,Vector3(.75,.38,.1),TIMBER)
 _rod(U*h-Z*2.2,U*h+Z*1.76,.092,TIMBER)
 _lamp(U*1.32-Z*.27,4.,2.3+.9*cos(i*2.4))

func _standard(i:int):
 var p=-X*3.47+Z*1.88
 var h=5.5 if i%2==0 else 4.35
 _rod(p,p+U*h,.074,TIMBER,.05)
 p+=U*h
 _rod(p,p+U*.58,.13,BRASS,0)
 _rod(p-X*.84,p+X*.84,.045,BRASS)
 for side in [-1,1]:
  var a=X*side*.66
  _quad(p,p+a,p+a-U*2.83,p-U*2.18,WINE)
  _rod(p+a,p+a-U*2.83,.025,BRASS)
  var crest=p+Z*.028-U*1.17
  _tri(crest-U*.14,crest+X*side*.49+U*.54,crest+X*side*.34,FLAX)
  _tri(crest+U*.41,crest+X*side*.105,crest-U*.73,BRASS)
 var last=p
 if i%2: return
 for k in 12:
  var t=(k+1)/12.
  var end=p+X*8.50*t+Z*.31*t-U*(1.15*t+1.15*sin(PI*t))
  _rod(last,end,.017,TIMBER)
  _tri(last,end,(last+end)*.5-U*_rand(.55,.96)+Z*.22,WINE if k%2 else BRASS)
  last=end

func _table(war:bool):
 var p=Z*2.03
 for i in 5:
  _box(p+U*.92+Z*(i-2)*.23,Vector3(3.87,.12,.222),TIMBER.lightened(i*.025))
 for side in [-1,1]:
  for j in [-1,1]:
   _box(p+X*side*1.58+Z*j*.4+U*.43,Vector3(.14,.86,.14),TIMBER)
  var base=p+X*side*1.66+U*.98
  var wick=base+U*(.31+.09*side)
  _rod(base,base+U*.06,.126,BRASS,.075)
  _rod(base+U*.06,wick,.052,FLAX)
  _rod(wick,wick+U*.119+X*.018,.035,LIT,0)
 p+=U*.985
 _lamp(p+U*.86,4.2,3.6)
 if war:
  var sash=p-X*1.03+Z*.598
  _box(sash-Z*.099,Vector3(.55,.016,.235),WINE)
  _box(sash-U*.25,Vector3(.55,.51,.045),WINE)
  _box(sash+Z*.025-U*.433,Vector3(.55,.024,.012),BRASS)
  var ink=p+X*1.6+Z*.31
  _rod(ink,ink+U*.14,.106,IRON,.068)
  _rod(ink+U*.14,ink+U*.17,.08,BRASS)
  var tip=ink+U*.53+X*.22
  _rod(ink+U*.14,tip,.011,FLAX)
  _tri(ink+U*.25+X*.06,tip,tip-U*.18-X*.155,FLAX)
  _box(p,Vector3(2.75,.018,.99),FLAX)
  for i in 2:
   _rod(p+X*(i*2.74-1.37)-Z*.53+U*.065,p+X*(i*2.74-1.37)+Z*.53+U*.065,.074,FLAX)
  var a=p+U*.013-X*1.26
  for i in 22:
   var b=p+U*.014+X*(i*.11-1.2)+Z*_rand(-.23,.26)
   _rod(a,b,.014,COAL)
   a=b
   if i%3==0:
    _rod(a,a+U*.29,.018,IRON)
    _tri(a+U*.29,a+U*.18,a+U*.24+X*.14,WINE if i<10 else IRON)
 else:
  _box(p-U*.52+Z*.89,Vector3(3.65,.12,.41),TIMBER)
  for x in [-1.38,1.38]: _box(p-U*.76+Z*.89+X*x,Vector3(.14,.45,.38),TIMBER)
  for i in 6:
   var plate=p+X*(i*.54-1.35)+Z*(.21+.073*cos(i*4.))
   _rod(plate,plate+U*.086,.132,TIMBER,.216,14)
   _rod(plate+U*.086,plate+U*.09,.19,Color("8d4524") if i!=2 else COAL,.19,14)
   if i%2:
    _rod(plate+U*.09,plate+U*.17,.131,Color("cd843e"),.08)
   else:
    _rod(plate+U*.095,plate+U*.125+X*.215+Z*.109,.013,STEEL)
   var mug=p+X*(i*.51-1.25+.15*sin(i*4.))-Z*.3
   if i==3:
    _rod(mug,mug+U*.36,.14,Color("755236"),.166)
    _rod(mug+U*.36,mug+U*.48,.166,TIMBER,.072)
    _rod(mug+U*.48,mug+U*.59,.072,BRASS,.086)
   else:
    _rod(mug,mug+U*.213,.088,STEEL,.095)
    _rod(mug+U*.213,mug+U*.216,.08,COAL)
    for h in [.046,.166]: _rod(mug+U*h,mug+U*h+X*.15,.015,STEEL)
    _rod(mug+U*.046+X*.15,mug+U*.166+X*.15,.015,STEEL)

func _armour():
 var p=-X*1.6+Z*1.97
 _rod(p,p+U*1.96,.075,TIMBER)
 _rod(p+U*1.42-X*.49,p+U*1.42+X*.49,.076,TIMBER)
 _rod(p+U*.78,p+U*1.43,.225,STEEL,.39,10)
 _rod(p+U*1.43,p+U*1.58,.39,IRON,.15,10)
 _rod(p+U*1.63,p+U*1.96,.188,STEEL,.199,12)
 _rod(p+U*1.96,p+U*2.11,.199,STEEL,.074,12)
 _box(p+U*1.84+Z*.185,Vector3(.31,.054,.063),COAL)
 _box(p+U*1.86+Z*.221,Vector3(.035,.28,.033),BRASS)
 for i in 4:
  _rod(p+U*(.54+i*.112),p+U*(.648+i*.112),.316-i*.012,IRON,.275-i*.012)
 for side in [-1,1]:
  for i in 3:
   var a=p+U*(1.15+i*.12)+X*side*(.45-i*.026)
   _rod(a,a+U*.145,.21,STEEL,.11)
  var b=p+X*side*.73
  _rod(b,b+U, .054,STEEL,.065,4)
  _rod(b+U-X*.2,b+U+X*.2,.04,BRASS)
  _rod(b+U,b+U*1.36,.044,TIMBER)

func _wagon():
 _box(U*.73,Vector3(3.96,.2,1.73),TIMBER)
 for side in [-1,1]:
  for k in 4:
   _box(U*(.93+.19*k)+Z*side*.85,Vector3(3.94,.176,.08),TIMBER.lightened(k*.04))
   _box(U*(.93+.19*k)+X*side*1.94,Vector3(.08,.176,1.67),TIMBER)
  for j in [-1,1]:
   var p=U*.68+X*j*1.34+Z*side*1.02
   _rod(p,p+Z*side*.18,.154,IRON)
   _box(p-Z*side*.11+U*.51,Vector3(.14,1.04,.11),IRON)
   for k in 14:
    var a=p+X.rotated(Z,k*TAU/14)*.62
    var b=p+X.rotated(Z,(k+1)*TAU/14)*.62
    _rod(a,b,.079,IRON)
    _rod(p,a,.038,TIMBER)
 for k in 14:
  var a=U*1.54+Z.rotated(-X,k*PI/14)*.91
  var b=U*1.54+Z.rotated(-X,(k+1)*PI/14)*.91
  _quad(a-X*1.94,a+X*1.94,b+X*1.94,b-X*1.94,FLAX.darkened(.23))
  for j in [-1.94,-.96,0,.96,1.94]: _rod(a+X*j,b+X*j,.043,TIMBER)

func _woods():
 # Keep a gap between the black firs for the north citadel and moon.
 for i in 326:
  var angle=_rand(.48,TAU-.53)
  var p=-Z.rotated(U,angle)*_rand(28,74)
  var h=_rand(6.,19.)
  var crown=p+U*h+X*_rand(-1,1)
  _rod(p,crown,.024*h,Color("2a1e20"),.025,5)
  for j in 8:
   var t=.19+j*.088
   var hub=p.lerp(crown,t)
   var radius=(1.15-t)*h*.207
   var col=Color("162727").lightened(_rand(0,.056))
   for k in 8:
    var a=hub+X.rotated(U,k*PI*.25+j)*radius
    var b=hub+X.rotated(U,(k+1)*PI*.25+j)*radius
    _tri(a,hub+U*h*.21,b,col)
    _tri(a,hub+U*h*.14,hub+((a+b)*.5-hub)*_rand(1.07,1.41)-U*_rand(.16,.94),col)
 for i in 1850:
  var p=Z.rotated(U,_rand(0,TAU))*_rand(23.2,34)
  var shade=Color("54532c").darkened(_rand(0,.59))
  for k in 5:
   var a=X.rotated(U,k*2.4)
   _tri(p+a*.09,p+a*.15,p+a*_rand(.18,.47)+U*_rand(.14,.62),shade)
 for i in 2200:
  var p=Z.rotated(U,_rand(0,TAU))*_rand(2,26)+U*.007
  var a=Z.rotated(U,_rand(0,TAU))*_rand(.023,.109)
  var b=a.cross(U)*.42
  _quad(p-a,p+b,p+a,p-b,Color("a8642d").darkened(_rand(.04,.76)))

func _keep():
 var stone=Color("363441")
 for i in 19:
  var p=Vector3((i-10)*4,0,-65-_rand(0,7))
  var h=7+maxf(0.,1.-absf(i-8)*.115)*7
  _rod(p,p+U*h,7.,stone,3.9,6)
  if i%2==0: continue
  var f=p+U*(h-2.)
  var height=_rand(6,11) if i!=9 else 16.
  _box(f+U*height*.5,Vector3(7.,height,6.),stone)
  for j in 8:
   _box(f+U*(height+.43)+X*(j-.5*7)*.91+Z*2.81,Vector3(.55,1.,.74),stone)
  for side in [-1,1]:
   var base=f+X*side*2.81+Z*2.5
   var top=base+U*(height+_rand(1.,5.))
   _rod(base,top,1.53,stone,1.41,10)
   _rod(top-U*.83,top,1.45,stone,1.78,10)
   _rod(top,top+U*_rand(4.,9.),1.86,COAL,0,10)
   for j in 4:
    var a=top-U*(1.63+j*2.1)
    _box(a+Z*1.41,Vector3(.21,.98,.16),LIT if dice.randf()<.46 else COAL)

const UPDRAFT = """
void vertex(){MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],vec4(0.,1.,0.,0.),vec4(cross(INV_VIEW_MATRIX[0].xyz,vec3(0,1,0)),0.),MODEL_MATRIX[3]);}
"""
const SMOKE = """
shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
""" + NOISE + UPDRAFT + """
void fragment(){
 float y=1.-UV.y;
 float t=TIME*.54;
 vec2 uv=vec2(UV.x*5.,y*4.-t);
 float eddy=fb(uv);
 float x=UV.x-.46-.18*y*y-(eddy-.5)*(.14+.44*y);
 float cloud=fb(uv*2.3+eddy);
 float veil=1.-smoothstep(.005,.085+.26*y,abs(x));
 ALPHA=veil*smoothstep(.0,.12,y)*(1.-smoothstep(.32,1.,y))*smoothstep(.22,.74,cloud)*.34;
 ALBEDO=mix(vec3(.88,.46,.24),vec3(.21,.244,.31),smoothstep(.0,.49,y));
}
"""
const FIRE = """
shader_type spatial;
render_mode unshaded,cull_disabled,blend_add,depth_draw_never;
""" + NOISE + UPDRAFT + """
void fragment(){
 vec2 p=vec2(UV.x*2.-1.,1.-UV.y);float y=p.y;
 float t=TIME*1.42+MODEL_MATRIX[3].x*8.;
 float heat=fb(vec2(p.x*3.,y*3.-t));
 p.x+=(heat-.5)*(.5+y)+.16*y*sin(8.*y-t*2.);
 float edge=fb(vec2(p.x*7.,y*4.-t*1.75)+heat);
 float flame=1.-abs(p.x)*1.31-y*1.56+(edge-.51)*1.64+(heat-.5)*.95;
 float mask=smoothstep(.015,.16,flame)*smoothstep(0.,.16,y)*(1.-smoothstep(.84,1.,y));
 ALBEDO=mix(vec3(1.9,.076,.006),vec3(3.,1.62,.24),smoothstep(.23,.96,flame));
 ALPHA=(.74*mask+.11*exp(-3.*length(vec2(p.x,y*2.))))*(1.-smoothstep(.78,1.,abs(UV.x*2.-1.)));
}
"""
const DRIFT = """
shader_type spatial;
render_mode unshaded,cull_disabled,blend_add,depth_draw_never;
varying float leaf;
void vertex(){
 leaf=INSTANCE_CUSTOM.y;
 float k=INSTANCE_CUSTOM.x;float kind=INSTANCE_CUSTOM.y;
 float t=fract(TIME*INSTANCE_CUSTOM.z+k);vec3 p=MODEL_MATRIX[3].xyz;
 float size=INSTANCE_CUSTOM.w*sin(t*3.141593);
 if(kind<.3){p.y+=t*(1.3+2.6*k);p.x+=.22*sin(k*351.+t*9.)+t*t;}
 else if(kind<.7){p.y+=.74*sin(t*6.283);p.x+=sin(t*6.283+k*100.);}
 else{p.y=11.*(1.-t);p.x+=sin(t*17.+k*90.)+t*3.;p.z+=cos(t*19.);size*=.35+.65*abs(sin(t*23.));}
 MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],vec4(p,1.));
 VERTEX.xy*=size;
 if(kind>.7){float a=t*22.+k*341.;VERTEX.xy=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*VERTEX.xy;}
}
void fragment(){float r=length(UV*2.-1.);ALBEDO=COLOR.rgb;ALPHA=pow(max(0.,1.-r),2.)+1.7*(1.-smoothstep(.06,.21,r));
 if(leaf>.7){vec2 q=UV*2.-1.;float d=abs(q.x)+abs(q.y*2.3+.25*sin(q.x*3.));
 ALPHA=(1.-smoothstep(.73,1.,d))*.88;ALBEDO*=.56+.42*step(0.,q.y);}
}
"""
func _effects():
 var plume=QuadMesh.new()
 plume.size=Vector2(4.6,4.4)
 var smoke=_display(plume,SMOKE,"Woodsmoke")
 smoke.position=U*3.1
 smoke.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 for i in 6:
  var q=QuadMesh.new()
  q.size=Vector2(1.74,1.54) if i==0 else Vector2(.97,1.23+.24*sin(i*4.))
  var m=_display(q,FIRE,"Wildfire"+str(i))
  m.position=U*(q.size.y*.5+.15)+(O if i==0 else X.rotated(U,i*TAU/5)*.65)
  m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var mm=MultiMesh.new()
 mm.transform_format=MultiMesh.TRANSFORM_3D
 mm.use_custom_data=true
 mm.use_colors=true
 mm.mesh=QuadMesh.new()
 mm.instance_count=695
 for i in mm.instance_count:
  var p=Z.rotated(U,_rand(0,TAU))*_rand(3.,26.)+U*_rand(.3,3.5)
  var data=Color(dice.randf(),.5,_rand(.06,.17),_rand(.06,.17))
  var col=Color(.43,1.,.71)
  if i<190:
   p=X.rotated(U,_rand(0,TAU))*_rand(.05,.91)+U*.42
   data=Color(dice.randf(),0,_rand(.34,.74),_rand(.016,.095))
   col=Color(2.,.46,.038)
  elif i>454:
   data=Color(dice.randf(),1.,_rand(.081,.18),_rand(.085,.19))
   col=Color(.42,.143,.039)
  mm.set_instance_transform(i,Transform3D(Basis.IDENTITY,p))
  mm.set_instance_custom_data(i,data)
  mm.set_instance_color(i,col)
 var motes=MultiMeshInstance3D.new()
 motes.multimesh=mm
 motes.custom_aabb=AABB(Vector3(-33,-2,-33),Vector3(66,17,66))
 var mat=ShaderMaterial.new()
 mat.shader=Shader.new()
 mat.shader.code=DRIFT
 motes.material_override=mat
 motes.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(motes)

func _process(delta:float):
 time+=delta
 blaze.light_energy=16.+1.25*sin(time*8.37)+.84*sin(time*14.18)+.52*sin(time*23.9)
 blaze.position=Vector3(.12*sin(7.*time),.79+.07*sin(11.*time),.1*cos(4.5*time))
