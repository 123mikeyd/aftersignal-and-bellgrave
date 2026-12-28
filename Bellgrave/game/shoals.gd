extends Node3D
## Interior silhouettes. Each entry is a solid; local +Z faces the crossing.
const CAST = [
 "rush wreck rush shell rush", "rack rack wreck rush kiln rack", "wreck anchor wheel wreck bone", "mill wreck mill rush rack", "tower wheel anchor tower",
 "", "bath tower bath wheel bath shell", "grave grave bone grave wreck grave bone", "wreck rack grave wreck kiln wreck", "kiln wheel kiln tower kiln wheel", "grave bath rack grave bath",
 "", "gun gun wreck gun keg grave", "wheel wheel tower wreck wheel", "keg gun keg kiln keg gun keg", "beacon wreck tower beacon anchor", "anchor bone anchor wreck tower",
 "", "coral arch coral grave arch coral", "shell bone shell grave shell arch", "rose arch rose wheel rose grave", "anchor arch grave anchor bone", "arch grave arch shell arch grave",
 "", "pearl coral pearl rose pearl shell", "lure bone lure grave lure wreck", "jaw shell jaw wheel grave jaw", "bone jaw bone lure jaw bone", "throne arch pearl throne grave",
 ""]
# Local marker reserves outside the axial lanes (crew, salvage, wheels).
const KEEP = {1:[Vector2(12,15)],2:[Vector2(-9,-14)],3:[Vector2(-26,23)],
 6:[Vector2(12,-16)],7:[Vector2(24,-25)],8:[Vector2(-17,10)],9:[Vector2(10,14)],
 12:[Vector2(-24,-25)],13:[Vector2(-14,9)],14:[Vector2(-11,-17)],15:[Vector2(15,-13)],
 18:[Vector2(11,17)],19:[Vector2(14,-12)],20:[Vector2(-12,-15)],21:[Vector2(23,26)],
 24:[Vector2(-17,9)],25:[Vector2(-13,15)],26:[Vector2(-26,24),Vector2(16,-14)],27:[Vector2(11,16)]}
static var _plans := {}

static func solids(i:int) -> Array:
 if i<0 or i>=CAST.size() or CAST[i]=="": return []
 if _plans.has(i): return _plans[i]
 var rng := RandomNumberGenerator.new()
 rng.seed=10331+i*397
 var plan := []
 for j in CAST[i].split(" ").size():
  var q:int = (j+i)%4
  var r := rng.randf_range(2.65,3.25) if j<4 else rng.randf_range(1.95,2.6)
  for attempt in 100:
   var p := Vector2(rng.randf_range(10,27),rng.randf_range(10,27))
   if q&1: p.x=-p.x
   if q&2: p.y=-p.y
   if p.length()-r<14 or p.distance_to(Vector2(-6,6))<r+5: continue
   if j<4 and attempt<20 and p.length()>25: continue
   var ok := true
   for m in KEEP.get(i,[]):
    if p.distance_to(m)<r+5: ok=false
   for v in plan:
    if p.distance_to(Vector2(v.x,v.z))<r+v.y+4: ok=false
   if ok:
    plan.append(Vector3(p.x,r,p.y))
    break
 plan.make_read_only()
 _plans[i]=plan
 return plan

const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const TAR=Color("292331")
const IRON=Color("364652")
const ROCK=Color("50656b")
const MOSS=Color("327568")
const WOOD=Color("8c5239")
const GOLD=Color("d49c55")
const BONE=Color("ecdaa7")
const RED=Color("c65042")
const LIGHT=Color("92fff2")
const ROW=[Color("d58b45"),Color("a4be83"),Color("539ccf"),Color("f18479"),Color("b497fa")]
var _rng := RandomNumberGenerator.new()
var _frame := Transform3D.IDENTITY
var _bins := [[],[],[],[]]
var _shapes := []
var _rotors := []
var _tint:Color
var _center:Vector3

func make(points:Array) -> void:
 for child in get_children():
  remove_child(child)
  child.queue_free()
 _rotors.clear()
 var tube:=CylinderMesh.new()
 tube.height=1
 tube.rings=0
 tube.radial_segments=10
 var ball:=SphereMesh.new()
 ball.radial_segments=8
 ball.rings=4
 var spike:=CylinderMesh.new()
 spike.height=1
 spike.top_radius=0
 spike.bottom_radius=.5
 spike.radial_segments=7
 spike.rings=0
 _shapes=[BoxMesh.new(),tube,ball,spike]
 var shader:=Shader.new()
 shader.code="""shader_type spatial;
 varying vec3 pos;
 void vertex(){ pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; }
 void fragment(){
  vec3 cell=floor(pos*vec3(9.,28.,9.));
  vec3 h=fract(cell*.1031); h+=dot(h,h.yzx+33.33);
  float grain=fract((h.x+h.y)*h.z);
  float damp=smoothstep(.14,1.55,pos.y+.16*grain);
  ALBEDO=COLOR.rgb*mix(vec3(.42,.66,.72),vec3(1.),damp)*(.77+.32*grain);
  ROUGHNESS=.41+.43*damp;
  EMISSION=COLOR.rgb*max(0.,max(COLOR.g,COLOR.r)-.94)*5.;
 }"""
 var mat:=ShaderMaterial.new()
 mat.shader=shader
 for shape in _shapes: shape.material=mat
 for i in mini(30,points.size()):
  _center=points[i]
  _tint=ROW[int(i/6)]
  _rng.seed=713+i*941
  var plan:=solids(i)
  var kinds=CAST[i].split(" ")
  for j in plan.size():
   var v:Vector3=plan[j]
   var p:=Vector3(v.x,0,v.z)
   var yaw:=atan2(-p.x,-p.z)+_rng.randf_range(-.46,.46)
   _frame=Transform3D(Basis(Y,yaw).scaled(Vector3.ONE*v.y*.5),p)
   _bank(j)
   _feature(kinds[j])
  # Boss sectors get only flush floor mosaics, never collision or cover.
  if plan.is_empty(): _mosaic(int(i/6))
  for k in _bins.size():
   if not _bins[k].is_empty():
    _batch(_bins[k],k,Transform3D(Basis.IDENTITY,_center))
    _bins[k].clear()

func _batch(parts:Array,k:int,pose:Transform3D) -> MultiMeshInstance3D:
 var mm:=MultiMesh.new()
 mm.transform_format=MultiMesh.TRANSFORM_3D
 mm.use_colors=true
 mm.mesh=_shapes[k]
 mm.instance_count=parts.size()
 for j in parts.size():
  mm.set_instance_transform(j,parts[j][0])
  mm.set_instance_color(j,parts[j][1])
 var node:=MultiMeshInstance3D.new()
 node.multimesh=mm
 node.transform=pose
 node.visibility_range_end=137
 node.visibility_range_end_margin=9
 add_child(node)
 return node

func _part(k:int,p:Vector3,s:Vector3,c:Color,b:=Basis.IDENTITY):
 _bins[k].append([_frame*Transform3D(b*Basis.from_scale(s),p),c])

func _beam(a:Vector3,b:Vector3,w:float,c:Color,k:=0):
 _part(k,(a+b)*.5,Vector3(w,a.distance_to(b),w),c,Basis(Quaternion(Y,a.direction_to(b))))

func _bank(index:int):
 _part(2,Y*.04,Vector3(3.98,.58,3.93),IRON)
 for j in 21:
  var a:=TAU*j/21
  var dir:=Z.rotated(Y,a)
  var p:=dir*_rng.randf_range(1.38,1.79)
  var size:=_rng.randf_range(.23,.56)
  _part(2,p+Y*.15,Vector3(size,.33,size*.79),[ROCK,MOSS,IRON][j%3],Basis(Y,a))
  for k in 2:
   _part(2,p+Y*.32+X*.11*k,Vector3(.13,.09,.23),[BONE,_tint,TAR][(j+k)%3],Basis(Y,a+k)*Basis(X,.45))
  if j%4==0:
   for k in 4:
    _beam(p+Y*.17,p+Y*_rng.randf_range(.4,.91)+X*(k-1.5)*.13,.078,MOSS,3)
 # Tidepool crab, paired pincers and four splayed legs.
 var crab:=Vector3(.41 if index%2 else -.41,.42,1.55)
 _part(2,crab,Vector3(.4,.21,.29),RED)
 for side in [-1,1]:
  for j in 2:
   _beam(crab+X*side*.1,crab+Vector3(.33*side,-.1,j*.16-.14),.045,RED)
  _part(2,crab+Vector3(.21*side,.04,.18),Vector3(.15,.12,.17),RED)
  _part(2,crab+Vector3(.08*side,.09,.08),Vector3.ONE*.06,TAR)

func _feature(kind:String):
 match kind:
  "rush":
   for j in 38:
    var root:=Z.rotated(Y,j*2.4)*sqrt(j/38.0)*1.32
    var tip:=root*1.17+Y*_rng.randf_range(1.1,2.85)
    _beam(root,tip,.052,MOSS,1)
    _part(2,tip,Vector3(.13,.46,.13),GOLD if j%3 else WOOD)
    _beam(root,root*1.45+Y*_rng.randf_range(.8,1.8),.19,MOSS,3)
  "wreck":
   _beam(-X*1.78+Y*.3,X*1.78+Y*.3,.36,TAR)
   for j in range(-4,5):
    var x:=j*.38
    for side in [-1,1]:
     var end:=Vector3(x,1.3+_rng.randf_range(-.32,.42),side*(1.04-x*x*.21))
     _beam(X*x+Y*.29,end,.14,WOOD)
     for k in 3:
      if j+k!=4 and j+k!=0:
       _part(0,Vector3(x,.47+.24*k,end.z*(.28+.23*k)),Vector3(.39,.21,.095),TAR if k==0 else WOOD,Basis(X,side*.56))
   _beam(Y*.3,Vector3(-.78,3.89,-.23),.19,WOOD,1)
   _beam(Vector3(-1.52,2.73,0),Vector3(.69,3.23,-.22),.12,GOLD)
   for j in 7:
    _part(0,Vector3(j*.23-1.29,2.48+j*.042,-.09),Vector3(.22,_rng.randf_range(.5,1.18),.045),RED if j%3==0 else BONE,Basis(Z,-.14))
   _beam(Vector3(-.78,3.89,-.23),Vector3(1.48,.8,.33),.032,GOLD)
  "rack":
   for side in [-1,1]:
    for z in [-.62,.62]: _beam(Vector3(side,0,z),Vector3(side,2.52,0),.17,WOOD)
   _beam(Vector3(-1.42,2.36,0),Vector3(1.42,2.36,0),.18,TAR)
   for j in 7:
    var p:=Vector3((j-3)*.27,2.37,0)
    _beam(p,p-Y*.41,.035,GOLD)
    _part(2,p-Y*.76,Vector3(.18,1.07,.24),_tint if j%2 else MOSS,Basis(Z,.14))
    _beam(p-Y*1.18,p-Y*1.59+X*.14,.15,WOOD,3)
   _part(1,Y*.41,Vector3(1.75,.41,1.75),TAR)
   _part(1,Y*.63,Vector3(1.44,.05,1.44),Color("ff7835"))
  "bone","grave","jaw":
   _bones(kind)
  "wheel","mill","tower","kiln","beacon","bath":
   _works(kind)
  "anchor":
   _beam(Y*.33,Y*3.66,.32,IRON)
   _beam(Vector3(-1.12,2.63,0),Vector3(1.12,2.63,0),.27,WOOD)
   for side in [-1,1]:
    var p:=Vector3(1.12*side,.86,0)
    _beam(Y*.33,p,.23,IRON)
    _beam(p,Vector3(1.38*side,1.52,0),.43,IRON,3)
   _ring(Y*3.7,.36,.11,GOLD)
   for j in 7: _ring(Vector3(.42*sin(j*.5),3.53-j*.36,.24),.21,.053,IRON)
  "keg","gun":
   for j in 3:
    var p:=Z.rotated(Y,TAU*j/3)*.86
    if kind=="gun" and j==0: continue
    _part(1,p+Y*.79,Vector3(1.06,1.42,1.06),WOOD)
    for h in [.26,.84,1.42]: _part(1,p+Y*h,Vector3(1.12,.16,1.12),_tint if h==.84 else IRON)
   if kind=="gun":
    for side in [-1,1]:
     _part(1,Vector3(side*.63,.7,.69),Vector3(1.15,.28,1.15),TAR,Basis(Z,PI*.5))
     _part(1,Vector3(side*.8,.7,.69),Vector3(.32,.11,.32),GOLD,Basis(Z,PI*.5))
    var axis:=Vector3(0,.31,1).normalized()
    var tip:=Y*1.32+axis*1.59
    _beam(Y*1.32-Z*.59,tip,.77,IRON,1)
    _beam(tip-axis*.24,tip,.91,GOLD,1)
    _beam(tip,tip+axis*.02,.62,Color("12111b"),1)
  "shell","pearl":
   for j in range(-6,7):
    var axis:=Y.rotated(Z,j*.165)
    var p:=Y*.41+axis*1.19-Z*.37
    _part(2,p,Vector3(.48,2.38,.42),BONE if j%2 else _tint,Basis(Z,j*.165)*Basis(X,-.29))
    _part(2,Vector3(axis.x*1.34,.61,axis.y*1.22),Vector3(.38,.35,1.22),BONE,Basis(Y,-j*.165))
   _part(2,Vector3(0,1.33,.52),Vector3.ONE*1.48,TAR if kind=="pearl" else LIGHT)
   _part(2,Vector3(-.26,1.72,1.06),Vector3.ONE*.19,LIGHT)
  "coral","rose","lure":
   for j in 9:
    var d:=Z.rotated(Y,j*2.4)
    var root:=d*.52
    var fork:=root+Y*_rng.randf_range(.81,1.76)+d*.23
    _beam(root,fork,.27,MOSS if kind=="rose" else _tint,1)
    for k in [-1,1]:
     var tip:=fork+d.rotated(Y,k*.77)*.61+Y*_rng.randf_range(.32,1.35)
     _beam(fork,tip,.16,_tint,1)
     if kind=="rose":
      for n in 5: _part(2,tip+X.rotated(Y,n*1.257)*.13,Vector3(.24,.31,.24),RED)
     _part(2,tip,Vector3.ONE*.22,BONE)
   if kind=="lure":
    var prev:=Y*.31
    for n in 13:
     var p:=Vector3(0,2.95+sin(n*.26)*1.43,.39-cos(n*.26)*.92)
     _beam(prev,p,.14,MOSS,1)
     prev=p
    _part(2,prev-Y*.31,Vector3(.69,.94,.69),LIGHT)
  "arch","throne":
   for side in [-1,1]:
    var p:Vector3=X*side*1.13
    _part(1,p+Y*1.58,Vector3(.64,3.14,.64),ROCK)
    for h in [.38,.68,2.53,2.84]: _part(1,p+Y*h,Vector3(.89,.19,.89),GOLD if h==2.53 else IRON)
    _beam(p+Y*3,Y*4.32,.48,ROCK)
    _beam(p+Y*3,p+Y*4.14,.6,BONE,3)
   _ring(Y*3.15,.52,.11,GOLD)
   if kind=="throne":
    _part(0,Y*1.95-Z*.44,Vector3(1.71,3.19,.51),TAR)
    _part(0,Y*.76+Z*.32,Vector3(1.91,1.02,1.44),_tint)
    for j in range(-3,4): _beam(X*j*.23+Y*2.81,X*j*.28+Y*(4.53-absf(j)*.24),.27,GOLD,3)
   else: _part(0,Y*.5,Vector3(2.93,.76,1.94),IRON)

func _bones(kind:String):
 if kind=="grave":
  for j in range(-1,2):
   var p:=X*j*.98-Z*.75
   var h:=1.89 if j else 2.73
   var lean:=Basis(Z,j*.17)
   _part(0,p+Y*h*.5,Vector3(.69,h,.41),ROCK,lean)
   _part(2,p+lean*Y*h*.5+Y*h*.5,Vector3(.72,.76,.43),ROCK)
   _part(0,p+Y*(h-.42)+Z*.23,Vector3(.47,.11,.05),BONE)
   _part(0,p+Y*(h-.51)+Z*.23,Vector3(.1,.66,.05),BONE)
  _part(0,Y*.41+Z*.35,Vector3(1.32,.41,2.31),IRON)
 var size:=.59 if kind=="grave" else 1.0
 var origin:=Y*(.73 if kind=="grave" else .44)+Z*.3
 _beam(origin-Z*1.59*size,origin+Z*1.33*size,.22*size,BONE,1)
 for j in range(-4,5):
  var p:=origin+Z*j*.32*size
  for side in [-1,1]:
   var d:Vector3=X*side*(1.23-j*j*.039)
   var knee:=p+(d+Y*.51)*size
   _beam(p,knee,.13*size,BONE)
   _beam(knee,p+(d*.77+Y*(1.92-j*j*.061))*size,.39*size if kind=="jaw" else .17*size,BONE,3)
 if kind!="jaw":
  var skull:=origin-Z*1.6*size+Y*.48*size
  _part(2,skull,Vector3(1.21,1.17,1.02)*size,BONE)
  for side in [-1,1]: _part(2,skull+Vector3(side*.23,.04,.45)*size,Vector3.ONE*.29*size,TAR)
  for j in range(-2,3): _part(0,skull+Vector3(j*.13,-.39,.36)*size,Vector3(.11,.32,.24)*size,BONE)

func _ring(p:Vector3,r:float,w:float,c:Color):
 for j in 12: _beam(p+Y.rotated(Z,j*TAU/12)*r,p+Y.rotated(Z,(j+1)*TAU/12)*r,w,c)

func _works(kind:String):
 var h:float={"bath":.93,"kiln":2.18,"wheel":1.32,"mill":2.93,"tower":3.91,"beacon":4.54}[kind]
 var width:=2.96 if kind=="bath" else 2.11
 _part(1,Y*h*.5,Vector3(width,h,width),ROCK if kind!="kiln" else TAR)
 for level in [.32,h-.23,h]:
  _part(1,Y*level,Vector3(width+.31,.18,width+.31),IRON if level<h else GOLD)
 for n in 10:
  var axis:=Z.rotated(Y,n*TAU/10)
  _beam(axis*width*.49,axis*width*.49+Y*h,.14,WOOD if kind=="mill" else IRON)
 if kind in ["mill","wheel"]:
  var pivot:=Y*(h+.23)+Z*1.13
  _beam(pivot-Z*1.33,pivot+Z*.32,.37,GOLD,1)
  var pieces:=[]
  var count:=4 if kind=="mill" else 12
  for j in count:
   var b:=Basis(Z,j*TAU/count)
   pieces.append([Transform3D(b*Basis.from_scale(Vector3(.11,1.43,.14)),b*Y*.7),WOOD])
   var dim:=Vector3(.43,1.01,.07) if count==4 else Vector3(.51,.23,.63)
   pieces.append([Transform3D(b*Basis.from_scale(dim),b*Y*1.11),BONE if count==4 else _tint])
  var rotor:=_batch(pieces,0,Transform3D(Basis.IDENTITY,_center)*_frame*Transform3D(Basis.IDENTITY,pivot))
  _rotors.append([rotor,_rng.randf_range(.37,.82)])
 elif kind=="bath":
  _part(1,Y*(h+.11),Vector3(width,.09,width),LIGHT)
  for j in 8: _part(2,Y*(h+.18)+Z.rotated(Y,j*2.4)*.94,Vector3.ONE*.21,BONE)
 else:
  var hot:=Color("ff8d39") if kind=="kiln" else LIGHT
  _part(1,Y*(h+.54),Vector3(1.32,1.01,1.32),hot)
  for j in 8:
   var p:=Z.rotated(Y,j*TAU/8)*.76
   _beam(p+Y*h,p+Y*(h+1.16),.14,IRON)
  _part(3,Y*(h+1.55),Vector3(2.45,1.13,2.45),IRON)
  if kind=="kiln":
   for j in 5: _part(0,Vector3((j-2)*.17,1.13,1.02),Vector3(.11,.81,.11),hot)

func _process(delta:float):
 for pair in _rotors: pair[0].rotate_object_local(Z,pair[1]*delta)

func _mosaic(row:int):
 for side in [-1,1]:
  for sign_z in [-1,1]:
   _frame=Transform3D(Basis.IDENTITY,Vector3(side*19,.046,sign_z*19))
   for j in 24:
    var a:=j*TAU/24
    var b:=Basis(Y,a)
    var length:=1.73+1.45*cos((row+3)*a)
    _part(0,b*Z*4.6,Vector3(.26,.022,length),_tint,b)
    _part(2,b*Z*3,Vector3(.38,.043,.38),BONE)
