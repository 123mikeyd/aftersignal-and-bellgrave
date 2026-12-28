extends Node3D
## The last pay. Local +Z faces the audience. Only the portrait workshop and
## bench are shared with the first winter; this Istra has no royal rig.
const LENGTH = 72.0
const SUBS = [
 [1.3,4.6,"TERN   •   White flags. All the way down the valley."],
 [5.0,7.8,"PELL   •   Somebody tell my leg. It's still running."],
 [8.4,11.8,"YOU   •   They sent this up with the keys."],
 [12.4,15.8,"YOU   •   They want you to wear it, Istra."],
 [17.0,19.0,"ISTRA   •   Oh, Pell."],
 [19.4,22.6,"ISTRA   •   How many windows do you reckon that is?"],
 [23.0,25.0,"PELL   •   With the frames?"],
 [25.6,29.7,"ISTRA   •   I won't wear it. Cut it up at first light."],
 [30.0,33.0,"ISTRA   •   Equal shares. Count the dead in."],
 [34.0,37.4,"YOU   •   That's the last of our articles, then."],
 [38.1,41.3,"ISTRA   •   Come here. You've got my braid in your mail."],
 [42.0,44.3,"YOU   •   Been there since the ford."],
 [44.9,47.0,"ISTRA   •   You could've said."],
 [47.6,50.3,"YOU   •   You'd have moved away."],
 [51.6,54.7,"ISTRA   •   Tomorrow, when I can't give you orders…"],
 [55.1,58.1,"ISTRA   •   If I ask you to stay, will you?"],
 [58.7,60.3,"YOU   •   Ask me now."],
 [61.0,62.3,"ISTRA   •   Stay."],
 [62.9,65.0,"YOU   •   I promise." ]
]
const U = Vector3.UP
const X = Vector3.RIGHT
const Z = Vector3.BACK
const O = Vector3.ZERO
const GOLD = "edb956"
const INK = "211822"
const RED = "bf1423"
const SEA = "155158"
const HIDE = "53302a"
const REST = Vector3(-.025,.707,.502)
var shop
var captain:Node3D
var braid=[]
var arms=[]
var glove=[]
var fingers=[]
const BRASS="b78140"
const GILT="eac17a"
const OXIDE="583923"
var diadem:Node3D
var tooth:Node3D
var purse:Node3D
var cover:Node3D
var sparks=[]
var rim:OmniLight3D
var lens:Camera3D
var original:Transform3D
var grain=Shader.new()
var finishes={}

func _ready():
 visibility_changed.connect(func():
  if not is_visible_in_tree(): _release())

func _exit_tree(): _release()

func _release():
 if is_instance_valid(lens): lens.global_transform=original
 lens=null
 if is_instance_valid(shop):shop._restore()

func _finish(n,c):
 if not finishes.has(c):
  var m=ShaderMaterial.new()
  m.shader=grain
  m.set_shader_parameter("dye",Color(c))
  m.set_shader_parameter("metal",float(c in [GOLD,GILT,BRASS,OXIDE]))
  m.set_shader_parameter("cloth",float(c in [SEA,"102e38","292535","402735",RED,"871222"]))
  finishes[c]=m
 n.material_override=finishes[c]
 return n

func _ell(p,v,r,c): return _finish(shop._oval(p,v,r,c),c)
func _bar(p,a,b,r,c,end=-1.): return _finish(shop._rod(p,a,b,r,c,end),c)
func _rim(p,v,r,w,c): return _finish(shop._ring(p,v,r,w,c),c)
func _joint(p,v=O): return shop._group(p,v)

func _tailor():
 captain=_joint(self,Vector3(.442,.575,0))
 var head=_joint(self)
 var skin=shop._skull(head,true)
 shop._mane(head,true)
 shop.heads.append([head,skin])
 # Exposed copper hair, no cap. Flyaways sweep into the plait at her nape.
 for i in 19:
  var q=(i-9)*.012
  var h=sqrt(1.-q*q/.018)
  _ell(head,Vector3(q,.106*h,-.012),Vector3(.028,.088*h,.151*h),["63251f","732d20","833221"][i%3]).rotation.x=.21
 for s in [-1,1]:
  _ell(head,Vector3(.113*s,-.02,0),Vector3(.021,.041,.016),"ae6950")
  _rim(head,Vector3(.12*s,-.061,.008),.016,.0025,GOLD).rotation.x=PI/2
  var leg=_joint(self,Vector3(.442+s*.113,.545,0))
  leg.rotation.y=-.48+.2*s
  _bar(leg,O,Z*.423,.109,INK,.092)
  _ell(leg,Z*.42,Vector3(.102,.106,.105),HIDE)
  _bar(leg,Z*.42,Z*.43-U*.48,.093,HIDE,.06)
  _ell(leg,Z*.5-U*.47,Vector3(.085,.077,.155),INK)
  for j in 3: _rim(leg,Z*.425-U*(.12+j*.03),.09-j*.003,.008,GOLD if j==0 else INK)
  var shoulder=_joint(captain,Vector3(.226*s,.375,0))
  _ell(shoulder,O,Vector3(.123,.112,.14),SEA)
  for j in 3:
   _ell(shoulder,Vector3(s*.014*j,.055-.037*j,0),Vector3(.128,.068,.143),["616677","3f4654","292433"][j])
   _rim(shoulder,U*(.04-.037*j),.129,.004,GOLD).scale.z=1.09
  var upper=_joint(self)
  var lower=_joint(self)
  _bar(upper,O,U,.084,SEA,.068)
  _bar(lower,O,U,.073,HIDE,.047)
  for j in 6: _rim(lower,U*(.09+.15*j),.074-j*.004,.006,GOLD if j in [0,5] else INK)
  arms.append([shoulder,upper,lower])
 _ell(captain,-Z*.097+U*.167,Vector3(.276,.41,.135),"102e38")
 _bar(captain,-U*.08,U*.38,.166,SEA,.223).scale.z=.79
 _bar(captain,U*.35,U*.485,.218,SEA,.088).scale.z=.82
 _bar(captain,U*.38,U*.65,.07,"aa634b")
 for i in 5:
  var scarf=_rim(captain,U*(.423+.019*i),.16-.013*i,.029,["292535","402735"][i%2])
  scarf.rotation.z=.13*sin(i)
  scarf.scale.z=.87
 for i in 9:
  var h=i*.032
  _ell(captain,Vector3(.03-.31*h,.079+h,.144+.126*h),Vector3(.011,.011,.008),GOLD)
 _bar(captain,U*.025,U*.105,.182,HIDE,.181).scale.z=.85
 purse=_joint(captain,Vector3(.043,.149,.18))
 _ell(purse,-U*.033,Vector3(.093,.095,.047),HIDE)
 _ell(purse,U*.021,Vector3(.085,.017,.043),INK)
 cover=_joint(purse,U*.033-Z*.038)
 _ell(cover,Z*.061-U*.046,Vector3(.098,.065,.022),"80442d").rotation.x=-.38
 _ell(cover,Z*.083-U*.076,Vector3(.015,.015,.006),GOLD)
 for i in 23:
  var knot=_joint(self)
  for s in [-1,1]:
   _ell(knot,X*.013*s,Vector3(.023,.036,.021),RED if s==1 else "871222").rotation.z=s*.64
   _ell(knot,X*.014*s+Z*.018,Vector3(.004,.03,.004),"f45332").rotation.z=s*.64
  if i in [19,20]: _rim(knot,O,.033,.006,GOLD)
  braid.append(knot)
 for i in 3:
  var palm=_joint(self)
  glove.append(palm)
  var c=HIDE if i else "343340"
  _ell(palm,-X*.007,Vector3(.057,.028,.049),c)
  _ell(palm,X*.019,Vector3(.032,.023,.05),c)
  var side=-1 if i==1 else 1
  var digits=[]
  for j in 5:
   var thumb=j==4
   var r=[.012,.0125,.0115,.01,.015][j]
   var root=Vector3(.036-.004*abs(j-1),.003,(1.5-j)*.025*side)
   if thumb: root=Vector3(-.015,-.008,.033*side)
   var knuckle=_joint(palm,root)
   var part=knuckle
   var chain=[]
   for k in 3:
    var length=[.033,.024,.017][k]*[.95,1.04,.94,.76,1.11][j]
    chain.append(part)
    _ell(part,O,Vector3(r,r,r),c)
    _bar(part,O,X*length,r,c,r*.87)
    _bar(part,U*r*.97+X*.002,U*r*.86+X*length,.0011,"956646" if i else "635e64")
    if k==2: _ell(part,X*length,Vector3(r,r*.89,r*.91),c)
    else: part=_joint(part,X*length)
    r*=.91
   digits.append(chain)
  fingers.append(digits)

func _grip(i,force,pinch):
 var side=-1 if i==1 else 1
 for j in 5:
  var digit=fingers[i][j]
  var curl=.13+.05*j+force*(.46+.05*j)
  if j==4:
   digit[0].rotation=Vector3(0,-side*(.84-.43*pinch),-.33+.24*force)
   digit[1].rotation=Vector3(0,side*(.53+.52*pinch),.15)
   digit[2].rotation.y=side*(.42+.28*force)
  else:
   digit[0].rotation.y=side*(j-1.5)*(.083-.057*force)
   digit[0].rotation.z=-curl*.61
   digit[1].rotation.z=-curl*1.24
   digit[2].rotation.z=-curl*.75

# Hammered, diamond-section wire. Batch the tracery by finish, not by bend.
func _wire(batch,c,path,radii,normal=Z,depth=.73):
 if not batch.has(c):
  var tool=SurfaceTool.new()
  tool.begin(Mesh.PRIMITIVE_TRIANGLES)
  tool.set_smooth_group(-1)
  batch[c]=tool
 var st=batch[c]
 var prev=[]
 for k in path.size():
  var tangent=(path[mini(k+1,path.size()-1)]-path[maxi(0,k-1)]).normalized()
  var side=normal.cross(tangent).normalized()*radii[k]
  var ridge=tangent.cross(side)*depth
  var v=path[k]
  var row=[v+side,v+ridge,v-side,v-ridge]
  if k:
   for j in 4:
    var n=(j+1)%4
    for pt in [prev[j],row[j],row[n],prev[j],row[n],prev[n]]: st.add_vertex(pt)
  prev=row

func _cast(parent,batch):
 for c in batch:
  var st=batch[c]
  st.generate_normals()
  var n=MeshInstance3D.new()
  parent.add_child(n)
  n.mesh=st.commit()
  _finish(n,c)

func _regalia():
 diadem=_joint(self)
 tooth=_joint(self)
 var band={}
 # Recessed blackened band between counter-wound strands of gilt wire.
 for j in 7:
  var path=[]
  var width=[]
  for k in 385:
   var a=TAU*k/384.
   var twist=a*32.+PI*(j%2)
   var dent=.0018*sin(a*7.)+.001*cos(a*17.)-.006*pow(maxf(0.,cos(a+1.1)),86.)
   var r=.154+dent
   var y=.031
   if j>0:
    y=.01 if j<3 else .052
    if j>=5: y=.031
    r+=(.009 if j>=5 else .005)+.0026*cos(twist)
    y+=(.011 if j>=5 else .003)*sin(twist)
   path.append(Vector3(r*sin(a),y+.001*sin(a*11.),r*cos(a)))
   width.append(.012 if j==0 else .0037)
  _wire(band,OXIDE if not j else (BRASS if j%2 else GILT),path,width,U,2.75 if not j else 1.)
 _cast(diadem,band)
 for i in 12:
  var sector=_joint(diadem)
  sector.rotation.y=i*TAU/12
  var point=tooth if i==0 else _joint(sector,Z*.155+U*.063)
  var frame={}
  var h=[.143,.066,.095,.129,.072,.052,.12,.071,.09,.13,.042,.079][i]
  var lean=.012*sin(i*7.)
  var tip=Vector3(lean,h,h*.18)
  var knee=tip*.51
  # Cut lancets, broken on the left. Keep the entire front fitting removable.
  _wire(frame,BRASS,[O-U*.046,O,knee,tip*.73,tip],[.002,.015,.005,.011,.0002])
  for s in [-1,1]:
   var foot=Vector3(.04*s,-.012,-.004)
   var bow=Vector3(.032*s,h*.32,.002)
   var hook=Vector3(.019*s,h*.36,.009)
   _wire(frame,BRASS,[foot-U*.027,foot,bow,knee,tip*.83],[.0003,.008,.004,.007,.0002])
   _wire(frame,GILT,[foot,hook-U*.009,hook,hook+X*.009*s+U*.005,bow+U*.012,bow+X*.006*s+U*.025],[.003,.002,.002,.0026,.004,.0002])
   var path=[]
   var widths=[]
   for k in 26:
    var u=k/25.
    var a=u*TAU*1.6
    path.append(tip*u+Vector3(s*cos(a),0,s*sin(a))*.011*(1.-u)+Z*.005)
    widths.append(.0035*(1.-u)+.0003)
   _wire(frame,GILT,path,widths)
  if i%3==0:
   var seat=Z*.012+U*.016
   _wire(frame,GILT,[seat-U*.041,seat-U*.008,seat+U*.031],[.0001,.021,.0001])
   seat+=Z*.009
   _wire(frame,"78142a",[seat-U*.031,seat-U*.008,seat+U*.022],[.0001,.014,.0001])
  _cast(point,frame)

func _build():
 shop=preload("res://opening.gd").new()
 add_child(shop)
 shop._place()
 position=shop.position
 shop.position=O
 # Clear supper from the old bench, retaining the lantern and brass cup.
 for n in shop.get_children():
  if n is MeshInstance3D and is_equal_approx(n.position.y,.74) and n.position.x>.4: n.hide()
  if n==shop.heads[1][0] or n in [shop.hand,shop.loose,shop.spoon] or n.position.is_equal_approx(shop.BOWL): n.hide()
 shop.heads.pop_back()
 grain.code="""
shader_type spatial;
uniform vec4 dye:source_color;
uniform float metal;
uniform float cloth;
varying vec3 p;
void vertex(){p=VERTEX;}
float fleck(vec2 v){
 vec3 h=fract(v.xyx*vec3(.1031,.103,.0973));
 h+=dot(h,h.yzx+33.33);
 return fract((h.x+h.y)*h.z);
}
float stain(vec2 v){
 vec2 i=floor(v),f=smoothstep(vec2(0.),vec2(1.),fract(v));
 return mix(mix(fleck(i),fleck(i+vec2(1,0)),f.x),mix(fleck(i+vec2(0,1)),fleck(i+1.),f.x),f.y);
}
void fragment(){
 vec2 q=mix(UV*vec2(270.,155.),(p.xy+p.z*vec2(.68,-.41))*700.,metal);
 float grit=fleck(floor(q*2.));
 float patina=stain(q*.12)*.64+stain(q*.51)*.36;
 float thread=sin(q.x*2.+sin(q.y*.3))*sin(q.y*2.)/(1.+length(fwidth(q)));
 float fold=sin(q.y*.25+2.*sin(q.x*.097)+patina);
 float wear=smoothstep(.56,.87,patina);
 float edge=pow(1.-max(dot(NORMAL,VIEW),0.),3.);
 ALBEDO=dye.rgb*(.47+.28*grit+.68*patina+.25*thread+cloth*.21*fold);
 ALBEDO+=cloth*wear*vec3(.044,.033,.021);
 ALBEDO*=1.-metal*.64*smoothstep(.57,.84,patina);
 ROUGHNESS=.78-.47*metal+.12*grit+.26*metal*wear;
 METALLIC=.7*metal;
 EMISSION=ALBEDO*(.032+.09*metal+edge*.19);
}
"""
 for n in shop.get_children():
  if n is MeshInstance3D and n.mesh is BoxMesh: _finish(n,"794431")
 _tailor()
 _regalia()
 rim=OmniLight3D.new()
 add_child(rim)
 rim.position=Vector3(.85,1.95,-.81)
 rim.light_color=Color("8ccaff")
 rim.omni_range=2.75
 rim.light_energy=2.4
 for i in 45: sparks.append(shop._oval(self,O,Vector3(.004,.011,.004),"ffbe58"))

func _span(node,a,b):
 node.position=a
 node.basis=Basis(Quaternion(U,(b-a).normalized())).scaled_local(Vector3(1,a.distance_to(b),1))

func _reach(i,target):
 var pair=arms[i]
 var a=to_local(pair[0].global_position)
 var d=target-a
 var bend=(X*(i*2-1)-U*1.6-Z*.4).slide(d.normalized()).normalized()
 var b=a+d*.5+bend*sqrt(maxf(.001,.108-d.length_squared()*.25))
 _span(pair[1],a,b)
 _span(pair[2],b,target)

func _beat(t,a,b,c,d): return shop._beat(t,a,b,c,d)

func _play(g,t):
 var a=g.avatar
 var laugh=_beat(t,5.7,6.7,7.4,8.5)+_beat(t,23.4,24.1,25.,26.2)
 var lean=_beat(t,37.1,41.,63.7,67.)
 var touch=_beat(t,46.,49.,63.8,66.6)
 var down=_beat(t,7.6,9.3,16.2,17.7)+_beat(t,25.,26.,30.,31.)+_beat(t,38.,39.,42.,43.)+smoothstep(64.7,66.,t)
 var crowd=_beat(t,0.,.8,7.2,8.6)+_beat(t,16.3,17.6,24.4,26.)+_beat(t,29.,30.,32.,34.)
 var refuse=_beat(t,25.25,25.81,25.94,26.38)-.68*_beat(t,26.,26.5,26.61,27.23)
 var brace=_beat(t,7.35,8.08,8.41,10.2)+_beat(t,27.,28.67,29.03,30.3)
 var pause=_beat(t,52.3,54.8,55.1,56.6)+_beat(t,59.9,60.7,61.,61.8)
 var nod=_beat(t,62.7,63.35,63.5,64.2)
 var breath=(sin(1.63*t)+.23*sin(2.94*t))*(1.-.85*pause)
 a.show()
 a.position=position-X*.452-U*.358
 a.rotation.y=PI+.54
 a.animate("idle",0,t)
 a.helm.hide()
 a.blade.hide()
 a.torso.rotation=Vector3(-.09-.13*down+.014*breath-.08*brace,0,.11+.23*lean+.052*touch+.055*brace)
 captain.rotation=Vector3(.074+.11*down+.016*breath+.041*pause,-.55,.085+.295*lean+.035*touch+.025*laugh*sin(t*14.)+.046*brace)
 for i in 2:
  var s=1-2*i
  a.legs[i].rotation=Vector3(1.48,-.23*s,.1*s)
  a.knees[i].rotation.x=-1.52
  a.feet[i].rotation.x=.04
  a.arms[i].rotation=Vector3(.21,0,.19*s)
  a.elbows[i].rotation=Vector3(.93,.21*s,0)
  var face=shop.heads[i][0]
  var look=down+.35*pause if i else down*(1.-smoothstep(63.,65.,t))
  var away=smoothstep(64.,65.7,t)*(1-i)
  face.position=captain.transform*Vector3(0,.683,.046) if i else to_local(a.helm.global_position)+Vector3(.04,.143,.038)
  face.rotation=Vector3(.035+.45*look+.022*breath+.13*nod*(1-i)-.08*laugh+s*.115*lean,s*(1.05-.49*look-.17*touch)+.025*sin(t*2.)+.2*refuse*i-1.52*away-(1.43 if not i else .16)*crowd,s*(.05+.17*touch+.034*sin(2.*t)))
  var talk=0.
  for sub in SUBS:
   if sub[2].begins_with("ISTRA" if i else "YOU") and t>=sub[0] and t<sub[1]:
    var u=t-sub[0]
    talk=abs(sin(u*12.1)*cos(u*4.2))*smoothstep(0.,.18,sub[1]-t)
  var blink=maxf(pow(maxf(0.,cos(t*1.49+i*2.4)),145.),i*_beat(t,54.65,54.8,55.,55.24))
  var smile=.18+.77*laugh+.53*_beat(t,42.,44.,50.,52.)+.42*touch-.52*smoothstep(63.,65.,t)*i
  var shut=touch*_beat(t,48.,49.,51.,52.)+.71*nod
  shop.heads[i][1].set_shader_parameter("pose",Vector4(clampf(1.-blink-.48*laugh-.22*look-shut,0.,1.),s*(5.-3.*look)-3.*away,3.*talk+5.*laugh-4.*look+3.*touch,17.*talk+12.*laugh))
  shop.heads[i][1].set_shader_parameter("warmth",smile)
 for i in braid.size():
  var u=i/22.
  var p=shop.heads[1][0].transform*Vector3(-.073,-.028,-.108)
  var q=captain.transform*Vector3(-.213,.431,.126)
  var end=captain.transform*Vector3(-.144,.21,.228)
  end=end.lerp(to_local(a.torso.to_global(Vector3(-.184,.325,-.175))),lean)
  braid[i].position=p.bezier_interpolate(q-X*.127,q+Z*.078,end,u)+X*.009*sin(u*6.+t*3.)*u
  braid[i].rotation.z=-.6*lean*u
 var lift=_beat(t,8.12,10.86,26.66,28.81)
 var settle=_beat(t,10.,10.68,10.79,11.53)
 var tip=_beat(t,26.07,26.72,27.06,28.73)
 diadem.position=REST+Vector3(.059,.26+.006*breath,-.068)*lift+U*(.017*settle-.022*tip)
 diadem.rotation=Vector3(.054*lift+.067*settle,.105*lift,-.056*lift-.124*tip)
 var join=_beat(t,38.,41.,63.5,65.)
 var clasp=Vector3(-.022,.994,.385)+U*.008*breath
 var support=diadem.position-X*.18+U*(.035-.063*lift)+Z*.016
 var holding=_beat(t,6.4,7.7,29.,30.4)
 glove[0].position=Vector3(-.32,.788,.366).lerp(support,holding).lerp(clasp,join)
 glove[0].rotation=Vector3(.13+2.65*holding+.71*join,0,.21*join)
 a.hands_rig[1].hide()
 shop._arm(a.arms[1],a.elbows[1],to_global(glove[0].position),-U-X*.45)
 var press=_beat(t,24.7,26.,29.,30.3)
 var take=smoothstep(66.29,67.17,t)
 var snap=_beat(t,65.71,66.24,66.29,66.54)
 var stash=smoothstep(68.,69.9,t)
 var socket=diadem.transform*Vector3(0,.063,.155)
 var slit=captain.transform*purse.position
 tooth.position=socket.lerp(Vector3(.169,.925,.535),take).lerp(slit+U*.082,stash)-U*.14*smoothstep(69.9,70.7,t)+U*.041*_beat(t,66.32,66.94,67.,67.77)
 tooth.rotation=diadem.rotation+Vector3(.32*take+.21*snap,-.47*take,-.69*take-.24*snap)
 tooth.visible=t<70.65
 cover.rotation.x=-2.35*_beat(t,67.,68.7,70.45,71.5)
 var steal=_beat(t,64.,66.,70.6,71.9)
 var palm=Vector3(.304,.795,.343).lerp(diadem.position+Vector3(.21,.078,.035),press)
 palm=palm.lerp(clasp+Vector3(.093,.047,.014),join).lerp(tooth.position+Vector3(.075,.066,.013),steal)
 glove[1].position=palm
 glove[1].rotation=Vector3(.14+.65*press+.47*join+.4*steal,PI,-.12+.37*steal+.17*snap)
 glove[2].position=Vector3(.699,.769,.366).lerp(slit+Vector3(.105,.073,.011),_beat(t,66.,68.,71.,72.))
 glove[2].rotation.y=PI
 var pinch=_beat(t,65.41,66.07,70.07,70.59)
 _grip(0,.13+.14*holding+.46*join,0.)
 _grip(1,.09+.31*press+.44*join+.57*pinch,pinch)
 _grip(2,.12+.42*_beat(t,67.,68.2,70.8,71.6),0.)
 for i in 2: _reach(i,glove[i+1].position)
 for i in g.party.size():
  var b=g.party[i]
  b.show()
  var turn=smoothstep(31.+i,36.+i,t)
  b.position=position+[Vector3(-1.57,0,-.73),Vector3(1.75,0,-.88),Vector3(-2.74,0,-1.64)][i]+Vector3(-1 if i!=1 else 1,0,-1)*turn
  b.rotation.y=atan2(b.position.x,b.position.z-position.z)+.07*sin(t+i)+turn*2.7
  b.animate("idle",0,t+i)

func _frame(t):
 var a=shop.heads[0][0].position
 var b=shop.heads[1][0].position
 var mid=(a+b)*.5
 var eye=Vector3(.21*sin(t*.55),1.29,1.99)
 var mark=mid-U*.11
 var angle=31.
 if t<8.:
  var u=smoothstep(-1.,9.,t)
  eye=Vector3(-5.4,4.92,6.42).lerp(Vector3(-.23,1.51,2.94),u)
  mark=Vector3(-.77,1.,-1.48).lerp(Vector3(-.49,1.17,-.21),u)
  angle=44.-12.*u
 elif t<12.:
  eye=Vector3(.29-.13*(t-8.),1.32,1.23)
  mark=diadem.position+U*.097
  angle=32.
 elif t<16.4:
  eye=Vector3(.05,1.18,1.98-.061*(t-12.))
 elif t<22.9 or (t>=50.7 and t<58.5) or (t>=60.6 and t<62.6):
  eye=Vector3(-.464+.095*sin(.51*t)+.18*smoothstep(49.,51.,t),1.376,1.04+.1*cos(t*.63))
  mark=b-X*.093-U*.018
  angle=26. if t<50. else 25.
 elif t<25.3:
  eye=Vector3(-.21,1.32,1.44-.131*(t-23.))
  mark=Vector3(-1.34,1.43,-.58)
  angle=29.
 elif t<33.6:
  var u=smoothstep(25.,33.6,t)
  eye=Vector3(-.29+.56*u,1.16+.46*u,1.61+.64*u)
  mark=mid.lerp(diadem.position,.51)
  angle=34.+4.*smoothstep(27.,29.,t)
 elif t<37.8 or (t>=47.3 and t<50.7) or (t>=58.5 and t<60.6):
  eye=Vector3(.52,1.38,.94+.09*sin(t*.76))
  mark=a+X*.094-U*.018
  angle=27.
 elif t<42.:
  eye=Vector3(-.23+.11*(t-38.),1.23,1.21)
  mark=glove[1].position.lerp(braid.back().position,.45)
  angle=26.
 elif t<64.8:
  eye=Vector3(.16*sin(t*.65),1.39,1.55-.27*smoothstep(42.,49.,t))
  mark=mid-U*.028
  angle=29.
 else:
  var u=smoothstep(65.,71.9,t)
  eye=Vector3(.205+.54*u,1.102,1.349-.39*u)
  mark=tooth.position.lerp(captain.transform*purse.position,u)+U*.036
  angle=28.-4.*u
 lens.fov=angle
 lens.global_position=to_global(eye)
 lens.look_at(to_global(mark))

func shot(g,t:float):
 if not captain: _build()
 if not lens:
  lens=g.camera
  original=lens.global_transform
  shop.lens=lens
  shop.old_fov=lens.fov
  for n in [g.avatar]+g.party: shop._remember(n)
 shop.lamp.light_energy=.67+.075*sin(13.*t)+.044*cos(18.1*t)
 for i in sparks.size():
  var h=fposmod(.32*t+.618*i,1.)
  sparks[i].position=Vector3(.9*sin(i*42.)+.27*sin(h*4.+i),.52+2.46*h,-2.95+.65*cos(i))
  sparks[i].visible=h<.95
 _play(g,t)
 _frame(t)
