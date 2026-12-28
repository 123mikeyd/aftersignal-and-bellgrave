extends Node3D
## Third winter. Local +Z is downstage; the hearth is behind the bench.
const LENGTH = 29.0
const SUBS = [
 [0.4, 4.7, "PELL:  You saved my leg. I'd pay you if the king ever paid us."],
 [5.0, 7.7, "ISTRA:  We can pay you in hare. I saw it go in."],
 [8.1, 10.9, "YOU:  I think it got out again."],
 [11.8, 14.3, "ISTRA:  Ah. There you are."],
 [15.1, 17.8, "YOU:  Half each, Captain?"],
 [18.1, 20.4, "ISTRA:  Open wide."],
 [23.8, 26.1, "YOU:  You took my half."],
 [26.8, 28.9, "TERN:  DOWN! Archers in the orchard!"]
]
const U = Vector3.UP
const X = Vector3.RIGHT
const Z = Vector3.BACK
const O = Vector3.ZERO
const WOOD = "643923"
const BRASS = "cb9046"
const IRON = "2c2024"
const BOWL = Vector3(0,.795,.52)
var saved = {}
var lens: Camera3D
var old_fov: float
var heads = []
var steam = []
var spoon: Node3D
var morsel: Node3D
var lamp: OmniLight3D
var mats = {}
var hand: Node3D
var loose: Node3D
var shaft
var struck=false
var splinters=[]
func ambush(g,t):
 var contact=Vector3(0.24,0.694,0.59)
 var axis=Vector3(-0.26,0.87,-0.17).normalized()
 if shaft==null:
  shaft=_group(self,contact)
  _rod(shaft,Vector3.ZERO,axis*0.83,0.008,'ae7645')
  _rod(shaft,Vector3.ZERO,axis*0.065,0.002,IRON,0.021)
  for i in 3:
   var plume=_box(shaft,axis*0.72,Vector3(0.004,0.135,0.056),'a62e24')
   plume.basis=Basis(Quaternion(Vector3.UP,axis))*Basis(Vector3.UP,i*PI/3)
  for i in 13:splinters.append(_box(self,contact,Vector3(.004,.025,.005),'bc8850'))
 var a=t-26.72
 shaft.position=contact+axis*maxf(0,-a*14)
 shaft.rotation.z=0.08*sin(a*70)*exp(-maxf(a,0)*6)
 if a>=0 and not struck:
  struck=true
  g.music.play('hit')
 for i in splinters.size():
  var piece=splinters[i]
  piece.visible=a>=0 and a<0.45
  piece.position=contact+Vector3(sin(i*13)*0.55,1.4+0.1*(i%5)-4.8*a,cos(i*13)*0.45)*a
  piece.rotation.z=i+a*12
 var shock=exp(-absf(a)*7)
 lens.global_position=to_global(Vector3(0.42+0.016*shock*sin(50*a),1.22,1.75+maxf(a,0)*0.32))
 lens.fov=34
 lens.look_at(to_global(contact+Vector3(-0.2,0.15+smoothstep(0.3,1.7,a)*0.18,0)))
 for i in 2:
  heads[i][0].position.y-=0.105*smoothstep(0.0,0.3,a)
  heads[i][0].rotation.y+=0.56*smoothstep(0.0,0.4,a)

func _remember(n):
 saved[n] = [n.transform,n.visible]
 for child in n.get_children():
  if child is Node3D: _remember(child)

func _restore():
 for n in saved:
  if is_instance_valid(n):
   n.transform = saved[n][0]
   n.visible = saved[n][1]
 saved.clear()
 if is_instance_valid(lens): lens.fov = old_fov
 lens = null

func _ready():
 visibility_changed.connect(func():
  if not is_visible_in_tree(): _restore())

func _exit_tree():
 _restore()

func _group(parent,at):
 var n = Node3D.new()
 parent.add_child(n)
 n.position = at
 return n

func _mesh(parent,m,at,col):
 var n = MeshInstance3D.new()
 parent.add_child(n)
 n.position = at
 n.mesh = m
 if not mats.has(col):
  var mat = StandardMaterial3D.new()
  mat.albedo_color = Color(col)
  mat.roughness = .79
  if col == BRASS or col == IRON: mat.metallic = .55
  if col == "ffbe58" or col == "fff6dc":
   mat.emission_enabled = true
   mat.emission = Color(col)
   mat.emission_energy_multiplier = 4.0
  if mat.albedo_color.a < 1:
   mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
   n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  mats[col] = mat
 n.material_override = mats[col]
 return n

func _oval(parent,at,r,col):
 var m = SphereMesh.new()
 m.radial_segments = 14
 m.rings = 8
 var n = _mesh(parent,m,at,col)
 n.scale = r*2
 return n

func _box(parent,at,size,col):
 var m = BoxMesh.new()
 m.size = size
 return _mesh(parent,m,at,col)

func _rod(parent,a,b,r,col,end=-1.):
 var m = CylinderMesh.new()
 m.radial_segments = 20
 m.bottom_radius = r
 m.top_radius = r if end<0 else end
 m.height = a.distance_to(b)
 var n = _mesh(parent,m,(a+b)*.5,col)
 n.quaternion = Quaternion(U,(b-a).normalized())
 return n

func _ring(parent,at,r,w,col):
 var m = TorusMesh.new()
 m.inner_radius = r-w
 m.outer_radius = r+w
 m.rings = 32
 m.ring_segments = 8
 return _mesh(parent,m,at,col)

# Rest coordinates in millimetres. The jaw, lip seam and eyelids use the same
# landmarks for displacement and ink, so the drawing wraps through profile.
const COMPLEXION = """
shader_type spatial;
render_mode specular_schlick_ggx;
uniform float captain;
uniform vec4 pose; // lid aperture, glance, brow lift, jaw drop
uniform float warmth;
varying vec3 rest;
float hill(float x,float y,float w,float h){vec2 q=vec2(x/w,y/h);return exp(-dot(q,q));}
float line(float d,float w){return 1.-smoothstep(max(0.,w-.55),w+.55,abs(d));}
float seam(float x){
 float u=abs(x)/39.;
 return -86.+1.4*sin(min(u,1.)*5.)+(warmth*(10.+sign(x)*3.)-1.8)*u*u;
}
vec4 orbit(float x){
 float u=(abs(x)-48.)/25.;
 float arch=max(0.,1.-u*u);
 float outer=2.2*u+captain*u-1.;
 float low=outer-arch*(4.8+captain);
 float high=low+arch*(13.+captain*2.+u*1.9)*pose.x;
 float brow=22.+pose.z+u*6.3-u*u*4.+captain*4.+sign(x)*2.4;
 return vec4(low,high,brow,arch);
}
float sculpt(vec2 p){
 float x=abs(p.x),y=p.y;
 vec4 e=orbit(p.x);
 float z=hill(x-48.,y-e.z,42.,14.)*(13.-4.*captain)-hill(x-48.,y-4.,34.,21.)*13.;
 z+=hill(x-48.,y,23.,11.)*9.+e.w*(hill(0.,y-e.x+2.,1.,3.)*2.5+hill(0.,y-e.y-2.,1.,3.)*3.);
 z+=hill(x-66.,y+29.+.24*(x-63.),34.,18.)*10.-hill(x-76.,y+66.,27.,29.)*7.;
 // Glabella, nasal bridge, alae and philtrum.
 z+=hill(x,y-21.,20.,21.)*8.;
 z+=(1.-.17*captain)*(hill(x,y+24.,16.+.06*y,42.)*27.+hill(x,y+47.,16.,13.)*21.+hill(x-18.,y+51.,8.,8.)*12.);
 z-=hill(x,y+68.,4.,9.)*2.3;
 z+=hill(x,y+82.,46.,33.)*6.+hill(x,y+132.,37.,19.)*8.;
 float m=y-seam(p.x);
 z+=hill(x,m-4.,30.,5.)*5.+hill(x,m+6.,29.,6.)*6.-hill(x,m+18.,27.,6.)*3.;
 return z;
}
void vertex(){
 rest=VERTEX*1000.;
 if(rest.z>0.){
  vec2 p=rest.xy;
  float k=smoothstep(0.,65.,rest.z);
  float dx=(sculpt(p+vec2(1.,0.))-sculpt(p-vec2(1.,0.)))*.5;
  float dy=(sculpt(p+vec2(0.,1.))-sculpt(p-vec2(0.,1.)))*.5;
  NORMAL=normalize(NORMAL-vec3(dx,dy,0.)*NORMAL.z*k);
  VERTEX.z+=sculpt(p)*.001*k;
  float drop=pose.w*smoothstep(65.,105.,-p.y)*k;
  VERTEX.y-=drop*.00075;
  VERTEX.z-=drop*.00028;
 }
}
void fragment(){
 float x=abs(rest.x), y=rest.y, s=sign(rest.x);
 float grain=fract(sin(dot(floor(rest.xy*1.3),vec2(17.1,79.7)))*4671.);
 vec3 skin=mix(vec3(.352,.18,.125),vec3(.48,.257,.182),captain);
 vec3 ink=vec3(.013,.006,.009);
 vec3 c=skin;
 ROUGHNESS=.72;
 SPECULAR=.23;
 if(rest.z>0.){
  vec4 e=orbit(rest.x);
  float u=(x-48.)/25.;
  float flush=hill(x-60.,y+31.,38.,22.)+.75*hill(x,y+46.,20.,15.);
  c*=1.+vec3(.09,-.16,-.12)*flush;
  c*=1.-.28*smoothstep(64.,110.,x)-.38*smoothstep(42.,105.,y);
  c*=1.-.61*hill(x-47.,y-6.,38.,23.)-.22*hill(x-52.,y+14.,36.,14.);
  float crosscut=sin(rest.x*1.71+y*.84);
  float hatch=hill(x-75.,y+48.,23.,25.)+hill(x-48.,y+13.,27.,9.)+hill(x-9.,y-21.,12.,14.);
  c*=1.-.17*smoothstep(.39,.99,crosscut)*hatch;
  c*=1.-.33*line(x-8.-.18*(y-21.),.8)*hill(x-8.,y-26.,9.,13.);
  c*=1.-.18*line(y-40.+.09*x+1.5*sin(x*.11),.7)*hill(x-13.,0.,23.,1.);
  c*=1.-.24*smoothstep(.92,.995,fract(sin(dot(floor(rest.xy*.62),vec2(41.7,79.1)))*3145.))*flush;
  c*=1.-.22*hill(x-70.,y+61.+.66*(65.-x),27.,27.);
  // Tired lower lid, tear trough and fine etched crow's feet.
  if(x>17. && x<94. && abs(y)<52.){
   float fold=y+15.-.011*(x-44.)*(x-44.);
   c*=1.-.36*line(fold,.75)*hill(x-47.,0.,23.,1.);
   c*=1.-.31*line(y+5.+.37*(x-73.),.6)*hill(x-74.,0.,12.,1.);
   c*=1.-.44*line(y-e.y-6.,1.)*e.w;
   float bw=(captain>.5?3.1:5.1)*smoothstep(15.,27.,x)*(1.-smoothstep(58.,89.,x));
   float brow=e.z+min(0.,67.-x)*.48;
   float stroke=sin(x*2.4-y*3.7);
   c=mix(c,ink+captain*vec3(.038,.009,.003),line(y-brow,bw+grain*.85+stroke*.86)*smoothstep(17.,25.,x)*(1.-smoothstep(78.,89.,x)));
   if(e.w>0.){
    float d=length(vec2(rest.x-48.*s-pose.y,y-1.));
    vec3 iris=mix(vec3(.19,.082,.023),vec3(.071,.164,.142),captain);
    iris*=.46+.75*smoothstep(-2.,6.,-y);
    vec3 eye=mix(vec3(.54,.46,.386),ink,1.-smoothstep(9.,9.9,d));
    eye=mix(eye,iris,1.-smoothstep(7.4,8.2,d));
    eye=mix(eye,ink,1.-smoothstep(3.,4.,d));
    eye*=.52+.48*smoothstep(0.,7.,e.y-y);
    float aperture=smoothstep(0.,1.,min(y-e.x,e.y-y));
    c=mix(c,eye,aperture);
    EMISSION=aperture*vec3(1.,.87,.67)*hill(rest.x-48.*s-pose.y+3.,y-2.,1.45,1.45);
    c=mix(c,ink,line(y-e.x,.8)*.76);
    c=mix(c,ink,line(y-e.y,1.5+captain*.4+.55*u));
   }
  }
  c*=1.-.42*hill(x,y+57.,25.,6.);
  c=mix(c,ink,.91*hill(x-14.,y+55.-.19*(x-14.),6.,2.1));
  c*=1.-.28*line(x-25.+.54*(y+54.),.78)*hill(x-32.,y+64.,15.,15.);
  float m=y-seam(rest.x);
  float span=max(0.,1.-x*x/1540.);
  float gap=(.63+pose.w*.33)*span;
  if(captain<.5){
   // Broken beard edge and healed diagonal cheek cut.
   float beard=smoothstep(83.,129.,-y+max(0.,x-33.)*.87+grain*12.);
   beard=max(beard,.68*hill(x-20.,m-10.,19.,7.));
   c=mix(c,vec3(.042,.027,.029),beard*(.49+.34*grain));
   float scar=rest.x+74.-.26*(y+6.);
   float fade=hill(y+8.,0.,47.,1.);
   c*=1.-.58*line(scar,1.4)*fade+.49*line(scar-2.,.8)*fade;
  }
  if(x<44.){
   float lip=m>0.?6.+2.*sin(x*.21):9.;
   c=mix(c,skin*vec3(.72,.39,.42),.83*line(m,gap+lip*span)*smoothstep(0.,.3,span));
   c+=vec3(.096,.043,.031)*hill(x-7.,m+gap+3.,12.,1.7);
   vec3 inside=ink+vec3(.098,.023,.019)*hill(x,m+gap-2.,19.,4.);
   inside=mix(inside,vec3(.35,.255,.20),smoothstep(3.,8.,gap)*smoothstep(gap-4.,gap-1.,m)*smoothstep(.3,.9,span));
   c=mix(c,inside,line(m,gap+.53)*smoothstep(0.,.14,span));
   c*=1.-.41*hill(x-38.,m,4.,3.);
  }
  c=mix(skin,c,smoothstep(0.,54.,rest.z));
 }
 ALBEDO=c*(.95+.1*grain);
}
"""

# Cranial sections: height, half breadth, front and back depth.
const SECTIONS = [Vector4(-164,1,97,95),Vector4(-157,35,119,47),Vector4(-138,61,132,-7),Vector4(-108,88,132,-53),Vector4(-78,99,133,-93),Vector4(-36,111,134,-133),Vector4(-16,115,134,-146),Vector4(10,113,131,-153),Vector4(40,115,134,-154),Vector4(84,113,121,-144),Vector4(130,94,90,-115),Vector4(160,61,52,-83),Vector4(175,1,-14,-16)]
func _skull(face,cap):
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var count=SECTIONS.size()-1
 var cols=160
 for j in range(count*10+1):
  var i=mini(j/10,count-1)
  var p=SECTIONS[i].cubic_interpolate(SECTIONS[i+1],SECTIONS[maxi(0,i-1)],SECTIONS[mini(count,i+2)],j*.1-i)
  var width=p.y*(1.-(.115 if cap else 0.)*smoothstep(17.,139.,-p.x))
  for k in cols:
   var theta=TAU*k/cols
   var z=cos(theta)
   var depth=(p.z+p.w)*.5+(p.z-p.w)*.5*z*(1.+.18*maxf(0,z)*(1.-z*z))
   st.add_vertex(Vector3(width*sin(theta),p.x,depth)*.001)
   if j:
    var a=j*cols+k
    var b=j*cols+(k+1)%cols
    for idx in [a-cols,a,b,b,b-cols,a-cols]: st.add_index(idx)
 st.generate_normals()
 var node=_mesh(face,st.commit(),O,"ffffff")
 var material=ShaderMaterial.new()
 if not mats.has("complexion"):
  var sh=Shader.new()
  sh.code=COMPLEXION
  mats.complexion=sh
 material.shader=mats.complexion
 material.set_shader_parameter("captain",float(cap))
 node.material_override=material
 return material

# A swept lock is a tapered, ridged ribbon. Bake all locks into one surface.
func _lock(st,a,b,c,d,w,tone,axis=X):
 for j in 15:
  var t=j/14.
  var p=a.bezier_interpolate(b,c,d,t)
  var tangent=a.bezier_derivative(b,c,d,t).normalized()
  var out=axis.cross(tangent).normalized()
  if out.dot(Vector3(p.x,0,p.z))<0: out=-out
  var span=tangent.cross(out)
  var radius=w*(1.-t*t)*(.7+.33*sin(PI*t))+.09
  for k in 11:
   var f=(k-5)*.2
   var h=1.-f*f
   var ridge=.027*sin(k*4.+w+t*2.)
   st.set_uv(Vector2(f*w+w*13.,t))
   st.set_color(tone*(.54+.41*h+ridge*3.+.12*sin(t*5.)))
   st.add_vertex((p+radius*(span*f+out*(.42*h+ridge)))*.001)

func _mane(face,cap):
 var shadow="401a1c" if cap else "16121a"
 var tint=Color("883a27" if cap else "34252a")
 _oval(face,U*.077-Z*.029,Vector3(.129,.117,.136),shadow)
 _oval(face,-Z*.087,Vector3(.121,.143,.093),shadow)
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var count=0
 for side in [-1,1]:
  var v=X*side
  for j in 21:
   var theta=.89+j*.122
   var dir=v*sin(theta)+Z*cos(theta)
   var ortho=v*cos(theta)-Z*sin(theta)
   var tip=dir*(127.+13.*sin(j*2.6))+ortho*(16.*cos(j))-U*(33.+j*5.+26.*sin(j*3.7))-Z*19.
   _lock(st,dir*74.+U*146.,dir*160.+U*106.,dir*128.-U*38.-Z*18.,tip,22.+6.*sin(j),tint*(.8+.24*cos(j*2.)),ortho)
   count+=1
  for j in 7:
   var tip=v*(94.+j*4.+7.*cos(j))+Z*(91.-j*9.)-U*(10.+j*9.+28.*sin(j*2.1)+30.*float(cap))
   _lock(st,v*57.+U*140.+Z*62.,v*126.+U*87.+Z*88.,tip+U*53.-v*13.,tip,11.-j,tint*(1.+.22*sin(j)),v-Z*1.1)
   count+=1
 for j in 26:
  var q=(j-12.5)*7.7
  var root=Vector3(q*.52+21.,181.-.002*q*q,-20.)
  var tip=Vector3(q-12.,57.+20.*sin(j*1.74)+11.*cos(j*.85),146.-.004*q*q)
  if cap:
   root=Vector3(27.+q*.4,109.,89.)
   tip.y+=18.-absf(q)*.34
  var w=3. if j%3==0 else 16.+6.*sin(j*3.8)
  var sweep=Vector3(q*.71+14.,191.-q*q*.003,123.-q*q*.003)
  var curl=tip+Vector3(-22.+sin(j)*14.,52.,9.)
  if cap:
   sweep=Vector3(q*.72+14.,98.,125.-q*q*.003)
   curl.y=minf(curl.y,87.)
   curl.z-=8.
   tip.y=minf(tip.y,75.)
  _lock(st,root,sweep,curl,tip,w,tint*(.93+.24*cos(j*3.5)))
  count+=1
  if j%2==0:
   _lock(st,root,sweep+Z*5.,curl+Z*7.+X*8.,tip+Vector3(11.*cos(j),-13.,4.),1.4,tint*1.16)
   count+=1
 for n in count:
  for j in 14:
   for k in 10:
    var a=n*165+j*11+k
    for idx in [a,a+11,a+12,a+12,a+1,a]: st.add_index(idx)
 st.generate_normals()
 var hair=_mesh(face,st.commit(),O,shadow)
 if not mats.has("locks"):
  var sh=Shader.new()
  sh.code="""
shader_type spatial;
render_mode cull_disabled;
void fragment(){
 float u=UV.x+sin(UV.y*7.+floor(UV.x*.03))*.42;
 float fiber=(sin(u*4.2)+sin(u*2.75)+sin(u*6.3))*(1.-smoothstep(.32,1.1,fwidth(u)));
 ALBEDO=pow(COLOR.rgb,vec3(2.1))*(1.+.13*fiber);
 ROUGHNESS=.77+.045*fiber;
 SPECULAR=.22;
}
"""
  mats.locks=ShaderMaterial.new()
  mats.locks.shader=sh
 hair.material_override=mats.locks

# Flecked wool and worn leather. Mipmaps filter the weave on the wide cuts.
func _weave(n):
 if not mats.has("twill"):
  var tex=Image.create(128,128,false,Image.FORMAT_RGB8)
  var rng=RandomNumberGenerator.new()
  rng.seed=427
  for y in 128:
   for x in 128:
    var thread=x if (x/4+y/4)%2 else y
    var v=.82+.09*sin(thread*PI*.5)+rng.randf_range(-.1,.09)
    tex.set_pixel(x,y,Color(v,v,v))
  tex.generate_mipmaps()
  mats.twill=ImageTexture.create_from_image(tex)
 var mat=n.material_override
 mat.albedo_texture=mats.twill
 mat.uv1_scale=Vector3(5,3,1)
 mat.roughness=.97
 mat.metallic_specular=.13

func _portrait(cap):
 var face=_group(self,O)
 var skin="ad7056" if cap else "915a45"
 _oval(face,-U*.158-Z*.015,Vector3(.073,.135,.077),skin)
 var material=_skull(face,cap)
 _mane(face,cap)
 for side in [-1,1]:
  var v=X*side
  _oval(face,v*.113-U*.021,Vector3(.021,.043,.016),skin).rotation.z=-side*.24
  _oval(face,v*.119-U*.018+Z*.011,Vector3(.012,.028,.006),"743a31").rotation.z=-side*.24
  if cap: _ring(face,v*.119-U*.067,.016,.002,BRASS).rotation.x=PI/2
 if cap:
  var cap_top=_oval(face,U*.139-Z*.025,Vector3(.16,.085,.173),"295558")
  cap_top.rotation.z=-.26
  _weave(cap_top)
  _weave(_oval(face,U*.112,Vector3(.15,.033,.157),"193a41"))
  _ring(face,U*.104,.152,.002,BRASS)
  _oval(face,Vector3(.087,.117,.127),Vector3(.016,.021,.008),BRASS)
  for i in 9:
   _oval(face,Vector3(.058+.012*cos(i*PI),-.037*i,-.136),Vector3(.05-i*.003,.05,.045),"5c241e").rotation.z=.55*cos(i*PI)
 heads.append([face,material])

# Closed outer wall, rolled lip and inner well; profile dimensions in mm.
func _vessel(parent,profile,col,aspect=1.):
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for j in profile.size():
  var row=profile[j]
  for k in 64:
   var a=TAU*k/64.
   st.add_vertex(Vector3(sin(a)*row[0],row[1],cos(a)*row[0]*aspect)*.001)
   if j:
    var i=j*64+k
    var h=j*64+(k+1)%64
    for idx in [i-64,i,h,h,h-64,i-64]: st.add_index(idx)
 st.generate_normals()
 return _mesh(parent,st.commit(),O,col)

func _stew(b):
 _vessel(b,[[0,-103],[79,-103],[88,-101],[86,-94],[123,-85],[156,-66],[179,-36],[191,-6],[194,3],[192,9],[186,11],[181,7],[179,-4],[169,-32],[149,-54],[114,-73],[0,-77]],"553428")
 _ring(b,U*.006,.188,.005,"bf9963")
 _ring(b,-U*.015,.188,.002,"d0b384")
 _ring(b,-U*.021,.185,.002,"ad7754")
 var broth=_rod(b,-U*.031,-U*.024,.174,"692b12")
 var liquid=ShaderMaterial.new()
 liquid.shader=Shader.new()
 liquid.shader.code="""
shader_type spatial;
uniform float phase;
varying vec2 p;
void vertex(){p=VERTEX.xz;}
void fragment(){
 vec2 q=p*57.;
 float waves=sin(length(q)*2.-phase*3.+sin(q.x))+.5*cos(q.x*3.+q.y*2.+phase);
 float oil=sin(q.x+waves)+cos(q.y-1.6*waves);
 ALBEDO=mix(vec3(.088,.019,.006),vec3(.31,.103,.019),smoothstep(.28,2.,oil));
 ALBEDO*=1.-.55*smoothstep(.138,.175,length(p));
 NORMAL=normalize(NORMAL+.085*vec3(sin(waves),cos(oil),0.));
 ROUGHNESS=.27;
}
"""
 broth.material_override=liquid
 steam.append(liquid)
 _ring(b,-U*.024,.171,.002,"a55b23")
 var rng=RandomNumberGenerator.new()
 rng.seed=146
 for i in 56:
  var p=Z.rotated(U,rng.randf_range(0,TAU))*rng.randf_range(.038,.147)-U*.024
  var sz=rng.randf_range(.008,.019)
  var piece=_group(b,p)
  piece.rotation=Vector3(sin(i)*.45,i,cos(i)*.6)
  if i<12:
   _box(piece,O,Vector3(1.55,1.12,1.93)*sz,"d4ad68" if i%3 else "a74916")
  elif i<19:
   _rod(piece,-U*.006,U*.007,.015,"c75317",.013)
   _oval(piece,U*.007,Vector3(.009,.001,.009),"e27e24")
  elif i<32:
   _oval(piece,O,Vector3(1.3,.37,.46)*sz,"56612b")
   _oval(piece,X*.005+Z*.005,Vector3(.015,.004,.006),"92903e").rotation.y=-.8
  else:
   piece.rotation=O
   _oval(piece,O,Vector3(1,.18,1)*sz*.41,"b2682b")
   _oval(piece,Z*.009,Vector3(.002,.001,.002),"e2b861")

func _finger(parent,a,b,r,col):
 _rod(parent,a,b,r,col,r*.88)
 _oval(parent,b,Vector3.ONE*r*.91,col)

func _glove(fist,gripping):
 _weave(_oval(fist,Vector3(.002,.014,-.036),Vector3(.061,.048,.044),"54342c"))
 for j in 4:
  var r=.014-j*.0008
  var base=X*((j-1.5)*.025)+U*(.035-.002*j)-Z*.019
  var joint=base+Z*(.049-.003*j)-U*.011
  var curl=joint-U*(.041-.003*j)+Z*(.025 if not gripping else -.002)
  var pad=curl-Z*(.029 if gripping else .005)-U*.012
  _finger(fist,base,joint,r,"79503c")
  _finger(fist,joint,curl,r*.96,"694130")
  _finger(fist,curl,pad,r*.88,"553225")
  _rod(fist,joint-U*.004,joint-U*.006,r*.99,"492b24")
 var thumb=Vector3(-.054,.022,-.006)
 _finger(fist,Vector3(-.033,.011,-.044),thumb,.021,"84563f")
 _finger(fist,thumb,Vector3(-.031,.039,.032),.017,"956449")

func _place():
 position = Z*3.25
 _portrait(false)
 _portrait(true)
 for side in [-1,1]:
  _box(self,X*.85*side+U*.21,Vector3(.15,.42,.39),WOOD)
  _box(self,X*.67*side+U*.334+Z*.544,Vector3(.095,.67,.24),WOOD)
 for i in 3:
  _box(self,U*.421+Z*(i-1)*.148,Vector3(2.1,.085,.143),WOOD)
  _box(self,U*.654+Z*(.38+.14*i),Vector3(2.14,.075,.138),["6f4531","835139",WOOD][i])
  for j in 10:
   _box(self,Vector3(.91*sin(j*13+i),.692,.38+.14*i+.064*sin(j*3.3)),Vector3(.16+.14*cos(j),.001,.002),WOOD)
 var b = _group(self,BOWL)
 _stew(b)
 # Backlit wisps. The phase comes from the cut clock so seeks match playback.
 var vapor = Shader.new()
 vapor.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float phase;
void fragment(){
 float h=1.0-UV.y;
 float x=UV.x-.5-.14*sin(h*7.-phase*2.)-.10*h*sin(h*13.-phase*3.);
 float veil=1.-smoothstep(.0,.07+.19*h,abs(x));
 ALBEDO=vec3(1.,.84,.64);
 ALPHA=.38*veil*sin(h*3.14159)*(.7+.3*sin(12.*h-phase*4.));
}
"""
 for i in 5:
  var quad = QuadMesh.new()
  quad.size = Vector2(.17,.25+.045*(i%3))
  var wisp = _mesh(b,quad,Vector3((i-2)*.051,quad.size.y*.5,.055*sin(i*4)),WOOD)
  wisp.rotation = Vector3(-.28,.46*sin(i*3.),-.13)
  wisp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  var material = ShaderMaterial.new()
  material.shader = vapor
  wisp.material_override = material
  steam.append(material)
 spoon = _group(self,O)
 _vessel(spoon,[[0,-15],[22,-13],[41,-6],[51,3],[53,7],[51,9],[48,7],[39,-2],[22,-9],[0,-11]],"ac9981",.68)
 mats["ac9981"].metallic=.72
 mats["ac9981"].roughness=.34
 _rod(spoon,X*.043+U*.002,X*.121+U*.031,.007,"ac9981",.01)
 _rod(spoon,X*.114+U*.029,X*.321+U*.069,.009,"502819",.014)
 for x in [.116,.126,.298,.306]:
  _ring(spoon,X*x+U*(.007+.193*x),.011,.0025,BRASS).rotation.z=1.76
 _oval(spoon,X*.32+U*.069,Vector3(.02,.015,.015),"502819")
 morsel = _group(spoon,U*.009)
 _oval(morsel,O,Vector3(.037,.019,.024),"642817")
 for i in 8:
  var p=X*(i-3.5)*.008+U*(.008+.005*sin(i*2.))+Z*(.005*cos(i))
  _oval(morsel,p,Vector3(.009,.012,.019),["8b3919","ad572b","672816"][i%3]).rotation=Vector3(i*.38,.34,.5)
 _oval(morsel,U*.026,Vector3(.014,.003,.006),"75752a").rotation.y=.46
 for i in 2:
  var fist = _group(self,O)
  if i: hand = fist
  else: loose = fist
  _glove(fist,i==1)
 var lantern = _group(self,Vector3(-.873,.693,.54))
 _rod(lantern,O,U*.045,.111,IRON,.09)
 _rod(lantern,U*.045,U*.267,.069,"ffbe58")
 for i in 6:
  var p = Z.rotated(U,TAU*i/6)*.084
  _rod(lantern,p+U*.038,p+U*.27,.007,IRON)
 for y in [.043,.085,.24,.268]: _ring(lantern,U*y,.084,.007,BRASS)
 _rod(lantern,U*.27,U*.35,.114,IRON,.039)
 _ring(lantern,U*.387,.043,.007,BRASS).rotation.x = PI/2
 lamp = OmniLight3D.new()
 lantern.add_child(lamp)
 lamp.position = Vector3(.13,.24,.07)
 lamp.light_color = Color("ffac5b")
 lamp.omni_range = 2.2
 var fill = OmniLight3D.new()
 add_child(fill)
 fill.position = Vector3(.15,1.56,1.34)
 fill.light_color = Color("ffcb95")
 fill.light_energy = 1.9
 fill.omni_range = 3.1
 var cup = _group(self,Vector3(.82,.692,.51))
 _rod(cup,O,U*.154,.067,WOOD,.078)
 _ring(cup,U*.154,.078,.006,BRASS)
 _ring(cup,U*.075+X*.082,.05,.011,IRON).rotation.x = PI/2
 _rod(cup,U*.154,U*.155,.071,"301b19")
 var loaf=_group(self,Vector3(.503,.73,.575))
 loaf.rotation.y=-.31
 _weave(_oval(loaf,O,Vector3(.143,.072,.088),"9d4e21"))
 for i in 4:
  var p=X*(i-1.5)*.054+U*(.035-.009*absf(i-1.5))
  _weave(_oval(loaf,p,Vector3(.056,.044,.079),"b96829" if i%2 else "ac5f25"))
  _oval(loaf,p+U*.039,Vector3(.012,.006,.04),"d79c55").rotation.y=.38

func _beat(t,a,b,c,d):
 return smoothstep(a,b,t)*(1.-smoothstep(c,d,t))

func _arm(upper,fore,target,pole):
 var start = upper.global_position
 var delta = target-start
 var axis = delta.normalized()
 var middle = start+delta*.5+pole.slide(axis).normalized()*sqrt(maxf(0,.344*.344-delta.length_squared()*.25))
 upper.global_basis = Basis(Quaternion(-U,(middle-start).normalized()))
 fore.global_basis = Basis(Quaternion(-U,(target-middle).normalized()))
 return fore.global_position-fore.global_basis.y*.344

func _act(g,t):
 var a = g.avatar
 var c = g.echo
 var r = c.rig
 var laugh = _beat(t,22.4,22.8,23.3,23.9)
 var lean = _beat(t,17.6,20.5,21.7,22.4)
 var close = _beat(t,22.7,24.4,25.6,27.5)+smoothstep(31.6,34.,t)
 var dip = _beat(t,5.6,7.6,11.6,14.3)
 var steal = _beat(t,21.15,21.83,22.18,23.7)
 var look = _beat(t,4.7,6.1,12.9,15.)+_beat(t,23.4,23.9,24.4,25.1)
 var shake = laugh*sin(17*t)
 a.visible = true
 c.visible = true
 a.position = position-X*.458-U*.358
 c.position = position+X*.458-U*.455
 a.rotation.y = PI+.54
 c.rotation.y = PI-.54
 a.animate("idle",0,t)
 c.animate("idle",0,t)
 a.helm.hide()
 a.blade.hide()
 r.head.hide()
 a.torso.rotation = Vector3(-.11-.12*look-.21*lean+.05*sin(t*3),0,.1+.2*close+.09*lean)
 r.body.rotation = Vector3(-.13-.16*dip-.11*steal+.028*shake,0,-.07-.36*close-.04*shake)
 for i in 2:
  var side = 1-2*i
  var id = str(side)
  a.legs[i].rotation = Vector3(1.48,-.23*side,.1*side)
  a.knees[i].rotation.x = -1.52
  a.feet[i].rotation.x = .04
  a.arms[i].rotation = Vector3(.24+.14*lean,0,.21*side)
  a.elbows[i].rotation = Vector3(.89+.2*lean,.24*side,0)
  r["leg"+id].rotation = Vector3(1.46,-.18*side,.08*side)
  r["shin"+id].rotation.x = -1.54
  r["boot"+id].rotation.x = .08
  r["wrist"+id].hide()
  var face = heads[i][0]
  var gaze = look if not i else dip
  var joint = r.head if i else a.helm
  face.position = to_local(joint.global_position)+U*(.105 if i else .143)+Z*.038+X*side*(.045+.021*close)
  face.rotation = Vector3(.04+.48*gaze+.023*sin(t*4+i)-.15*lean*(1-i)+.09*steal*i+.042*shake,side*(1.06-.51*gaze-.74*close-.76*_beat(t,0,1.,4.6,5.6))+.045*sin(2*t),side*(.065+.17*close+.032*sin(t*3)))
  var speak = 0.
  for line in SUBS:
   if t>=line[0] and t<line[1] and line[2].begins_with("ISTRA" if i else "YOU"):
    speak = abs(sin(t*12.6)*cos(t*5.6))
  var blink = pow(maxf(0,cos(t*1.58+i*2.3)),120)
  var grin = maxf(close,laugh*i)
  var aperture = clampf(1.-blink-.58*laugh*i-.9*close-.15*gaze,0.,1.)
  var jaw = (16.*speak+30.*(steal if i else lean)+13.*laugh*i)*(1.-.43*grin)
  var brow = 5.*lean+2.*speak-3.*dip+2.*grin
  heads[i][1].set_shader_parameter("pose",Vector4(aperture,side*(5.-3.*gaze),brow,jaw))
  heads[i][1].set_shader_parameter("warmth",grin)
 var lift = smoothstep(11.1,13.6,t)
 var offer = smoothstep(17.95,20.8,t)
 var tip = BOWL+Vector3(.047*sin(t*1.9),-.032,.047*cos(t*1.9)-.021)
 tip = tip.lerp(Vector3(.042,1.075+.013*sin(t*3),.445),lift)
 tip = tip.lerp(heads[0][0].transform*Vector3(0,-.123,.235),offer)
 tip = tip.lerp(heads[1][0].transform*Vector3(0,-.113,.192),smoothstep(21.15,21.9,t))
 var lower=smoothstep(22.08,23.42,t)
 tip = tip.lerp(BOWL+Vector3(-.029,-.021,-.062),lower)
 spoon.position = tip
 # Pivot the grip downstage before crossing between the actors.
 var turn=smoothstep(21.15,21.86,t)
 spoon.rotation=Vector3(0,(-.49*offer-1.01*turn)*(1.-lower),.21*(1.-lift)-.39*offer*(1.-lower)+.26*lower)
 morsel.visible = t<21.95
 hand.transform=spoon.transform*Transform3D(Basis(Z,.19),Vector3(.223,.05,0))
 var wrist=hand.to_global(-Z*.052)
 _arm(r.arm1,r.elbow1,wrist,-U-X*.64)
 loose.global_position = _arm(r["arm-1"],r["elbow-1"],position+Vector3(.651,.78,.388),-U+X)
 for i in g.party.size():
  var bro = g.party[i]
  bro.position = [Vector3(-1.69,0,2.59),Vector3(3.32,0,.72),Vector3(-3.8,0,-1.67)][i]
  bro.rotation.y = atan2(bro.position.x,bro.position.z-3.25)+.11*sin(t+i)
  bro.animate("idle",0,t+i)

func _cut(t):
 var eye: Vector3
 var aim: Vector3
 var fov: float
 var left = heads[0][0].position
 var right = heads[1][0].position
 var mid = (left+right)*.5
 if t<4.9:
  var u = t/4.9
  eye = Vector3(-3.8+2.6*u,2.94-1.42*u,5.9-2.6*u)
  aim = Vector3(-.64+.55*u,.98,-1.25+1.35*u)
  fov = 42.-9*u
 elif t<8.:
  eye = Vector3(-.12+.075*(t-5),1.32,1.22)
  aim = BOWL+U*.009+X*.034
  fov = 32.
 elif t<11.1:
  eye = Vector3(.625,1.27,1.099-.07*(t-8))
  aim = left+X*.13-U*.039
  fov = 28.
 elif t<14.6:
  eye = Vector3(-.42+.08*(t-11),1.07,1.31)
  aim = spoon.position*.77+BOWL*.23+U*.047
  fov = 27.
 elif t<17.95:
  eye = Vector3(.11-.09*(t-15),1.055,1.95)
  aim = mid-U*.107
  fov = 30.
 elif t<20.:
  eye = Vector3(-.53,1.34,1.08-.08*(t-18))
  aim = right-X*.112-U*.025
  fov = 27.
 elif t<21.42:
  eye = Vector3(.21,1.36,1.09)
  aim = left+X*.145-U*.038
  fov = 28.
 elif t<22.85:
  eye = Vector3(-.47,1.42,1.115)
  aim = right-X*.092-U*.071
  fov = 29.
 elif t<26.36:
  eye = Vector3(.24-.21*(t-23),1.25,1.52)
  aim = mid-U*.006
  fov = 27.
 elif t<29.9:
  eye = Vector3(-.58,1.43,1.06-.045*(t-26))
  aim = right-X*.135-U*.018
  fov = 28.
 elif t<32.8:
  eye = Vector3(.616,1.36,.91+.04*(t-30))
  aim = left+X*.114-U*.006
  fov = 27.
 else:
  var u = smoothstep(33.,38.,t)
  eye = Vector3(-.18+.74*u,1.33+.59*u,1.48+1.98*u)
  aim = mid-U*(.047+.23*u)
  fov = 26.+5*u
 lens.fov = fov
 lens.global_position = to_global(eye)
 lens.look_at(to_global(aim))

func shot(g,t:float):
 if heads.is_empty(): _place()
 if not lens:
  lens = g.camera
  old_fov = lens.fov
  for n in [g.avatar,g.echo]+g.party: _remember(n)
 lamp.light_energy = .57+.05*sin(14*t)+.034*cos(21*t)
 for i in steam.size(): steam[i].set_shader_parameter("phase",t+i*1.7)
 _act(g,t)
 _cut(t)
 if t>=26.36:ambush(g,t)
