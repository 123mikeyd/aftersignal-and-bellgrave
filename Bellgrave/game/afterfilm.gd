extends Node3D
## The thirteenth place. All motion is sampled from the parent's film clock.
const LENGTH=72.0
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const GOLD=Color('ca8740')
const IRON=Color('242131')
const INK=Color('090c19')
const FIRE=Color('ffb956')
const ICE=Color('87eaff')
const RED=Color('78162a')
const O=Vector3(0,1.58,0)
var lens:Camera3D
var actor
var prior:Transform3D
var shown:bool
var armed:bool
var route:int
var disk:Node3D
var silver=ShaderMaterial.new()
var diadem:Node3D
var seat:Node3D
var door:Node3D
var spark:Node3D
var kitchen:Node3D
var loaf:Node3D
var key:OmniLight3D
var panes:Array[Node3D]=[]
var souls:Array[Node3D]=[]
var dust:Array[Node3D]=[]
var mats={}
var cube=BoxMesh.new()
var ball=SphereMesh.new()
var spike=CylinderMesh.new()

func subs(variant:int)->Array:
 var lines=[[3.,7.,'The king fell.'],[11.,16.,'Twelve voices stayed behind.']]
 match variant:
  0: lines.append_array([[20.,24.,'I could hear them pleading.'],[30.,35.,'I took the glass.'],[40.,45.,'I meant to listen.'],[53.,58.,'Then one of them called me Majesty.'],[65.,70.,'I made him say it twice.']])
  1: lines.append_array([[20.,25.,'I dared neither keep it nor break it.'],[33.,38.,'I sealed it beneath the throne.'],[44.,49.,'No heir. No key.'],[55.,60.,'I counted twelve breaths in the dark.'],[66.,70.,'Who drew the next one?']])
  _: lines.append_array([[20.,24.,'Stand clear. All of you.'],[30.,35.,'I knew each voice as it passed.'],[43.,48.,'Even the last went free.'],[53.,58.,'That winter, I came home.'],[62.,65.,'You’re late.'],[67.,71.,'I brought bread.']])
 return lines

func _node(p,at:=Vector3.ZERO)->Node3D:
 var n=Node3D.new()
 p.add_child(n)
 n.position=at
 return n

func _part(p,m:Mesh,at:Vector3,size:Vector3,c:Color)->MeshInstance3D:
 var n=MeshInstance3D.new()
 n.mesh=m
 if not mats.has(c):
  var a=StandardMaterial3D.new()
  a.albedo_color=c
  a.metallic=.55 if c==GOLD or c==IRON else .08
  a.roughness=.32 if c==GOLD else .62
  if c in [ICE,FIRE]:
   a.emission_enabled=true
   a.emission=c
   a.emission_energy_multiplier=2.3
  a.cull_mode=BaseMaterial3D.CULL_DISABLED
  mats[c]=a
 n.material_override=mats[c]
 p.add_child(n)
 n.position=at
 n.scale=size
 return n

func _box(p,at:Vector3,size:Vector3,c:Color)->Node3D:
 return _part(p,cube,at,size,c)

func _ring(p,at:Vector3,r:float,w:float,c:Color)->Node3D:
 var tor=TorusMesh.new()
 tor.inner_radius=r-w
 tor.outer_radius=r+w
 tor.rings=64
 tor.ring_segments=8
 return _part(p,tor,at,Vector3.ONE,c)

func _lamp(p,at:Vector3,c:Color,power:float)->OmniLight3D:
 var n=OmniLight3D.new()
 p.add_child(n)
 n.position=at
 n.light_color=c
 n.light_energy=power
 n.omni_range=8.
 return n

func _relic():
 disk=_node(self,O)
 silver.shader=Shader.new()
 silver.shader.code="""shader_type spatial;
 render_mode cull_disabled,unshaded;
 uniform float clock;
 uniform float awake;
 void fragment(){
  vec2 p=UV;
  float d=length(p);
  float a=atan(p.y,p.x+0.0001);
  float band=p.x-0.35*p.y+VIEW.x*0.45+0.33*sin(clock*0.63);
  float glint=pow(max(0.,cos(band*5.)),22.);
  float rays=0.5+0.5*cos(32.*a+2.*sin(9.*d-clock));
  vec3 c=mix(vec3(.006,.014,.046),vec3(.07,.35,.46),d*d*(.61+.39*rays));
  c+=vec3(.17,.4,.53)*(glint*.52+pow(d,13.)*.62);
  vec3 iris=vec3(.77,.11,.02)*(.55+rays)*smoothstep(.08,.14,length(p*vec2(2.,.7)));
  iris+=vec3(1.,.67,.26)*pow(max(0.,1.-abs(d-.32)),60.);
  float lid=1.-smoothstep(.0,.028,abs(p.y)-awake*(.38-.87*p.x*p.x));
  ALBEDO=mix(c,iris,lid*awake);
 }"""
 for i in 32:
  var pivot=_node(disk)
  pivot.rotation.z=i*TAU/32.
  var tile=_node(pivot)
  panes.append(tile)
  var st=SurfaceTool.new()
  st.begin(Mesh.PRIMITIVE_TRIANGLES)
  var edge=tan(PI/32.)
  for v in [Vector3.ZERO,Vector3(edge,1,0),Vector3(-edge,1,0)]:
   st.set_uv(Vector2(v.x,v.y).rotated(pivot.rotation.z))
   st.add_vertex(v)
  st.generate_normals()
  _part(tile,st.commit(),Vector3.ZERO,Vector3.ONE,INK).material_override=silver
  _box(tile,U*.98,Vector3(.198,.1,.13),GOLD)
  _box(tile,U*.885+Z*.015,Vector3(.176,.012,.025),ICE)
  _part(tile,spike,U*1.14,Vector3(.135,.32 if i%2 else .53,.11),GOLD)
  _box(tile,U*.975+Z*.078,Vector3(.073,.073,.03),FIRE if i%4==0 else RED).rotation.z=PI/4
  if i%2==0:
   _part(tile,spike,U*.73+Z*.02,Vector3(.052,.29,.04),GOLD).rotation.z=PI
 for i in 12:
  var s=_node(self)
  souls.append(s)
  var cloth=Color('4692a8') if i%2 else Color('648baa')
  _part(s,spike,-U*.08,Vector3(.52,.95,.36),cloth)
  _part(s,ball,U*.23,Vector3(.39,.43,.26),cloth)
  _part(s,ball,U*.49,Vector3(.22,.29,.23),ICE)
  _ring(s,U*.51-Z*.13,.174,.009,FIRE).rotation.x=PI/2
  for side in [-1,1]:
   _part(s,ball,Vector3(side*.28,.135,0),Vector3(.087,.53,.1),ICE).rotation.z=side*.65
 diadem=_node(self)
 for h in [0.,.08]: _ring(diadem,U*h,.258,.027,GOLD)
 for i in 12:
  var prong=_node(diadem)
  prong.rotation.y=i*PI/6
  _part(prong,spike,Z*.26+U*.16,Vector3(.128,.35 if i%2 else .49,.055),GOLD).rotation.x=.21
  _box(prong,Z*.291+U*.09,Vector3(.055,.055,.04),RED).rotation.z=PI/4

func _throne():
 seat=_node(self,-Z*3.1)
 _box(seat,Vector3(0,1.8,-.65),Vector3(1.95,3.6,.34),IRON)
 _box(seat,Vector3(0,1.96,-.44),Vector3(1.46,2.92,.17),RED)
 for i in range(-6,7):
  var h=4.65-absf(i)*.28
  _part(seat,spike,Vector3(i*.19,h*.5,-.74),Vector3(.32,h,.34),GOLD)
 for side in [-1,1]:
  _box(seat,X*side*.94+U*.71,Vector3(.29,1.42,1.4),IRON)
  _box(seat,X*side*.94+U*1.42,Vector3(.32,.08,1.48),GOLD)
  _part(seat,ball,Vector3(side*.94,1.54,.66),Vector3.ONE*.22,GOLD)
  for j in 4:
   _box(seat,Vector3(side*(.867+.05*j),2.2,-.38),Vector3(.027,2.55,.08),GOLD)
 _box(seat,U*.835,Vector3(1.74,.24,1.37),RED)
 _box(seat,U*.05,Vector3(2.5,.1,1.93),IRON)
 door=_node(seat,U*.42+Z*.71)
 _box(door,Vector3.ZERO,Vector3(1.68,.68,.11),IRON)
 for i in [-1,1]:
  _box(door,U*i*.29+Z*.06,Vector3(1.68,.025,.02),GOLD)
  _box(door,X*i*.43+Z*.06,Vector3(.71,.03,.02),GOLD).rotation.z=i*.39
 _ring(door,Z*.078,.197,.024,GOLD).rotation.x=PI/2
 spark=_part(door,ball,Z*.084,Vector3(.29,.025,.04),ICE)

func _supper():
 kitchen=_node(self,Vector3(0,0,6))
 var wood=Color('713c24')
 for j in 23:
  _box(kitchen,Vector3(0,j*.19,-1.68),Vector3(8,.182,.15),wood.darkened(.04*(j%4)))
 for x in [-3.,-1.8,.19,2.9]: _box(kitchen,Vector3(x,2,-1.5),Vector3(.17,4,.22),INK)
 _box(kitchen,Vector3(-.8,1.78,-1.54),Vector3(1.82,2,.07),FIRE)
 for j in 7: _box(kitchen,Vector3(-1.64+j*.28,1.78,-1.47),Vector3(.034,2,.04),wood)
 for j in 4: _box(kitchen,Vector3(-.8,.82+j*.635,-1.46),Vector3(1.94,.05,.05),wood)
 for j in 9: _box(kitchen,Vector3(0,.84,.14+j*.175),Vector3(4,.104,.168),wood.lightened(.028*(j%3)))
 _box(kitchen,Vector3(0,.68,1.49),Vector3(3.86,.23,.1),wood.darkened(.28))
 _box(kitchen,Vector3(0,.56,1.49),Vector3(3.92,.035,.12),wood)
 for side in [-1,1]:
  for z in [.21,1.42]: _box(kitchen,Vector3(side*1.81,.4,z),Vector3(.14,.8,.14),wood)
  _box(kitchen,Vector3(side*1.23,.68,1.55),Vector3(.075,.075,.03),GOLD).rotation.z=PI/4
 var clay=CylinderMesh.new()
 clay.top_radius=.52
 clay.bottom_radius=.38
 clay.height=1.
 _box(kitchen,Vector3(0,.9,.88),Vector3(.94,.018,1.58),RED)
 for side in [-1,1]:
  var cup=_node(kitchen,Vector3(side*.72,.91,1.02))
  _part(cup,clay,U*.084,Vector3(.21,.17,.21),Color('bc8358'))
  _part(cup,ball,U*.17,Vector3(.195,.007,.195),INK)
  _ring(cup,U*.17,.105,.009,GOLD)
  _ring(cup,X*side*.093+U*.084,.05,.012,wood).rotation.x=PI/2
  for j in 3:
   var h=.19+j*.115
   var wick=Vector3(side*(1.25+.15*j),.9,.46+.09*j)
   _box(kitchen,wick+U*h*.5,Vector3(.09,h,.09),Color('e8be83'))
   _part(kitchen,ball,wick+U*(h+.047),Vector3(.04,.102,.04),FIRE)
 loaf=_node(kitchen)
 _part(loaf,ball,Vector3.ZERO,Vector3(.58,.236,.32),Color('c3742b'))
 for i in range(-2,3):
  _part(loaf,ball,Vector3(.083*i,.109-i*i*.005,0),Vector3(.031,.018,.15),Color('ffcd7a')).rotation.y=.43
 _lamp(kitchen,Vector3(-.85,1.67,-1.13),Color('ffb363'),4.)
 _lamp(kitchen,Vector3(1.16,1.57,1.34),Color('ffbd77'),2.)

func _build(g):
 lens=g.camera
 actor=g.avatar
 prior=actor.global_transform
 shown=actor.visible
 armed=actor.blade.visible
 route=g.w.hollow.outcome
 global_position=g.w.hollow.center+U*.055
 ball.radial_segments=12
 ball.rings=6
 spike.top_radius=0.
 spike.bottom_radius=.5
 spike.height=1.
 spike.radial_segments=8
 _box(self,-U*.056,Vector3(19,.1,21),INK)
 _box(self,U*.001,Vector3(2.86,.009,18),RED.darkened(.42))
 for side in [-1,1]:
  for x in [1.32,1.39]: _box(self,X*side*x+U*.009,Vector3(.018,.009,18),GOLD)
  _lamp(self,Vector3(side*2.7,3.5,-1.8),Color('ff974d'),5.)
 for r in [1.69,1.8,3.7,3.75]: _ring(self,U*.01,r,.012,GOLD)
 _relic()
 _throne()
 if route==2: _supper()
 key=_lamp(self,Vector3(-.73,2.1,.74),ICE,2.)
 for i in 112:
  dust.append(_part(self,ball,Vector3.ZERO,Vector3.ONE*.016,FIRE if i%3 else ICE))

func _exit_tree():
 if is_instance_valid(actor):
  actor.global_transform=prior
  actor.visible=shown
  actor.blade.visible=armed

func _s(t:float,a:float,b:float)->float:
 return smoothstep(a,b,t)

func _performance(t:float):
 var taking=route==0
 var leaving=route==1
 var home=route==2 and t>=51.
 var near_z=1.44 if route==2 else .63
 var z=lerpf(6.,near_z,clampf((t-3.)/12.,0.,1.))
 var walk=t>3. and t<15.
 var turn=_s(t,31.,35.) if taking else _s(t,39.,42.)
 if leaving:
  z+=7.6*clampf((t-42.)/14.,0.,1.)
  walk=walk or (t>42. and t<56.)
 if home:
  z=5.75
  turn=1.
 actor.visible=true
 actor.global_position=to_global(Z*z)
 actor.rotation=U*PI*turn
 actor.blade.visible=route==2 and t<51.
 if route==2 and t>=19. and t<32.:
  var phase=.23*_s(t,19.,23.8)+.21*_s(t,23.8,24.55)+.56*_s(t,24.55,32.)
  actor.animate('heavy',phase,t)
 else:
  actor.animate('idle',0.,t)
  if walk:
   var distance=6.-z if t<15. else z-near_z
   var beat=distance/.88
   actor.hip.position.y-=.031+.018*cos(beat*TAU*2.)
   actor.torso.rotation.y+=.15*sin(beat*TAU)
   for foot in 2:
    var f=fposmod(beat+.5*foot,1.)
    var stride=.88*f-.22-.88*_s(f,.5,1.)
    var lift=maxf(0.,-sin(f*TAU))
    actor._plant(foot,Vector3(.145-.29*foot,.104+.105*lift,stride),-.21*lift,0.,actor.hip.basis)
 if t<19.: actor.helm.rotation.x-=.29*(1.-_s(t,5.,15.))
 if route!=2:
  var reach=_s(t,17.,22.)*(1. if taking else 1.-_s(t,32.,38.))
  var lift=_s(t,35.,44.)*(1.-.72*_s(t,50.,59.)) if taking else 0.
  actor._grip(Vector3(.12,-.1,-.29).lerp(Vector3(.12,.34+.37*lift,-.48),reach),Basis.IDENTITY,0.,Vector3(-.29,-.18,-.08).lerp(Vector3(-.14,.34+.37*lift,-.48),reach))
  actor.helm.rotation.x+=.37*lift-.18*_s(t,56.,66.)
 if home:
  var pass_bread=_s(t,56.,62.)
  var release=_s(t,63.,67.)
  var grip=Vector3(.25,.25-.16*pass_bread,-.28-.22*pass_bread).lerp(Vector3(.36,.04,-.34),release)
  actor._grip(grip,Basis.IDENTITY,0.,grip*Vector3(-1,1,1))
  actor.helm.rotation.x-=.38*(1.-release)
  actor.helm.rotation.y+=.41*release
  loaf.position=kitchen.to_local((actor.hands_rig[0].global_position+actor.hands_rig[1].global_position)*.5+Z*.08).lerp(Vector3(0,1.023,.67),_s(t,60.,62.))
  loaf.position.z+=.59*_s(t,62.,64.)

func _tableau(t:float):
 silver.set_shader_parameter('clock',t)
 silver.set_shader_parameter('awake',_s(t,63.,68.) if route==0 else 0.)
 var take=_s(t,21.,28.) if route==0 else 0.
 var bury=_s(t,22.,34.) if route==1 else 0.
 var burst=_s(t,24.45,30.) if route==2 else 0.
 var home=route==2 and t>=51.
 if kitchen: kitchen.visible=home
 var carry=to_local((actor.hands_rig[0].global_position+actor.hands_rig[1].global_position)*.5)-actor.global_basis.z*.105
 disk.position=(O+U*.046*sin(t*1.6)).lerp(carry,take).lerp(Vector3(0,.412,-3.),bury)
 disk.rotation=Vector3(PI*.5*bury,actor.rotation.y*take+PI*_s(t,26.,31.)*take,.18*sin(t*.37)*(1.-take-bury))
 disk.scale=Vector3.ONE*(1.-.78*take-.59*bury)
 disk.visible=not home and burst<1.
 door.position.y=.42-.77*(_s(t,19.,23.)-_s(t,34.,38.)) if route==1 else .42
 var breath=_s(t,63.,66.)*(1.-_s(t,69.,71.)) if route==1 else 0.
 spark.scale.y=.006+.15*breath
 spark.visible=route==1 and (t<35. or t>63.)
 for i in panes.size():
  var n=panes[i]
  n.position=Vector3(.19*sin(i*32.),2.+(i%7)*.41,sin(i*15.)*2.1)*burst
  n.position.y-=burst*burst*5.2*cos(i*PI/16.)
  n.rotation=Vector3(i%5,i%3,-2.1)*burst
  n.scale=Vector3.ONE*maxf(.001,1.-burst*burst)
 var fall=_s(t,1.,4.)
 var crown=_s(t,41.,54.) if route==0 else 0.
 diadem.position=Vector3(-.94*fall,3.29-3.2*fall+.23*absf(sin(6.*t))*(_s(t,3.8,4.1)-_s(t,4.1,6.)),.73*fall).lerp(to_local(actor.helm.global_position)+U*.254,crown)
 diadem.rotation=Vector3(.15*sin(t*3.)*(1.-crown),t*.52,.31*sin(t*2.)*(1.-fall))
 diadem.visible=not home
 key.light_color=ICE.lerp(Color('ff451b'),take).lerp(FIRE,burst)
 key.light_energy=2.2+.4*sin(2.*t)+18.*exp(-pow((t-24.67)*3.,2.))*(1. if route==2 else 0.)-2.*bury+breath*2.
 key.position=Vector3(-.73,2.1,.74).lerp(Vector3(0,.48,-2.04),bury).lerp(Vector3(.84,2.1,1.52),take)
 key.visible=not home
 for i in souls.size():
  var a=i*TAU/12.+t*.13
  var s=souls[i]
  var show=_s(t,5.+i*.36,9.+i*.36)
  var path=Vector3(cos(a),sin(a),0)*.54+Z*.075
  s.position=disk.transform*path
  s.rotation=Vector3.ZERO
  var size=.19*show*disk.scale.x
  if route==2:
   var start=24.52+i*1.21
   var fly=_s(t,start,start+8.)
   var side=1. if i%2 else -1.
   s.position=O+path.lerp(Vector3(side*(1.25+.37*(i%4)),6.6,2.7*sin(i*4.)),fly)+Vector3(side*.68,-1.26,1.)*sin(PI*fly)
   s.rotation.z=-side*.3*sin(fly*TAU)
   size=(.19+.87*sin(PI*fly))*show*(1.-_s(fly,.83,1.))
  elif route==0:
   var emerge=_s(t,36.+i*.52,46.+i*.52)
   var bow=_s(t,51.+i*.48,54.+i*.48)
   var side=1. if i%2 else -1.
   s.position=s.position.lerp(Vector3(side*2.05,.87-.43*bow,-.96+floori(i*.5)*1.46),emerge)
   s.rotation=Vector3(1.19*bow,-side*1.57,0)
   size+=emerge*1.12
  s.visible=size>.002
  s.scale=Vector3.ONE*maxf(.001,size)
 for i in dust.size():
  var m=dust[i]
  var a=i*2.4+t*(.12+burst*.22)
  var r=1.3+fmod(i*2.13,4.)
  m.position=Vector3(cos(a)*r,fposmod(i*.63+t*(.14+burst*.73),6.),sin(a)*r)
  m.scale=Vector3.ONE*(.009+.006*sin(i+t*3.)+.012*burst)
  if home: m.position.z+=6.

func _view(eye:Vector3,focus:Vector3,fov:float):
 lens.global_position=to_global(eye)
 lens.look_at(to_global(focus),U)
 lens.fov=fov

func shot(g,t:float):
 if not lens: _build(g)
 _performance(t)
 _tableau(t)
 var head=to_local(actor.helm.global_position)
 if t<6.:
  var k=_s(t,0.,6.)
  _view(Vector3(-2.7+k,3.64-3.21*k,2.7-.81*k),diadem.position,39.+k*8.)
 elif t<13.:
  var k=(t-6.)/7.
  _view(Vector3(2.7-k,1.03+1.72*k,7.6-k*3.),O,49.)
 elif t<18.:
  var k=(t-13.)/5.
  _view(Vector3(-1.25+.58*k,1.66,.56+.31*k),O-X*.42,38.)
 elif t<24.45:
  var k=(t-18.)/6.45
  _view(Vector3(3.5-.7*k,1.22+.82*k,2.35-k),Vector3(0,1.42,.42),48.)
 elif route==0:
  if t<35.:
   var a=PI*_s(t,27.,35.)+.62
   _view(head+Vector3(sin(a)*1.83,.16,-cos(a)*1.83),disk.position.lerp(head,.49),43.)
  elif t<48.:
   var k=(t-35.)/13.
   _view(Vector3(-1.8+3.*k,.43+.33*k,3.+2.*k),U*1.47+Z*.7,44.)
  elif t<61.:
   var k=(t-48.)/13.
   _view(Vector3(1.65-k,4.6-3.46*k,9.7-1.3*k),U*1.25+Z*1.22,49.)
  else:
   var k=(t-61.)/11.
   _view(head+Vector3(.54-.49*k,.27-.32*k,2.45-1.41*k),head.lerp(disk.position,.22+.78*k),42.)
 elif route==1:
  if t<39.:
   var k=_s(t,24.,38.)
   _view(Vector3(2.5-1.76*k,2.65-2.14*k,1.35+1.23*k-3.86*k*k),disk.position.lerp(Vector3(0,.42,-2.36),k),46.)
  elif t<51.:
   _view(Vector3(-2.7+(t-39.)*.11,1.35,8.9),head.lerp(U*1.3,.53),44.)
  elif t<61.:
   _view(Vector3(1.51,.42+(t-51.)*.15,-1.79),head,38.)
  else:
   var k=(t-61.)/11.
   _view(Vector3(-.34+.32*k,.56-.14*k,-.39-1.28*k),Vector3(0,.42,-2.26),36.)
 else:
  if t<32.:
   var k=(t-24.45)/7.55
   _view(Vector3(2.6-5.*k,1.21+2.53*k,4.6+1.43*k),O+U*.48*k,55.)
  elif t<44.:
   var k=(t-32.)/12.
   _view(Vector3(3.4*cos(k*PI),.36,3.4*sin(k*PI)+.55),U*(2.1+2.*k),62.)
  elif t<51.:
   var k=(t-44.)/7.
   _view(Vector3(-1.27+.65*k,1.73-k,2.55),diadem.position.lerp(head,1.-_s(k,.1,.72)),41.)
  elif t<59.:
   _view(Vector3(1.87-(t-51.)*.17,1.55,9.16),head-U*.37,42.)
  elif t<65.:
   _view(Vector3(-.86+(t-59.)*.11,1.54,8.06),to_local(loaf.global_position),37.)
  else:
   _view(Vector3(-1.27+(t-65.)*.12,1.24,8.23+(t-65.)*.22),head-U*.32-X*.18,38.)
