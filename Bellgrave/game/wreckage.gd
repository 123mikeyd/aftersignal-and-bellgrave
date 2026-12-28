extends Node3D

# Local X, radius, local Z. Do not preload exile: it consumes this table too.
# Task and cache sites (including the caches before discovery).
const SITES = {1:Vector2(-18,-18),2:Vector2(16,8),3:Vector2(8,-18),4:Vector2(11,-15),
 6:Vector2(-14,10),7:Vector2(11,-15),8:Vector2(-17,-8),9:Vector2(12,12),
 12:Vector2(-12,15),13:Vector2(-20,14),14:Vector2(12,13),15:Vector2(-9,-16),
 18:Vector2(16,-11),20:Vector2(17,-20),21:Vector2(18,5),22:Vector2(-14,-14)}

static func _safe(i:int,p:Vector2,r:float)->bool:
 # Reserve the whole deployment circle: bearing changes even between waves.
 var inner:=12.0 if i==0 else (23.0 if i in [9,13,15,20,21] else 20.0)
 if p.length()<inner+r or p.length()>29.8-r or minf(absf(p.x),absf(p.y))<5+r:return false
 if SITES.has(i) and p.distance_to(SITES[i])<4+r:return false
 if i==8 and p.distance_to(Vector2(19,16))<4+r:return false
 return p.distance_to(Vector2(-5,7))>=4+r and p.distance_to(Vector2(-5,5))>=4+r

static func solids(index:int)->Array:
 if index<0 or index>=24 or index%6==5:return []
 var result:=[]
 for k in 4:
  var r:float=[2.34,1.86,2.15,2.08][k]
  var quadrant:=(k+index*3+2)%4
  for attempt in 9:
   var angle:=quadrant*90+25+5*((index*7+k*4+attempt*5)%9)
   var d:=25.95+sin(index*2.1+k)*.45 if index else 16.0+k*1.9
   var p:=Vector2.from_angle(deg_to_rad(angle))*d
   if _safe(index,p,r):
    result.append(Vector3(p.x,r,p.y))
    break
 return result

const OAK=Color('69422f')
const CHAR=Color('302424')
const IRON=Color('403e42')
const BONE=Color('c6ae86')
const BRASS=Color('b48247')
const STONE=Color('736765')
const WINE=Color('802332')
const BLOOD=Color('510f0d')
const UP=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const THEMES=[['stakes','bier'],['barn','grain'],['hides','vat'],['laundry','bed'],['cage','bed'],[],
 ['mill','grain'],['loom','silk'],['tomb','pillar'],['chains','anvil'],['coal','anvil'],[],
 ['bier','tomb'],['bones','pillar'],['bed','surgeon'],['cage','chains'],['bones','silk'],[],
 ['bower','silk'],['stage','organ'],['bower','urn'],['books','stage'],['stakes','armor'],[]]
var rng:=RandomNumberGenerator.new()
var batches:Dictionary={}
var meshes:Array[Mesh]=[]
var frame:=Transform3D.IDENTITY
var center:=Vector3.ZERO
var cloth:Color

func _material(body:String)->ShaderMaterial:
 var m:=ShaderMaterial.new()
 m.shader=Shader.new()
 m.shader.code="""shader_type spatial;
 render_mode cull_disabled;
 varying vec4 tint;
 varying vec3 pos;
 float h(vec2 p){vec3 a=fract(p.xyx*vec3(.1031,.103,.0973));a+=dot(a,a.yzx+33.33);return fract((a.x+a.y)*a.z);}
 float n(vec2 p){vec2 a=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h(a),h(a+vec2(1,0)),f.x),mix(h(a+vec2(0,1)),h(a+1.),f.x),f.y);}
 float grain(vec2 p){return .56*n(p)+.28*n(p*2.3)+.16*n(p*6.1);}
 """+body
 return m

func _prepare():
 var solid:=_material("""
 void vertex(){tint=COLOR;pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
 void fragment(){vec2 q=pos.xz+pos.y*vec2(.37,.87);float g=grain(q*9.);float streak=n(q*vec2(15.,90.));
 ALBEDO=tint.rgb*(.46+g*.84+.25*streak)*smoothstep(-.32,.33,pos.y);ROUGHNESS=.88-.26*g;}
 """)
 var stain:=_material("""
 void vertex(){tint=COLOR;pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
 void fragment(){float d=length(UV-.5)*2.;float g=grain(pos.xz*3.);float cut=d+(.5-g)*.94;
 ALBEDO=tint.rgb*(.53+g);ALPHA=tint.a*(1.-smoothstep(.46,.98,cut));ROUGHNESS=.22+g*.6;}
 """)
 var smoke:=_material("""
 void vertex(){tint=COLOR;pos=MODEL_MATRIX[3].xyz;
 vec3 right=normalize(vec3(INV_VIEW_MATRIX[0].x,0.,INV_VIEW_MATRIX[0].z));
 vec3 world=pos+right*VERTEX.x*length(MODEL_MATRIX[0].xyz)+vec3(0.,VERTEX.y*length(MODEL_MATRIX[1].xyz),0.);
 POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(world,1.);}
 void fragment(){float y=1.-UV.y;float x=UV.x-.5;float t=TIME+pos.x;bool hot=tint.r>.45;
 vec2 p=vec2(x,y);p.y-=t*(hot?1.15:.23);float g=grain(p*vec2(6.,8.));
 x+=y*(g-.5)*.56;float flame=1.-abs(x)*2.6-y+.91*(g-.55);
 float f=smoothstep(.03,.35,flame);float cloud=(1.-smoothstep(.05,.52,abs(x)))*sin(3.14159*y)*smoothstep(.22,.67,g);
 ALBEDO=hot?vec3(.12,.02,0.):tint.rgb;EMISSION=hot?mix(vec3(2.8,.16,.008),vec3(6.,3.1,.38),f*f):vec3(0.);
 ALPHA=hot?smoothstep(.01,.16,flame)*smoothstep(0.,.08,y):cloud*.54;
 if(!hot){vec2 cell=vec2(x+.07*sin(t+y*5.),y-.27*t)*vec2(10.,12.);
 float fleck=(1.-smoothstep(.018,.077,length(fract(cell)-.5)))*step(.86,h(floor(cell)))*sin(y*3.14159);
 EMISSION+=vec3(2.4,.45,.084)*fleck;ALPHA=max(ALPHA,fleck);}}
 """)
 var c:=CylinderMesh.new()
 c.height=1;c.radial_segments=10;c.rings=0
 var tip:=CylinderMesh.new()
 tip.height=1;tip.top_radius=0;tip.radial_segments=7;tip.rings=0
 meshes=[BoxMesh.new(),c,tip,QuadMesh.new(),QuadMesh.new()]
 for k in meshes.size():meshes[k].material=solid if k<3 else (stain if k==3 else smoke)

func _part(p:Vector3,size:Vector3,color:Color,b:=Basis.IDENTITY,kind:=0):
 if not batches.has(kind):batches[kind]=[]
 batches[kind].append([frame*Transform3D(b.scaled_local(size),p),color.srgb_to_linear()])

func _flush():
 for kind in batches:
  var rows:Array=batches[kind]
  var mm:=MultiMesh.new()
  mm.transform_format=MultiMesh.TRANSFORM_3D
  mm.use_colors=true
  mm.mesh=meshes[kind]
  mm.instance_count=rows.size()
  for j in rows.size():
   mm.set_instance_transform(j,rows[j][0])
   mm.set_instance_color(j,rows[j][1])
  var node:=MultiMeshInstance3D.new()
  node.multimesh=mm
  node.position=center
  node.visibility_range_end=88
  node.visibility_range_end_margin=6
  if kind>=3:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  if kind==4:node.extra_cull_margin=3
  add_child(node)
 batches.clear()

func _rand(a:float,b:float)->float:return rng.randf_range(a,b)
func _shade(c:Color)->Color:return c.darkened(_rand(-.12,.26))
func _bar(a:Vector3,b:Vector3,w:float,c:Color,depth:=0.0):
 var v:=b-a
 _part((a+b)*.5,Vector3(w,v.length(),depth if depth else w),c,Basis(Quaternion(UP,v.normalized())))
func _pot(p:Vector3,r:float,h:float,c:Color,kind:=1):
 _part(p+UP*h*.5,Vector3(r*2,h,r*2),c,Basis.IDENTITY,kind)
func _pool(p:Vector3,w:float,d:float,c:Color):
 _part(p+UP*_rand(.009,.022),Vector3(w,d,1),c,Basis(UP,_rand(-.4,.4))*Basis(X,-PI/2),3)
func _wheel(p:Vector3,r:float,broken:=false):
 for j in (13 if broken else 18):
  var v:=UP.rotated(X,j*TAU/18)
  _bar(p+v*r,p+v.rotated(X,TAU/18)*r,.089,IRON,.09)
  if j%2==0:_bar(p,p+v*r,.06,OAK)
 _part(p,Vector3(.23,.33,.23),BRASS,Basis(Z,PI/2),1)

func _rag(p:Vector3,w:float,h:float,c:Color):
 # Strips share a rail; different hems leave ragged slits in the fabric.
 _bar(p-X*(w*.53),p+X*(w*.53),.072,OAK)
 for j in 19:
  var l:=h*_rand(.75,1.0)*(1.-.22*absf(j-9)/9.)
  var top:=p+X*((j-9)*w/19)+Z*(.036*sin(j*1.6))
  var edge:=top-UP*l+Z*(.14+.04*sin(j))
  _bar(top,edge,w/17,BRASS if j in [1,17] else _shade(c),.031)
  _bar(edge,edge-UP*_rand(.015,.17),w/26,c,.018)

func _cart():
 var base:=frame
 frame=base*Transform3D(Basis(Z,-.24)*Basis(X,.09),UP*.59-Z*.38)
 for j in 8:_part(X*(j-3.5)*.178,Vector3(.166,.1,2.03),_shade(OAK))
 for side:int in [-1,1]:
  var x:=X*side*.74
  _bar(x-Z*1.12,x+Z*(2.04 if side==1 else 1.61),.13,OAK)
  for f in [-1,1]:
   _bar(x+Z*f*.91,x+Z*f*.91+UP*.91,.1,CHAR)
   _part(x+Z*f*.91+UP*.79,Vector3(.14,.09,.14),IRON)
  for j in 4:
   var length:=_rand(.48,1.3) if side>0 and j>0 else 2.01
   _part(x+UP*(.15+j*.2)+Z*(length*.5-1),Vector3(.074,.16,length),_shade(OAK))
   _part(UP*(.15+j*.2)-Z*.99,Vector3(1.49,.175,.085),_shade(OAK))
  _wheel(x*1.21-UP*.12,.61,side>0)
 _bar(-X*1.07-UP*.12,X*1.07-UP*.12,.15,IRON)
 for j in 3:_pot(Vector3(-.38+.37*j,.05,-.42+.33*j),.27,.63,_shade(BONE))
 _rag(Vector3(0,.84,-1.06),1.23,.72,cloth)
 frame=base

func _burn(p:Vector3,size:float):
 for j in 12:
  var a:=_rand(0,TAU)
  var v:=Z.rotated(UP,a)
  _bar(p+v*.68*size,p-v*.4*size+UP*_rand(.23,.68)*size,.14*size,CHAR)
 for j in 6:
  var q:=p+Z.rotated(UP,j*2.4)*.29*size
  _part(q+UP*.11*size,Vector3(1.14,_rand(1.5,2.55),1)*size,Color.WHITE,Basis.IDENTITY,4)
 for j in 3:
  _part(p+Vector3(j*.46,1.0+j*1.15,0)*size,Vector3(2+j,3.7+j,1)*size,CHAR,Basis.IDENTITY,4)
 var glow:=OmniLight3D.new()
 glow.position=center+frame*(p+UP*.81*size)
 glow.light_color=Color('ff6624');glow.light_energy=3.6*size
 glow.omni_range=5*size;glow.distance_fade_enabled=true;glow.distance_fade_begin=35
 add_child(glow)

func _ruin():
 for j in 37:
  var p:=X.rotated(UP,j*2.4)*_rand(.45,1.42)
  _part(p+UP*_rand(.01,.16),Vector3(_rand(.19,.52),.29,.39),_shade(STONE),Basis.from_euler(Vector3(_rand(-.4,.4),j,.26)))
 for j in 5:
  var foot:=Vector3(-1+j*.49,0,-.77)
  _bar(foot,foot+UP*_rand(.7,2.68)+X*.29,.17,CHAR)
 _bar(Vector3(-1,.67,-.74),Vector3(1.2,1.4,-.74),.19,OAK)
 _burn(Vector3.ZERO,1.16)

func _scene(theme:String):
 match theme:
  'stakes','barn','armor':
   for j in 9:
    var p:=X*(j-4)*.36
    var top:=p+UP*_rand(1.65,2.8)+Z*_rand(.12,.71)
    _bar(p,top,.24,_shade(OAK))
    _pot(top,.16,.47,IRON if theme=='armor' else OAK,2)
    if theme=='armor' and j%2==1:
     _part(p+UP*1.32+Z*.62,Vector3(.72,1.08,.13),IRON,Basis(Z,.22))
     _part(p+UP*1.32+Z*.7,Vector3(.11,.96,.05),BRASS)
   for y in [.52,1.11]:_bar(Vector3(-1.7,y,.08),Vector3(1.7,y,.08),.16,CHAR)
   if theme=='barn':_burn(Z*.82,.78)
  'mill','grain','vat','coal','urn':
   for j in 4:
    var p:=Vector3((j%2-.5)*1.29,0,(floorf(j*.5)-.5)*1.24)
    var h:=_rand(.76,1.4)
    _pot(p,.56,h,STONE if theme=='urn' else OAK)
    for k in [.12,.83,.98]:_pot(p+UP*k*h,.58,.068,IRON)
    _pot(p+UP*h,.49,.08,BLOOD if theme=='vat' else CHAR)
    if theme!='vat':_pot(p+UP*h,.48,.36,BONE if theme=='grain' else CHAR,2)
   if theme=='mill':_wheel(X*1.25+UP*1.19,1.18)
  'tomb','pillar','anvil','bier','surgeon','bed','bones':
   var mat:=OAK if theme in ['bed','surgeon','bier'] else STONE
   for j in 4:_part(UP*(.127+j*.25),Vector3(2.89 if j in [0,3] else 2.56,.25,1.47),_shade(mat))
   if theme=='anvil':
    _part(UP*1.21,Vector3(.63,.57,.52),IRON)
    _part(UP*1.58,Vector3(1.4,.26,.66),IRON)
    _part(UP*1.58+X*.98,Vector3(.56,.84,.56),IRON,Basis(Z,-PI/2),2)
    _burn(-X*.98+UP,.55)
   elif theme in ['tomb','pillar']:
    for x in [-.99,.99]:
     var h:=3.1 if theme=='pillar' else 1.44
     _pot(X*x+UP,.36,h,STONE)
     _pot(X*x+UP*(1+h),.45,.18,BRASS)
     _pot(X*x+UP*(1.18+h),.43,.83,IRON,2)
    _bar(UP,UP*2.68,.15,BRASS);_bar(UP*2.16-X*.48,UP*2.16+X*.48,.13,BRASS)
   else:
    _rag(UP+Z*.77,2.6,.82,cloth if theme=='bier' else BONE)
    if theme=='bones':
     for j in 29:
      var a:=Vector3(_rand(-1.15,1.15),1.05+_rand(0,.13),_rand(-.43,.43))
      _bar(a,a+Z.rotated(UP,j)*.41,.064,BONE)
    else:
     for j in 16:
      var w:=.7-.018*j+.14*sin(j*.4)
      _part(Vector3((j-7.5)*.14,1.1,0),Vector3(.154,w*.65,w),_shade(BONE),Basis(X,j*.04))
     for x in [-.58,.52]:_part(X*x+UP*1.11,Vector3(.06,.53,.84),BLOOD)
     if theme=='surgeon':_pot(X*1.19+UP,.21,.28,IRON)
  _:
   var bars:=theme in ['cage','chains','organ']
   var height:=3.38 if theme in ['stage','bower','organ'] else 2.68
   for side:int in [-1,1]:
    var p:=X*side*1.36
    _bar(p,p+UP*height,.18,OAK)
    _bar(p-Z,p+Z,.18,OAK)
    _bar(p+Z*.82,p+UP,.12,CHAR)
    _pot(p+UP*height,.16,.43,BRASS,2)
    _bar(p+UP*height,UP*(height+.74),.11,BRASS)
   _bar(-X*1.55+UP*height,X*1.55+UP*height,.14,OAK)
   if bars:
    for j in 13:
     var a:=X*(j-6)*.21
     if theme=='chains':
      for k in rng.randi_range(4,11):
       _part(a+UP*(height-.12-.2*k),Vector3(.093,.23,.095),BRASS if k%2 else IRON)
     else:_pot(a,.088 if theme=='organ' else .05,height-(absf(j-6)*.32 if theme=='organ' else 0),BRASS if theme=='organ' else IRON)
   elif theme=='books':
    for j in 5:
     _part(UP*(.12+j*.5),Vector3(2.72,.1,.69),OAK)
     for k in 17:
      var p:=UP*(.35+j*.5)+X*(k-8)*.146
      _part(p,Vector3(.13,_rand(.32,.45),.47),_shade([WINE,OAK,CHAR,BONE][rng.randi()%4]),Basis(Z,.1))
      _part(p+Z*.24,Vector3(.11,.035,.02),BRASS)
   else:
    for side:int in [-1,1]:_rag(X*side*.69+UP*height,1.29,height*.9,cloth if side==1 or theme=='stage' else BONE)
    if theme=='bower':
     for j in 70:
      var a:=Vector3(_rand(-1.51,1.51),height+_rand(-.21,.22),_rand(-.23,.24))
      _part(a,Vector3(.18,.16,.2),WINE if j%3 else Color('435039'),Basis(X,j))
    if theme=='loom':
     for j in 29:_bar(X*(j-14)*.08+UP*height+Z*.23,X*(j-14)*.08+Z*.89,.017,BRASS)
    if theme in ['silk','stage']:_part(UP*.43+Z*.65,Vector3(2.83,.86,.7),OAK)

func _scatter(i:int):
 for j in 54:
  var low:=14.0 if i==0 else (24.5 if i in [9,13,15,20,21] else 21.5)
  var v:=Vector2.from_angle(_rand(0,TAU))*_rand(low,28.3)
  if not _safe(i,v,1.44):continue
  frame=Transform3D(Basis(UP,_rand(0,TAU)),Vector3(v.x,0,v.y))
  _pool(Vector3.ZERO,2.7,1.76,BLOOD if j%4==0 else Color('392c28'))
  for k in 12:
   var p:=Vector3(_rand(-.92,.92),.024,_rand(-.56,.56))
   var s:=_rand(.04,.26)
   _part(p,Vector3(s,s*.47,s*.83),_shade(STONE if k%3 else CHAR),Basis.from_euler(Vector3(.22,k,.27)))
   if k%3==0:_pool(p-UP*.024,s,.19,BLOOD if j%4==0 else CHAR)
  for k in (3 if j%6==0 else rng.randi_range(0,2)):
   _part(X*_rand(-.39,.39)+UP*(.033+k*.035),Vector3(_rand(.47,1.57),.061,.132),_shade(OAK),Basis(UP,_rand(-.84,.84)))
  if j%3==1:
   # Charred straw, guild tokens, funeral wax, or scattered folios.
   var litter:Color=[Color('a38458'),BRASS,BONE,Color('d4b987')][i/6]
   var size:Vector3=[Vector3(.38,.016,.022),Vector3(.09,.022,.09),Vector3(.066,.12,.065),Vector3(.23,.012,.16)][i/6]
   for k in 14:
    var a:=Vector3(_rand(-.86,.86),size.y*.5+.026,_rand(-.69,.69))
    _part(a,size,_shade(litter),Basis(UP,k),1 if i in range(6,18) else 0)
  elif j%3==2:
   for k in 18:
    var a:=Vector3(_rand(-.85,.85),.032,_rand(-.62,.62))
    _part(a,Vector3(.08,.022,.065),_shade(Color('928681')),Basis(UP,k))
  if j%6==0:_burn(Vector3.ZERO,.57)

func make(points:Array)->void:
 _prepare()
 for i in mini(points.size(),24):
  center=points[i]
  rng.seed=1793+i*673
  cloth=[WINE,Color('ac732d'),Color('53415a'),Color('326361')][i/6]
  _scatter(i)
  var sites:=solids(i)
  for j in sites.size():
   var s:Vector3=sites[j]
   var p:=Vector3(s.x,0,s.z)
   frame=Transform3D(Basis(UP,atan2(-p.x,-p.z)+_rand(-.52,.52)),p)
   _pool(Vector3.ZERO,s.y*2.0,s.y*1.98,Color('221a19'))
   for k in 34:
    var q:=X.rotated(UP,k*2.4)*_rand(.86,s.y-.23)
    var scale:=_rand(.04,.31)
    _part(q+UP*.04,Vector3(scale,.14,scale*.67),_shade(STONE),Basis(UP,k))
   match j:
    0:_cart()
    1:_ruin()
    _:_scene(THEMES[i][j-2])
  _flush()
