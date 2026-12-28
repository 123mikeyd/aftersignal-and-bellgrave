extends Node3D
## The second stroke. All blocking and practical effects are sampled in film time.
const LENGTH = 68.0
const SUBS = [
 [1.2, 4.1, "PELL   •   That's my hammer. What's she mending?"],
 [5.0, 7.6, "ISTRA   •   Come here. Behind me."],
 [8.4, 11.6, "ISTRA   •   Hold me still. Whatever you hear."],
 [12.1, 14.7, "TERN   •   Captain? The watch isn't over."],
 [22.7, 24.5, "YOU   •   Let them breathe!"],
 [25.7, 27.2, "PELL   •   Run."],
 [28.3, 30.8, "ISTRA   •   They wanted you as well."],
 [31.1, 32.7, "YOU   •   Who did?"],
 [33.0, 35.7, "ISTRA   •   Please. I can't do it alone."],
 [40.1, 43.3, "THE BELL   •   Who stands surety for this crown?"],
 [44.0, 46.3, "ISTRA   •   My company."],
 [48.3, 50.4, "LINN   •   Mercy! Lent! Here, boys!"],
 [53.2, 55.6, "YOU   •   Istra. Give it back."],
 [57.0, 59.1, "ISTRA   •   I asked him twice."],
 [61.0, 63.1, "YOU   •   Pell. Look at me."],
 [64.4, 67.3, "YOU   •   How wide was the window?"]
]
const C = Vector3(0,0,-7)
const X = Vector3.RIGHT
const Y = Vector3.UP
const Z = Vector3.BACK
const STATIONS = [Vector3(-1.8,0,1.95), Vector3(2.1,0,2.2), Vector3(.3,0,3.65)]
const FALL = [51.0,49.6,47.0]
var hammer:Node3D
var hand:Node3D
var mouths=[]
var chimes=[]
var cords=[]
var splinters=[]
var seal:Node3D
var wave:Node3D
var key:OmniLight3D
var flash:OmniLight3D
var rim:OmniLight3D
var old_fov:float
var lens:Camera3D
var cast_nodes=[]
var joints={}
var giant
var flame_origin:Vector3
var prior_power:float
var was_processing:bool

func _joint(parent:Node3D,p:=Vector3.ZERO)->Node3D:
 var n=Node3D.new()
 parent.add_child(n)
 n.position=p
 return n

func _metal(hex:String,glow:=0.0):
 var m=StandardMaterial3D.new()
 m.albedo_color=Color(hex)
 m.metallic=.53
 m.roughness=.34
 m.emission_enabled=glow>0
 m.emission=m.albedo_color
 m.emission_energy_multiplier=glow
 return m

func _part(parent,mesh,mat,p:Vector3,size:Vector3):
 var n=MeshInstance3D.new()
 n.mesh=mesh
 n.material_override=mat
 parent.add_child(n)
 n.position=p
 n.scale=size
 n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 return n

func _ring(parent,mat,p:Vector3,r:float,w:float):
 var mesh=TorusMesh.new()
 mesh.inner_radius=r-w
 mesh.outer_radius=r+w
 mesh.rings=72
 mesh.ring_segments=6
 return _part(parent,mesh,mat,p,Vector3.ONE)

func _lamp(color:String,r:float):
 var n=OmniLight3D.new()
 add_child(n)
 n.light_color=Color(color)
 n.omni_range=r
 return n

# Use the supper scene's actual sculpt, hair and expression shader. Keep the
# portraits on the film, not the actors: the gameplay rigs still drive the marks.
var studio
var originals={}
var faces=[]
const SPEAKERS=["YOU","ISTRA","PELL","LINN","TERN"]

func _cast(g):
 studio=preload("res://opening.gd").new()
 add_child(studio)
 for joint in [g.avatar.helm,g.echo.rig.head,g.party[0].rig.head,g.party[1].rig.head,g.party[2].rig.head]:
  originals[joint]=joint.visible
  var i=faces.size()
  studio._portrait(i==1 or i==4)
  var head=studio.heads[i][0]
  faces.append(head)
  if i==1 or i==4:
   # Keep the plait and earrings but exchange the green uniform cap.
   for part in head.get_children():
    if part.position.y>.1:part.hide()
   studio._oval(head,Y*.117-Z*.012,Vector3(.119,.084,.13),"572021")
  if i==1:
   var gold="e0a254"
   for h in [.09,.119]:studio._ring(head,Y*h,.159,.009,gold)
   for j in 14:
    var ray=Z.rotated(Y,TAU*j/14)
    var base=Y*.097+ray*.159
    var tip=Y*(.355 if j==0 else .233+.056*cos(j*PI))+ray*.205
    studio._rod(head,base,tip,.024,gold,.001)
    studio._oval(head,base+ray*.021,Vector3(.012,.018,.01),"98251f")
  elif i==2:
   head.scale=Vector3(1.075,1.,1.)
   for j in range(-6,7):
    var start=Vector3(.01*j,-.122,.131-.004*abs(j))
    studio._rod(head,start,start-Y*(.076-.006*abs(j))+.013*Z,.013,"392426",.001)
   for j in 4:
    var a=Vector3(-.086+.003*j,-.023-.012*j,.109+.003*j)
    studio._rod(head,a,a+X*.018+Y*.008+Z*.011,.0015,"a78568")
  elif i==3:
   head.scale=Vector3(.94,.98,1.)
   studio.heads[i][1].set_shader_parameter("captain",.67)
   var hood=studio._oval(head,-Z*.075,Vector3(.205,.235,.179),"392d3b")
   studio._weave(hood)
   for j in 24:
    var a=TAU*j/24
    var v=Vector3(sin(a)*.164,cos(a)*.197,.128+.04*cos(a))
    var edge=studio._rod(head,v,v-Z*.208+Vector3(.013*sin(a),.012*cos(a),0),.031,"493749",.054)
    studio._weave(edge)
   var rim_cloth=studio._ring(head,Z*.135,.163,.012,"e3cfaf")
   rim_cloth.rotation.x=PI/2-.2
   rim_cloth.scale.z=1.20
  elif i==4:
   head.scale=Vector3(.93,.98,.97)
   studio._oval(head,Vector3(.054,0,.14),Vector3(.045,.039,.014),"1a1119")
   var strap=[Vector3(-.122,.081,.025),Vector3(-.07,.058,.129),Vector3(.032,.015,.154),Vector3(.089,.009,.122),Vector3(.13,.041,.048)]
   for j in 4:studio._rod(head,strap[j],strap[j+1],.006,"20161c")

func _expression(i,t,lids,glance,brow,jaw,grief):
 var speech=0.
 for cue in SUBS:
  if t>=cue[0] and t<cue[1] and cue[2].begins_with(SPEAKERS[i]):
   var beat=t-cue[0]
   speech=studio._beat(t,cue[0],cue[0]+.09,cue[1]-.14,cue[1])*(.15+.85*abs(sin(beat*12.6)*cos(beat*5.6)))
 var blink=pow(maxf(0,cos(t*1.58+i*2.3)),120)
 var pose=Vector4(lids*(1.-blink),glance+.6*sin(t*5+i),brow+2.*speech,jaw+18.*speech)
 studio.heads[i][1].set_shader_parameter("pose",pose)
 studio.heads[i][1].set_shader_parameter("warmth",-grief)

func _forge(g):
 _cast(g)
 giant=g.being
 prior_power=giant.intensity
 was_processing=giant.is_processing()
 giant.set_process(false)
 flame_origin=giant.flame.position
 giant.flame.position+=Y*6.
 lens=g.camera
 old_fov=lens.fov
 cast_nodes=[g.avatar.blade,g.echo.rig["wrist1"],g.echo.rig["wrist-1"]]
 for joint in [g.avatar.elbows[0],g.avatar.elbows[1],g.echo.rig["elbow1"],g.echo.rig["elbow-1"]]:
  joints[joint]=joint.transform
 visibility_changed.connect(_restore)
 var brass=_metal("e8aa51",.17)
 var iron=_metal("544856")
 var ember=_metal("ff491e",3.5)
 var spark=_metal("ffbb61",5.)
 var black=_metal("12040b")
 var box=BoxMesh.new()
 var orb=SphereMesh.new()
 orb.radial_segments=12
 orb.rings=6
 hammer=_joint(self)
 _part(hammer,box,_metal("784331"),X*.34,Vector3(.82,.043,.045))
 _part(hammer,box,iron,Vector3.ZERO,Vector3(.135,.264,.136))
 for s in [-1,1]:
  _part(hammer,box,brass,Y*s*.096,Vector3(.158,.025,.158))
  _part(hammer,box,iron,Y*s*.142,Vector3(.17,.068,.16))
  _part(hammer,box,brass,Z*s*.069,Vector3(.079,.079,.01)).rotation.z=PI/4
 for i in 5:
  _part(hammer,box,brass,X*(.12+i*.14),Vector3(.014,.056,.056))
 hand=_joint(self)
 for grip in [_joint(hammer,X*.59),hand]:
  _part(grip,orb,iron,Vector3.ZERO,Vector3(.16,.084,.155))
  for i in 4:
   _part(grip,orb,brass,Vector3(.034*i-.051,0,.047),Vector3(.034,.064,.081))
 for i in 3:
  var mouth=_joint(self)
  mouths.append(mouth)
  _part(mouth,orb,black,Vector3(0,-.044,0),Vector3(.111,.074,.059))
  for side in [-1,1]:
   _part(mouth,orb,_metal("82332d"),Vector3(.048*side,-.056,0),Vector3(.018,.067,.056))
   for j in 3:
    _part(mouth,box,brass,Vector3(side*(.007+.013*j),-.002,-.018),Vector3(.011,.016,.014))
  var bell=_joint(mouth,Vector3(0,-.012,-.033))
  chimes.append(bell)
  var skirt=CylinderMesh.new()
  skirt.top_radius=.014
  skirt.bottom_radius=.041
  skirt.height=.06
  _part(bell,skirt,_metal("a6561b",.2),-Y*.041,Vector3.ONE)
  _ring(bell,_metal("ff922d",.53),-Y*.071,.041,.004)
  _part(bell,orb,_metal("ff5116",1.2),-Y*.079,Vector3(.026,.018,.026))
  cords.append(_part(self,box,ember,Vector3.ZERO,Vector3.ONE))
 seal=_joint(self,C+Z*1.65+Y*.036)
 for radius in [3.04,3.16,3.6]:_ring(seal,ember,Vector3.ZERO,radius,.012)
 for i in 60:
  var tick=_joint(seal)
  tick.rotation.y=TAU*i/60
  _part(tick,box,spark,Z*3.37,Vector3(.022,.009,.39 if i%5==0 else .11))
  if i%10==0:
   _part(tick,box,ember,Z*1.53,Vector3(.016,.012,5.28)).rotation.y=PI/2
 wave=_ring(self,spark,Vector3.ZERO,1.,.009)
 for i in 60:splinters.append(_part(self,box,spark if i%3 else ember,Vector3.ZERO,Vector3.ONE))
 key=_lamp("ffbd88",4.)
 rim=_lamp("78cbff",7.)
 flash=_lamp("ff3b14",10.)

func _restore():
 if is_visible_in_tree():return
 if is_instance_valid(giant):
  giant.flame.position=flame_origin
  giant.intensity=prior_power
  giant.set_process(was_processing)
 if is_instance_valid(lens):lens.fov=old_fov
 for joint in originals:
  if is_instance_valid(joint):joint.visible=originals[joint]
 for joint in joints:
  if is_instance_valid(joint):joint.transform=joints[joint]
 for part in cast_nodes:
  if is_instance_valid(part):part.show()

# Two joint reach, with the bend pole kept outside the breastplate.
func _reach(upper:Node3D,fore:Node3D,end:Vector3,pole:Vector3,length:float):
 var start=upper.global_position
 var d=end-start
 var bend=pole.slide(d.normalized()).normalized()*sqrt(maxf(.0001,length*length-d.length_squared()*.25))
 var mid=start+d*.5+bend
 upper.global_basis=Basis(Quaternion(Vector3.DOWN,(mid-start).normalized()))
 fore.global_position=mid
 fore.global_basis=Basis(Quaternion(Vector3.DOWN,(end-mid).normalized())).scaled_local(Vector3(1,mid.distance_to(end)/length,1))

func _company(g,t:float,ringing:float):
 for i in 3:
  var f=g.party[i]
  var drop=clampf((t-FALL[i])/1.38,0,1)
  var draw=smoothstep(10.,13.,t)*(1.-smoothstep(46.,47.3,t))
  f.position=C+STATIONS[i]
  f.rotation=Vector3(0,atan2(STATIONS[i].x,STATIONS[i].z),0)
  f.animate("strike" if i==2 and draw>0 else "dead",.28*draw if i==2 and draw>0 else drop,minf(t,FALL[i]+1.38)+i)
  f.rig.head.rotation.x+=ringing*(.39+.057*sin(t*23+i))-.23*smoothstep(24.,25.,t)*(1.-smoothstep(27.,28.,t))
  f.rig.head.rotation.z+=.22*drop+.046*sin(t*33)*ringing
  var portrait=faces[i+2]
  portrait.global_position=f.rig.head.global_position
  portrait.quaternion=f.rig.head.global_basis.orthonormalized().get_rotation_quaternion()*Quaternion(Y,PI)
  var fear=studio._beat(t,12.+i,16.,23.,25.)+studio._beat(t,36.,37.,48.,52.)
  _expression(i+2,t,(1.+.24*fear-.38*ringing)*(1.-drop),4.*cos(i+t*1.2),6.*fear,24.*ringing,.32*fear)
  var mouth=mouths[i]
  mouth.global_transform=portrait.global_transform.rotated_local(Y,PI).translated_local(Vector3(0,-.092,-.145))
  mouth.visible=ringing>.003
  mouth.scale.y*=maxf(.002,ringing)
  chimes[i].rotation.z=sin(t*13+i)*.58
  var cord=cords[i]
  var pull=smoothstep(42.+i,46.+i,t)*(1.-smoothstep(.53,.87,drop))
  cord.visible=pull>.001
  var a:Vector3=chimes[i].global_position
  var b=a.lerp(Vector3((i-1)*3,16,-23),pull)
  cord.position=(a+b)*.5
  cord.basis=Basis(Quaternion(Y,(b-a).normalized())) if cord.visible else Basis.IDENTITY
  cord.scale=Vector3(.009,maxf(.001,a.distance_to(b)),.009)

func _pair(g,t:float,hit:float):
 var k=g.avatar
 var e=g.echo
 k.visible=true
 e.visible=true
 for n in cast_nodes:n.hide()
 var close=smoothstep(4.,8.,t)-smoothstep(23.2,24.3,t)+smoothstep(31.,34.6,t)-smoothstep(37.7,39.3,t)
 var leave=smoothstep(55.,60.8,t)
 var kneel=smoothstep(59.,61.,t)
 var bow=smoothstep(63.,67.,t)
 var recoil=exp(-hit*6.) if hit>=0 else 0.
 e.position=C+Y*(smoothstep(38.,46.,t)*1.16-.09*recoil)
 e.rotation=Vector3(0,PI+.46*(smoothstep(26.,29.,t)-smoothstep(32.,35.,t)),0)
 e.animate("idle",0.,t)
 e.rig.body.rotation.x+=-.14*recoil+.18*smoothstep(40.,45.,t)
 k.position=C+Vector3(-.405-.475*(1.-close),0,-.405-.56*(1.-close))
 k.position=k.position.lerp(C+Vector3(-2.23,0,3.75),leave)
 k.rotation=Vector3(0,PI-.54*(1.-close)-1.76*kneel,0)
 k.animate("run" if (leave>.01 and leave<.95) or (t>4.2 and t<7.7) else "idle",0.,t)
 k.torso.rotation=Vector3(.08*close-.48*kneel-.52*bow,0,.11*sin(t*3)*recoil)
 k.hip.position.y-=.45*kneel
 for i in 2:
  var s=1.-i*2
  k.legs[i].rotation.x+=1.12*kneel
  k.knees[i].rotation.x-=2.38*kneel
  var rest:Vector3=k.to_global(Vector3(s*.38,.89,-.24))
  var reach=C+Vector3(-s*(.055-.042*smoothstep(33.,35.,t)),1.13+s*.049,.264)
  var take=smoothstep(30.8,33.6,t)-smoothstep(33.6,35.,t)
  var cradle=g.party[0].rig.head.global_position+Vector3(-.05*s,.012,.16*s)
  var aim=rest.lerp(reach,clampf(close+take*.19,0.,1.)).lerp(cradle,kneel)
  _reach(k.arms[i],k.elbows[i],aim,k.global_basis.x*s-Y*.56,.32)
 hand.position=e.to_global(Vector3(.38,1.01,-.24)).lerp(C+Vector3(-.098,1.19,.35),clampf(close+.34*(smoothstep(30.5,32.,t)-smoothstep(32.,34.6,t)),0.,1.))
 _reach(e.rig["arm1"],e.rig["elbow1"],hand.position,-X-Y,.344)
 # Istra searches behind her, steels herself, then breaks eye contact.
 var seek=studio._beat(t,3.,5.4,7.4,9.)+studio._beat(t,26.,28.4,34.,35.8)
 var brace=studio._beat(t,13.,15.5,16.4,18.)+studio._beat(t,35.,36.4,37.6,39.)
 var resolve=studio._beat(t,40.,43.5,46.3,49.)
 var regret=smoothstep(53.,57.,t)
 var gasp=studio._beat(t,15.8,16.3,23.8,25.)+studio._beat(t,30.,31.,32.,33.)+studio._beat(t,37.,37.6,52.,56.)
 faces[1].global_position=e.rig.head.global_position+Y*.124+Z*.04
 faces[1].rotation=Vector3(.13+.03*sin(3*t)-.23*seek-.26*resolve+.24*regret+.23*recoil,-.87*seek+.07*sin(t*1.8)+.17*regret,.12*seek-.17*regret+.024*cos(3*t))
 faces[0].global_position=k.helm.global_position+Y*(.166-.055*kneel)+Z*(.06-.105*kneel)-X*(.043*close+.092*kneel)
 faces[0].rotation=Vector3(.04+.03*sin(4*t)-.42*studio._beat(t,38.,42.,55.,60.)+.82*kneel+.38*bow,.53+.09*close-.41*gasp-2.68*kneel+.033*cos(t*3),-.13*close+.15*bow+.12*recoil)
 _expression(1,t,(.87+.19*seek-.27*regret)*(1.-brace),-6.*seek+4.*regret,4.*seek-5.*resolve+3.*regret,3.*seek+4.*regret,.18+.32*regret)
 _expression(0,t,1.+.31*gasp-.32*kneel-.45*bow,5.*close-4.*gasp,7.*gasp-3.*bow,9.*gasp+2.*kneel,.44*kneel+.21*gasp)
 var nail:Vector3=faces[1].to_global(Vector3(0,.355,.205))
 var wind=smoothstep(10.,15.35,t)-smoothstep(17.,19.4,t)+smoothstep(33.3,36.5,t)-smoothstep(38.,40.,t)
 var blow=smoothstep(15.47,16.,t)-smoothstep(16.05,19.,t)+smoothstep(36.6,37.,t)-smoothstep(37.1,40.,t)
 var hold=e.position+Vector3(.52,1.07,.33)-Y*.28*regret
 var grip=hold.lerp(e.position+Vector3(.51,2.02,.22),wind).lerp(nail+Vector3(.53,-.132,.05),blow)
 hammer.rotation.z=lerpf(-1.19,-1.52,wind)+.99*blow
 hammer.position=grip-hammer.basis.x*.59
 _reach(e.rig["arm-1"],e.rig["elbow-1"],grip,X+Z*.38,.344)
 return nail

func _ritual(g,t:float,hit:float,nail:Vector3):
 var tide=smoothstep(37.,40.8,t)*(1.-smoothstep(57.,61.,t))
 g.being.intensity=tide
 g.being.clock=maxf(t-36.,0.)
 g.being._process(0.)
 var pulse=exp(-hit*5.) if hit>=0 else 0.
 flash.position=nail+Z*.36
 flash.light_energy=3.7*pulse+.15*tide
 rim.position=C+Vector3(-1.1,3.,-1.6)
 rim.light_color=Color("79caff").lerp(Color("ff2311"),tide)
 rim.light_energy=1.2+1.6*tide
 seal.visible=tide>.005
 seal.scale=Vector3.ONE*maxf(.001,smoothstep(37.,39.,t)*(1.-smoothstep(52.,54.,t)))
 seal.rotation.y=.27*t
 wave.visible=hit>=0 and hit<1.55
 wave.position=nail-Y*maxf(0,hit)*1.2
 wave.scale=Vector3.ONE*maxf(.01,hit*5.)
 for i in splinters.size():
  var n=splinters[i]
  n.visible=hit>=0 and hit<1.34
  if not n.visible:continue
  var v=Vector3(sin(i*7.3),.8+sin(i*1.32),cos(i*7.3))*(1.2+fmod(i*1.13,2.4))
  n.position=nail+v*hit-Y*4.9*hit*hit
  n.basis=Basis(Quaternion(Y,(v-Y*9.8*hit).normalized()))
  n.scale=Vector3(.006,.08,.006)*(1.-hit/1.4)

func _frame(at:Vector3,offset:Vector3,fov:float,roll:=0.):
 lens.position=at+offset
 lens.look_at(at)
 lens.rotate_object_local(Z,roll)
 lens.fov=fov
 key.position=at+offset.normalized()*1.15+Y*.38-X*.57
 key.light_energy=.51

func shot(g,t:float):
 if not hammer:_forge(g)
 for joint in originals:joint.hide()
 var hit=t-16. if t<33. else t-37.
 var ringing=(smoothstep(16.,16.63,t)-smoothstep(23.4,24.1,t)+smoothstep(37.,37.32,t)-smoothstep(51.,52.,t))
 _company(g,t,ringing)
 var nail:Vector3=_pair(g,t,hit)
 _ritual(g,t,hit,nail)
 var face:Vector3=faces[1].to_global(Z*.075)
 var visor:Vector3=faces[0].to_global(Z*.085)
 var pell:Vector3=g.party[0].rig.head.global_position
 var linn:Vector3=g.party[1].rig.head.global_position
 var tern:Vector3=g.party[2].rig.head.global_position
 var tremor=.037*exp(-hit*4.7)*sin(t*94) if hit>=0 else 0.
 if t<2.55:
  _frame(C+Vector3(0,1,1.54),Vector3(-5.+.52*t,3.9-.61*t,5.7),44.)
 elif t<4.25:
  _frame(hammer.position+X*.073-Y*.12,Vector3(.64,-.18+.14*(t-3.),.79),33.)
 elif t<7.5:
  _frame(face-X*.08,Vector3(-.74+.11*(t-4),.06,1.12),29.)
 elif t<10.3:
  _frame(face.lerp(visor,.46),Vector3(-1.24+.06*(t-8),.55,1.04),31.)
 elif t<12.:
  _frame(visor,Vector3(-.69,.45,.88-.1*(t-10)),31.)
 elif t<14.5:
  _frame(tern-Y*.076,Vector3(.77-.12*(t-12),.13,-1.39),34.)
 elif t<16.8:
  _frame(nail+Vector3(.19,-.13+tremor,0),Vector3(-.54+.21*(t-15),.08,1.48),37.-2.*(t-15),-.08+tremor)
 elif t<19.5:
  _frame(pell-Y*.035,Vector3(.76-.08*(t-17),.34,-.85),31.-1.4*(t-17),.08)
 elif t<21.8:
  _frame(linn-Y*.035,Vector3(-.77,.38,-.88+.043*(t-20)),32.,-.09)
 elif t<24.6:
  _frame(visor,Vector3(-.43,.19,1.32-.12*(t-22)),31.)
 elif t<27.4:
  _frame(pell,Vector3(.71-.063*(t-25),-.14,-.83),30.)
 elif t<30.9:
  _frame(face-X*.06,Vector3(-1.04+.11*(t-28),.02,.89),27.)
 elif t<32.8:
  _frame(visor,Vector3(.12,.21,1.08),30.-2.*(t-31))
 elif t<35.6:
  _frame(face.lerp(visor,.39),Vector3(-1.06-.09*(t-33),.53,1.05),30.)
 elif t<37.7:
  _frame(face+Vector3(.14,.22+tremor,0),Vector3(.89,-.38,1.59-.3*(t-36)),38.,.16+tremor)
 elif t<39.8:
  _frame(C+Z*1.6,Vector3(.1,6.+(t-37)*1.75,.4),52.,(t-38)*.44)
 elif t<43.6:
  var rise=smoothstep(39.8,43.6,t)
  _frame(Vector3(0,5.+8.*rise,-21),Vector3(-2.+rise*4.,-4.-6.*rise,20.-rise*7.),55.)
 elif t<46.7:
  _frame(face+Y*.043,Vector3(-.54+.16*(t-44),-.23,1.32),31.)
 elif t<48.5:
  _frame(tern-Y*.11,Vector3(-.75,.36+1.21*smoothstep(47.,48.4,t),-1.47),39.,-.15*(t-47))
 elif t<50.8:
  _frame(linn-Y*.09,Vector3(-1.24,.42+1.22*smoothstep(49.6,50.7,t),-1.11),37.,.09)
 elif t<53.3:
  _frame(pell-Y*.09,Vector3(1.21,.36+1.23*smoothstep(51.,52.3,t),-1.18),39.,.12-.09*(t-51))
 elif t<56.5:
  _frame(C+Y*1.79,Vector3(3.8,-1.36,2.2-(t-54)*.63),48.)
 elif t<59.4:
  _frame(face,Vector3(.15,-.21,1.22-.082*(t-57)),29.)
 elif t<63.6:
  _frame(visor.lerp(pell,.44),Vector3(-.57+.12*(t-60),.58,-2.21),45.)
  key.light_energy=.97
 else:
  var withdraw=smoothstep(63.6,68.,t)
  _frame(pell.lerp(visor,.55),Vector3(-.16+1.39*withdraw,1.21+4.1*withdraw,-2.16),42.+11.*withdraw,.13*withdraw)
  key.light_energy=.97*(1.-.92*withdraw)
