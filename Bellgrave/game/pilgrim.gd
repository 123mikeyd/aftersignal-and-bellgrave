extends Node3D

# The road of unpaid debts. Tailoring coordinates in metres, facing -Z.
var kind = 0
const X = Vector3.RIGHT
const Y = Vector3.UP
const F = Vector3.FORWARD
const O = Vector3.ZERO
const INK = Color('17141e')
const JET = Color('292734')
const HIDE = Color('58332b')
const RED = Color('954d32')
const GOLD = Color('dbab61ca')
const IRON = Color('657183b0')
const EDGE = Color('cdd2c9bf')
const BONE = Color('e6d9b3')
const RAG = Color('b3a07e')
const WINE = Color('812636')
const FIRE = Color('ff701100')
static var finish:ShaderMaterial
static var archive = {}
var trunk:Node3D
var chest:MeshInstance3D
var skull:MeshInstance3D
var arms=[]
var legs=[]
var wick:MeshInstance3D
var light:OmniLight3D
var blades=[]
var current:MeshInstance3D
var offset:Vector3
var st:SurfaceTool
var cloth:Color
var flesh:Color
var saint:bool
var _eyes=[]
var _mouth:MeshInstance3D
var _speaker_host
var _last_page=-1
var _line_start=0.
var _gesture=0.

# The road dispatches idle only while travelling. Keep the same actor alive
# through the dialogue pause without overriding film or combat direction.
func _process(_dt):
 if not is_instance_valid(_speaker_host) or _speaker_host.witness!=self: return
 var game=_speaker_host.g
 if game.mode!='testimony' or game.speaker_id!=kind:
  _last_page=-1
  return
 if game.page!=_last_page:
  _last_page=game.page
  _line_start=game.clock
 var elapsed=game.clock-_line_start
 var words=str(game.lines[game.page]) if game.page<game.lines.size() else ''
 var speaking=words.begins_with(['Lark:', 'Nen:', 'Oda:'][kind])
 _gesture=smoothstep(0.,.42,elapsed)*(1.-smoothstep(1.15,2.6,elapsed))
 if not speaking: _gesture*=.18
 elif game.page%2: _gesture*=.61
 animate('talk' if speaking and elapsed<words.length()*.064 else 'idle',0.,game.clock)
 if game.statement==2:
  if game.w.pacts[game.pact_index]==1:
   skull.rotation.x-=.22
   chest.rotation.x-=.08
  else:
   skull.rotation.x-=.17*_gesture
 elif not speaking:
  skull.rotation.y+=.22*_gesture/.18
 _gesture=0.

func _ready():
 saint=kind==4
 cloth=[Color('28504f'),Color('672435'),Color('846039'),Color('304958'),JET][kind]
 flesh=[Color('ba8068'),Color('a56e53'),Color('875241'),Color('a39285'),Color('b4aaa0')][kind]
 if not finish:
  finish=ShaderMaterial.new()
  var shader=Shader.new()
  shader.code="""
shader_type spatial;
render_mode cull_disabled;
varying vec3 pos;
float grain(vec3 v){
 v=fract(v*.1031);v+=dot(v,v.yzx+33.33);return fract((v.x+v.y)*v.z);
}
void vertex(){pos=VERTEX;}
void fragment(){
 float r=grain(floor(pos*410.));
 float stain=grain(floor(pos*43.));
 float metal=step(.1,COLOR.a)*(1.-step(.94,COLOR.a));
 ALBEDO=COLOR.rgb*(.76+.31*r+.16*stain);
 ROUGHNESS=.89-metal*(.39+.21*r);
 METALLIC=metal*.72;
 if(COLOR.a<.08){EMISSION=COLOR.rgb*3.5;}
}
"""
  finish.shader=shader
 trunk=Node3D.new()
 add_child(trunk)
 trunk.scale=Vector3.ONE*[1.,1.06,.97,1.12,2.43][kind]
 trunk.position.y=-.49*trunk.scale.y if saint else 0.
 chest=_joint(trunk,Y*.97,O,'Coat')
 if not chest.mesh:
  _coat()
  _seal()
 skull=_joint(chest,Vector3(0,1.48,-.045),Y*.97,'Portrait')
 if not skull.mesh:
  _portrait()
  _seal()
 for side in [-1,1]:
  var hip=Vector3(side*.103,.87,0)
  var foot=_joint(trunk,hip,O,'Stride'+str(side))
  legs.append(foot)
  if not foot.mesh:
   _leg(side,hip)
   _seal()
  var shoulder=Vector3(side*(.27 if saint else .198),1.36,0)
  var arm=_joint(chest,shoulder,Y*.97,'Sleeve'+str(side))
  arms.append(arm)
  if not arm.mesh:
   _arm(side,shoulder)
   _seal()
  if kind==0 and side==1:
   wick=_joint(arm,Vector3(.464,1.54,-.355),shoulder,'Flame')
   if not wick.mesh:
    for j in 5:
     var a=offset+Vector3(.022*sin(j*4.),0,.018*cos(j*4.))
     _rod(a,a+Y*.088,.024,.033,FIRE)
     _rod(a+Y*.088,a+Vector3(.03*sin(j),.16+.035*j,0),.033,.001,Color('ffbd3800') if j==1 else FIRE)
    _seal()
   light=OmniLight3D.new()
   wick.add_child(light)
   light.position=Y*.1
   light.light_color=Color('ff8532')
   light.omni_range=1.48
  if saint:
   var hinge=Vector3(0,.94,-.67)
   var blade=_joint(chest,hinge,Y*.97,'Sever'+str(side))
   blades.append(blade)
   if not blade.mesh:
    _shear(side,hinge)
    _seal()
 if kind<3:
  _expression()
  if get_parent().has_method('route_story'): _speaker_host=get_parent()
 set_process(_speaker_host!=null)
 animate('idle',0,0)

func _joint(parent:Node3D,at:Vector3,base:Vector3,label:String)->MeshInstance3D:
 current=MeshInstance3D.new()
 current.name=label
 parent.add_child(current)
 current.position=at-base
 offset=at
 current.material_override=finish
 current.mesh=archive.get(str(kind)+label)
 if not current.mesh:
  st=SurfaceTool.new()
  st.begin(Mesh.PRIMITIVE_TRIANGLES)
 return current

func _seal():
 current.mesh=st.commit()
 archive[str(kind)+current.name]=current.mesh
 st=null

func _tri(a:Vector3,b:Vector3,c:Vector3,dye:Color):
 st.set_normal((c-a).cross(b-a).normalized())
 st.set_color(dye)
 st.add_vertex(a-offset)
 st.add_vertex(b-offset)
 st.add_vertex(c-offset)

func _join(a:Array,b:Array,dye:Color,closed=true):
 for i in range(a.size() if closed else a.size()-1):
  var j=(i+1)%a.size()
  _tri(a[i],a[j],b[i],dye)
  _tri(a[j],b[j],b[i],dye)

# Rings: height, width radius, depth radius, optional depth and lateral shifts.
func _cut(at:Vector3,rows:Array,dye:Color,fold=0.,count=24,opening=0.):
 var prev=[]
 for row in rows:
  var ring=[]
  for i in count:
   var u=opening+(TAU-2*opening)*i/(count if opening==0 else count-1.)
   var ripple=1.+fold*(sin(13*u+row[0]*2.)+.48*sin(7*u-row[0]))
   ring.append(at+Vector3(row[1]*sin(u)*ripple+(row[4] if row.size()>4 else 0.),row[0],-row[2]*cos(u)*ripple+(row[3] if row.size()>3 else 0.)))
  if prev: _join(prev,ring,dye,opening==0.)
  prev=ring

func _rod(a:Vector3,b:Vector3,r:float,q:float,dye:Color,n=8):
 var axis=(b-a).normalized()
 var right=axis.cross(F if absf(axis.z)<.9 else X).normalized()
 var front=right.cross(axis)
 var start=[]
 var end=[]
 for i in n:
  var v=right*cos(TAU*i/n)+front*sin(TAU*i/n)
  start.append(a+r*v)
  end.append(b+q*v)
 _join(start,end,dye)
 for i in n:
  _tri(a,start[i-1],start[i],dye)
  _tri(b,end[i],end[i-1],dye)

func _line(points:Array,r:float,dye:Color,tip=-1.):
 for i in range(1,points.size()):
  _rod(points[i-1],points[i],r,tip if tip>=0 and i==points.size()-1 else r,dye,6)

func _oval(at:Vector3,w:float,h:float,d:float,dye:Color,n=12):
 var rows=[]
 for i in 9:
  var u=PI*i/8.
  rows.append([-h*cos(u),w*sin(u),d*sin(u)])
 _cut(at,rows,dye,0.,n)

func _loop(at:Vector3,w:float,h:float,r:float,dye:Color):
 var pts=[]
 for i in 21: pts.append(at+X*w*sin(i*PI/10.)+Y*h*cos(i*PI/10.))
 _line(pts,r,dye)

func _expression():
 var base=Vector3(0,1.48,-.045)
 var a=Vector3(0,1.6,-.054)
 for s in [-1,1]:
  if kind==2 and s==1: continue
  var eye=a+Vector3(s*.034,-.004,-.092)
  var lid=_joint(skull,eye,base,'Gaze'+str(s))
  _eyes.append(lid)
  if not lid.mesh:
   var iris=[Color('478583'),Color('755445'),Color('c38437')][kind]
   _oval(eye,.021,.009,.006,INK)
   _oval(eye+F*.003,.018,.0066,.005,BONE)
   _oval(eye+F*.007,.007,.0067,.002,iris)
   _oval(eye+F*.009,.004,.005,.0015,INK)
   _oval(eye+Vector3(.002,.002,-.011),.0016,.0016,.001,BONE,6)
   _line([eye+Vector3(-s*.018,-.001,-.004),eye+Y*.006+F*.007,eye+Vector3(s*.015,.005,-.005),eye+Vector3(s*.026,.011,.002)],.002,INK,.0003)
   _seal()
 var lip=a+F*.098-Y*.078
 _mouth=_joint(skull,lip,base,'Speech')
 if not _mouth.mesh:
  _oval(lip,.023,.005,.005,INK)
  _oval(lip-Y*.004+F*.002,.015,.0025,.004,flesh.darkened(.23))
  _seal()

func _portrait():
 var a=Vector3(0,1.6,-.054)
 var jaw=.058 if kind==1 else .048
 _cut(a,[[-.122,.022,.026,-.059],[-.109,jaw,.055,-.035],[-.083,jaw+.014,.079,-.017],[-.047,.079,.094,-.002],[-.022,.083,.099],[.001,.081,.094],[.02,.085,.103],[.073,.085,.096,.007],[.103,.067,.08,.008],[.128,.032,.045],[.133,0,0]],flesh,0.,32)
 _cut(a,[[-.057,.012,.01,-.102],[-.047,.016,.017,-.108],[-.036,.012,.016,-.108],[.017,.008,.008,-.096]],flesh.lightened(.07))
 var lip=a+F*.098-Y*.076
 if kind>=3: _oval(lip,.024,.005,.004,Color('703c39'))
 for s in [-1,1]:
  var e=a+X*s*.034+F*.091-Y*.004
  if kind>=3:
   _oval(e,.023,.011,.006,Color('563733'))
   _oval(e+F*.005,.016,.0045,.003,RAG)
   _oval(e+F*.008,.005,.005,.002,FIRE)
  else:
   var ala=a+Vector3(s*.012,-.05,-.11)
   _oval(ala,.008,.006,.007,flesh)
   _oval(ala-Y*.003+F*.006,.004,.002,.0015,HIDE,8)
   _line([lip+Y*.002+F*.003,lip+Vector3(s*.007,.004,-.003),lip+Vector3(s*.027,-.004,.005)],.003,Color('703c39'),.0005)
   _line([e-X*s*.018+Y*.01+F*.006,e+Y*.013+F*.005,e+X*s*.023+Y*.009-F*.009],.0015,flesh.darkened(.38),.0004)
  _line([e-X*s*.022+F*.009+Y*.018,e+Y*.021+F*.006,e+X*s*.032+Y*.012-F*.017],.0055,HIDE if kind==2 else INK,.001)
  _line([e-X*s*.015-Y*.009+F*.007,e-Y*.015+F*.005,e+X*s*.025-Y*.01-F*.012],.0019,Color('70443a'),.0005)
  _rod(lip,lip+X*s*.029-Y*.005-F*.006,.002,.001,INK)
  _oval(a+X*s*.082-Y*.019,.015,.031,.014,flesh)
  if kind==0: _loop(a+X*s*.09-Y*.059,.01,.019,.0024,GOLD)
 if kind==0:
  _line([a+Vector3(-.066,.048,-.066),a+Vector3(-.042,.012,-.092),a+Vector3(-.028,-.039,-.094),a+Vector3(-.039,-.072,-.081)],.0026,Color('813731'),.001)
  _cut(a,[[-.24,.195,.132,.048],[-.12,.127,.127,.024],[.014,.109,.123],[.081,.102,.121],[.135,.074,.088],[.157,0,0]],INK,.061,56,.97)
  _cut(a,[[.046,.095,.108],[.074,.105,.121],[.125,.089,.103],[.165,0,0]],JET,.016,40)
  for s in [-1,1]:
   var edge=[a+Vector3(0,.111,-.124),a+Vector3(.063*s,.074,-.119),a+Vector3(.102*s,.013,-.083),a+Vector3(.13*s,-.173,-.086)]
   _line(edge,.018,INK)
   for i in edge.size(): edge[i]+=F*.018
   _line(edge,.003,GOLD)
   for i in 4:
    _rod(a+Vector3(s*.014*i,.082,-.114),a+Vector3(s*(.024+.014*i),.029+.009*i,-.102+.009*i),.014,.001,RAG if i%2 else BONE)
   for i in 6:
    _line([a+Vector3(.018*s,.074,-.102),a+Vector3((.061+i*.004)*s,.035,-.081+i*.005),a+Vector3(.087*s,-.036,-.052+i*.006),a+Vector3((.09+i*.005)*s,-.17,-.066)],.006,Color('64514a') if i%3==0 else HIDE,.001)
 elif kind==1:
  _cut(a,[[.048,.093,.104,.006],[.096,.093,.109],[.135,.071,.08],[.155,0,0]],JET,.025,32)
  for i in range(-6,7):
   var root=a+Vector3(i*.012,.071,-.083+i*i*.0012)
   _rod(root,root+Vector3(-.052,.103-.006*abs(i),.073),.024,.001,INK if i%2 else JET)
  _line([a+Vector3(.049,-.026,-.082),a+Vector3(.034,-.05,-.089),a+Vector3(.038,-.069,-.081)],.002,WINE,.0004)
  for s in [-1,1]:
   for i in 5:
    _rod(a+Vector3(s*(.002+.003*i),-.061,-.098),a+Vector3(s*(.011+.005*i),-.069-.003*i,-.102+.002*i),.0035,.0004,JET)
  _cut(a,[[-.155,.013,.025,-.067],[-.119,.055,.06,-.032],[-.09,.071,.085,-.014]],JET)
  for i in range(-10,11):
   var x=i*.0065
   _rod(a+Vector3(x,-.091+absf(x)*.51,-.099+x*x*10),a+Vector3(x*.77,-.16+absf(x)*.7+.006*sin(i*3.),-.088+x*x*8),.009,.001,INK if i%4 else JET)
 elif kind==2:
  for i in 5:
   var h=.012+i*.023
   var w=.097-.005*maxi(i-2,0)
   _cut(a,[[h,w,.11],[h+.029,w+.004,.113],[h+.032,w,.11]],BONE if i%2 else RAG,.023,36)
  _cut(a,[[.134,.088,.11],[.153,0,0]],RAG)
  _cut(a,[[-.222,.154,.123,.027],[-.08,.113,.12,.014],[.043,.116,.126],[.116,.106,.12],[.171,0,0]],INK,.04,44,.98)
  var wrap=[Vector3(-.083,.07,-.078),Vector3(.01,.006,-.117),Vector3(.06,-.009,-.098),Vector3(.096,-.021,-.034)]
  for i in range(1,wrap.size()):
   var l=a+wrap[i-1]
   var r=a+wrap[i]
   _join([l-Y*.019,l+Y*.019],[r-Y*.019,r+Y*.019],BONE,false)
   _rod(l-Y*.019,r-Y*.019,.002,.002,HIDE)
   _rod(l+Y*.013,r+Y*.013,.002,.002,RAG)
  for i in 11:
   var x=.039+.011*sin(i*4.)
   _oval(a+Vector3(x,-.005+.008*cos(i*1.9),-.119+.38*(x-.01)),.003,.002,.002,WINE,6)
   x=-.042+.015*sin(i*2.)
   _oval(a+Vector3(x,-.032+.007*cos(i*1.7),-.1+x*x*7.7),.0016,.0016,.002,HIDE,6)
  _cut(a,[[-.178,.132,.143,-.01],[-.151,.114,.128,-.007],[-.126,.095,.111]],RAG,.036,40)
 elif kind==3:
  _cut(a,[[.01,.099,.117],[.091,.11,.124],[.147,.069,.088],[.174,0,0]],BONE,.042,44)
  for s in [-1,1]:
   var root=a+Vector3(.067*s,.083,0)
   var fork=root+Vector3(.118*s,.117,.032)
   var crown=fork+Vector3(.106*s,.094,.04)
   _rod(root,fork,.033,.021,BONE)
   _rod(fork,crown,.023,.014,BONE)
   _rod(crown,crown+Vector3(.014*s,.135,-.064),.014,.001,BONE)
   for i in 3:
    var b=root.lerp(crown,.26+i*.254)
    _line([b,b+Vector3(.018*s,.088,-.018),b+Vector3(-.023*s,.15-i*.018,-.052)],.013,BONE,.001)
   _rod(a+Vector3(.053*s,.026,-.102),a+Vector3(.08*s,-.134,-.078),.026,.001,BONE)
  _rod(a+Vector3(.046,.056,-.099),a+Vector3(.019,-.093,-.146),.047,.012,BONE)
 else:
  _cut(a,[[-.408,.361,.218,.035],[-.166,.182,.174],[.042,.143,.159],[.29,.122,.139],[.481,.092,.115],[.54,0,0]],INK,.083,72,.74)
  _cut(a,[[.015,.146,.161],[.298,.118,.147],[.49,.092,.119],[.54,0,0]],JET,.042,60)
  _cut(a,[[.067,.154,.174],[.098,.151,.172]],GOLD,.03,48)
  for i in range(-6,7):
   var b=a+Vector3(.151*sin(i*.232),.088,-.177*cos(i*.232))
   _rod(b,b+Y*(.09+.07*cos(i*1.5)),.014,.001,GOLD)
   _rod(b,b-Y*(.126+.009*abs(i)),.0025,.001,GOLD)
  _oval(a+Vector3(0,-.086,-.098),.025,.046,.009,INK)
  for s in [-1,1]:
   _line([a+Vector3(.034*s,0,-.103),a+Vector3(.039*s,-.045,-.088),a+Vector3(.028*s,-.114,-.092)],.005,INK,.001)
   _line([a+Vector3(.096*s,.08,-.13),a+Vector3(.111*s,-.13,-.13),a+Vector3(.25*s,-.389,-.135)],.006,GOLD)

func _hand(s:int,at:Vector3,glove:Color):
 # Local long axis tracks the haft. Free hands spread across the chest.
 var grip=kind==0 or (kind==2 and s>0)
 var up=Y
 if kind==0 and s>0: up=(Vector3(.464,1.54,-.355)-at).normalized()
 var out=up.cross(F)*(-s)
 var palm=at+out*.022 if grip else at
 _oval(palm,.035 if grip else .051,.05,.031,glove)
 for i in 4:
  var span=[.94,1.,.93,.76][i]
  var k=palm+up*(.032-i*.021)+F*.019-out*(.005 if grip else .03)
  var mid=k-out*.032*span+F*(.017 if grip else .004)
  var end=mid-out*(.017 if grip else .025)*span-F*(.018 if grip else .006)
  var tip=end-F*(.022 if grip else .008)*span+out*(.004 if grip else -.017)*span
  _oval(k,.014,.012,.014,glove,8)
  _rod(k,mid,.012,.0105,glove)
  _oval(mid,.011,.011,.011,glove,8)
  _rod(mid,end,.0105,.009,glove)
  _rod(end,tip,.009,.007,glove)
  _oval(tip,.007,.007,.007,glove,8)
  if not grip: _rod(end+F*.007,tip+F*.006,.005,.004,glove.lightened(.24))
  if i==2: _rod(k.lerp(mid,.32),k.lerp(mid,.52),.012,.012,GOLD)
 var thumb=at+up*.034-out*.035
 _rod(palm+up*.012-F*.012,thumb,.02,.015,glove)
 _rod(thumb,thumb+F*.042+up*.003,.016,.012,glove)
 _rod(thumb+F*.042+up*.003,thumb+F*.052+out*.029-up*.015,.012,.009,glove)

func _arm(s:int,a:Vector3):
 var elbow=Vector3(.263*s,1.075,-.049)
 var hand=Vector3(.31*s,.842,-.196)
 if saint:
  elbow=Vector3(.469*s,1.012,-.184)
  hand=Vector3(.268*s,1.184,-.618)
 elif kind==0 and s>0: hand=Vector3(.38,1.211,-.302)
 elif kind==1: hand=Vector3(.042,1.203,-.211)
 elif kind==2: hand=Vector3(.315,1.08,-.327) if s>0 else Vector3(-.139,1.19,-.209)
 elif kind==3 and s<0: hand=Vector3(-.345,1.006,-.343)
 var armor=kind in [1,3]
 var sleeve=IRON if armor else cloth
 var size=1.57 if saint else 1.
 if kind==1 and s<0: elbow=a+Vector3(-.037,-.169,-.018)
 _rod(a,elbow,.082*size,.061*size,sleeve,14)
 _oval(a,.086*size,.074*size,.094*size,sleeve)
 if armor:
  for i in 3:
   var r=.095-i*.006
   _cut(a+X*i*.016*s-Y*i*.046,[[-.021,r,.122],[.016,r,.121],[.056,r*.83,.101],[.087,0,0]],BONE if kind==3 and s>0 else IRON)
   _cut(a+X*i*.016*s-Y*i*.046,[[-.022,r+.001,.124],[-.014,r+.001,.124]],GOLD)
 if kind==1 and s<0:
  _rod(elbow+Y*.047,elbow-Y*.04,.077,.038,RAG)
  _rod(elbow,elbow-Y*.061,.034,.014,HIDE)
  return
 _oval(elbow,.069*size,.073*size,.071*size,sleeve)
 _rod(elbow,hand,.072*size,.038*size,HIDE if not saint else JET,14)
 for i in range(1,8):
  var r=(.077-.0042*i)*size
  _rod(elbow.lerp(hand,i*.109),elbow.lerp(hand,i*.109+.093),r,r-.002,RAG if kind in [0,2] else (GOLD if i%3==1 else sleeve))
 var glove=flesh if kind in [0,2,4] else HIDE
 if kind<3:
  _hand(s,hand,glove)
 else:
  _oval(hand,.051*size,.067*size,.048*size,glove)
  for i in 4:
   var knuckle=hand+Vector3(.021*s,(1.55-i)*.026,-.036)*size
   var curl=knuckle-X*.057*s*size+F*.012*size
   _rod(knuckle,curl,.015*size,.012*size,glove)
   if saint:
    _rod(curl-X*.008*s,curl-X*.056*s-Y*.03,.021,.013,RAG)
    _rod(knuckle+F*.023,knuckle-X*.049*s+F*.035,.004,.001,INK)
  _rod(hand-X*.039*s*size+Y*.041*size,hand+F*.057*size,.021*size,.014*size,glove)
 if kind==0 and s>0:
  var torch=Vector3(.464,1.54,-.355)
  _rod(hand.lerp(torch,-.62),torch,.017,.026,HIDE)
  _rod(hand.lerp(torch,.7),torch,.028,.058,IRON)
  for i in 3: _rod(torch-Y*.03*i,torch-Y*(.03*i+.015),.063-.009*i,.062-.009*i,GOLD)
 elif kind==0:
  _loop(hand-X*.047,.047,.088,.014,HIDE)
  var base=hand-Y*.073
  var end=base+Vector3(-.112,-.432,-.054)
  _line([base,end,end-X*.083,base-X*.082+Y*.088,hand-X*.046],.011,IRON)
  _tri(base,base-X*.038,end,EDGE)
  _tri(base-X*.038,end-X*.038,end,EDGE)
  for i in 24:
   var tooth=base.lerp(end,i/24.)
   _tri(tooth,tooth-Y*.022,tooth+X*.016-Y*.016,EDGE)
 elif kind==2 and s>0:
  var top=Vector3(.326,1.584,-.334)
  _line([Vector3(.286,.026,-.305),hand,top,top+X*.043+Y*.108],.019,HIDE)
  _loop(top+Y*.1+X*.046,.043,.066,.009,GOLD)
  for j in 3: _rod(top-Y*.03*j,top-Y*.03*j-Y*.018,.023,.023,RAG)
 elif kind==3 and s<0:
  for d in [-1,1]:
   var mid=hand+Vector3(-.113,.32*d,.054)
   var tip=hand+Vector3(.032,.691*d,.172)
   _rod(hand,mid,.027,.023,BONE)
   _rod(mid,tip,.023,.011,BONE)
   for i in 3:
    var b=mid.lerp(tip,.28*i)
    _rod(b,b+Vector3(-.059,.119*d,.01),.014,.001,BONE)
   _rod(tip,hand+Vector3(.032,0,.172),.002,.002,RAG)
   _rod(hand,hand+Y*.115*d,.029,.028,HIDE)

func _shear(s:int,pivot:Vector3):
 var a=pivot+F*.022*s
 var grip=a+Vector3(.235*s,.205,0)
 _loop(grip,.113,.122,.022,GOLD)
 _loop(grip,.089,.098,.011,IRON)
 _rod(grip-Vector3(.076*s,.072,0),a,.026,.047,IRON)
 var tip=a+Vector3(-.318*s,-.389,-.316)
 var heel=a-X*.094*s
 var spine=heel.lerp(tip,.46)-X*.041*s+F*.024
 _tri(a,heel,spine,IRON)
 _tri(a,spine,tip,IRON)
 _tri(a+F*.006,tip,spine.lerp(a,.76)+F*.012,EDGE)
 _line([a,heel,spine,tip],.013,GOLD,.001)
 _rod(a-F*.039,a+F*.045,.054,.043,GOLD)
 _oval(a+F*.044,.024,.024,.013,WINE)

func animate(pose:String,p:float,t:float):
 if not chest: return
 p=clampf(p,0.,1.)
 var breath=sin(t*1.9+kind)
 var stride=sin(t*10.) if pose in ['walk','run','move'] else 0.
 var wind=smoothstep(0.,1.,p) if pose in ['wind','windup','aim'] else 0.
 var hit=sin(PI*pow(p,.62)) if pose in ['attack','strike','shoot'] else 0.
 if pose=='strike': wind=1.-smoothstep(0.,.46,p)
 var hurt=sin(PI*p) if pose in ['hurt','hit'] else 0.
 var death=smoothstep(0.,1.,p) if pose in ['dead','death'] else 0.
 var bow=smoothstep(0.,1.,p) if pose in ['kneel','bow','pray'] else 0.
 trunk.rotation.x=-death*1.39
 trunk.position.y=trunk.scale.y*((-.49 if saint else 0.)+.105*death+.016*absf(stride))
 chest.rotation=Vector3(-.023+.017*breath+.18*wind-.31*hit+.19*hurt-.39*bow,.072*stride+.13*wind-.15*hit,-.12*hurt)
 skull.rotation=Vector3(-.075-.014*breath-.13*float(kind==1)+.103*wind-.26*bow-.22*death+.037*sin(8*t)*float(pose=='talk'),.09*sin(.83*t+kind),-.053+.04*breath)
 for i in 2:
  var s=i*2-1
  legs[i].rotation.x=0. if saint else s*stride*.43
  arms[i].rotation.x=.018*breath-.19*s*stride+.56*wind+.28*hit-.2*hurt
  arms[i].rotation.z=s*(.038*hurt+.16*wind)
  if saint:
   blades[i].rotation.z=s*(-.27*wind+.68*hit)
   arms[i].rotation=Vector3(-.115*wind+.159*hit,-s*(.074*wind-.258*hit),.018*breath*s)
 if kind<3:
  var talk=float(pose=='talk')
  var blink=1.-smoothstep(.008,.089,absf(fposmod(t+kind*.83,3.73)-1.71))
  for eye in _eyes: eye.scale.y=lerpf(1.,.09,maxf(blink,death))
  var syllable=talk*maxf(0.,.33+.42*sin(19.*t)+.29*sin(32.*t+kind))
  _mouth.scale=Vector3(1.-.19*syllable,.35+1.65*syllable,1.)
  var accent=_gesture if _speaker_host!=null else talk*(.5+.5*sin(t*2.2))
  var rest=float(pose in ['idle','talk'])
  var sway=rest*sin(t*1.16+kind)
  skull.rotation.x+=rest*(.12 if kind==1 else .033)+.06*accent
  match kind:
   0: # Raise the light, keep the saw low.
    arms[1].rotation.x+=.073*sway+.34*accent
    arms[1].rotation.z+=.11*accent
    chest.rotation.y+=.05*sway-.16*accent
   1: # Guard the broken sun with the remaining hand.
    arms[1].rotation.x+=.04*sway+.26*accent
    arms[1].rotation.z-=.16*accent
    chest.rotation.x-=.08*accent
    skull.rotation.z+=.07*accent
   2: # Reach past the staff, then draw back.
    arms[0].rotation.x+=.07*sway+.49*accent
    arms[0].rotation.y=.32*accent
    arms[1].rotation.z+=.037*sway+.07*accent
    chest.rotation.y+=.1*accent
 if wick:
  wick.scale.y=.93+.104*sin(17*t)+.074*sin(29*t)
  wick.rotation.z=.115*sin(t*9.)
  light.light_energy=1.22*wick.scale.y

func _coat():
 var hem:float=[.16,.63,.31,.54,.5][kind]
 var w:float=[.29,.232,.265,.258,.435][kind]
 _cut(O,[[hem,w,w*.8],[hem+.05,w*.97,w*.78],[.88,.196,.152],[1,.146,.12],[1.11,.159,.123],[1.29,.223,.151],[1.37,.228,.119],[1.43,.104,.09]],cloth,.061,64)
 _cut(O,[[hem+.017,w,w*.81],[hem+.034,w*.99,w*.805]],GOLD if kind in [1,3,4] else HIDE,.061,64)
 _cut(O,[[1.33,.085,.08],[1.55,.056,.066,-.035]],flesh)
 if kind in [0,3,4]:
  _cut(O,[[1.359,.201,.148],[1.395,.163,.133,-.009],[1.436,.102,.104,-.027],[1.487,.085,.084,-.027]],INK if saint else cloth,.061,52)
  _cut(O,[[1.42,.134,.124,-.025],[1.431,.12,.118,-.025]],GOLD,.042,52)
  _oval(Vector3(0,1.41,-.159),.024,.036,.013,GOLD)
  _oval(Vector3(0,1.411,-.171),.015,.023,.009,WINE)
 _cut(O,[[.954,.176,.144],[1.033,.159,.133]],HIDE)
 for i in range(-5,6):
  _oval(Vector3(.164*sin(i*.27),.993,-.14*cos(i*.27)),.006,.006,.005,GOLD,6)
 _loop(F*.147+Y*.99,.035,.026,.007,GOLD)
 if kind in [0,2]:
  _line([Vector3(.143,1.41,0),Vector3(.124,1.347,-.126),Vector3(.044,1.24,-.161),Vector3(-.152,1.01,-.087),Vector3(-.21,.94,0)],.026,HIDE)
  var bag=Vector3(-.209,.866,-.059)
  _cut(bag,[[-.135,0,0],[-.118,.108,.091],[.05,.119,.094],[.111,.095,.074],[.117,0,0]],HIDE)
  _cut(bag,[[-.019,.121,.102],[.09,.122,.097],[.124,.083,.066],[.126,0,0]],RED)
  for s in [-1,1]:
   var a=bag+X*.06*s+F*.089
   _rod(a-Y*.082,a+Y*.086,.014,.014,HIDE)
   _loop(a+F*.014,.016,.018,.004,GOLD)
  if kind==0:
   var previous=[]
   for row in [[.272,.146,.256],[.5,.131,.232],[.69,.118,.202],[.954,.09,.16]]:
    var strip=[]
    for j in range(-12,13):
     var x=row[1]*j/12.
     strip.append(Vector3(x,row[0]+.006*sin(j*1.7),-row[2]+x*x*1.52+.006*sin(j*1.5)))
    if previous: _join(previous,strip,RAG,false)
    previous=strip
   for i in 17:
    var x=.09*sin(i*17.)
    var y=.47+.17*sin(i*1.7)
    _oval(Vector3(x,y,-.237+.12*(y-.47)+x*x*1.52),.007,.011+.009*sin(i),.006,Color('60302a'),6)
  else:
   _oval(Vector3(.08,1.215,.168),.2,.237,.15,HIDE)
   _rod(Vector3(-.23,1.37,.19),Vector3(.315,1.37,.19),.088,.088,RAG,16)
   for x in [-.147,.203]: _rod(Vector3(x,1.37,.19),Vector3(x+.031,1.37,.19),.092,.092,HIDE)
   _cut(O,[[1.22,.26,.18],[1.328,.274,.187],[1.395,.221,.16],[1.47,.121,.134,-.03]],Color('574335'),.067,60)
   _cut(O,[[1.336,.278,.19],[1.397,.224,.168],[1.455,.153,.15,-.023],[1.475,.126,.134,-.031]],Color('73553d'),.052,60)
   _loop(Vector3(.117,1.369,-.163),.038,.042,.007,GOLD)
 if kind==1:
  # Peened rings under a split red tabard. The broken sun of Orret.
  for j in 11:
   for s in [-1,1]:
    for i in 5:
     var u=.56+.205*i+.09*(j%2)
     _loop(Vector3(s*.224*sin(u),.66+.024*j,-.178*cos(u)),.013,.014,.0038,EDGE if (i+j)%4==0 else IRON)
  _cut(O,[[1.3,.244,.172],[1.39,.211,.143],[1.48,.104,.114,-.024]],IRON,.017,44)
  for j in 3:
   var y=1.315+j*.042
   _cut(O,[[y,.247-.035*j,.178-.011*j,-.011*j],[y+.012,.239-.035*j,.175-.011*j,-.011*j]],EDGE)
  var crest=Y*1.21+F*.152
  _loop(crest,.049,.05,.009,GOLD)
  for i in range(1,12):
   var v=X*sin(i*PI/6)+Y*cos(i*PI/6)
   _rod(crest+v*.06,crest+v*.09,.011,.001,GOLD)
  _rod(crest+Y*.045,crest-Y*.087,.009,.003,INK)
 if kind==3:
  for i in 5:
   var y=1.043+i*.073
   var a=.171+.018*i
   _cut(O,[[y,a,.139+i*.012],[y+.016,a,.14+i*.012],[y+.074,a-.035,.117+i*.011],[y+.1,a*.45,.1,-.017]],BONE if i>1 else IRON,.025,32)
   for s in [-1,1]:
    _line([Vector3(s*a,y+.058,0),Vector3(s*a*.55,y+.016,-.132-i*.01),Vector3(0,y-.029,-.153-i*.012)],.007,GOLD)
  _rod(Y*1.39+F*.207,Y*1.039+F*.157,.027,.001,BONE)
 if saint:
  _cut(O,[[.507,.575,.52,.18],[.63,.473,.417,.139],[1.32,.413,.242,.078],[1.44,.26,.23],[1.51,.16,.15]],INK,.091,72,.77)
  for j in 3:
   var beads=[]
   for i in range(-10,11):
    var a=Vector3(i*.023,1.174-j*.054+i*i*.0023,-.186+.00098*i*i)
    beads.append(a)
    _oval(a,.009,.013,.009,GOLD if i%2==0 else BONE,6)
   _line(beads,.004,GOLD)
  _loop(Vector3(0,1,-.19),.052,.08,.008,GOLD)

func _leg(s:int,hip:Vector3):
 if saint:
  var knee=Vector3(s*.22,.645,-.218)
  _rod(hip,knee,.151,.148,JET)
  _rod(knee,knee-F*.62,.146,.095,INK)
  _oval(knee,.167,.155,.195,JET)
  _cut(knee,[[-.143,.075,.106],[-.088,.153,.189],[.035,.167,.201],[.093,.134,.169]],Color('413944'),.05,44)
  return
 var foot=Vector3(s*.132,0,s*.055)
 var knee=foot+Y*.47+F*.024
 _rod(hip,knee,.108,.073,JET)
 _cut(foot,[[0,.078,.15,-.056],[.032,.081,.155,-.056],[.074,.075,.137,-.055],[.133,.059,.072],[.334,.081,.086],[.44,.074,.084],[.518,.078,.085,-.021]],HIDE)
 _cut(foot,[[0,.08,.153,-.056],[.026,.082,.157,-.056]],INK)
 if kind in [1,3]:
  _cut(foot,[[.122,.065,.083],[.34,.09,.092],[.435,.078,.091]],IRON if kind==1 else BONE)
  _oval(knee+F*.078,.076,.086,.043,IRON if kind==1 else BONE)
 for i in (7 if kind==2 else 2):
  var h=.155+i*(.038 if kind==2 else .207)
  var w=.07+.095*(h-.15)
  _cut(foot,[[h,w,w+.012],[h+.031,w+.004,w+.014]],RAG if kind==2 else RED,.023)
