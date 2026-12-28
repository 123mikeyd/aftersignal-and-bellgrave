extends Node3D

const LENGTH = 64.0
const U = Vector3.UP
const X = Vector3.RIGHT
const Z = Vector3.BACK
const GOLD = "c58743"
const IRON = "32303c"
const TIMES = [1.,5.,10.,15.,20.,25.,30.,35.,40.,45.,50.,55.,59.]
const DEEDS = [
 ["YOU   I went ahead of the boys. A nail went through my boot.","YOU   I sent the boys first. The rooks learnt that cry."],
 ["YOU   We hauled the cages up. The last one cleared the lip.","YOU   I cut the chain. The gate came down behind us."],
 ["YOU   I left the stroke blank. The copyist waited, pen in hand.","YOU   I wrote the copyist in. She answered muster in my place."],
 ["LARK   You paid the widows. I put the empty coat round you.","YOU   I bought graves on the south slope with the wages."]
]
const CODA = [
 ["PELL   Here, sir.","YOU   Don't call me that.","LARK   Take your hand off the iron.","YOU   Pell. Fall out.","PELL   Can't, sir. Still on the roll.","PELL   Half a penny back, if you please."],
 ["PELL   Can you hear me if I whisper?","LARK   Just. Keep talking.","YOU   It's a long way down in the dark.","PELL   I'll count the rungs for you.","PELL   One.   Two.   Mind the third.","LARK   I'm listening, love."],
 ["PELL   Then I've time to ask about that pear.","LARK   You remember?","PELL   Was it ripe?","LARK   Hard as a stone, love.","PELL   Did you leave me half?","LARK   I ate the core and all."]
]
var cues:Array=[]
var route:int
var art
var lens:Camera3D
var actor:Node3D
var saved:Array
var bodies=[]
var hands=[]
var beam:Node3D
var pans=[]
var helm:Node3D
var penny:Node3D
var breath:OmniLight3D
var rim:OmniLight3D
var dust=[]
var silver=[]
var doors=[]
var rescued=[]
var paid=false
var raised=false

const CELLS = [4,10,16,22]
var choices=[]

func subs(v:int)->Array:
 route=v
 choices=[]
 var words=["PELL   Half a penny back, if you please.","YOU   The boys knew the way through the traps.","YOU   That chain ran down to the cages.","LARK   Four cells in the fortress.","YOU   The copyist offered me her name.","YOU   Just one coat full of silver.","LARK   Caldrin's claim is over, Pell. The Bell still holds your name."]
 words.append_array(CODA[v])
 cues=[]
 for i in TIMES.size():
  cues.append([TIMES[i],(TIMES[i+1] if i+1<TIMES.size() else LENGTH)-.45,words[i]])
 return cues

func personalized(w,v:int)->Array:
 subs(v)
 _history(w)
 return cues

func _history(w):
 rescued=[]
 for id in CELLS:
  if id in w.keep.get("freed",[]):rescued.append(id)
 cues[3][2]="LARK   Prisoners we freed from their cells: %d of four."%rescued.size()
 for i in 4:
  var choice=int(w.deeds[i]) if i<w.deeds.size() else -1
  choices.append(choice)
  if choice in [0,1]:cues[[1,2,4,5][i]][2]=DEEDS[i][choice]
 raised=choices[1]==0
 paid=choices[3]==0

func _ready():
 visibility_changed.connect(_on_visibility)

func _on_visibility():
 if not is_visible_in_tree():_restore()

func _exit_tree():
 _restore()

func _restore():
 if saved.is_empty():return
 if is_instance_valid(actor):actor.visible=saved[0]
 if is_instance_valid(lens):
  lens.transform=saved[1]
  lens.fov=saved[2]
  lens.near=saved[3]
 saved.clear()

func _light(parent,at,color,power,r):
 var n=OmniLight3D.new()
 parent.add_child(n)
 n.position=at
 n.light_color=Color(color)
 n.light_energy=power
 n.omni_range=r
 return n

func _cast(i:int):
 var s=i*2-1
 var body=art._group(self,X*.78*s)
 bodies.append(body)
 var cloth="472636" if not i else "244148"
 var scarf="8c3731" if not i else "b7aa89"
 art._portrait(i==1)
 var face=art.heads[i][0]
 face.reparent(body,false)
 face.position=U*1.57
 if i:
  # Replace Istra's officer's cap and braid with Lark's folded linen coif.
  var count=face.get_child_count()
  for j in range(count-13,count):face.get_child(j).hide()
  art._oval(face,U*.082-Z*.054,Vector3(.154,.139,.163),scarf)
  for j in 3:
   art._oval(face,U*(.097+j*.014)-Z*.012,Vector3(.155,.03,.164),["83735f","cec3a6","afa082"][j]).rotation.z=.08
  for side in [-1,1]:art._oval(face,X*.122*side-Z*.068-U*.094,Vector3(.045,.221,.095),scarf).rotation.x=.25
 art._rod(body,U*.09,U*1.29,.31,cloth,.217).scale.z=.72
 art._oval(body,U*1.28,Vector3(.317,.132,.167),cloth)
 for j in 4:
  art._ring(body,U*(1.313+j*.03),.164-j*.015,.038,scarf).rotation.z=.12*sin(j+1.)
 for j in 5:art._oval(body,Vector3(.02,1.25-j*.07,.167),Vector3(.012,.012,.008),GOLD)
 art._rod(body,X*s*.22+U*1.3,X*s*.315+U*.74,.095,cloth,.054)
 var fist=art._group(body,Vector3.ZERO)
 art._glove(fist,false)
 var upper=art._rod(body,Vector3.ZERO,U,.092,cloth,.068)
 var lower=art._rod(body,Vector3.ZERO,U,.07,cloth,.051)
 var elbow=art._oval(body,Vector3.ZERO,Vector3.ONE*.071,cloth)
 hands.append([fist,upper,lower,elbow])

func _balance():
 var base=Z*.42
 art._rod(self,base,base+U*.9,.34,IRON,.21)
 art._rod(self,base+U*.9,base+U*.96,.415,"522c29")
 art._ring(self,base+U*.954,.41,.011,GOLD)
 helm=art._group(self,base+U*.96)
 art._rod(helm,U*.006,U*.185,.162,IRON,.157)
 art._oval(helm,U*.18,Vector3(.158,.168,.157),IRON)
 art._ring(helm,U*.01,.161,.008,GOLD)
 art._ring(helm,U*.21,.161,.009,GOLD)
 art._box(helm,U*.175+Z*.155,Vector3(.179,.035,.022),"090816")
 for s in [-1,1]:
  for j in 3:art._box(helm,Vector3(s*(.038+j*.023),.086,.16-j*.006),Vector3(.009,.055,.01),"0b0a13")
 art._box(helm,U*.158+Z*.171,Vector3(.018,.128,.017),GOLD)
 breath=_light(helm,U*.167+Z*.217,"7dfaff",.3,1.7)
 penny=art._group(self,Vector3.ZERO)
 art._rod(penny,-U*.004,U*.004,.033,GOLD)
 art._ring(penny,U*.005,.027,.002,"ffbe58")
 art._box(penny,U*.006,Vector3(.006,.002,.034),"ffe3a2")
 var root=-Z*1.55
 art._rod(self,root,root+U*2.61,.102,IRON,.046)
 beam=art._group(self,root+U*2.25)
 art._box(beam,Vector3.ZERO,Vector3(3.35,.074,.077),GOLD)
 art._ring(beam,Z*.08,.17,.025,GOLD).rotation.x=PI/2
 for s in [-1,1]:
  var pan=art._group(beam,X*1.58*s)
  pans.append(pan)
  for j in 3:art._rod(pan,Vector3.ZERO,Vector3(.365,-1.16,0).rotated(U,TAU*j/3.),.009,GOLD)
  art._rod(pan,-U*1.24,-U*1.16,.21,GOLD,.38)
  art._ring(pan,-U*1.16,.375,.012,"edd297")
  if s<0 and paid:
   for j in 15:
    var p=Vector3(.16*sin(j*TAU/5.),-1.16+.015*floorf(j/5.),.16*cos(j*TAU/5.))
    silver.append(art._rod(pan,p,p+U*.015,.068,"d5cebf"))
  elif s>0:
   for j in 11:
    var rag=art._rod(pan,Vector3((j-5)*.041,-1.61+.051*cos(j),.37),Vector3((j-5)*.03,-1.09,.135),.036,"632133")
    rag.rotation.x=-.4

const INSERT = Vector3(0,1.5,-7)
var stage:Node3D
var token:Node3D
var cage:Node3D
var ledger:Node3D
var signature:Node3D

# Isolated inserts behind the back wall, hidden during the two-shot.
func _inserts():
 stage=art._group(self,INSERT)
 art._box(stage,-Z*.5,Vector3(4,3,.05),"151021")
 _light(stage,Vector3(-.5,.57,.72),"ffd092",2.2,2.)
 _light(stage,Vector3(.52,.13,-.22),"94ceff",1.5,1.6)
 token=art._group(stage,Vector3.ZERO)
 if choices[0]==0:
  token.name="Nail"
  art._box(token,-U*.15,Vector3(.96,.09,.39),"674131")
  art._rod(token,-U*.11,U*.22,.036,"b4aeb4",.002)
  art._ring(token,-U*.098,.064,.013,"8c2027")
 elif choices[0]==1:
  token.name="Rook"
  art._oval(token,Vector3(-.07,-.057,0),Vector3(.23,.135,.11),"171727").rotation.z=.4
  art._oval(token,Vector3(.089,.084,0),Vector3(.12,.11,.11),"272431")
  art._oval(token,Vector3(.134,.11,.1),Vector3.ONE*.015,"ffbe58")
  for side in [-1,1]:art._rod(token,Vector3(.17,.07,0),Vector3(.37,.08+side*.045,0),.036,"958573",.003)
  for j in 5:art._oval(token,Vector3(-.18,-.08+j*.022,.091),Vector3(.21,.025,.03),"343044").rotation.z=.47-j*.064
 cage=art._group(stage,Vector3.ZERO)
 for y in [-.18,.18]:art._rod(cage,U*y,U*(y+.03),.225,GOLD)
 for j in 12:
  var bar=(X*.197).rotated(U,j*TAU/12.)
  art._rod(cage,bar-U*.18,bar+U*.18,.012,"938895")
 for j in (10 if raised else 2):
  art._ring(cage,U*(.236+.062*j),.042,.009,GOLD).rotation=Vector3(PI/2,j%2*1.17,0)
 ledger=art._group(stage,Vector3.ZERO)
 art._box(ledger,Vector3.ZERO,Vector3(.81,.59,.04),"d6b780")
 for j in 5:
  var row=U*(.18-j*.092)+Z*.024
  art._box(ledger,row,Vector3(.68,.005,.004),"815036")
  if j!=2:art._box(ledger,row-X*.18+U*.035,Vector3(.24+.05*sin(j),.022,.004),IRON)
 signature=art._group(ledger,Vector3(-.3,.031,.03))
 signature.visible=choices[2]==1
 for j in 15:
  art._rod(signature,X*.02*j+U*.028*sin(j*2.),X*.02*(j+1)+U*.028*sin((j+1)*2.),.007,"641521")

func _build(g):
 global_position=g.lifted(g.w.fort.points[23])
 route=g.variant_id
 if cues.is_empty():subs(route)
 if choices.is_empty():_history(g.w)
 art=preload("res://opening.gd").new()
 add_child(art)
 _cast(0)
 _cast(1)
 _balance()
 _inserts()
 art._box(self,-U*.03,Vector3(9,.06,9),"302938")
 art._box(self,-Z*4,Vector3(24,8,.2),"181626")
 for side in [-1,1]:art._box(self,X*5*side,Vector3(.2,8,10),"1e1926")
 if choices[3]==1:
  for j in 3:
   var grave=art._group(pans[1],Vector3((j-1)*.17,-1.16,.08*sin(j)))
   grave.rotation.z=(1-j)*.13
   art._box(grave,U*.19,Vector3(.035,.38,.04),"b99a75")
   art._box(grave,U*.27,Vector3(.15,.033,.045),"c4ad86")
 for j in 4:
  var at=X*(j-1.5)*1.44-Z*3.6
  art._box(self,at+U*1.95,Vector3(1.18,3.9,.13),"12101c")
  var gate=art._group(self,at+Z*.16)
  doors.append(gate)
  for k in 7:art._rod(gate,X*(k-3)*.17,X*(k-3)*.17+U*4,.028,IRON)
  for y in [.4,1.9,3.4]:art._box(gate,U*y,Vector3(1.2,.076,.069),GOLD)
  for k in 6:art._box(self,at-X*.7+U*(.33+k*.666),Vector3(.215,.65,.54),"413642")
  if CELLS[j] in rescued:
   art._rod(self,at+U*.18,at+U*3.76,.026,"ffbe58")
   _light(self,at+U*1.2+Z*.44,"ff9e47",1.5,2.5)
 for j in 84:dust.append(art._oval(self,Vector3.ZERO,Vector3.ONE*(.002+j%4*.001),"fff6dc" if route==2 else "ffbe58"))
 _light(self,Vector3(-1.4,2.25,1.25),"ffba80",2.8,4.)
 _light(self,Vector3(1.3,2.,1.18),"a5dafa",2.1,3.6)
 rim=_light(self,Vector3(0,2.4,-1.),["ff4027","6bbdff","ffcd7d"][route],4,6.)

func _limb(node,a:Vector3,b:Vector3):
 node.position=(a+b)*.5
 node.scale.y=a.distance_to(b)
 node.quaternion=Quaternion(U,(b-a).normalized())

func _act(i:int,t:float,speaker:String,reach:float):
 var s=i*2-1
 var body=bodies[i]
 var face=art.heads[i][0]
 var talking=speaker==("LARK" if i else "YOU")
 var jaw=absf(sin(t*12.7+i)*cos(t*5.45))*15 if talking else 0.
 var listen=1. if speaker=="PELL" else .0
 var look=smoothstep(4.,5.,t)-smoothstep(9.,10.,t)+smoothstep(24.,25.,t)-smoothstep(29.,30.,t)+smoothstep(44.,45.,t)-smoothstep(49.,50.,t)
 var grief=smoothstep(51.,56.,t)*(1.-smoothstep(59.,62.,t)) if route==2 else smoothstep(54.,61.,t)*.6
 var nod=sin(t*4.1)*.027 if talking else .0
 body.rotation.y=-s*.79
 face.position.y=1.57+.007*sin(t*2.5+i)-.03*reach-.021*grief
 face.rotation=Vector3(.31-.25*look+.104*grief+nod+.015*sin(t*2.),-s*(.22+.39*look)+.034*sin(t*1.83),s*(.049+.105*grief+.016*sin(t*3.)))
 var blink=pow(maxf(0,cos(1.74*t+i*2.2)),116.)
 var warmth=smoothstep(55.,60.,t) if route==2 and i else 0.
 var mat=art.heads[i][1]
 mat.set_shader_parameter("pose",Vector4(clampf(.91-blink-.7*grief+.08*listen,0,1),-s*(1.8+look*2.),listen*3.-grief*3.+jaw*.13,jaw))
 mat.set_shader_parameter("warmth",warmth)
 var arm=hands[i]
 var shoulder=Vector3(-s*.215,1.28,0)
 var target=Vector3(-s*.275,1.025+.014*sin(t*2.+i),.29)
 var touch=body.to_local(to_global(Vector3(s*.167,1.233,.47)))
 target=target.lerp(touch,reach)
 var axis=(target-shoulder).normalized()
 var pole=Vector3(-s*.22,-1,-.36)
 var elbow=(target+shoulder)*.5+pole.slide(axis).normalized()*sqrt(maxf(.001,.325*.325-shoulder.distance_squared_to(target)*.25))
 arm[0].position=target
 arm[0].rotation=Vector3(-.14,-s*.52,s*.28)
 arm[3].position=elbow
 _limb(arm[1],shoulder,elbow)
 _limb(arm[2],elbow,target)

func _view(eye:Vector3,focus:Vector3,fov:float):
 lens.global_position=to_global(eye)
 lens.look_at(to_global(focus),U)
 lens.fov=fov

func _cut(t:float):
 var head=U*1.54
 var ghost=helm.position+U*.16
 var progress=fposmod(t,5.)/5.
 if t<5.:
  _view(Vector3(.4-.08*t,1.35+.04*t,1.48-.06*t),ghost,28.)
 elif stage.visible:
  _view(INSERT+Vector3(.25-.5*progress,.16,1.54-.14*progress),INSERT,34.)
 elif t>=15. and t<20.:
  _view(Vector3(0,1.83-.28*progress,-1.68),U*1.65-Z*3.44,94.)
 elif t>=25. and t<30. and choices[3] in [0,1]:
  var pan=pans[0 if paid else 1].global_position-U*1.15
  _view(to_local(pan)+Vector3(.42,.57,1.55-.32*progress),to_local(pan),34.)
 elif t<55. or (route==2 and t<59.):
  var line:String=cues[int(t/5.)][2]
  if line.begins_with("PELL"):
   var direction=1 if route==2 else -1
   _view(Vector3(direction*(.44-.7*progress),1.58-.26*progress,1.63),ghost,29.-4.*progress)
  else:
   var s=1 if line.begins_with("LARK") else -1
   _view(Vector3(s*(.16+.09*progress),1.59,.74),head+X*s*.715,29.-3.*progress)
 elif route==0:
  _view(Vector3(.26,1.42,1.68-.075*(t-55.)),ghost,31.)
 elif route==1:
  _view(Vector3(-.36,2.+.28*(t-55.),2.21),ghost,43.)
 else:
  _view(Vector3(0,1.35+.12*(t-59.),2.21+.42*(t-59.)),U*1.36,39.)

func shot(g,t:float):
 if saved.is_empty():
  actor=g.avatar
  lens=g.camera
  saved=[actor.visible,lens.transform,lens.fov,lens.near]
  actor.hide()
  lens.near=.026
 if art==null:_build(g)
 token.visible=t>=5. and t<10. and choices[0] in [0,1]
 cage.visible=t>=10. and t<15. and choices[1] in [0,1]
 ledger.visible=t>=20. and t<25. and choices[2] in [0,1]
 stage.visible=token.visible or cage.visible or ledger.visible
 var lift=smoothstep(10.,14.,t)-.5
 cage.position.y=lift*(.38 if raised else -.38)
 cage.rotation.z=0. if raised else .28*sin((t-10.)*4.)
 var speaker=""
 for line in cues:
  if t>=line[0] and t<line[1]:speaker=line[2].get_slice(" ",0);break
 var release=smoothstep(40.,54.,t)
 var rest=smoothstep(51.,60.,t)
 var pulse=absf(sin(t*13.)*cos(t*4.7)) if speaker=="PELL" else 0.
 var reach=smoothstep(30.,32.,t)*(1.-smoothstep(46.,48.,t))
 _act(0,t,speaker,reach if route==0 else .45*reach)
 _act(1,t,speaker,smoothstep(43.,46.,t)*(1.-smoothstep(54.,57.,t)) if route==2 else .35*reach)
 helm.position=Z*.42+U*(.96+(.031+.023*sin(2.*t)+.009*pulse)*(1.-rest if route==2 else 1.))
 helm.rotation.y=.21*sin(t*.77)+[-.58,.39,.69][route]*release
 helm.rotation.x=[-.12,.34,0.][route]*rest
 breath.light_energy=(.16+.34*pulse+.04*sin(t*3.))*(1.-rest if route==2 else 1.)
 rim.light_energy=3.4+sin(t*2.4)*.21+[-2.,.6,4.][route]*release
 var tilt=.19 if paid else -.19
 beam.rotation.z=lerpf(tilt+.031*sin(t*1.62),[-.32,.095*sin(t*1.5),0.][route],release)
 for pan in pans:pan.rotation.z=-beam.rotation.z
 for j in silver.size():
  var coin=silver[j]
  var start=25.+(14-j)*.19
  var drop=smoothstep(start,start+1.3,t)
  coin.position.y=-1.152+.015*floorf(j/5.)+.2*sin(PI*drop)-1.3*drop*drop
  coin.position.z=.16*cos(j*TAU/5.)+.69*sqrt(drop)
  coin.rotation.x=drop*8.
  coin.visible=drop<1.
 for j in doors.size():
  doors[j].position.y=3.75*smoothstep(15.+j*.32,16.8+j*.32,t) if CELLS[j] in rescued else 0.
 penny.position=Vector3(-.25+.13*release,.967+.48*sin(PI*release),.65)
 penny.rotation=Vector3(TAU*release,0,release*TAU)
 for j in dust.size():
  var rise=1. if route==2 else -1.
  var p=Vector3(2.65*sin(j*7.)+.16*sin(t+j),fposmod(j*.713+rise*t*(.067+j%5*.021),3.7),-1.1+1.94*cos(j*2.1))
  if route==2 and j%3==0:p=p.lerp(helm.position+Vector3(.23*sin(j+t),.17+fposmod(j*.82+.37*t,2.4),.21*cos(j+t)),rest)
  dust[j].position=p
 _cut(t)
