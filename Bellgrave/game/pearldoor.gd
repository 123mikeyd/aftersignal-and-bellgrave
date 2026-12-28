extends Node3D

const LENGTH = 65.0
const SUBS = [
 [1.2,4.6,"LARK:  Bell Bridge ought to be just through there."],
 [5.0,7.2,"LARK:  Here. Put your ear to it."],
 [7.8,10.6,"[ Three taps of a spoon. A pause. Two more. ]"],
 [11.1,14.2,"YOU:  That was our knock at the captain’s tent."],
 [15.1,17.6,"LARK:  There’s something in the mortar."],
 [19.1,21.2,"YOU:  Your thumb, Lark."],
 [22.0,25.2,"LARK:  Hold still. Can you feel it talking?"],
 [26.1,29.6,"ISTRA:  If you’re taking my testimony…"],
 [30.3,34.4,"ISTRA:  …start the day my little sister drowned."],
 [35.1,37.5,"CLERK:  A little nearer the shell, please."],
 [38.1,40.2,"ISTRA:  Is this close enough?"],
 [41.1,44.2,"YOU:  Istra. I can hear you."],
 [45.0,48.3,"LARK:  She can’t hear us. It’s a hearing."],
 [49.0,52.7,"ISTRA:  I’d like the bit where I stopped talking left in."],
 [55.7,58.8,"LARK:  Keep hold of my sleeve."],
 [60.1,63.6,"YOU:  I’ve got you."]
]
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const O=Vector3.ZERO
const TAPS=[7.85,8.12,8.39,9.76,10.08]
# Use the original portrait sculpts and the surgeon's winter costume, not
# the present-day captain NPC: the witness exists only in the recording.
var ink=preload("res://opening.gd").new()
var shore=preload("res://winterfilm.gd").new()
var lens:Camera3D
var optics=[]
var landing:Node3D
var masonry:Node3D
var hearing:Node3D
var wall:MeshInstance3D
var shaft:MeshInstance3D
var gem:MeshInstance3D
var palm:Node3D
var lamp:OmniLight3D
var blue:OmniLight3D
var listener:Node3D
var witness:Node3D
var stool:Node3D
var echo_drop:Node3D
var grade:Environment
var chime:AudioStreamPlayer
var last_time=-1.0

func _init():
 add_child(ink)
 add_child(shore)

func _ready():
 visibility_changed.connect(_check_exit)

func _check_exit():
 if not is_visible_in_tree(): _release()

func _exit_tree(): _release()

func _release():
 if is_instance_valid(lens):
  lens.transform=optics[0]
  lens.environment=optics[1]
  lens.fov=optics[2]
  lens.near=optics[3]
 lens=null
 if is_instance_valid(ink): ink._restore()
 if is_instance_valid(chime): chime.stop()
 last_time=-1.

func _surface(parent,shape,pos,code):
 var n=MeshInstance3D.new()
 parent.add_child(n)
 n.position=pos
 n.mesh=shape
 n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 n.material_override=shore._shader(code)
 return n

# Advect two scales of silt through a shared turbulent current. The impact
# fronts displace the surface rather than drawing opaque rings over it.
const CURRENT="""
shader_type spatial;
render_mode unshaded,cull_disabled;
uniform float clock;
float salt(vec2 p){
 vec3 q=fract(p.xyx*vec3(.1031,.11369,.13787));
 q+=dot(q,q.yzx+19.19);return fract((q.x+q.y)*q.z);
}
float drift(vec2 p){
 vec2 i=floor(p),u=fract(p);u=u*u*(3.-2.*u);
 return mix(mix(salt(i),salt(i+vec2(1,0)),u.x),mix(salt(i+vec2(0,1)),salt(i+1.),u.x),u.y);
}
float silt(vec2 p){
 mat2 m=mat2(vec2(1.72,1.25),vec2(-1.25,1.72));
 float v=0.;float w=.52;
 for(int i=0;i<5;i++){v+=w*drift(p);p=m*p+7.31;w*=.49;}
 return v;
}
vec3 tide(vec2 p,float swell){
 vec2 q=p+vec2(.12,-.32)*clock;
 float f=silt(q+2.7*swell);
 float g=silt(p*vec2(3.,1.6)-vec2(f,clock*.39)+f*2.);
 float vein=abs(g+.6*f-.81);
 float foam=exp(-vein*57.)*smoothstep(.36,.66,swell);
 vec3 c=mix(vec3(.001,.004,.014),vec3(.026,.24,.255),pow(max(0.,f*g*3.),2.)*.44);
 c+=vec3(.21,.72,.65)*(foam+.17*exp(-vein*12.));
 c+=vec3(.6,.54,.29)*smoothstep(.72,.87,g)*smoothstep(.48,.67,f);
 return c*vec3(.46,.59,.76);
}
"""
const WATER=CURRENT+"""
uniform float hit;
uniform float fall;
float pulse(float r,float age){
 float d=r-.82*age;
 return sin(d*113.)*exp(-abs(d)*17.-age*1.8)*step(0.,age);
}
void fragment(){
 vec2 p=(UV-.5)*vec2(26.,16.);
 float r=length(p);
 float v=silt(p*1.8+vec2(clock*.12,-clock*.29));
 float d=r+(.16+.35*fall)*(v-.5)-fall*1.72;
 float wave=pulse(r,clock-7.85)+pulse(r,clock-8.12)+pulse(r,clock-8.39)+pulse(r,clock-9.76)+pulse(r,clock-10.08);
 vec2 q=p/(.001+r)*(.052*wave+.15*fall/(.24+abs(d)))+p;
 vec3 c=tide(q*vec2(3.7,1.6),v);
 c+=vec3(.37,.91,.86)*(max(0.,wave)*(.16+v)+exp(-hit*6.-r*10.)*.36);
 c+=vec3(.23,.83,.71)*exp(-abs(d)*15.)*fall*(.4+v);
 ALBEDO=mix(vec3(.001,.002,.009),c,smoothstep(-.16,.04,d+.32*(1.-fall)));
}
"""
const NACRE="""
shader_type spatial;
render_mode unshaded;
uniform float clock;
void fragment(){
 float n=clamp(dot(NORMAL,VIEW),0.,1.);
 vec2 p=NORMAL.xy;
 float a=atan(p.y,p.x+.0001);
 float k=sin(34.*n+a*3.+sin(a*6.+clock)+clock*1.2);
 vec3 c=vec3(.003,.001,.008)+pow(1.-n,4.)*vec3(.24,.57,.61);
 c+=vec3(.16,.057,.096)*pow(max(0.,k),9.)*(1.-n);
 c+=vec3(1.,.74,.41)*exp(-30.*length((p-vec2(-.36,.49))*vec2(.55,1.)));
 c+=vec3(.1,.42,.52)*pow(max(0.,1.-abs(n-.87)*16.),3.)*smoothstep(-.2,.8,p.x-p.y);
 ALBEDO=c;
}
"""
const ABYSS=CURRENT+"""
void fragment(){
 vec2 p=(UV-.5)*10.;
 float r=length(p)+.0001;
 float z=log(r)-.61*(clock-59.);
 float twist=.72*z;
 vec2 q=mat2(vec2(cos(twist),sin(twist)),vec2(-sin(twist),cos(twist)))*p/r;
 float v=silt(1.8*q+z);
 vec3 c=tide(q*3.2+z*1.5,v);
 ALBEDO=c*smoothstep(.01,.64,r)+vec3(.54,.33,.15)*exp(-r*32.);
}
"""

func _light(p,c,e):
 var n=OmniLight3D.new()
 add_child(n)
 n.position=p
 n.light_color=Color(c)
 n.light_energy=e
 n.omni_range=6.
 return n

func _spoon():
 chime=AudioStreamPlayer.new()
 add_child(chime)
 var wav=AudioStreamWAV.new()
 wav.format=AudioStreamWAV.FORMAT_16_BITS
 wav.mix_rate=24000
 var data=PackedByteArray()
 data.resize(24000)
 for i in 12000:
  var x=i/24000.
  var y=sin(4240*x)*exp(-20*x)+.43*sin(11540*x)*exp(-11*x)+.32*sin(937*x)*exp(-60*x)
  data.encode_s16(i*2,int(9300*y))
 wav.data=data
 chime.stream=wav

const GOLD="cb9046"
const HIDE="37252a"

# Keep the sculpt, jaw and eyelid deformation from the opening portrait.
# Lark's healed stitch follows the moving cheek in rest coordinates.
func _surgeon():
 var face=shore.lark
 for part in face.get_children(): part.free()
 var skin=ink._skull(face,true)
 var cut="""
 float path=rest.x-40.+.78*(y+19.)+.005*pow(max(0.,-y-60.),2.);
 float healed=smoothstep(-88.,-62.,y)*(1.-smoothstep(-28.,-16.,y));
 c=mix(c,vec3(.23,.047,.046),line(path,1.2)*healed);
 c+=vec3(.22,.12,.077)*line(path-2.,.7)*healed;
 c*=1.-.45*line(y+48.-.58*(rest.x-62.),.8)*hill(rest.x-62.,0.,7.,1.);
 """
 var code=ink.COMPLEXION.replace("c=mix(skin,c,",cut+"c=mix(skin,c,")
 code=code.replace(".48,.257,.182",".52,.312,.235").replace(".038,.009,.003",".003,.002,.006").replace(".071,.164,.142",".049,.22,.205")
 skin.shader=shore._shader(code).shader
 skin.set_shader_parameter("captain",.78)
 shore.portrait=skin
 ink._oval(face,U*.086-Z*.016,Vector3(.131,.107,.149),"181420")
 ink._oval(face,U*.125-Z*.184,Vector3(.094,.086,.09),"201925")
 ink._ring(face,U*.109-Z*.155,.08,.006,GOLD).rotation.x=1.14
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var tone=Color("272332")
 for s in [-1,1]:
  var v=X*s
  ink._oval(face,v*.112-U*.02,Vector3(.021,.043,.017),"b37158")
  ink._ring(face,v*.121-U*.067,.014,.002,GOLD).rotation.x=PI/2
  ink._oval(face,v*.121-U*.091,Vector3(.005,.013,.005),"89c8bd")
  for j in 32:
   var a=.79+j*.079
   var d=v*sin(a)+Z*cos(a)
   var axis=v*cos(a)-Z*sin(a)
   var tip=d*(130.+6.*sin(j))-U*(47.+19.*sin(j*2.3))-Z*14.
   ink._lock(st,U*171.+d*48.,U*129.+d*171.,d*142.+U*12.,tip,14.+6.*cos(j),tone*(.82+.25*sin(j)),axis)
 for j in 44:
  var q=(j-21.5)*5.1
  var end=Vector3(q,61.-.003*q*q+.28*q+11.*sin(j*2.7),151.-.0047*q*q)
  var start=Vector3(42.+q*.52,189.-q*q*.002,-30.)
  var curl=end+Vector3(35.,39.,14.)
  ink._lock(st,start,Vector3(38.+q*.83,200.-q*q*.004,118.-q*q*.004),curl,end,1.7 if j%3==0 else 16.+5.*sin(j),tone*(1.+.26*cos(j)))
 # Cross the part from the left temple to cover the exposed crown.
 for j in 24:
  var t=j/23.
  var end=Vector3(-119.+46.*t,4.+53.*t+10.*sin(j*2.),49.+68.*t)
  ink._lock(st,Vector3(10.,193.,-37.),Vector3(-129.+86.*t,196.,61.+87.*t),end+Vector3(25.*t,82.,34.),end,2. if j%4==0 else 15.,tone*(.93+.25*cos(j)),X+Z)
 for i in range(2*32+44+24):
  for j in 14:
   for k in 10:
    var a=i*165+j*11+k
    for index in [a,a+11,a+12,a+12,a+1,a]: st.add_index(index)
 st.generate_normals()
 ink._mesh(face,st.commit(),O,"181420").material_override=ink.mats.locks

func _cloth(parent,p,size,c,tilt=0.):
 var n=ink._oval(parent,p,size,c)
 n.mesh.radial_segments=40
 n.mesh.rings=20
 n.rotation.z=tilt
 ink._weave(n)
 return n

func _mantle(parent,base,c):
 for j in 5:
  var w=.253-.026*j
  var p=base+U*(j*.021)
  var tilt=.129*cos(j*2.)
  _cloth(parent,p,Vector3(w,.054,w*.81),c[j%3],tilt)
  var trim=ink._ring(parent,p-U*.019,w*.948,.0025,"ad7752")
  trim.rotation.z=tilt
  trim.scale.z=.81
 for s in [-1,1]:
  var start=base+X*s*.169-U*.021+Z*.147
  var end=base-U*.142+Z*.21
  ink._rod(parent,start,end,.009,HIDE)
  ink._rod(parent,start+U*.012,end+U*.012,.002,GOLD)
  for k in 6:
   ink._oval(parent,start.lerp(end,(k+.5)/6.)+Z*.009,Vector3.ONE*.004,GOLD)
 var pin=base-U*.14+Z*.222
 ink._ring(parent,pin,.038,.005,GOLD).rotation.x=PI/2
 ink._oval(parent,pin,Vector3(.032,.033,.012),"216260")
 for j in 9:
  var a=j*TAU/9.
  ink._rod(parent,pin+Z*.012,pin+Vector3(sin(a),cos(a),.2)*.027,.002,GOLD,.0005)

func _glove(hand,wound):
 for child in hand.get_children(): child.free()
 _cloth(hand,O,Vector3(.055,.062,.042),HIDE)
 for j in 4:
  var x=(j-1.5)*.025
  var a=Vector3(x,.019,.022)
  var b=Vector3(x*1.07,.071-.006*abs(j-1),.031)
  var c=b+Vector3(x*.12,.027,.018)
  if not wound: c=b+Vector3(0,-.016,.035)
  ink._rod(hand,a,b,.014,HIDE,.012)
  ink._oval(hand,b,Vector3.ONE*.0125,HIDE)
  ink._rod(hand,b,c,.012,"563a33",.01)
  ink._oval(hand,c,Vector3.ONE*.01,"563a33")
  ink._rod(hand,a+Z*.013,b+Z*.012,.0013,"be875c")
  ink._rod(hand,b-U*.012,b-U*.008,.0135,GOLD)
 var a=Vector3(-.039,-.011,.017)
 var b=Vector3(-.061,.036,.055)
 var c=Vector3(-.047,.076,.083)
 ink._rod(hand,a,b,.021,HIDE,.017)
 ink._oval(hand,b,Vector3.ONE*.017,HIDE)
 ink._rod(hand,b,c,.016,"b46d55" if wound else HIDE,.013)
 ink._oval(hand,c,Vector3.ONE*.013,"b46d55" if wound else HIDE)
 if wound:
  ink._oval(hand,c+Z*.011,Vector3(.008,.009,.003),"de9d85").rotation.z=-.4
  ink._oval(hand,c-X*.007+Z*.011,Vector3(.003,.007,.003),"870f22").rotation.z=-.4
  ink._rod(hand,b,b+(c-b)*.33,.018,"b99f7f")

func _build():
 grade=Environment.new()
 grade.background_mode=Environment.BG_COLOR
 grade.background_color=Color("071021")
 grade.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 grade.ambient_light_color=Color("9aaccd")
 grade.ambient_light_energy=.45
 grade.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 landing=ink._group(self,O)
 hearing=ink._group(self,O)
 ink._portrait(false)
 ink._portrait(true)
 listener=ink.heads[0][0]
 witness=ink.heads[1][0]
 witness.reparent(hearing)
 for j in 3:
  var collar=_cloth(listener,-U*(.21+.023*j)-Z*.012,Vector3(.14+j*.019,.048,.137+j*.018),["802834","651928","ac3433"][j],.105*cos(j*3.))
  collar.rotation.x=-.24
 for s in [-1,1]:
  for j in 4:
   var p=Vector3(s*(.097-.006*j),.105+.002*j,.119+.008*j)
   ink._oval(witness,p,Vector3(.003,.003,.003),GOLD)
 shore.ship=ink._group(landing,O)
 shore._crew(1,0,0)
 _surgeon()
 var body=shore.rowers[0][2]
 for part in body.get_children():
  if part is MeshInstance3D and part.mesh is SphereMesh: part.hide()
 _mantle(body,U*.556,["742236","a63839","872234"])
 _cloth(body,U*.15,Vector3(.239,.266,.168),"243345")
 for j in 3:
  ink._rod(body,U*(.042+j*.023),U*(.063+j*.023),.224,HIDE if j!=1 else GOLD).scale.z=.79
 for r in shore.rowers:
  _glove(r[7],r[4]<0)
  _cloth(r[8],O,Vector3(.134,.12,.137),"34475b")
  for k in 3:
   ink._ring(r[8],U*(.055*k-.084),.15-.015*k,.004,GOLD)
  for k in 5:
   var y=k*.14-.29
   ink._ring(r[6],U*y,.068-y*.032,.003,"785c48" if k%2 else GOLD)
 stool=shore.rowers[0][2].get_parent()
 stool.position=Vector3(.42,.82,0)
 shore.rowers[0][0].hide()
 for r in shore.rowers:
  r[7].reparent(shore.ship)
 # Replace the rowing stance with boots on wet masonry.
 for child in stool.get_children():
  if child is MeshInstance3D: child.hide()
 for s in [-1,1]:
  var hip=X*s*.12
  var foot=hip*1.32-U*.75+Z*.08*s
  ink._rod(stool,hip,foot,.102,"211f29",.075)
  ink._oval(stool,foot+Z*.048,Vector3(.088,.087,.164),"342429")
  ink._rod(stool,foot,foot+U*.34,.082,"39252a",.11)
  ink._rod(stool,foot+U*.31,foot+U*.33,.114,"987451")
 palm=shore.rowers[0][7]
 var sphere=SphereMesh.new()
 sphere.radius=.044
 sphere.height=.088
 gem=_surface(palm,sphere,Vector3(0,.086,.08),NACRE)
 var sheet=QuadMesh.new()
 sheet.size=Vector2(26,16)
 wall=_surface(landing,sheet,Vector3(.17,1.43,.67),WATER)
 sheet=QuadMesh.new()
 sheet.size=Vector2(30,30)
 shaft=_surface(self,sheet,-Z*6,ABYSS)
 shaft.scale=Vector3.ONE*1.75
 masonry=ink._group(landing,O)
 var rng=RandomNumberGenerator.new()
 rng.seed=79
 for k in range(-6,7):
  for j in 9:
   ink._box(masonry,Vector3(k*.79,-.14,.55-j*.67),Vector3(.784,.276,.662),["1d2531","293443","242936"][rng.randi()%3])
 for s in [-1,1]:
  for j in 12:
   var root=Vector3(s*2.55,.29+.58*j,.27)
   ink._box(masonry,root,Vector3(1.04,.569,1.15),"343042")
   for h in 3:
    var a=root-X*s*(.45-h*.17)-Z*.59
    ink._rod(masonry,a-U*.289,a+U*.289,.105,"414156")
  for k in 35:
   var a=Vector3(s*rng.randf_range(1.27,2.22),0,rng.randf_range(-3.,.3))
   var b=a+U*rng.randf_range(.38,1.84)+X*rng.randf_range(-.31,.3)
   ink._rod(masonry,a,b,.013,"76634d",.004)
   ink._rod(masonry,b,b+U*.17,.027,"8a5638",.014)
  for j in 9:
   var a=Vector3(s*1.63,.035,-.5-j*.59)
   ink._rod(masonry,a,a+U*.19,.052,"dcb984")
   ink._oval(masonry,a+U*.224,Vector3(.018,.051,.017),"ffbe58")
 for j in 3:
  ink._box(masonry,Vector3(.16,.206+j*.412,.62),Vector3(.36,.406,.23),"343042")
 ink._rod(masonry,Vector3(.16,1.23,.6),Vector3(.16,1.255,.6),.17,"403947",.151)
 ink._ring(masonry,Vector3(.16,1.253,.6),.152,.004,GOLD)
 # The inside of the pearl: a broken aureole around the witness box.
 for i in 55:
  var a=i*TAU/55
  var v=Vector3(cos(a),sin(a),0)
  var p=U*1.62-Z*.61
  ink._rod(hearing,p+v*.49,p+v*(.56+.25*pow(cos(5*a),8)),.007,"bb8447",.001)
  if i%5==0: ink._oval(hearing,p+v*.49,Vector3.ONE*.017,"ffbe58")
 for radius in [.46,.477,.93,1.36]:
  ink._ring(hearing,U*1.62-Z*.61,radius,.005,"c08d54").rotation.x=PI/2
 _cloth(hearing,U*1.093,Vector3(.31,.356,.194),"204553")
 _mantle(hearing,U*1.338,["542336","702335","471c29"])
 for s in [-1,1]:
  var shoulder=X*.288*s+U*1.287
  var elbow=Vector3(.36*s,1.038,.103)
  var wrist=Vector3(.194*s,1.105,.29)
  _cloth(hearing,shoulder,Vector3(.146,.142,.166),"375563")
  ink._rod(hearing,shoulder,elbow,.115,"253747",.086)
  ink._rod(hearing,elbow,wrist,.093,"365361",.053)
  for j in 3:
   var a=shoulder-U*(.071-j*.04)
   ink._ring(hearing,a,.142,.004,GOLD).scale.z=1.16
   var p=wrist.lerp(elbow,.06+j*.12)
   ink._rod(hearing,p,p+(elbow-wrist)*.04,.061+j*.005,GOLD)
  var hand=ink._group(hearing,wrist)
  _glove(hand,false)
  hand.rotation=Vector3(1.28,0,s*.88)
 ink._box(hearing,Vector3(0,.98,.42),Vector3(2,.12,.51),"3a252b")
 for j in 19:
  var a=-1.18+j*.131
  ink._rod(hearing,Vector3(-.21,1.03,.38),Vector3(-.21+.161*sin(a),1.08+.17*cos(a),.42),.024,"eac595",.012)
 echo_drop=ink._oval(witness,Vector3(.06,-.04,.111),Vector3(.003,.007,.004),"b6e6ee")
 lamp=_light(Vector3(-.89,2.2,.97),"ffb06a",1.3)
 blue=_light(Vector3(.86,2.1,-.6),"7bdfff",2.1)
 _spoon()

func _speech(t,who):
 for line in SUBS:
  if line[2].begins_with(who) and t>line[0] and t<line[1]:
   return abs(sin(13.*t)*cos(5.*t))*smoothstep(0.,.18,t-line[0])*smoothstep(0.,.24,line[1]-t)
 return 0.

func _beat(t,a,b,c,d): return smoothstep(a,b,t)*(1.-smoothstep(c,d,t))

func _act(g,t,memory,dive):
 var a=g.avatar
 var pull=smoothstep(17.6,19.6,t)
 var listen=_beat(t,4.,6.4,10.4,12.)
 var offer=_beat(t,21.,24.,43.,46.)
 var grief=_beat(t,31.,34.,39.,41.)+_beat(t,48.,52.,54.,56.)
 var turn=_beat(t,10.4,11.4,13.,15.)+_beat(t,43.,45.,47.,49.)
 var breath=sin(t*2.13)
 a.visible=not memory
 a.global_position=Vector3(-.39,0,-.14)
 a.rotation=Vector3(0,PI+.42,0)
 a.animate("idle",0,t)
 a.helm.hide()
 a.blade.hide()
 a.torso.rotation=Vector3(-.08-.15*offer-.22*dive,0,.05+.11*offer)
 listener.visible=not memory
 listener.position=to_local(a.helm.global_position)+U*.134+Z*.047
 listener.rotation=Vector3(.21+.23*pull-.31*_beat(t,40.,41.3,43.,45.)+.024*breath,.69+.46*turn+.08*sin(t),.04+.11*offer)
 var body=shore.rowers[0][2]
 body.rotation=Vector3(.09*pull+.19*listen+.012*breath,-.34,-.035+.06*listen)
 stool.position.z=.23*listen-.12*pull
 shore.lark.rotation=Vector3(.14+.32*pull-.22*turn+.024*breath,1.58*listen-.72*turn-.14-.08*sin(t),-.32*listen+.11*turn+.045*breath)
 var speech=_speech(t,"LARK")
 var lids=clampf(.96-pow(maxf(0.,cos(t*1.63)),110)-listen-.16*offer,0.,1.)
 shore.portrait.set_shader_parameter("pose",Vector4(lids,-5.*turn-3.*offer+1.2*sin(3.*t),2.*listen+4.*speech-2.*turn,18.*speech))
 shore.portrait.set_shader_parameter("warmth",-.19*turn+.13*listen)
 var reach=smoothstep(13.6,16.9,t)
 var hand=Vector3(.19,1.02,.21).lerp(Vector3(.17,1.31,.42),reach).lerp(Vector3(.045,1.31,.21),pull)
 palm.position=hand+Vector3(-.094*offer,.11*offer+.006*breath,.025*offer)
 palm.rotation.z=.17*sin(t*1.5)*pull+.24*reach
 gem.visible=t>16.55
 gem.material_override.set_shader_parameter("clock",t)
 shore.rowers[1][7].position=Vector3(.75,1.03,.18).lerp(Vector3(.33,1.2,.24),pull)
 for row in shore.rowers:
  var p=row[8].global_position
  var q=row[7].global_position
  var pole=Vector3(row[4]*.48,-1,-.48)
  var elbow=(p+q)*.5+pole.slide((q-p).normalized()).normalized()*sqrt(maxf(.003,.11-p.distance_squared_to(q)*.25))
  shore._span(row[3],p,elbow)
  shore._span(row[6],elbow,q)
 var closer=smoothstep(35.7,38.5,t)
 witness.position=Vector3(-.057*closer,1.627-.058*closer+.006*breath,.089*closer)
 witness.rotation=Vector3(.02+.21*grief+.19*closer+.016*breath,-.24+.28*smoothstep(29.,32.,t)-.26*closer+.035*sin(t*1.6),.055-.16*grief)
 echo_drop.visible=t>50.
 echo_drop.position.y=-.017-.062*smoothstep(50.,54.9,t)
 echo_drop.position.z=.128-.022*smoothstep(51.4,54.9,t)
 for i in 2:
  var speak=_speech(t,"ISTRA" if i else "YOU")
  var blink=pow(maxf(0.,cos(t*1.7+1.2*i)),96)
  var shut=_beat(t,32.2,33.,34.6,35.5)+_beat(t,52.6,53.6,54.5,55.7)
  var gaze=(-4.+7.*_beat(t,29.,30.,31.,32.)) if i else 5.-4.*pull
  var strain=grief if i else _beat(t,40.6,41.6,43.5,44.6)
  gaze+=1.4*sin(t*2.2)+2.*_beat(t,11.8,12.,12.6,12.8)
  ink.heads[i][1].set_shader_parameter("pose",Vector4(clampf(.91-blink-.17*grief-shut+.09*strain,0.,1.),gaze,5.*strain-1.+2.*speak,17.*speak+strain))
  ink.heads[i][1].set_shader_parameter("warmth",-.23*grief)

func _frame(eye,focus,fov,roll=0.):
 lens.global_position=eye
 lens.look_at(focus,U)
 lens.rotate_object_local(Z,roll)
 lens.fov=fov

func shot(g,t:float):
 if not landing: _build()
 if not lens:
  lens=g.camera
  optics=[lens.transform,lens.environment,lens.fov,lens.near]
  lens.environment=grade
  lens.near=.012
  ink._remember(g.avatar)
 var memory=(t>=26. and t<40.6) or (t>=48.7 and t<55.4)
 var dive=smoothstep(59.,65.,t)
 masonry.visible=t<59.
 shore.ship.rotation.z=.14*sin(4.*dive)
 hearing.visible=memory
 landing.visible=not memory
 shaft.visible=t>=59.
 wall.visible=t<4.7 or (t>=7.6 and t<10.9) or (t>=55.4 and t<59.)
 var hit=8.
 for tap in TAPS:
  if t>=tap:
   hit=t-tap
   if last_time<tap and hit<.12: chime.play()
 last_time=t
 wall.material_override.set_shader_parameter("clock",t)
 wall.material_override.set_shader_parameter("hit",hit)
 wall.material_override.set_shader_parameter("fall",smoothstep(55.5,59.,t))
 shaft.material_override.set_shader_parameter("clock",t)
 lamp.position=Vector3(-.73,1.97,.84) if memory else Vector3(-.53,2.21,.96)
 lamp.light_energy=(.82 if memory else 1.18)+.058*sin(t*12.)
 blue.light_energy=1.7+1.8*exp(-6.*hit)+dive*2.
 _act(g,t,memory,dive)
 var h=listener.global_position
 var l=shore.lark.global_position
 var p=gem.global_position
 var w=witness.global_position
 if t<4.7: _frame(Vector3(-1.2+.2*t,1.19+.24*t,-6.9+.67*t),U*1.49,49.)
 elif t<7.6: _frame(l+Vector3(.69,.071,.43-.05*(t-5)),l-U*.031,32.)
 elif t<10.9: _frame(Vector3(-.18,1.53,.22+.036*(t-8)),Vector3(.17,1.43,.67),48.,-.09)
 elif t<14.3: _frame(h+Vector3(.41-.035*(t-11),-.044,.63),h-U*.035,31.)
 elif t<17.8: _frame(Vector3(.85,1.92,1.01),l.lerp(p,.53),34.-1.8*(t-14.3))
 elif t<21.5: _frame(p+Vector3(-.147,.12,.32-.024*(t-18)),p-U*.031,31.)
 elif t<24.5: _frame(Vector3(.06,1.44,1.29-.12*(t-21.5)),(l+h)*.5-U*.108,39.)
 elif t<26.: _frame(p+Z*lerpf(.29,.061,smoothstep(24.5,26.,t)),p,29.)
 elif t<30.: _frame(Vector3(-.37+.09*(t-26),1.38,2.64-.28*(t-26)),w-U*.169,39.)
 elif t<34.9: _frame(w+Vector3(-.34+.051*(t-30),.039,.68-.034*(t-30)),w-U*.032,29.)
 elif t<37.7: _frame(Vector3(.31,1.29,1.08),Vector3(-.105,1.19+.044*(t-35),.32),32.)
 elif t<40.6: _frame(w+Vector3(-.44,-.075,.52),w-U*.066,36.)
 elif t<44.6: _frame(h+Vector3(.46,.012,.51-.048*(t-41)),h-U*.027,32.)
 elif t<48.7: _frame(l+Vector3(-.65+.08*(t-45),.044,.58),l-U*.034,29.)
 elif t<52.6: _frame(w+Vector3(.12-.055*(t-49),-.04,.91-.085*(t-49)),w-U*.06,32.)
 elif t<55.4: _frame(w+Vector3(.073,.016,.449),w+X*.022-U*.056,27.)
 elif t<59.: _frame(Vector3(.27,2.99-.28*(t-55.4),-2.8),U*1.35,51.,.08*(t-55.4))
 else:
  var d=smoothstep(59.,65.,t)
  shaft.position.y=1.2
  shaft.rotation.z=-3.*d
  _frame(Vector3(.12*cos(d*7.),1.56-.55*d,1.14+9.*d*d),U*(1.44-.62*d),48.+16.*d,5.9*d)
  if t>=63.7:
   landing.hide()
   g.avatar.hide()
   listener.hide()
   _frame(Vector3(0,1.2,7.-12.6*smoothstep(63.7,65.,t)),shaft.position,64.,5.9*d)
