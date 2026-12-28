extends Node3D
## The last muster. All motion is sampled from film time, including debris.
const LENGTH = 52.0
const STAGE = Vector3(0,0,-94)
const HEART = Vector3(0,2.65,-4)
const UP = Vector3.UP

func subs(ending:int, complete_roll:=false) -> Array:
 match ending:
  1:return [
   [1.2,4.5,"The bell splits from lip to crown."],
   [5.0,8.5,"A hundred men hold their breath."],
   [9.0,11.7,"‘Pell.’     ‘Here.’"],
   [12.1,15.6,"‘Sister Linn.’     ‘Here.’"],
   [16.1,19.5,"You keep the next man's name to yourself." if complete_roll else "You know the next man's face."],
   [20.0,23.3,"He used to warm your boots by the fire."],
   [26.0,29.7,"‘Please,’ he says. ‘Start again.’"],
   [30.4,34.7,"The iron fits you while it is still hot."],
   [35.3,39.4,"At dawn the valley has a new Bell God."],
   [40.0,44.8,"Each night you try the roll. Each night they stand to."],
   [46.1,48.4,"‘Pell.’"],[49.1,51.7,"‘Here.’"]]
  2:return [
   [1.0,4.4,"Six strips of skin. One roll."],
   [5.0,8.6,"‘Pell, nine winters owed.’     ‘Here.’"],
   [9.1,12.4,"‘Sister Linn.’     ‘Here, love.’"],
   [13.0,16.7,"The cook goes by with a dog under each arm."],
   [17.1,20.3,"He stops. All three look back at you."],
   [20.6,23.7,"‘Mercy. Lent. You can go, too.’"],
   [26.0,29.8,"Two wet paw prints on the stone."],
   [30.4,34.8,"This company goes free. The buyer can muster again."],
   [35.1,39.1,"Lark finds you there at first light."],
   [40.0,44.7,"‘What shall I call you, then?’"],
   [45.6,48.3,"You sit with the question a while."],
   [48.8,51.6,"You have the time."]]
  _:return [
   [0.9,4.5,"You call the last name. Nobody moves."],
   [5.1,8.6,"Istra   /   I signed. Only I can turn it."],
   [9.1,12.4,"Inside Linn's double hem: the buyer's counter-signature."],
   [13.0,15.6,"Istra   /   Last witness. Dismiss him."],
   [16.1,19.4,"She waits for you to take the first breath."],
   [20.0,23.8,"Together   /   Halwen, son of no house. Dismissed."],
   [26.1,29.7,"The company walks free. Halwen can never muster again."],
   [30.4,34.6,"You try to say her name. She tries to say yours."],
   [35.0,39.1,"The bell took both your voices with it."],
   [40.1,44.4,"Years later. A bowl of hare between you."],
   [45.0,48.1,"She steals the one good piece."],
   [48.6,51.7,"You feel her laugh against your cheek."]]

# The gate shot carries the road back. Leave the close-ups on their marks.
func consequences(w)->Array:
 var lines:=subs(w.ending,w.ending==1 and w.books.size()==6)
 var echoes:=PackedStringArray()
 var gate:int=w.road.get('ransom',-1)
 if gate in [0,1,2]:
  echoes.append(["You slipped out alone.","A few got through.","All got through."][gate])
 var spared:int=w.seals.count(0)
 var taken:int=w.seals.count(1)
 if spared+taken==5:
  var tide:="Five soft bells."
  if taken==5:tide="Five iron bells. Neri's stolen voice."
  elif taken>0:tide="%d soft, %d sharp."%[spared,taken]
  if w.ending==3 or (taken>0 and spared>0):
   if taken==5:tide="Five iron bells."
   tide+=" Neri's pearl cracks." if w.seals[4]==0 else " Neri's pearl whispers."
  echoes.append(tide)
 if w.decisions.size()>=8:
  var sons:bool=w.decisions[7]==0
  echoes.append("Kit and Bram spoke." if sons else "Kit and Bram swung.")
 if not echoes.is_empty():
  lines[0][0]=4.4
  lines[0][1]=6.45
  lines[1][0]=6.55
  lines[1][1]=8.9
  lines.push_front([0.0,4.3,"  ".join(echoes)])
 return lines

var company:Array[Node3D]=[]
var gate_bars:=Node3D.new()
var wedge:=Node3D.new()
var medals:Array[Node3D]=[]
var witnesses:Array[Node3D]=[]
var dogs:Array[Node3D]=[]
var knots:Array[Node3D]=[]
var pearl:=StandardMaterial3D.new()
var blood:=StandardMaterial3D.new()
var meal:Node3D
var fill:=OmniLight3D.new()
var hem:=Node3D.new()
var links:Array[Node3D]=[]
var waves:Array[Node3D]=[]
var bell:=Node3D.new()
var crown:=Node3D.new()
var pit:=Node3D.new()
var flare:=OmniLight3D.new()
var embers:=MultiMeshInstance3D.new()
var enamel:=StandardMaterial3D.new()
var fire:=StandardMaterial3D.new()
var shade:=StandardMaterial3D.new()
var steel:=StandardMaterial3D.new()
var supper:=Node3D.new()
var prints:=Node3D.new()
var shapes:Array[PrimitiveMesh]=[]

func _part(parent:Node3D,k:int,pos:Vector3,size:Vector3,mat:Material,tilt:=0.0)->MeshInstance3D:
 var n:=MeshInstance3D.new()
 n.mesh=shapes[k]
 n.material_override=mat
 n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(n)
 n.position=pos
 n.scale=size
 n.rotation.z=tilt
 return n

func _init():
 for n in [bell,crown,pit,flare,embers,supper,prints,gate_bars,wedge,fill,hem]:add_child(n)

func _pivot(parent:Node3D,at:Vector3)->Node3D:
 var pivot:=Node3D.new()
 parent.add_child(pivot)
 pivot.position=at
 return pivot

func _memories():
 for mat in [pearl,blood]:
  mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  mat.albedo_color=Color('92fff4') if mat==pearl else Color('f54532')
  mat.emission_enabled=true
  mat.emission=mat.albedo_color
 fill.omni_range=3.7
 fill.light_color=Color('ffdfaf')
 _part(hem,0,Vector3.ZERO,Vector3(.84,.188,.024),enamel)
 for i in 19:
  for s in [-1,1]:_part(hem,0,Vector3((i-9)*.043,s*.068,-.015),Vector3(.024,.005,.005),pearl,.24*s)
 _part(hem,3,Vector3(0,0,-.023),Vector3(.05,.064,.05),blood).rotation.x=PI/2
 for x in range(-6,7):
  _part(gate_bars,0,Vector3(x*.45,2,0),Vector3(.09,4,.1),steel)
  _part(gate_bars,1,Vector3(x*.45,-.09,0),Vector3(.17,.23,.17),enamel,PI)
  _part(gate_bars,4,Vector3(x*.45,.17,.11),Vector3.ONE*.064,fire)
 _part(gate_bars,0,UP*.17,Vector3(6,.17,.16),enamel)
 _part(wedge,0,UP*1.04,Vector3(.133,2.08,.05),pearl)
 _part(wedge,0,UP*.32,Vector3(.65,.06,.09),enamel)
 for i in 5:
  var medallion:=_pivot(self,Vector3.ZERO)
  medals.append(medallion)
  _part(medallion,3,Vector3.ZERO,Vector3(.23,.32,.23),enamel).rotation.x=PI/2
  _part(medallion,4,Vector3.ZERO,Vector3.ONE*.26,pearl)
  _part(medallion,1,Vector3.ZERO,Vector3(.27,.37,.28),blood,PI)
  _part(medallion,0,UP*.62,Vector3(.013,.82,.013),enamel)
 for i in 8:
  var knot:=_pivot(self,Vector3.ZERO)
  knots.append(knot)
  _part(knot,3,Vector3.ZERO,Vector3(.055,.12,.083),blood).rotation.x=PI/2
  _part(knot,0,UP*.108,Vector3(.015,.105,.015),blood)

# Pell's broken fetter, Linn's wimple and the cook's two passengers.
func _witness(n:Node3D,i:int,ghost:Material):
 var head:=_pivot(n,UP*1.73)
 witnesses.append(head)
 _part(head,4,Vector3.ZERO,Vector3(.424,.54,.443),ghost)
 for side in [-1,1]:
  var eye:=_pivot(head,Vector3(side*.083,.025,.206))
  _part(eye,4,Vector3.ZERO,Vector3(.075,.028,.03),pearl)
  _part(eye,4,Vector3(0,0,.014),Vector3(.026,.028,.014),shade)
  _part(eye,4,Vector3(0,.049,0),Vector3(.126,.022,.031),shade,.16*side)
 _part(head,4,Vector3(0,-.12,.197),Vector3(.121,.022,.028),shade)
 _part(head,1,Vector3(0,-.033,.214),Vector3(.051,.054,.043),ghost)
 for s in [-1,1]:
  _part(n,4,Vector3(.39*s,1.23,.017),Vector3(.22,.55,.219),ghost,.22*s)
  _part(n,4,Vector3(.353*s,1.01,.209),Vector3(.22,.218,.57),ghost)
 match i:
  0:
   _part(head,2,UP*.185,Vector3(.47,.109,.5),enamel,-.16)
   _part(head,3,UP*.105,Vector3(.252,.24,.253),steel,-.16)
   for j in 5:
    _part(n,3,Vector3(-.25+j*.121,1.37-.14*sin(j*PI/4),.294),Vector3(.089,.16,.056),enamel).rotation.x=PI/2-j%2*.95
  1:
   _part(head,4,Vector3(0,.048,-.082),Vector3(.58,.622,.43),ghost)
   _part(head,3,Vector3(0,.018,.08),Vector3(.232,.29,.31),pearl).rotation.x=PI/2
   for s in [-1,1]:_part(head,2,Vector3(.226*s,-.18,0),Vector3(.19,.31,.27),ghost,.14*s)
  2:
   _part(head,4,Vector3(-.032,.186,0),Vector3(.508,.22,.49),ghost,-.19)
   _part(head,4,Vector3(0,-.083,.209),Vector3(.313,.082,.08),steel)
   for s in [-1,1]:
    var dog:=_pivot(n,Vector3(.346*s,1.24,.25))
    dogs.append(dog)
    var coat:=steel if s<0 else enamel
    _part(dog,4,Vector3(0,-.172,-.054),Vector3(.318,.484,.332),coat)
    _part(dog,4,Vector3.ZERO,Vector3(.344,.311,.32),coat)
    _part(dog,4,Vector3(0,-.047,.128),Vector3(.218,.146,.2),ghost)
    _part(dog,4,Vector3(0,-.015,.219),Vector3(.075,.058,.036),shade)
    for j in [-1,1]:
     _part(dog,1,Vector3(j*.113,.117,0),Vector3(.13,.147,.119),coat,-.24*j if s<0 else 2.53*j)
     _part(dog,4,Vector3(j*.067,.04,.14),Vector3.ONE*.04,pearl)
     _part(dog,4,Vector3(j*.086,-.273,.089),Vector3(.086,.284,.101),coat)

func _make():
 position=STAGE
 var cone:=CylinderMesh.new()
 cone.top_radius=0
 cone.radial_segments=7
 var tube:=CylinderMesh.new()
 tube.radial_segments=16
 tube.top_radius=.24
 var ring:=TorusMesh.new()
 ring.inner_radius=.84
 ring.outer_radius=1.0
 ring.rings=24
 ring.ring_segments=6
 var orb:=SphereMesh.new()
 orb.radial_segments=12
 orb.rings=6
 shapes=[BoxMesh.new(),cone,tube,ring,orb]
 steel.albedo_color=Color("352638")
 steel.metallic=.62
 steel.roughness=.34
 enamel.albedo_color=Color("ae6731")
 enamel.metallic=.72
 enamel.roughness=.28
 fire.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 fire.emission_enabled=true
 fire.emission_energy_multiplier=2.3
 shade.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 shade.albedo_color=Color("0c0714")
 # Match cut from the broken lip of the bell to a shared bowl.
 supper.position=Vector3(-.31,1.07,.67)
 _part(supper,2,Vector3(0,-.53,0),Vector3(.97,.52,.97),steel)
 _part(supper,4,Vector3.ZERO,Vector3(.51,.24,.51),enamel)
 _part(supper,3,UP*.059,Vector3(.25,.23,.25),steel)
 _part(supper,4,UP*.085,Vector3(.44,.093,.44),steel)
 meal=_part(supper,0,Vector3(.06,.135,.02),Vector3(.084,.042,.105),enamel,.32)
 _memories()
 prints.position=Vector3(.63,.016,.45)
 for side in [-1,1]:
  var pad:=Vector3(.124*side,0,.093*side)
  _part(prints,4,pad,Vector3(.105,.009,.08),shade)
  for j in 4:
   _part(prints,4,pad+Vector3((j-1.5)*.038,0,.054+.021*sin(j)),Vector3(.031,.009,.048),shade)
 flare.omni_range=13
 # A second, human-sized tolling vessel, distinct from the distant belfry.
 _part(bell,2,Vector3.ZERO,Vector3(3.6,1.34,3.6),steel)
 _part(bell,4,Vector3(0,1.22,0),Vector3(1.89,1.34,1.89),enamel)
 for h in [-1.36,-1.23,-.97,.88,1.23]:
  var r:float=1.42-h*.34
  _part(bell,3,UP*h,Vector3(r,.84,r),enamel if h!= -1.23 else fire)
 for i in 20:
  var angle:=TAU*i/20
  var axis:=Node3D.new()
  bell.add_child(axis)
  axis.rotation.y=angle
  var thorn:=_part(axis,1,Vector3(0,-.04,1.39),Vector3(.23,1.16,.18),enamel)
  thorn.rotation.x=-.34
  _part(axis,4,Vector3(0,-.42,1.59),Vector3(.104,.33,.104),fire)
  var ray:=Vector3(sin(angle),cos(angle),0)
  _part(crown,1,ray*1.15,Vector3(.16,.35 if i%5 else .78,.13),enamel,-angle)
  _part(crown,4,ray*.91,Vector3(.084,.14,.09),fire,-angle)
 for r:float in [.77,1.,1.07]:
  _part(crown,3,Vector3.ZERO,Vector3(r,.17,r),fire if r==1 else enamel).rotation.x=PI/2
 pit.position=Vector3(0,.036,-4)
 _part(pit,4,Vector3.ZERO,Vector3(5,.04,5),shade)
 for i in 15:
  var a:=TAU*i/15
  _part(pit,1,Vector3(sin(a),0,cos(a))*2.45,Vector3(.13,.52+i%4*.24,.035),fire).rotation=Vector3(PI/2,a,0)
 for i in 4:waves.append(_part(self,3,HEART,Vector3.ONE,fire))
 # Alternating links share a local X axis. Each flies free on its own arc.
 for j in 6:
  for i in 15:
   var link:=_part(self,3,Vector3.ZERO,Vector3(.39,.5,.24),enamel if i%3 else fire)
   links.append(link)
 var ghost:=ShaderMaterial.new()
 ghost.shader=Shader.new()
 ghost.shader.code="""shader_type spatial;
 render_mode unshaded, cull_disabled;
 varying vec3 world;
 void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
 void fragment(){
  float rim=pow(1.0-abs(dot(NORMAL,VIEW)),2.4);
  float etch=step(.74,fract(world.y*48.+world.x*9.));
  ALBEDO=mix(vec3(.024,.055,.09),vec3(.48,.95,1.),rim+.08*etch);
  ALPHA=.72+.27*rim;
 }"""
 for i in 36:
  var soldier:=Node3D.new()
  add_child(soldier)
  company.append(soldier)
  _part(soldier,2,Vector3(0,.85,0),Vector3(.83,.82,.61),ghost)
  _part(soldier,4,Vector3(0,1.41,0),Vector3(.88,.47,.53),ghost)
  if i<3:
   _witness(soldier,i,ghost)
   continue
  _part(soldier,4,Vector3(0,1.75,0),Vector3(.45,.54,.46),ghost)
  _part(soldier,1,Vector3(0,1.96,0),Vector3(.49,.18,.51),ghost)
  _part(soldier,0,Vector3(0,1.78,.215),Vector3(.26,.023,.042),fire)
  _part(soldier,0,Vector3(.45,1.29,.16),Vector3(.04,2.58,.04),enamel)
  _part(soldier,1,Vector3(.45,2.69,.16),Vector3(.14,.24,.08),fire)
  _part(soldier,4,Vector3(-.32,1,.23),Vector3(.56,.99,.18),ghost)
  _part(soldier,0,Vector3(-.32,1,.33),Vector3(.038,.53,.035),fire)
  _part(soldier,0,Vector3(-.32,1.09,.33),Vector3(.27,.04,.035),fire)
 var mm:=MultiMesh.new()
 mm.transform_format=MultiMesh.TRANSFORM_3D
 mm.mesh=cone
 mm.instance_count=360
 embers.multimesh=mm
 embers.material_override=fire
 embers.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _effects(e:int,t:float,rise:float):
 var age:=maxf(0,t-24)
 var burst:=smoothstep(0,.46,age)
 var bind:=smoothstep(26,34,t) if e==1 else 0.
 var drop:=smoothstep(30,34,t) if e==2 else 0.
 var vanish:=smoothstep(24,26,t) if e==3 else bind
 var tint:Color=[Color.RED,Color("ff4822"),Color("ffc566"),Color("7cfaff")][e]
 fire.albedo_color=tint
 fire.emission=tint
 prints.visible=e==2 and t>=26 and t<31
 supper.visible=e==3 and t>=40
 flare.light_color=Color("ffb25c") if supper.visible else tint
 flare.position=Vector3(0,2+rise,-1.8)
 flare.light_energy=1.24+18*exp(-absf(t-24)*5)+.22*sin(4*t)
 bell.position=HEART+UP*(.15*sin(t*1.5)-drop*6)
 bell.rotation=Vector3(.06*sin(t),t*.18,drop*.53)
 bell.scale=Vector3.ONE*maxf(.001,1-vanish)
 bell.visible=vanish<1 and drop<.88
 pit.visible=e==2 and t>=29 and t<38
 pit.scale=Vector3.ONE*maxf(.001,smoothstep(29,31,t)*(1-smoothstep(34,38,t)))
 crown.position=HEART.lerp(Vector3(0,1.72+rise,-.63),bind)
 crown.position.z+=1.96*(1-bind)
 crown.rotation.z=t*.19+burst*1.2
 crown.scale=Vector3.ONE*maxf(.001,(1.53-.57*bind)*(1.0 if e==1 else 1-burst))
 crown.visible=e==1 or burst<1
 for k in links.size():
  var j:=k/15
  var i:=k%15
  var a:=.26+TAU*j/6
  var dir:=Vector3(cos(a),sin(a),0)
  var n:=links[k]
  var dt:=maxf(0,age-.024*i)
  var pos:=HEART+Vector3(0,0,1.9)+dir*(1.44+i*.54)
  pos+=Vector3(cos(k*7.1)*4,3+sin(k*9.)*4,sin(k*4.4)*4)*dt-UP*dt*dt*2.85
  var angle:=TAU*k/30+t*.52
  var coil:=Vector3(cos(angle)*1.9,rise+.12+k*.012,sin(angle)*1.9)
  n.position=pos.lerp(coil,bind) if bind<.01 else coil+Vector3(cos(angle),.35,sin(angle))*8*(1-bind)
  n.rotation=Vector3(i%2*PI/2+dt*(1-bind)*k*.14,-angle*bind-PI/2*bind,a*(1-bind))
  n.visible=n.position.y>0 and (age<4 or e==1)
 for k in waves.size():
  var f:=clampf((age-k*.18)/1.9,0,1)
  var n:=waves[k]
  n.visible=f>0 and f<1
  n.scale=Vector3(.1+18*f,.55*(1-f)+.01,.1+18*f)
  n.rotation.x=k*.48
 for i in company.size():
  var n:=company[i]
  var row:=i/6
  var side:=1 if i%2 else -1
  var file:float=(i%6)/2
  var appear:=smoothstep(3+row*.52,6+row*.52,t)
  var leave:=smoothstep(24+row*1.56,30+row*1.56,t) if e!=1 else 0.
  var salute:=smoothstep(34,36,t)*(1-smoothstep(43,46,t)) if e==1 else 0.
  n.visible=appear>0 and leave<1
  n.position=Vector3(side*(2.95+file*1.52+sin(i*16.)*.22),-2.9*(1-appear)+leave*leave*6+.09*sin(i+t*2),1.6-row*1.86+leave*12)
  n.rotation=Vector3(.43*salute,-side*.42*(1-leave),0)
  n.scale=Vector3.ONE*maxf(.001,(.9+.12*sin(i*3.4))*(1-leave*leave))
 for i in 360:
  var a:=i*2.4+t*.23
  var f:=fposmod(i*.357+t*.14,1.)
  var r:=2.+fmod(i*.716,7.)
  var v:=Vector3(cos(a)*r,f*9.,sin(a)*r-3.)
  var h:=.05+.08*f
  if i<220 and age<3:
   var d:=Vector3(cos(a),sin(a),cos(i*5.31))
   v=HEART+d*(1.35+age*(2+f*9))-UP*age*age*1.6
   h+=.69*burst*(1-smoothstep(.2,2.,age))
  var b:=Basis(Vector3.BACK,a-PI/2).scaled_local(Vector3(.024,h,.024))
  embers.multimesh.set_instance_transform(i,Transform3D(b,v))

func _recall(w,t:float):
 var gate:int=w.road.get('ransom',-1)
 gate_bars.visible=t<4.8 and gate in [0,1,2]
 gate_bars.position=Vector3(0,lerpf(3.9,.32+.88*gate,smoothstep(.4,2.8,t)),-1.32)
 wedge.visible=gate_bars.visible and gate==2
 wedge.position=Vector3(.87,.06,-1.21)
 wedge.rotation.z=.21
 for i in 5:
  var n:=medals[i]
  var choice:int=w.seals[i] if i<w.seals.size() else -1
  var toll:=smoothstep(4.48+i*.197,5.18+i*.197,t)
  n.visible=choice in [0,1] and t>=4.8 and t<24.4
  n.get_child(1).visible=choice==0
  n.get_child(2).visible=choice==1
  n.position=Vector3((i-2)*.57,2.23+absf(i-2)*.13+1.33*(1-toll),-1.38)
  n.position.y+=.067*sin(3*t+i)+smoothstep(23.6,24.4,t)*(3 if choice==0 else -3)
  n.rotation.z=.17*sin(2*t+i)
 for i in knots.size():
  var k:=knots[i]
  k.visible=i<w.decisions.size() and t<24
  if not k.visible:continue
  var free:bool=w.decisions[i]==0
  k.position=Vector3((i-3.5)*.165,1.86+.061*sin(i+t*2),-1.28)
  k.rotation.z=.16*sin(i+t*3)
  k.get_child(0).material_override=pearl if free else blood
  k.get_child(1).visible=not free
  k.position.y+=smoothstep(20,23,t)*(1.55 if free else -1.9)
 var steal:=smoothstep(44.3,45.7,t)
 meal.position=Vector3(.06-.26*steal,.135+.45*steal,.02-.41*steal)
 for i in 3:
  var head:=witnesses[i]
  var cue:float=[9.,12.2,16.1][i] if w.ending==1 else [6.8,9.,17.][i]
  if i==0 and w.ending==1 and t>45:cue=49.1
  var dt:=t-cue
  var nod:=smoothstep(-.3,.28,dt)-smoothstep(.29,1.,dt)
  var answer:float=(smoothstep(0,.28,dt)-smoothstep(1.6,2.2,dt)) if w.ending!=3 else 0.
  head.rotation=Vector3(.25*nod+.035*sin(t*3+i),.19*sin(i+t*.86),.12*sin(t*1.27+i)*answer)
  for j in 2:
   var eye:=head.get_child(1+j)
   var blink:=maxf(.06,smoothstep(0,.145,absf(dt-.21)))
   eye.get_child(0).scale.y=.026*blink
   eye.get_child(1).scale.y=.023*blink
   eye.get_child(1).position.x=.016*sin(t*1.4+i)
   eye.get_child(2).rotation.z=(2*j-1)*(.11-.39*answer)
  head.get_child(3).scale.y=.012+.029*answer*absf(sin(dt*11))
 var pass_by:=smoothstep(12.5,17,t)
 company[0].position.z-=1.27*(smoothstep(12,13,t)-smoothstep(21,24,t))
 company[2].position.x+=pass_by*2.75
 company[2].rotation.y+=.77*pass_by-1.37*smoothstep(17,18,t)
 for i in 2:
  var look:=smoothstep(17.2+i*.38,18.2+i*.38,t)
  dogs[i].rotation=Vector3(.11*sin(4*t+i),-.7*look,(i*2-1)*.41*look)

func shot(g,t:float):
 if company.is_empty():_make()
 var e:int=g.w.ending
 var rise:=smoothstep(27,36,t)*3.3 if e==1 else 0.
 _effects(e,t,rise)
 _recall(g.w,t)
 var hero=g.avatar
 var ally=g.echo
 var turn:=smoothstep(31,34,t)
 var rest:=smoothstep(39,42,t)
 var stride:=smoothstep(34,39,t) if e==2 else 0.
 hero.visible=true
 hero.position=STAGE+Vector3(0,rise,6*stride)
 hero.rotation.y=PI*turn if e!=3 else 1.35*turn+1.79*rest
 hero.animate("idle",0.,t)
 if t<4:hero.animate("heavy",.44+.56*smoothstep(0,4,t),t)
 elif t<24:hero.animate("cast",.72*smoothstep(6,19,t),t)
 elif t<27:hero.animate("hurt",smoothstep(24,27,t),t)
 elif e==1:hero.animate("cast",.56*smoothstep(27,35,t),t)
 elif e==2 and stride>0 and stride<1:hero.animate("run",0.,t*.52)
 ally.visible=e==3
 var near_hero:=smoothstep(31,37,t)
 ally.position=STAGE+Vector3(-1.55+.65*near_hero+.41*rest,0,6*(1-smoothstep(0,6,t))+.05*rest)
 ally.rotation.y=-1.34*smoothstep(4,7,t)+1.34*smoothstep(14,18,t)-1.45*turn-1.69*rest
 if e==3:
  ally.animate("idle",0.,t)
  if t<6:ally.animate("run",0.,t*.49)
  elif t<15:ally.animate("wind",.52*sin(PI*(t-6)/9),t)
  elif t>21 and t<24:ally.animate("wind",smoothstep(21,24,t),t)
  elif t>=24 and t<26:ally.animate("strike",(t-24)/2,t)
  var laugh:=smoothstep(46,49,t)
  ally.rig.body.rotation.z+=laugh*(.31+.024*sin(t*12))
  ally.rig.hips.position.y-=laugh*.21
  ally.rig.head.rotation.z+=laugh*(.12+.04*sin(t*12))
  hero.helm.rotation.z-=laugh*.14
 # The masks are rigid: play recognition, a caught breath, then the reply.
 var listen:=smoothstep(8,10,t)-smoothstep(19,21,t)
 var recoil:=smoothstep(23.8,24.4,t)-smoothstep(25,27,t)
 var grief:=smoothstep(26,28,t)-smoothstep(31,34,t)
 hero.helm.rotation.x+=.18*listen+.23*recoil-.39*grief
 hero.helm.rotation.y+=listen*(.4-.78*smoothstep(11,13,t)+.7*smoothstep(15,17,t))
 if e==3:
  var attempt:=smoothstep(30,31.8,t)-smoothstep(32,34,t)
  var reply:=smoothstep(34.5,35.8,t)-smoothstep(36,38.7,t)
  hero.helm.rotation.x+=.19*attempt-.23*reply-.27*rest
  ally.rig.head.rotation.x+=.22*reply-.33*attempt-.32*rest+.23*smoothstep(46,48,t)
  ally.rig.head.rotation.z+=.17*reply
  ally.rig.head.rotation.y+=.36*rest
  hero.helm.rotation.y-=.38*rest
 else:
  hero.helm.rotation.x+=(-.34 if e==1 else -.26)*(smoothstep(39,42,t)-smoothstep(45,48,t))
  hero.helm.rotation.y+=(-.42 if e==1 else .52)*smoothstep(43,46,t)
 var face:Vector3=to_local(hero.helm.global_position)+UP*.07
 var other:Vector3=to_local(ally.rig.head.global_position)+UP*.08
 hem.visible=e==3 and t>=8.8 and t<12.7
 hem.position=Vector3(-.75,1.44+.071*sin(t*2),-.36)
 hem.rotation=Vector3(.41+.31*sin(t*2),.09,.16*cos(t))
 var eye:Vector3
 var aim:Vector3
 var lens:=46.
 if t<4.8:
  eye=Vector3(3.6-t*.38,3.1-.37*t,7-t*.91);aim=Vector3(.36,2.4-t*.21,-1.32);lens=51
 elif t<6.8 or (e==1 and t<8.8):
  eye=Vector3(-.47+.22*(t-5),2.48,1.55);aim=Vector3(0,2.29,-1.38);lens=39
 elif e!=3 and t<16 and (e==1 or t<12.7):
  var pell:=t<(12. if e==1 else 8.8)
  var index:=0 if pell else 1
  var focus:=to_local(witnesses[index].global_position)
  var push:=smoothstep(8.8 if pell else 12.,11.8 if pell else 15.8,t)
  eye=focus+Vector3((.77-.3*push)*(1 if pell else -1),.08,1.54-.38*push)
  aim=focus-UP*.13;lens=36
 elif e!=3 and t<20:
  var cook:=to_local(witnesses[2].global_position)
  eye=cook+Vector3(.86-.19*(t-13),.06,2.29-.54*smoothstep(16,19,t));aim=cook-UP*.28;lens=40
 elif t<8.8:
  eye=other+Vector3(1.16,-.06,-.61+(t-6)*.17);aim=other;lens=30
 elif t<12.7:
  lens=38;aim=hem.position;eye=Vector3(-.94,1.93,-1.27+.06*(t-9))
 elif t<16:
  eye=other+Vector3(1.13,.01,-.65);aim=other;lens=29
 elif t<20:
  var breath:=smoothstep(16,20,t)
  aim=face+UP*.015
  eye=aim+Vector3(-.67+.41*breath,.09,-1.14+.28*breath);lens=34
 elif t<24:
  eye=Vector3(-.5+.26*(t-20),.98,1.98+.64*(t-20));aim=HEART;lens=55
 elif t<26:
  eye=Vector3(.28,1.3+(t-24)*2,4+(t-24)*4);aim=HEART;lens=68
  eye+=Vector3(sin(t*91),cos(t*74),0)*.14*exp(-(t-24)*3)
 elif t<30:
  eye=Vector3(.92+.12*(t-26),1.64,-1.32);aim=face;lens=37
  if e!=1:eye=Vector3(-1.31,1.21,9.4-.55*(t-26));aim=Vector3(2.1,1.63,-1);lens=54
  if e==2 and t>28:eye=prints.position+Vector3(.12,.96,.46);aim=prints.position;lens=31
 elif t<35:
  if e==1:eye=Vector3(4*sin((t-32)*.49),2.1+rise,5.5);aim=face
  elif e==2:eye=Vector3(2,7.6,1.7-(t-30)*.79);aim=Vector3(0,1,-4);lens=53
  else:eye=Vector3(.11,1.6,2.7-.23*(t-30));aim=face.lerp(other,.57);lens=36
 elif t<40:
  eye=face+Vector3(1.64,.13,2.1);aim=face;lens=32
  if e==1:eye=Vector3(-2+(t-35)*.71,.34,7);aim=face-UP*1.6;lens=60
  if e==3:eye=other+Vector3(1.26,.12,1.12);aim=other;lens=31
 elif t<45:
  eye=face+Vector3(.61,-.07,1.64-(t-40)*.09);aim=face;lens=36
  if e==3:eye=Vector3(-.25,1.94,1.63+.15*(t-40));aim=supper.position;lens=30
 elif t<48.5:
  eye=face+Vector3(-.43,.07,1.45);aim=face;lens=29
  if e==3:eye=other+Vector3(.12,.02,1.47);aim=other;lens=33
 else:
  var u:=t-48.5
  eye=Vector3(0,2.4+u,8+u*2.21);aim=Vector3(0,3,-1);lens=60
  if e==1 and u<2.4:
   aim=to_local(witnesses[0].global_position);eye=aim+Vector3(.62,.04,1.28-.09*u);lens=30
  if e==2:eye=Vector3(3+u,2+u,11+u*2.3);aim=face;lens=50
  if e==3:eye=Vector3(-.22+.04*u,1.79,1.22+.16*u);aim=face.lerp(other,.51);lens=34
 fill.position=aim+(eye-aim).normalized()*1.13+Vector3(-.56,.52,0)
 fill.light_energy=1.38 if lens<50 else .42
 g.camera.position=STAGE+eye
 g.camera.look_at(STAGE+aim)
 g.camera.fov=lens
