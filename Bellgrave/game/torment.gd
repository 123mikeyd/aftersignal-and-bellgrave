extends Node3D
## The Bridle of Oaths. Geometry is baked once per moving joint.
@export_range(0,1) var intensity: float = 1.0
const HIDE = Color("48202b")
const COAL = Color("1e1621")
const VOID = Color("07030b")
const RUST = Color("985040")
const IRON = Color("86716a")
const BONE = Color("e7b888")
const FIRE = Color("ff4617")
const GOLD = Color("ffce73")
var clock := 0.0
var body := Node3D.new()
var skull := Node3D.new()
var jaw := Node3D.new()
var arms: Array[Node3D] = []
var halo := Node3D.new()
var flame := OmniLight3D.new()
var ash := GPUParticles3D.new()
var paint := ShaderMaterial.new()
var sky := ShaderMaterial.new()
var rng := RandomNumberGenerator.new()
var verts := PackedVector3Array()
var shades := PackedColorArray()
var indices := PackedInt32Array()

func _ready():
 rng.seed=7781
 paint.shader=Shader.new()
 paint.shader.code="""
shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled;
uniform float power;
varying vec3 point;
void vertex(){point=VERTEX;}
void fragment(){
 vec3 n=normalize(cross(dFdy(VERTEX),dFdx(VERTEX)));
 if(dot(n,VIEW)<0.) n=-n;
 float edge=pow(1.-max(0.,dot(n,VIEW)),2.);
 float grain=fract(52.982*fract(dot(floor(point*28.),vec3(.0671,.00583,.173))));
 float key=max(0.,dot(n,normalize(vec3(-.52,.77,.39))));
 vec3 lit=pow(COLOR.rgb,vec3(2.05))*(.25+.94*key+.18*grain+vec3(1.,.13,.05)*max(0.,-n.y));
 lit+=vec3(.61,.071,.022)*edge*(.12+key)*power;
 if(COLOR.r>.98) lit=pow(COLOR.rgb,vec3(2.3))*(1.+power*2.);
 ALBEDO=lit;
}"""
 add_child(body)
 body.add_child(skull)
 skull.add_child(jaw)
 add_child(halo)
 _torso()
 _head()
 _eclipse()
 _storm()
 _process(0.)

func _bake(parent:Node3D):
 var a=[]
 a.resize(Mesh.ARRAY_MAX)
 a[Mesh.ARRAY_VERTEX]=verts
 a[Mesh.ARRAY_COLOR]=shades
 a[Mesh.ARRAY_INDEX]=indices
 var m=ArrayMesh.new()
 m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
 var model=MeshInstance3D.new()
 model.mesh=m
 model.material_override=paint
 model.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(model)
 verts=PackedVector3Array()
 shades=PackedColorArray()
 indices=PackedInt32Array()

# Parallel transported rings keep taper and bends continuous through hooks.
func _tube(path:Array,r:Array,c:Color,n:=8,stretch:=Vector3.ONE,origin:=Vector3.ZERO,roll:=0.):
 var u=Vector3.BACK
 for i in path.size():
  var dir:Vector3=(path[mini(i+1,path.size()-1)]-path[maxi(i-1,0)]).normalized()
  if absf(dir.dot(u))>.99: u=Vector3.RIGHT if absf(dir.x)<.9 else Vector3.UP
  u=u.slide(dir).normalized()
  var v=dir.cross(u)
  var start=verts.size()
  for j in n:
   var a=TAU*j/n
   var pos:Vector3=path[i]+(u*cos(a)+v*sin(a))*float(r[i])
   verts.append(origin+(pos*stretch).rotated(Vector3.BACK,roll))
   shades.append(c)
   if i:
    var b=start+j
    var e=start+(j+1)%n
    indices.append_array([b-n,b,e,e,e-n,b-n])

func _oval(p:Vector3,size:Vector3,c:Color,roll:=0.):
 _tube([Vector3(0,-1,0),Vector3(0,-.68,0),Vector3.ZERO,Vector3(0,.68,0),Vector3.UP],[.002,.73,1,.73,.002],c,10,size,p,roll)

func _eye(p:Vector3,k:float,roll:=0.):
 _oval(p,Vector3(1.32,.69,.41)*k,VOID,roll)
 _oval(p+Vector3(0,0,.22)*k,Vector3(1,.42,.29)*k,FIRE,roll)
 _oval(p+Vector3(0,0,.37)*k,Vector3(.45,.39,.2)*k,GOLD,roll)
 _oval(p+Vector3(0,0,.5)*k,Vector3(.115,.43,.12)*k,VOID,roll)

func _mask(p:Vector3,k:float):
 _oval(p,Vector3(.86,1.16,.52)*k,IRON)
 _oval(p+Vector3(0,-.48,.36)*k,Vector3(.27,.54,.19)*k,VOID)
 for s in [-1.,1.]:
  _oval(p+Vector3(.37*s,.18,.44)*k,Vector3(.34,.19,.14)*k,VOID,.29*s)
  _oval(p+Vector3(.35*s,.16,.57)*k,Vector3(.07,.086,.05)*k,FIRE)
  _tube([p+Vector3(.65*s,0,.28)*k,p+Vector3(.47*s,-.69,.31)*k,p+Vector3(.33*s,-1.55,.44)*k],[.24*k,.18*k,.005],RUST)
 _oval(p+Vector3(0,.1,.49)*k,Vector3(.12,.65,.17)*k,BONE)

func _torso():
 _tube([Vector3(0,-26,-1),Vector3(0,-9,0),Vector3(0,-4,0),Vector3(0,-2,0),Vector3(0,1,-1),Vector3(0,4,-1)],[4,4,7,6,3,2],COAL,16,Vector3(1,1,.57))
 for j in 27:
  var x=rng.randf_range(-6.,6.)
  var hem=rng.randf_range(-27.,-17.)
  _tube([Vector3(x,-5,1),Vector3(x,-11,2),Vector3(x*1.6,-15,1),Vector3(x*2,hem,2)],[1.41,1.07,.84,.01],COAL if j%3 else HIDE)
 for s in [-1.,1.]:
  for i in 7:
   var x=s*(2.5+i*.84)
   _tube([Vector3(x*.5,-7,1),Vector3(x,-2,0),Vector3(x*1.35,1+i*.49,-1),Vector3(x*1.59,2+i*.64,-2)],[1.2,1.4,.37,.01],HIDE)
   _tube([Vector3(s*.12,-6-i*1.18,3),Vector3(s*3,-5-i,3.4),Vector3(s*5,-3-i*.94,2),Vector3(s*6,-3-i*.9,0)],[.03,.42,.42,.1],RUST)
  for i in 4:
   _mask(Vector3(s*(2.6+i*1.54),-4.2+i*.64,3.8-i*.39),1.12-i*.09)
  for i in 3:
   var elbow=Vector3(s*(13+i*2),-7+i*3,-1-i*2)
   _tube([Vector3(s*4,-3,0),Vector3(8*s,-1+i,-1),elbow,elbow+Vector3(s,0,0)],[2,2.35,1.31,.08],HIDE)
   var limb=Node3D.new()
   body.add_child(limb)
   arms.append(limb)
   limb.position=elbow
   # Each forearm is built in its own batch after the shoulders.
 _mask(Vector3(0,-8.35,3.7),1.68)
 _bake(body)
 for i in arms.size():
  var side=-1. if i<3 else 1.
  _hand(arms[i],side,i%3)

func _hand(node:Node3D,s:float,i:int):
 var wrist=Vector3(s*[-1.,7.,3.4][i],[8.,4.,10.][i],[6.,2.,1.][i])
 var k:float=[1.25,.75,.93][i]
 _tube([Vector3.ZERO,wrist*.27+Vector3(s,0,0),wrist*.77,wrist],[1.32,1.61*k,.82*k,1.06*k],HIDE,12)
 for j in 4:
  var ridge=Vector3((j-1.5)*.45,0,1)*k
  _tube([Vector3.ZERO,wrist*.29+ridge+Vector3(s,0,0),wrist+ridge*.67],[.1,.28*k,.08],RUST)
 _oval(wrist+Vector3(0,1,0)*k,Vector3(1.76,2.12,.96)*k,HIDE)
 _eye(wrist+Vector3(0,1,1)*k,.8*k,-s*.32)
 for j in 5:
  var f=j-2.
  var base=wrist+Vector3(f*s*.69,2.21-.22*f*f,0)*k
  var knuckle=base+Vector3((f*.39-.37)*s,2.23-.35*f*f,.52)*k
  var tip=knuckle+Vector3(-s*(1.3-.13*f),.86,1.18)*k
  _tube([wrist,base,knuckle,tip],[.52*k,.48*k,.37*k,.24*k],HIDE)
  _oval(knuckle,Vector3(.43,.48,.45)*k,RUST)
  _tube([tip,tip+Vector3(-s*.58,-.26,.39)*k,tip+Vector3(-s*.87,-1.41,.61)*k],[.31*k,.22*k,.002],BONE)
 _bake(node)

func _head():
 _oval(Vector3.ZERO,Vector3(3.08,3.38,2.22),COAL)
 _oval(Vector3(0,-2.6,2.7),Vector3(1.92,3,1.18),VOID)
 _oval(Vector3(0,-2.9,3.45),Vector3(1.49,1.92,.67),Color("780e21"))
 _oval(Vector3(0,-.14,2),Vector3(1.28,2.73,1.41),IRON)
 _oval(Vector3(0,-1.41,3.4),Vector3(1.68,1.08,1.1),RUST)
 for s in [-1.,1.]:
  _oval(Vector3(.83*s,-1.38,4.22),Vector3(.39,.6,.22),VOID,-s*.43)
  _tube([Vector3(2*s,1,0),Vector3(4*s,2,0),Vector3(6*s,4,-1),Vector3(6.4*s,6,-1),Vector3(5.3*s,8,0),Vector3(5*s,10,1)],[1.48,1.23,.89,.56,.26,.005],RUST,12)
  for j in 4:
   var x=s*(1.1+j*.86)
   _tube([Vector3(x,1.7,0),Vector3(x*1.28,4,-.4),Vector3(x*1.14,8-j*.78,.8)],[.88,.49,.005],COAL)
  _tube([Vector3(2.5*s,1,1),Vector3(2.14*s,-.6,2),Vector3(1.65*s,-3.2,3),Vector3(1.42*s,-5.3,4.2)],[.78,.73,.32,.02],IRON)
  _tube([Vector3(.24*s,.72,2.74),Vector3(1.8*s,1.89,2),Vector3(4.4*s,2.69,1)],[.18,.7,.004],IRON)
  _eye(Vector3(1.59*s,.53,2.42),1.02,s*.39)
  _eye(Vector3(2.42*s,-.27,1.85),.46,s*.58)
  for j in 6:
   var q=Vector3((.13+j*.24)*s,-2.04+j*.032,4.32-.022*j*j)
   _tube([q,q+Vector3(0,-.58,.07),q+Vector3(-.08*s,-rng.randf_range(.81,1.39),-.06)],[.174,.146,.02],BONE,6)
 _eye(Vector3(0,2.17,1.97),.85,PI/2)
 _bake(skull)
 _oval(Vector3(0,-4.98,3.43),Vector3(1.81,.8,1.01),HIDE)
 for s in [-1.,1.]:
  _tube([Vector3(s*2,0,0),Vector3(s*1.82,-4,2.4),Vector3(s,-5,3.6)],[.83,.55,.52],HIDE)
  for j in 6:
   var q=Vector3((.13+j*.25)*s,-4.91,4.19-.019*j*j)
   _tube([q,q+Vector3(0,.6,.08),q+Vector3(.07*s,1+j*.08,.02)],[.19,.14,.006],BONE,6)
 _bake(jaw)

func _eclipse():
 var disk=MeshInstance3D.new()
 var q=QuadMesh.new()
 q.size=Vector2(108,82)
 disk.mesh=q
 disk.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 sky.shader=Shader.new()
 sky.shader.code="""
shader_type spatial;
render_mode unshaded,fog_disabled,depth_draw_never;
uniform float spread;
float hash(vec2 p){vec3 h=fract(p.xyx*.1031); h+=dot(h,h.yzx+33.33); return fract((h.x+h.y)*h.z);}
float noise(vec2 p){
 vec2 a=floor(p),b=fract(p); b=b*b*(3.-2.*b);
 return mix(mix(hash(a),hash(a+vec2(1,0)),b.x),mix(hash(a+vec2(0,1)),hash(a+1.),b.x),b.y);
}
void fragment(){
 vec2 p=(UV-.5)*vec2(3.6,2.733);
 float t=TIME*.31;
 float f=noise(p*8.+vec2(t,t))*.56+noise(p*21.-t)*.28+noise(p*67.+t)*.16;
 float r=length(p)+.072*(f-.5);
 float cut=abs(p.x)+.89*abs(p.y)+.36*(f-.5)-spread;
 float ring=abs(r-.531);
 float glow=exp(-ring*8.)*(.34+f*f*2.)+exp(-abs(cut)*14.)*.81;
 vec3 col=vec3(.92,.058,.012)*glow+vec3(.27,.016,.018)*f;
 col+=vec3(2.,.87,.21)*(exp(-ring*98.)+exp(-abs(cut)*170.));
 col*=.035+.965*smoothstep(.478,.531,r);
 ALBEDO=col;
 ALPHA=(1.-smoothstep(.01,.41,cut))*(1.-smoothstep(1.07,1.34,abs(p.y)));
}"""
 disk.material_override=sky
 halo.add_child(disk)
 for i in 29:
  var angle=i*TAU/29
  var radial=Vector3(cos(angle),sin(angle),0)
  var tangent=Vector3(-radial.y,radial.x,0)
  var pts=[]
  var radii=[]
  var length=rng.randf_range(9,23)
  for j in 22:
   var u=j/21.
   pts.append(radial*(14+length*u)+tangent*(sin(u*9+i)*u*3.7)+Vector3(0,-u*u*7,1+u*5))
   radii.append(.72*pow(1.-u,1.4)+.008)
  _tube(pts,radii,COAL,6)
  _eye(radial*13.51+Vector3(0,0,2),rng.randf_range(.81,1.6),angle-PI/2)
 _bake(halo)
 # Catenaries of alternating face-on and edge-on oval links.
 for s in [-1.,1.]:
  for row in 2:
   for j in 42:
    var u=j/41.
    var p=Vector3(s*(6+31*u),18+row*6-4*u-(8+row*4)*sin(u*PI),-31-row*4)
    var rot=atan2(-4-(8+row*4)*PI*cos(u*PI),31)*s
    var loop=[]
    var widths=[]
    for l in 11:
     var a=l*TAU/10
     loop.append(Vector3(.76*cos(a),(.33 if j%2 else .135)*sin(a),.18*sin(a)).rotated(Vector3.BACK,rot)+p)
     widths.append(.096)
    _tube(loop,widths,IRON,5)
    if j in [10,24,35,41]: _mask(p+Vector3(0,-1.31,0),1.19)
 _bake(self)

func _storm():
 add_child(flame)
 flame.position=Vector3(0,7,-6)
 flame.light_color=Color("ff3914")
 flame.omni_range=26
 flame.omni_attenuation=1.3
 var mat=ParticleProcessMaterial.new()
 mat.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
 mat.emission_box_extents=Vector3(26,13,16)
 mat.direction=Vector3(1,.61,.15)
 mat.spread=34
 mat.initial_velocity_min=3
 mat.initial_velocity_max=11
 mat.gravity=Vector3(0,-1.9,0)
 mat.scale_min=.19
 mat.scale_max=1.2
 mat.angular_velocity_max=280
 mat.angular_velocity_min=-260
 var ember=StandardMaterial3D.new()
 ember.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 ember.albedo_color=Color("ff8946")
 var flake=BoxMesh.new()
 flake.size=Vector3(.054,.11,.027)
 flake.material=ember
 ash.draw_pass_1=flake
 ash.process_material=mat
 ash.position=Vector3(-9,7,-14)
 ash.visibility_aabb=AABB(Vector3(-30,-25,-24),Vector3(98,64,50))
 ash.amount=1400
 ash.lifetime=4
 ash.preprocess=2
 add_child(ash)

func _process(delta:float):
 var strength=clampf(intensity,0.,1.)
 visible=strength>.001
 if not visible:
  clock=0
  ash.emitting=false
  return
 clock+=delta
 var rise=strength*smoothstep(0.,2.55,clock)
 var pull=rise*(.88+.12*sin(clock*1.57-2.))
 var pulse=.81+.09*sin(clock*13)+.07*sin(clock*19.3)+.28*pow(maxf(0,sin(clock*3.2)),12)
 body.position=Vector3(0,14-32*(1-rise)+.39*sin(clock*1.57),-29)
 skull.position=Vector3(.44*sin(clock*.87),2.15+.31*sin(clock*1.9),2.3)
 skull.rotation=Vector3(.21+.092*sin(clock*1.57),.15*sin(clock*.86),.08*cos(clock*1.12))
 jaw.rotation.x=.045+.18*sin(clock*2.37)
 for i in arms.size():
  var side=-1 if i<3 else 1
  arms[i].rotation.z=side*(.44*(1-pull)+.09*sin(clock*1.57+i%3))
  arms[i].rotation.x=.12*sin(clock*1.36+i)
 halo.position=Vector3(0,17,-42)
 halo.rotation.z=.095*sin(clock*.71)
 halo.scale=Vector3(.16+1.19*pull,1.28,1)
 sky.set_shader_parameter("spread",.86+.29*pull)
 paint.set_shader_parameter("power",pulse*strength)
 flame.light_energy=(3.5+5*pulse)*strength
 ash.emitting=true
 ash.amount_ratio=strength
