extends Node3D
## The empty thwart. All blocking is in the live Salt Quay, bow down -Z.
const LENGTH = 65.0
const SUBS = [
 [1.5,4.8,"BOATMAN:  Last crossing. Who's paying for the empty seat?"],
 [5.3,7.1,"LARK:  I am."],
 [9.2,12.5,"YOU:  He'd have wanted the money back."],
 [13.1,16.8,"LARK:  He'd have swum alongside to save the fare."],
 [19.1,22.6,"LARK:  Did you ever see Pell swim?"],
 [23.1,26.6,"YOU:  Once. He kept his boots on."],
 [29.0,31.0,"BOATMAN:  Blades flat."],
 [36.1,39.4,"BOATMAN:  It hears the pins creak."],
 [42.8,45.9,"LARK:  There. Herring Mouth."],
 [47.0,50.3,"YOU:  Why's the lamp turned on the houses?"],
 [52.1,54.3,"LARK:  Count with me."],
 [56.6,58.9,"LARK:  That's three."],
 [60.2,62.7,"BOATMAN:  Take your bag, surgeon."],
 [63.0,64.9,"LARK:  Leave the seat paid for."]
]
const U = Vector3.UP
const X = Vector3.RIGHT
const Z = Vector3.BACK
const O = Vector3.ZERO
const TAR = "231e22"
const OAK = "673c2c"
const GOLD = "bd884c"
const RED = "74232b"
const FIRE = "ffb751"
var ship: Node3D
var lens: Camera3D
var saved = {}
var optics = []
var materials = {}
var rowers = []
var beacon: Node3D
var lamp: OmniLight3D
var flash: DirectionalLight3D
var flurry: MeshInstance3D
var cloth: ShaderMaterial
var sea: MeshInstance3D
var original: Material
var dragon: MeshInstance3D
var dragon_skin: Material
var grade: Environment
var landing: Vector3
var tower: Vector3

func _ready():
 visibility_changed.connect(func():
  if not is_visible_in_tree(): _restore())

func _exit_tree():
 _restore()

func _remember(n):
 saved[n]=[n.transform,n.visible]
 for child in n.get_children():
  if child is Node3D: _remember(child)

func _restore():
 for n in saved:
  if is_instance_valid(n):
   n.transform=saved[n][0]
   n.visible=saved[n][1]
 saved.clear()
 if is_instance_valid(lens):
  lens.fov=optics[0]
  lens.environment=optics[1]
  lens.global_transform=optics[2]
  lens.attributes=optics[3]
 if is_instance_valid(sea): sea.material_override=original
 if is_instance_valid(dragon): dragon.material_override=dragon_skin
 dragon=null
 sea=null
 lens=null

func _group(parent,p):
 var n=Node3D.new()
 parent.add_child(n)
 n.position=p
 return n

func _mesh(parent,m,p,c):
 var n=MeshInstance3D.new()
 n.mesh=m
 parent.add_child(n)
 n.position=p
 if c is Material: n.material_override=c
 else:
  if not materials.has(c):
   var mat=StandardMaterial3D.new()
   mat.albedo_color=Color(c)
   mat.roughness=.64
   mat.cull_mode=BaseMaterial3D.CULL_DISABLED
   if c==GOLD: mat.metallic=.66
   if c==STEEL:
    mat.metallic=.66
    mat.roughness=.33
    mat.rim_enabled=true
    mat.rim=.38
   if c==FIRE:
    mat.emission_enabled=true
    mat.emission=Color(c)
    mat.emission_energy_multiplier=6.
   materials[c]=mat
  n.material_override=materials[c]
 return n

func _shader(code):
 var m=ShaderMaterial.new()
 m.shader=Shader.new()
 m.shader.code=code
 return m

func _box(parent,p,size,c):
 var m=BoxMesh.new()
 m.size=size
 return _mesh(parent,m,p,c)

func _rod(parent,a,b,r,c,end=-1.):
 var m=CylinderMesh.new()
 m.radial_segments=10
 m.bottom_radius=r
 m.top_radius=r if end<0 else end
 m.height=a.distance_to(b)
 var n=_mesh(parent,m,(a+b)*.5,c)
 n.quaternion=Quaternion(U,(b-a).normalized())
 return n

func _oval(parent,p,r,c):
 var m=SphereMesh.new()
 m.radial_segments=12
 m.rings=6
 var n=_mesh(parent,m,p,c)
 n.scale=r*2.
 return n

func _lantern(parent,p):
 var hook=_group(parent,p)
 _rod(hook,O,U*.08,.17,TAR)
 _rod(hook,U*.08,U*.42,.112,FIRE)
 _rod(hook,U*.42,U*.56,.2,GOLD,.06)
 for i in 6:
  var v=X.rotated(U,i*PI/3)*.134
  _rod(hook,v,v+U*.44,.013,TAR)
 var l=OmniLight3D.new()
 hook.add_child(l)
 l.position=U*.26
 l.light_color=Color("ffa45a")
 l.omni_range=5.
 l.light_energy=1.28
 return l

func _breadth(z): return 2.24-.012*z*z-.0001*pow(z,4.)
func _edge(z,h): return Vector3(_breadth(z)*(.24+.76*sqrt(h)), -1.52+3.18*h+.00017*pow(z,4.),z)

func _hull():
 ship=_group(self,O)
 for side in [-1,1]:
  var mirror=Vector3(side,1,1)
  for j in 10:
   var st=SurfaceTool.new()
   st.begin(Mesh.PRIMITIVE_TRIANGLES)
   for i in 40:
    var z=-10.+i*.5
    var a=_edge(z,j*.1)*mirror
    var b=_edge(z+.5,j*.1)*mirror
    var c=_edge(z+.5,(j+1)*.1)*mirror
    var d=_edge(z,(j+1)*.1)*mirror
    for v in [a,b,c,c,d,a]: st.add_vertex(v)
    if j==9 and i%2==0:
     _rod(ship,d,_edge(z+1.,1.)*mirror,.083,"583f30")
     _rod(ship,d+U*.072,_edge(z+1.,1.)*mirror+U*.072,.021,GOLD)
     var tip=_edge(z+.5,.95)*mirror+X*side*.038
     for k in [0.,1.]:
      _rod(ship,tip,_edge(z+k,.995)*mirror+X*side*.038,.014,GOLD)
     _rod(ship,a,_edge(z+1.,.9)*mirror,.055,TAR)
     _oval(ship,a+X*side*.074,Vector3.ONE*.038,GOLD)
   st.generate_normals()
   _mesh(ship,st.commit(),O,[TAR,OAK,"44272a","502d25",TAR,"653f32","452521",OAK,TAR,RED][j])
  for i in 9:
   var z=(i-4)*1.43
   var p=Vector3(side*(_breadth(z)+.03),1.04,z)
   _rod(ship,p,p+X*side*.11,.45,GOLD)
   _rod(ship,p+X*side*.11,p+X*side*.13,.405,"48212c" if i%2 else "1e3240")
   for k in 4:
    var spoke=U.rotated(X,k*PI*.5+.24)
    var start=p+X*side*.139
    _rod(ship,start+spoke*.105,start+spoke*.36,.038,GOLD,.003)
    _rod(ship,start+spoke*.29,start+spoke.rotated(X,.66)*.195,.016,GOLD,.004)
   _oval(ship,p+X*side*.14,Vector3(.12,.15,.15),GOLD)
   for j in 8:
    _oval(ship,p+X*side*.14+U.rotated(X,j*PI/4)*.35,Vector3.ONE*.022,GOLD)
  var post=Z*side*10.
  _rod(ship,post-U*1.2,post+U*4.3,.26,OAK,.16)
  _rod(ship,post+U*3.32,post+U*4.44,.19,GOLD,.09)
  for j in 5:
   _rod(ship,post+U*(3.5+j*.17),post+U*(3.54+j*.17),.2,TAR)
  var stem=post+U*4.17
  for k in 14:
   var a=(k+1)*.34
   var curl=post+U*4.17+(U*sin(a)+Z*side*(.97-cos(a)))*(.73-k*.029)
   _rod(ship,stem,curl,.162-k*.009,OAK,.157-k*.009)
   for s in [-1,1]:
    _rod(ship,stem+X*s*(.162-k*.009),curl+X*s*(.157-k*.009),.022,GOLD)
   stem=curl
  _oval(ship,stem,Vector3.ONE*.094,GOLD)
 for i in 80:
  var z=(i-39.5)*.25
  _box(ship,Vector3(0,1.14,z),Vector3(maxf(.1,1.81*_breadth(z)),.16,.244),[OAK,"754735","633d2e"][i%3])
 for z in [-8.15,6.9]:
  for side in [-1,1]:
   var base=Vector3(side*.83,1.22,z)
   _rod(ship,base,base+U*.95,.06,TAR)
   lamp=_lantern(ship,base+U*.95)
 for i in 8:
  var z=(i-3.5)*1.42
  _box(ship,U*1.56+Z*z,Vector3(3.6,.1,.36),OAK)
  for side in [-1,1]:
   if i==0 and side==1:
    var fare=_group(ship,Vector3(1.16,1.615,z))
    fare.rotation.y=.11
    for j in 4:
     _box(fare,U*(.006+j*.012),Vector3(.47,.011,.32),["998065","d5bb9b"][j%2]).rotation.y=j*.014
    for s in [-1,1]:
     _rod(fare,Vector3(.223*s,.049,-.14),U*.049,.0024,"70523b")
    _rod(fare,O+U*.049,U*.059,.061,GOLD)
    _rod(fare,U*.059,U*.06,.051,"8d562b")
    for j in 8:
     _rod(fare,U*.061,U*.061+Z.rotated(U,PI*j/4)*.044,.0028,GOLD)
    _oval(fare,U*.062,Vector3(.013,.004,.027),GOLD)
   else: _crew(side,z,i)
 _rigging()
 var key=OmniLight3D.new()
 ship.add_child(key)
 key.position=Vector3(-.23,2.91,-4.08)
 key.light_color=Color("ffcc9b")
 key.omni_range=3.6
 key.light_energy=.58

const STEEL="536171"
const INK="110f19"
var lark:Node3D
var portrait:ShaderMaterial

# Each station describes height, half-width, depth and fore/aft offset.
func _shell(parent,rings,c,n=12):
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for j in range(rings.size()-1):
  for k in n:
   for corner in [0,2,1,1,2,3]:
    var r=rings[j+(corner>>1)]
    var angle=TAU*(k+corner%2)/n
    var p=Vector3(r[1]*sin(angle),r[0],r[2]*cos(angle)+r[3])
    st.set_uv(Vector2(p.x,p.y))
    st.add_vertex(p)
 st.generate_normals()
 return _mesh(parent,st.commit(),O,c)

func _surgeon(head):
 lark=head
 head.name="Lark"
 # Paint the features in model space so the ink follows the cheek planes.
 portrait=_shader("""
shader_type spatial;
render_mode cull_disabled;
uniform float blink;
uniform float speak;
float line(vec2 p,vec2 a,vec2 b){vec2 v=b-a;return length(p-a-v*clamp(dot(p-a,v)/dot(v,v),0.,1.));}
float stain(float d,float w){return 1.-smoothstep(w,w+1.35,d);}
void fragment(){
 vec2 p=UV*1000.,q=vec2(abs(p.x),p.y);
 vec3 ink=vec3(.012,.006,.012),skin=vec3(.73,.414,.295);
 float h=q.y-4.-.13*(q.x-53.);
 float a=(q.x-54.)/33.;
 float arch=max(0.,1.-a*a);
 skin*=1.-.38*exp(-pow(length(vec2(a*.79,h*.035-.46)),2.));
 skin=mix(skin,vec3(.43,.17,.142),.44*exp(-length(vec2(a,h*.041+1.25))));
 float lid=arch*(10.-17.*blink);
 float eye=stain(max(abs(a)*32.-31.,max(h-lid,-h-arch*8.)),0.);
 vec2 iris=vec2(q.x-51.+sign(p.x)*4.,h-1.);
 vec3 white=mix(vec3(.83,.71,.57),ink,stain(length(iris),12.));
 white=mix(white,vec3(.096,.196,.172),stain(length(iris),9.));
 white=mix(white,ink,stain(length(iris),5.));
 white+=vec3(1.5)*stain(length(iris-vec2(4.,4.)),1.85);
 skin=mix(skin,white,eye);
 skin=mix(skin,ink,stain(abs(h-lid),2.6)*step(abs(a),1.08));
 skin=mix(skin,ink,stain(line(q,vec2(20.,28.),vec2(75.,43.)),5.4));
 skin=mix(skin,ink,stain(line(q,vec2(75.,43.),vec2(96.,38.)),3.));
 skin*=1.-.37*stain(line(q,vec2(33.,-14.),vec2(70.,-19.)),.9);
 float lip=q.y+76.+.083*q.x-1.6*sin(q.x*.13);
 float w=max(0.,1.-q.x/40.);
 skin=mix(skin,vec3(.34,.084,.073),stain(abs(lip),w*10.)*step(q.x,39.));
 skin=mix(skin,ink,stain(abs(lip),1.45+w*speak*7.)*step(q.x,41.));
 float cut=min(line(p,vec2(40.,-19.),vec2(81.,-69.)),line(p,vec2(81.,-69.),vec2(90.,-91.)));
 skin=mix(skin,vec3(.99,.61,.45),stain(cut,3.6));
 skin=mix(skin,vec3(.28,.052,.039),stain(cut,1.8));
 skin*=1.-.33*stain(line(p,vec2(58.,-51.),vec2(72.,-42.)),1.);
 ALBEDO=skin;ROUGHNESS=.87;EMISSION=skin*.075;
}
""")
 _shell(head,[[-.148,.025,.03,.081],[-.125,.066,.068,.043],[-.088,.102,.097,.023],[-.035,.127,.122,.006],[.005,.126,.124,0],[.036,.132,.133,0],[.108,.129,.121,0],[.17,.072,.065,0]],portrait,36)
 _shell(head,[[-.051,.021,.016,.128],[-.041,.022,.023,.139],[.029,.01,.011,.123]],"dca183",8)
 for s in [-1,1]:
  _oval(head,Vector3(.013*s,-.048,.149),Vector3(.006,.0025,.004),"693731")
  _oval(head,X*s*.128-U*.021,Vector3(.026,.047,.022),"bd7759")
  _rod(head,X*s*.143-U*.053,X*s*.143-U*.104,.008,GOLD,.003)
 # Swept fringe, loose temple strands and bound hair.
 _oval(head,Vector3(0,.063,-.049),Vector3(.157,.157,.153),INK)
 _oval(head,Vector3(.018,.117,-.19),Vector3(.107,.092,.099),"281b21")
 for j in 18:
  var a=(j-8.5)*.16
  var root=Vector3(-.071+.058*sin(a),.181-.03*abs(a),.062)
  var mid=Vector3(.148*sin(a),.105+.025*cos(a*4.),.158*cos(a))
  var end=Vector3(.15*sin(a+.23),.081-.053*abs(a)-.12*pow(abs(a)/1.4,5.)+.022*cos(j*7.),.151*cos(a+.23))
  var hair=["271c25","352329",INK,"211923"][j%4]
  var normal=Vector3(sin(a),.08,cos(a))
  var strand=SurfaceTool.new()
  strand.begin(Mesh.PRIMITIVE_TRIANGLES)
  var last=[]
  for k in 13:
   var t=k/12.
   var center=root.lerp(mid,t).lerp(mid.lerp(end,t),t)+normal*.028*sin(t*PI)
   var tangent=(2.*(mid-root).lerp(end-mid,t)+normal*.028*PI*cos(t*PI)).normalized()
   var outward=normal.slide(tangent).normalized()
   var width=.042*(1.-pow(t,3.))+.0004
   var ring=[]
   for h in 10: ring.append(center+width*outward.rotated(tangent,h*TAU/10.))
   if k>0:
    for h in 10:
     for q in [last[h-1],ring[h-1],last[h],last[h],ring[h-1],ring[h]]: strand.add_vertex(q)
   last=ring
  strand.generate_normals()
  _mesh(head,strand.commit(),O,hair)

func _crew(side,z,i):
 var v=X*side
 var seat=_group(ship,v*1.17+U*1.61+Z*z)
 var lead=i==0
 var coat=["34444d","342933","403935","202532"][i%4]
 var body=_group(seat,O)
 _shell(body,[[-.05,.231,.174,0],[.21,.18,.133,0],[.45,.267,.174,.016],[.56,.246,.135,0],[.64,.087,.09,0]],coat)
 for j in 4:
  var y=.126+j*.089
  _shell(body,[[y,.217+j*.02,.173+j*.008,.012],[y+.09,.2+j*.02,.154+j*.009,.01]],STEEL if j%2 else "343e50")
  _shell(body,[[y,.221+j*.02,.177+j*.008,.012],[y+.012,.219+j*.02,.176+j*.008,.012]],GOLD if j==3 else INK)
 _rod(body,Vector3(-.18,.55,.173),Vector3(.135,.128,.16),.032,"54312a")
 _box(body,Vector3(-.06,.39,.207),Vector3(.065,.049,.015),GOLD).rotation.z=.64
 _rod(body,U*.56,U*.79+Z*.036,.096,"98604a",.082)
 for j in 3:
  var wrap=_oval(body,U*(.568+j*.036),Vector3(.254-j*.032,.073,.203-j*.022),["64202c","9c3340",RED][j] if lead else coat)
  wrap.rotation.z=.14*sin(j*3.+i)
 var head=_group(body,U*.812+Z*.042)
 if lead: _surgeon(head)
 else:
  head.rotation.y=side*(.18+.12*sin(i*7.))
  _shell(head,[[-.153,.107,.12,.011],[.058,.15,.162,0],[.125,.089,.104,0]],INK)
  _shell(head,[[.018,.183,.194,0],[.059,.162,.168,0],[.148,.116,.13,0],[.21+.018*(i%3),0,0,0]],STEEL)
  _rod(head,U*.015,U*.032,.185,GOLD,.183)
  _rod(head,Z*.18+U*.046,Z*.158-U*.085,.024,STEEL,.014)
  for s in [-1,1]:
   _rod(head,X*s*.132+Z*.066+U*.039,X*s*.092+Z*.113-U*.147,.055,STEEL,.028)
   _rod(head,X*s*.03+Z*.161-U*.009,X*s*.089+Z*.136,.005,"ccaa81",.002)
   _oval(head,X*s*.12+U*.025+Z*.144,Vector3.ONE*.011,GOLD)
 var oar=_group(ship,v*_breadth(z)+U*1.845+Z*(z+.38))
 _rod(oar,-v*1.36,v*3.76,.034,"734733",.059)
 var blade=_group(oar,v*3.46)
 _shell(blade,[[0,.049,.046,0],[.52,.144,.033,0],[1.29,.127,.024,0],[1.36,.081,.021,0]],"754430",8).rotation.z=-side*PI/2
 _box(blade,v*1.19,Vector3(.093,.256,.052),GOLD)
 _rod(oar,-v*.14,v*.14,.064,STEEL)
 for s in [-1,1]:
  _rod(seat,s*X*.13,Z*.41+s*X*.13,.11,TAR)
  _rod(seat,Z*.41+s*X*.13,Z*.55+s*X*.13-U*.36,.1,TAR)
  var shoulder=_group(body,X*s*.264+U*.514)
  for j in 3:
   _rod(shoulder,-U*(.09-j*.055),U*(j*.055-.024),.149-j*.016,STEEL,.13-j*.022)
   _oval(shoulder,X*s*(.144-j*.016)+U*(j*.055-.061),Vector3.ONE*.012,GOLD)
  var grip=_group(oar,-v*(_breadth(z)-1.17)+X*s*.144)
  grip.name="GripL" if s<0 else "GripR"
  _oval(grip,-Z*.024,Vector3(.073,.067,.06),"38272b")
  for j in 4:
   var knuckle=X*(j-1.5)*.029+U*.044
   _rod(grip,knuckle-Z*.036,knuckle+Z*.034,.017,"664737")
   _rod(grip,knuckle+Z*.034,Z*.049+X*(j-1.5)*.029-U*.017,.017,"49332d",.012)
  var upper=_rod(ship,O,U,.098,coat,.077)
  var fore=_rod(ship,O,U,.083,STEEL,.052)
  _rod(fore,-U*.4,-U*.34,.086,GOLD)
  _rod(fore,U*.34,U*.42,.061,GOLD)
  _oval(upper,U*.5,Vector3(.094,.24,.091),TAR)
  rowers.append([oar,side,body,upper,s,i,fore,grip,shoulder])

func _rigging():
 _rod(ship,U*1.17,U*13.9,.22,OAK,.095)
 _rod(ship,U*12.55-X*6,U*12.55+X*6,.115,TAR)
 for i in 11:
  _rod(ship,U*(12.6+i*.12),U*(12.64+i*.12),.127,GOLD)
 for s in [-1,1]:
  var foot=Vector3(s*1.47,1.96,6.24)
  for i in 3:
   var anchor=foot+Vector3(-s*.13,0,.38)*i
   _rod(ship,anchor-U*.47,anchor,.049,"654636")
   _oval(ship,anchor,Vector3(.071,.105,.071),GOLD)
   _rod(ship,U*13.,anchor,.016,"362e2c")
  for i in 19:
   var a=.29+i*.034
   _rod(ship,U*13.*(1.-a)+foot*a,U*13.*(1.-a)+(foot+Vector3(-s*.26,0,.76))*a,.011,"594534")
  _rod(ship,X*s*5.94+U*12.55,U*13.86,.019,TAR)
  _rod(ship,X*s*5.6+U*12.55,Z*8.4+U*2.,.013,TAR)
  _rod(ship,X*s*5.27+U*4.06-Z*.38,X*s*1.56+U*1.78+Z*5.71,.015,TAR)
  for j in 12:
   var p=X*s*(.24+j*.48)+U*12.55
   _rod(ship,p+Z*.038+U*.105,p-Z*.41-U*.08,.025,"997052")
 _rod(ship,U*13.77,U*3.83+Z*10.,.038,TAR)
 cloth=_shader("""
shader_type spatial;
render_mode cull_disabled;
uniform float clock;
void vertex(){
 float u=UV.x*2.-1.,v=UV.y;
 float belly=sin(v*3.14159)*(1.-.74*u*u);
 VERTEX.x*=1.-v*.09;
 VERTEX.y+=v*(.73*u*u+.13*sin(7.*u+clock*3.));
 VERTEX.z-=.38+belly*(2.45+.16*cos(clock*2.))+.094*sin(37.*u+v*4.+clock)*sin(v*2.8)+v*v*.21*sin(9.*u+clock*3.);
}
void fragment(){
 vec2 p=UV-vec2(.5,.49);p.x*=1.3;
 float grain=fract(sin(dot(floor(UV*850.),vec2(37.2,71.8)))*43758.);
 float hem=abs(fract(UV.x*12.)-.5);
 vec3 base=mix(vec3(.115,.008,.018),vec3(.226,.017,.024),smoothstep(.05,.78,1.-hem*2.));
 float r=length(p),a=atan(p.x,p.y);
 float d=min(abs(r-.251)-.008,abs(r-.272)-.002);
 d=min(d,abs(abs(p.x)-.567)-.005);d=min(d,abs(abs(p.y)-.435)-.005);
 float band=max(abs(p.x)/.567,abs(p.y)/.435);
 if(band>1.02 && band<1.11)d=min(d,abs(band-1.065-.038*cos(88.*a))-.009);
 if(r>.276 && r<.287+.06*pow(abs(cos(12.*a)),8.))d=min(d,abs(sin(24.*a))*.012-.004);
 p.x=abs(p.x);
 d=min(d,max(abs(p.y)-.37,p.x-.022+.053*abs(p.y)));
 if(p.x<.22)d=min(d,abs(p.y-.113+1.36*p.x*p.x)-.011);
 for(int i=0;i<5;i++){
  float k=float(i);
  if(p.x>.036 && p.x<.211-k*.023)d=min(d,abs(p.y+.01+k*.042+3.4*p.x*p.x)-.014+.058*p.x);
 }
 ALBEDO=mix(base,vec3(.7,.437,.188),1.-smoothstep(.0,.003,d))*(.68+.35*grain-.3*step(.475,hem))*(.8+.2*sin(47.*UV.x+UV.y*2.));
 NORMAL=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
 if(dot(NORMAL,VIEW)<0.)NORMAL=-NORMAL;
 EMISSION=ALBEDO*.21;
}
""")
 var sheet=QuadMesh.new()
 sheet.size=Vector2(11.6,9.2)
 sheet.subdivide_width=96
 sheet.subdivide_depth=54
 _mesh(ship,sheet,U*7.93,cloth)

func _port():
 # Timber launch and lower landing. An open stair runs up the seaward face.
 for start in [true,false]:
  var pier=_group(self,Vector3(-385,-24.7,414) if start else landing+Vector3(4.6,-24.7,41))
  for i in 50:
   _box(pier,Z*(i-25)*.47,Vector3(3.6,.29,.46),OAK if i%2 else "5a4138")
  for s in [-1,1]:
   for j in 7:
    var a=Vector3(1.68*s,0,(j-3)*3.7)
    _rod(pier,a-U*5.,a+U*1.,.16,TAR)
    _rod(pier,a+U,a+U*1.05,.175,"d8e7ed")
    if j%3==0: _lantern(pier,a+U*1.05)
  if start:
   for i in 5:
    var a=X*(6+i*.28)+Z*(i-2)*5.
    _box(pier,a,Vector3(9,10,4.91),TAR)
    for s in [-1,1]:
     _box(pier,a+Vector3(0,6.1,s*1.37),Vector3(10,.28,3.59),"8498a0").rotation.x=s*.68
     _rod(pier,a+Vector3(-4.6,4.98,s*2.54),a+Vector3(-4.6,7.28,0),.14,OAK)
     _rod(pier,a+Vector3(-4.6,0,s*2.33),a+Vector3(-4.6,5,s*2.33),.18,OAK)
    _box(pier,a+Vector3(1,6.5,.9),Vector3(.73,4,.74),TAR)
    for j in 4: _box(pier,a-X*4.51+U*3.+Z*(j-1.5),Vector3(.1,1.2,.35),FIRE)
  else:
   for i in 100:
    var p=Vector3(0,i*.247,-10.-i*.14)
    _box(pier,p,Vector3(3.35,.29,.32),OAK)
    if i%5==0:
     for side in [-1,1]: _rod(pier,p+X*side*1.6-U*3,p+X*side*1.6+U,.092,TAR)
 beacon=_group(self,tower)
 var haze=_shader("""
shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never;
uniform float power;
void fragment(){ALBEDO=vec3(1.,.55,.19);ALPHA=power*pow(1.-UV.x,2.)*sin(UV.y*3.14159);}
""")
 var cone=QuadMesh.new()
 cone.size=Vector2(144,17)
 for i in 5:
  var panel=_mesh(beacon,cone,X*72,haze)
  panel.rotation.x=PI*i/5.
  panel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 flash=DirectionalLight3D.new()
 add_child(flash)
 flash.rotation=Vector3(-.64,2.7,0)
 flash.light_color=Color("afdbff")
 var snow=_shader("""
shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
uniform float clock;
void vertex(){
 vec3 a=VERTEX+vec3(clock*3.1+sin(clock*1.6+VERTEX.z),-clock*(2.+UV.x),clock*1.9);
 vec3 q=mod(a-CAMERA_POSITION_WORLD+15.,30.)-15.;
 VERTEX=q+vec3(UV.y,.0,0.)*.022+vec3(.049,-.065,.02)*COLOR.r;
}
void fragment(){ALBEDO=vec3(.78,.89,1.);ALPHA=.67*smoothstep(.75,3.,length(VERTEX))*(1.-smoothstep(9.,15.,length(VERTEX)));}
""")
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var rng=RandomNumberGenerator.new()
 rng.seed=4677
 for i in 4600:
  var a=Vector3(rng.randf(),rng.randf(),rng.randf())*30.
  var speed=rng.randf()*1.8
  for j in 3:
   st.set_uv(Vector2(speed,j%2))
   st.set_color(Color(float(j==2),0,0))
   st.add_vertex(a)
 flurry=_mesh(self,st.commit(),O,snow)
 flurry.extra_cull_margin=38
 flurry.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _begin(g):
 lens=g.camera
 optics=[lens.fov,lens.environment,lens.global_transform,lens.attributes]
 lens.attributes=CameraAttributesPractical.new()
 _remember(g.avatar)
 var env=lens.environment if lens.environment else get_world_3d().environment
 grade=env.duplicate() if env else Environment.new()
 lens.environment=grade
 grade.fog_enabled=true
 grade.glow_enabled=true
 grade.glow_intensity=.34
 dragon=g.avatar.get_parent().find_child("Wyrm",true,false)
 if dragon:
  dragon_skin=dragon.material_override
  # The great wyrm is already in the fjord. Hold its silhouette through the whiteout.
  dragon.material_override=_shader("""
shader_type spatial;
render_mode cull_disabled,unshaded,fog_disabled;
uniform float clock;
uniform float veil;
void vertex(){
 float wing=smoothstep(209.,269.,VERTEX.y);
 VERTEX.y+=wing*23.*sin(clock*1.24)+6.*sin(clock*1.9-VERTEX.x*.041);
 VERTEX.x+=13.*(clock-36.);
 VERTEX.z+=23.*cos(clock*.21);
}
void fragment(){ALBEDO=mix(vec3(.015,.028,.048),vec3(.145,.253,.36),veil);}
""")
 # Keep the city's water and its detail normals; damp the swell inside the wake.
 sea=g.avatar.get_parent().find_child("Ocean",true,false)
 if sea:
  original=sea.material_override
  var code=original.shader.code.replace("TIME","clock").replace("shader_type spatial;","shader_type spatial; uniform float clock; uniform vec2 keel;")
  code=code.replace("VERTEX.y+=w.z;","w*=mix(.13,1.,smoothstep(10.,31.,length(sea-keel))); VERTEX.y+=w.z;")
  code=code.replace("ALBEDO=mix(water,vec3(.67,.82,.84),foam);","""
 vec2 b=sea-keel;
 float wash=abs(abs(b.x)-1.2-.218*(b.y+5.));
 foam=max(foam,(1.-smoothstep(.0,1.1,wash+r.z*2.))*smoothstep(-8.,-3.,b.y)*(1.-smoothstep(6.,32.,b.y))*smoothstep(-.32,.24,r.z));
 ALBEDO=mix(water,vec3(.67,.82,.84),foam);""")
  sea.material_override=_shader(code)

func _span(n,a,b):
 n.global_transform=Transform3D(Basis(Quaternion(U,(b-a).normalized())).scaled_local(Vector3(1,a.distance_to(b),1)),(a+b)*.5)

func _motion(g,t):
 var u=clampf((t-39.)/16.,0.,1.)
 var z=416.-4.*t+2.*maxf(t-50.,0.)**2/10. if t<60. else 196.
 ship.position=Vector3(-393.+43.*smoothstep(0.,1.,u),-26.+.145*sin(1.74*t),z)
 ship.rotation=Vector3(.018*sin(1.3*t),-atan2(16.125*u*(1.-u),maxf(.06,4.-.4*maxf(0.,t-50.))),.034*sin(t*1.55))
 if sea:
  sea.material_override.set_shader_parameter("clock",t)
  sea.material_override.set_shader_parameter("keel",Vector2(ship.position.x,z))
 cloth.set_shader_parameter("clock",t)
 flurry.material_override.set_shader_parameter("clock",t)
 var rest=smoothstep(28.7,30.3,t)*(1.-smoothstep(39.6,41.3,t))+smoothstep(55.,58.,t)
 for r in rowers:
  var oar=r[0]
  var side=r[1]
  var body=r[2]
  var phase=t*2.64+r[5]*.058
  var drive=sin(phase)*(1.-rest)
  var stow=smoothstep(52.,55.,t) if side==1 else 0.
  oar.rotation=Vector3(0,-side*(.29*drive*(1.-stow)+1.49*stow),-side*(.32-.15*rest+.13*cos(phase)*(1.-rest)))
  oar.get_child(1).rotation.x=rest*1.45
  body.rotation.x=-.24*drive-.32*stow
  body.rotation.y=1.2*stow
  body.get_parent().position.x=side*(1.17+.58*stow)
  var a=r[8].global_position
  var b=r[7].global_position
  var bend=body.global_basis*Vector3(r[4]*.43,-.76,-.74)
  var elbow=(a+b)*.5+bend.slide((b-a).normalized()).normalized()*sqrt(maxf(.004,.111-a.distance_squared_to(b)*.25))
  _span(r[3],a,elbow)
  _span(r[6],elbow,b)
 var glance=smoothstep(17.9,19.6,t)*(1.-smoothstep(24.,26.7,t))
 lark.rotation=Vector3(.14-.31*glance-.8*lark.get_parent().rotation.x,.24+1.01*glance+.06*sin(t*2.),-.07*glance)
 portrait.set_shader_parameter("blink",pow(maxf(0.,cos(t*1.77)),91.))
 var speaking=0.
 for line in SUBS:
  if line[2].begins_with("LARK:") and t>=line[0] and t<line[1]: speaking=abs(sin(t*13.)*cos(t*4.))
 portrait.set_shader_parameter("speak",speaking)
 var hero=g.avatar
 hero.show()
 hero.animate("idle",0,t)
 hero.blade.hide()
 var look=smoothstep(27.,30.,t)*(1.-smoothstep(39.,42.,t))
 var turn=smoothstep(17.,19.,t)*(1.-smoothstep(25.,28.,t))
 hero.global_transform=ship.global_transform*Transform3D(Basis(U,-.22-1.6*turn-.29*look),Vector3(.28,1.24,-6.51))
 hero.helm.rotation+=Vector3(.34*look-.21*turn,-.52*turn+.18*sin(.7*t),-.07*turn)
 if t>=61.:
  hero.global_transform=Transform3D(Basis.IDENTITY,landing+Z*(18.9-1.72*(t-61.)))
  hero.animate("run",fposmod((t-61.)*.84,1.),t)
 var pulse=0.
 for moment in [52.8,54.55,56.3]: pulse+=exp(-pow((t-moment)/.32,2.))
 beacon.rotation.y=-(t-52.8)*TAU/1.75-1.5
 beacon.get_child(0).material_override.set_shader_parameter("power",.13+.5*pulse)
 var storm=0.
 for moment in [27.4,27.73,34.4,41.2]: storm+=exp(-pow((t-moment)/.15,2.))
 flash.light_energy=.49+storm*3.8
 lamp.light_energy=1.45+.23*sin(t*15.)
 var clear=smoothstep(27.,32.,t)*(1.-smoothstep(39.,43.,t))
 if dragon:
  dragon.material_override.set_shader_parameter("clock",t)
  dragon.material_override.set_shader_parameter("veil",1.-.93*clear)
 grade.fog_density=lerpf(.0058,.0024,clear)
 grade.fog_light_color=Color("7497b0").lerp(Color("b8cfe4"),clear)
 grade.fog_light_energy=.59+.43*storm
 grade.tonemap_exposure=.91+.13*pulse

func _frame(eye,aim,angle):
 lens.global_position=eye
 lens.look_at(aim,U)
 lens.fov=angle
 var focus=eye.distance_to(aim)
 lens.attributes.dof_blur_far_enabled=focus<8.
 lens.attributes.dof_blur_far_distance=focus+.21
 lens.attributes.dof_blur_far_transition=1.6
 lens.attributes.dof_blur_amount=.095
 flurry.global_position=eye

func _cut(g,t):
 var p=ship.global_position
 var face=g.avatar.helm.global_position+U*.12
 if t<8.:
  var u=t/8.
  _frame(p+Vector3(-24.+6.*u,9.-6.*u,18.-19.*u),p+U*6.2-Z*1.,40.+12.*u)
 elif t<13.:
  var u=(t-8.)/5.
  _frame(ship.to_global(Vector3(-4.7,2.5+.44*u,6.-5.*u)),ship.to_global(Vector3(-1.28,2.07,2.-5.*u)),24.)
 elif t<18.:
  var u=(t-13.)/5.
  _frame(ship.to_global(Vector3(1.61,2.83,-6.02)),ship.to_global(Vector3(1.16,1.72,-4.97+u*.26)),31.+12.*u)
 elif t<27.:
  var u=(t-18.)/9.
  if t<23.1:
   var target=lark.global_position+ship.global_basis*Vector3(.07,-.044,.025)
   _frame(target+ship.global_basis*Vector3(1.45-.47*u,.1,.4-.64*u),target,32.)
  else:
   _frame(ship.to_global(Vector3(2.74-.82*u,3.15,-7.95+.91*u)),face-U*.14,35.)
 elif t<32.:
  var u=smoothstep(27.,32.,t)
  _frame(p+Vector3(-12.-5.*u,2.+u,7.),p+Vector3(4.*u,3.+8.*u,-8.),44.)
 elif t<40.:
  var u=(t-32.)/8.
  _frame(p+Vector3(0,79,-16),Vector3(-115.+109.*u,202.+14.*u,-455),19.-4.*u)
 elif t<47.:
  var u=(t-40.)/7.
  _frame(landing+Vector3(-94.+85.*u,45.-30.*u,176.-68.*u),p.lerp(tower,.25+.33*u),50.)
 elif t<52.:
  var u=(t-47.)/5.
  _frame(landing+Vector3(-69.+35.*u,6.+27.*u,78.-39.*u),tower-U*(10.-6.*u),38.)
 elif t<57.5:
  var u=(t-52.)/5.5
  _frame(tower+Vector3(-14.+22.*u,2.5,28.-7.*u),tower-U*1.4,32.)
 elif t<61.:
  var u=(t-57.5)/3.5
  _frame(p+Vector3(-18.+6.*u,14.-8.*u,10.-13.*u),p+Vector3(1,2,-3),45.)
 else:
  var u=(t-61.)/4.
  _frame(g.avatar.global_position+Vector3(-1.3+1.3*u,2.4+.86*u,4.8+.9*u),g.avatar.global_position+Vector3(-1.25+1.25*u,2.5-1.5*u,-4.),53.)

func shot(g,t:float):
 if not ship:
  landing=g.w.city.points[0]
  tower=landing+Vector3(-17.324,28.,-17.324)
  _hull()
  _port()
 if not lens: _begin(g)
 _motion(g,t)
 _cut(g,t)
