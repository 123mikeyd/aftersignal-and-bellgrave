extends Node3D
## Silent scenery for the borrowed film stage. Instantiate under the room before or
## just after film.start; dispose of this node on BOTH skip and completion.
## Coordinates below are stage-local metres. -Z is upstage. Nothing is attached
## to either performer, and nothing advances without the caller's film clock.
const INK := Color("27383e")
const STEEL := Color("54696a")
const IRON := Color("354449")
const COPPER := Color("b77850")
const BRASS := Color("dfa86b")
const LIGHT := Color("ffdb8d")
const TEAL := Color("70bab6")
const PALE := Color("d7d5b7")
const RUST := Color("935a48")
const CLOTH := Color("617e83")
const ROSE := Color("b67986")
var scene_id := -1
var clock := 0.0
var beat := -1
var line_time := 0.0
var last_line := ""
var knock_at := -100.0
var choice := -1
var assets := {} # transform rows grouped by moving parent and primitive
var pieces := {} # named hinges / traveling objects only
var shapes := {}
var set_root: Node3D
var dust: MultiMeshInstance3D
var strides: Array[Node3D] = []
var rescue_dog: Node3D
var dust_mode := 0

func setup(chapter:int, closing:bool, actor:Node3D, partner:Node3D, flags:Dictionary) -> void:
 if is_instance_valid(set_root): set_root.free()
 pieces.clear(); assets.clear(); shapes.clear(); strides.clear(); rescue_dog=null; dust=null; clock=0; beat=-1; line_time=0; last_line=""; knock_at=-100
 scene_id=chapter*2+int(closing)
 if not is_instance_valid(actor): return
 var front := -actor.global_basis.z; front.y=0; front=front.normalized()
 var center := actor.global_position
 if is_instance_valid(partner) and partner!=actor:
  var gap:=partner.global_position-actor.global_position; gap.y=0
  if gap.length_squared()>0.04:
   var normal:=Vector3.UP.cross(gap.normalized()); front=normal if normal.dot(front)>=0 else -normal
   center+=gap.normalized()*clampf(gap.length(),1.2,2.9)*0.5
 if front.length_squared()<0.1: front=Vector3.BACK
 set_root=Node3D.new(); set_root.name="FilmScenery"; add_child(set_root)
 set_root.global_transform=Transform3D(Basis(Vector3.UP.cross(front),Vector3.UP,front),center)
 var key: String="power" if chapter<3 else ("record" if chapter<6 else "transmission")
 var val: Variant=flags.get(key); choice=int(val) if typeof(val) in [TYPE_FLOAT,TYPE_INT] and val in [0,1] else -1
 _make_shapes()
 match scene_id:
  0: _ticket_gate()
  1: _landing()
  2: _liftwell()
  3: _switchyard()
  4: _salt_road()
  5: _ribbon_cart()
  6: _bell_stair()
  7: _chalk_wall()
  8: _mirrors()
  9: _load_out()
  10: _rain_index()
  11: _grounded_coil()
  12,13: _gasket(closing)
  14: _crown()
  15: _last_light()
 _bake(); _animate()

func _make_shapes() -> void:
 var mat:=StandardMaterial3D.new(); mat.vertex_color_use_as_albedo=true; mat.vertex_color_is_srgb=true; mat.roughness=.87
 var box:=BoxMesh.new(); box.material=mat; shapes.box=box
 var drum:=CylinderMesh.new(); drum.radial_segments=16; drum.rings=0; drum.height=1; drum.material=mat; shapes.drum=drum
 var head:=SphereMesh.new(); head.radial_segments=10; head.rings=5; head.height=1; head.radius=.5; head.material=mat; shapes.round=head
 var cone:=CylinderMesh.new(); cone.top_radius=.28; cone.bottom_radius=.5; cone.height=1; cone.radial_segments=12; cone.rings=0; cone.material=mat; shapes.coat=cone

func _hinge(id:String, p:Vector3, parent:Node3D=null) -> Node3D:
 var n:=Node3D.new(); (set_root if parent==null else parent).add_child(n); n.position=p; pieces[id]=n; return n
func _part(n:Node3D,k:String,p:Vector3,s:Vector3,c:Color,b:=Basis.IDENTITY) -> void:
 if not assets.has(n): assets[n]={}
 if not assets[n].has(k): assets[n][k]=[]
 assets[n][k].append([Transform3D(b.scaled_local(s),p),c])
func _box(n:Node3D,p:Vector3,s:Vector3,c:Color) -> void: _part(n,"box",p,s,c)
func _ball(n:Node3D,p:Vector3,s:Vector3,c:Color) -> void: _part(n,"round",p,s,c)
func _bar(n:Node3D,a:Vector3,b:Vector3,w:float,c:Color,d:float=-1.0) -> void:
 var v:=b-a
 if v.length_squared()>0.000001: _part(n,"box",(a+b)*.5,Vector3(w,v.length(),d if d>0 else w),c,Basis(Quaternion(Vector3.UP,v.normalized())))
func _ring(n:Node3D,p:Vector3,r:float,w:float,c:Color,spokes:=0,arc:=TAU) -> void:
 for i in 24:
  var a:=arc*i/24.0; var b:=arc*(i+1)/24.0
  _bar(n,p+Vector3(cos(a),sin(a),0)*r,p+Vector3(cos(b),sin(b),0)*r,w,c)
 for i in spokes:
  var a:=TAU*i/spokes; _bar(n,p,p+Vector3(cos(a),sin(a),0)*r,w*.63,c)
func _drape(n:Node3D,a:Vector3,b:Vector3,sag:float,w:float,c:Color) -> void:
 var prev:=a
 for i in range(1,13):
  var t:=i/12.0; var v:=a.lerp(b,t)-Vector3.UP*(4*t*(1-t)*sag); _bar(n,prev,v,w,c); prev=v
func _bake() -> void:
 for n in assets:
  for k in assets[n]:
   var rows:Array=assets[n][k]; var m:=MultiMesh.new(); m.transform_format=MultiMesh.TRANSFORM_3D; m.use_colors=true; m.mesh=shapes[k]; m.instance_count=rows.size()
   for i in rows.size(): m.set_instance_transform(i,rows[i][0]); m.set_instance_color(i,rows[i][1])
   var batch:=MultiMeshInstance3D.new(); batch.multimesh=m; batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(batch)
 assets.clear()

# A few hand-blocked, anonymous workers, never doubles for named performers.
func _worker(n:Node3D,p:Vector3,facing:float,reach:float,tint:Color) -> void:
 var side:=Vector3.RIGHT*facing
 var walking:bool=n==pieces.get("crew") or n==pieces.get("queue") or n==pieces.get("crossing") or n==pieces.get("runners")
 for k:int in [-1,1]:
  var leg:=n; var hip:=p+side*.07*k+Vector3.UP*.64+Vector3.BACK*.065*k
  if walking:
   leg=Node3D.new(); n.add_child(leg); leg.position=hip; hip=Vector3.ZERO; strides.append(leg)
  var knee:=hip+side*(.06+.065*k)-Vector3.UP*.30; var ankle:=hip+side*.15*k-Vector3.UP*.55
  _bar(leg,hip,knee,.14,tint.darkened(.22),.17); _bar(leg,knee,ankle,.11,INK,.14); _box(leg,ankle+side*.055,Vector3(.24,.12,.18),IRON)
 _part(n,"coat",p+Vector3.UP*.85,Vector3(.53,.72,.34),tint)
 _bar(n,p+Vector3.UP*.96-side*.19,p+Vector3.UP*.81+side*.22,.07,BRASS)
 _box(n,p-side*.17+Vector3(0,.73,.12),Vector3(.22,.24,.13),RUST); _bar(n,p-side*.12+Vector3.UP*1.09,p-side*.29+Vector3.UP*.83,.13,tint); _bar(n,p-side*.29+Vector3.UP*.83,p-side*.23+Vector3.UP*.69,.10,tint)
 _ball(n,p+Vector3.UP*1.33+side*.045,Vector3(.26,.33,.25),INK)
 _ball(n,p+Vector3.UP*1.46+side*.045,Vector3(.32,.13,.27),tint.lightened(.12))
 var elbow:=p+side*.32+Vector3.UP*(.82+reach*.22); var hand:=p+side*.48+Vector3.UP*(.78+reach*.67)
 _bar(n,p+Vector3.UP*1.12+side*.13,elbow,.14,tint); _bar(n,elbow,hand,.11,tint); _ball(n,hand,Vector3.ONE*.14,BRASS)
func _lamp(n:Node3D,p:Vector3,lit:bool=true) -> void:
 _box(n,p,Vector3(.24,.33,.21),IRON); _box(n,p+Vector3(0,0,.12),Vector3(.16,.21,.04),LIGHT if lit else STEEL)
 _box(n,p+Vector3.UP*.18,Vector3(.33,.06,.28),COPPER)
func _frame(n:Node3D,p:Vector3,w:float,h:float) -> void:
 for x in [-1,1]:
  var foot:=p+Vector3(x*w*.5,0,0); _bar(n,foot,foot+Vector3.UP*h,.16,IRON,.31); _box(n,foot+Vector3.UP*.11,Vector3(.3,.22,.42),COPPER)
 _box(n,p+Vector3.UP*h,Vector3(w+.36,.21,.34),STEEL)
func _panel(n:Node3D,p:Vector3,s:Vector2,col:Color) -> void:
 _box(n,p,Vector3(s.x+.1,s.y+.1,.11),COPPER); _box(n,p+Vector3.BACK*.07,Vector3(s.x,s.y,.06),col)
func _cart(n:Node3D,p:Vector3) -> void:
 _box(n,p+Vector3.UP*.45,Vector3(1.7,.16,.77),IRON)
 for i in [-1,1]:
  _ring(n,p+Vector3(i*.59,.29,.42),.25,.075,STEEL,5); _bar(n,p+Vector3(i*.77,.52,0),p+Vector3(i*.85,1.07,0),.07,BRASS)
func _glove(n:Node3D,p:Vector3,c:Color) -> void:
 _box(n,p+Vector3.UP*.23,Vector3(.24,.12,.14),BRASS); _ball(n,p+Vector3.UP*.05,Vector3(.28,.34,.15),c)
 for i in 4: _ball(n,p+Vector3((i-1.5)*.057,-.105-absf(sin(i))*.025,.01),Vector3(.064,.16,.09),c)
 _bar(n,p+Vector3(.1,.11,0),p+Vector3(.2,-.03,0),.09,c)

# One bounded batch of deterministic flecks; no emitters, per-frame nodes or RNG.
func _flecks(p:Vector3,mode:int) -> void:
 dust_mode=mode; dust=MultiMeshInstance3D.new(); var m:=MultiMesh.new(); m.transform_format=MultiMesh.TRANSFORM_3D; m.use_colors=true; m.mesh=shapes.box; m.instance_count=28
 for i in m.instance_count: m.set_instance_color(i,(TEAL if mode==2 else (LIGHT if mode==1 else PALE)).lerp(COPPER,(i%6)*.06))
 dust.multimesh=m; dust.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; set_root.add_child(dust); dust.position=p
func _drift() -> void:
 if not is_instance_valid(dust): return
 var m:=dust.multimesh
 for i in m.instance_count:
  var u:=fposmod(i*.618034+clock*(.29 if dust_mode==2 else .18),1.0); var f:=float(i); var v:Vector3; var size:Vector3
  match dust_mode:
   1: # One settling spray from welded contacts.
    var t:=clampf((clock-.38-f*.022)/1.25,0,1); v=Vector3(sin(f*2.4)*t,1.7*t-2.3*t*t,cos(f*1.7)*t*.25); size=Vector3(.025,.09,.022)*maxf(.0001,sin(PI*t))
   2: v=Vector3(sin(f*2.396)*1.9,(1-u)*2.9,cos(f*1.72)*.24); size=Vector3(.017,.09+.12*u,.017)
   _: v=Vector3((u-.5)*7,.25+fmod(f*.713,1.55)+sin(u*TAU+f)*.12,cos(f)*.48); size=Vector3(.11,.025,.035)*maxf(.001,sin(PI*u))
  m.set_instance_transform(i,Transform3D(Basis.from_scale(size),v))

# Gatehouse: the leaning lattice is a shadow on the canvas ticket blind, not a
# second collapse. The rescuers only take strain here; the player opens the gate.
func _ticket_gate() -> void:
 var p:=Vector3(-2.05,0,-3.9); _frame(set_root,p,3,3.5)
 var g:=_hinge("gate",p+Vector3.UP*.22)
 for i in 10: _box(g,Vector3(-1.36+i*.30,1.4,0),Vector3(.075,2.8,.1),STEEL)
 _box(g,Vector3(0,.07,.04),Vector3(2.94,.15,.22),COPPER)
 _box(g,Vector3(0,1.18,.38),Vector3(3.02,.12,.22),STEEL)
 var screen:=Vector3(1.95,1.45,-4.4); _panel(set_root,screen,Vector2(3.8,2.8),Color("948976"))
 var sh:=_hinge("shadow",screen+Vector3(-1.4,-1.35,.13)); sh.rotation.z=-.83
 for side in [-1,1]: _bar(sh,Vector3(side*.38,0,0),Vector3(side*.105,3.9,0),.085,STEEL,.025)
 for i in 6:
  var y:=i*.52; var w:=.37-.035*i; _bar(sh,Vector3(-w,y,0),Vector3(w-.035,y+.52,0),.065,STEEL,.025); _bar(sh,Vector3(w,y,0),Vector3(-w+.035,y+.52,0),.046,STEEL,.025)
 _worker(set_root,p+Vector3(-1.45,0,.4),1,1,TEAL); _worker(set_root,p+Vector3(1.5,0,.25),-1,1,CLOTH)
 var wheel:=_hinge("wheel",p+Vector3(1.62,1.02,.5)); _ring(wheel,Vector3.ZERO,.52,.09,COPPER,5)
 rescue_dog=preload("res://rivals.gd").new(); set_root.add_child(rescue_dog); rescue_dog.call("setup","kaya"); rescue_dog.position=p+Vector3(.06,.02,-.26); rescue_dog.rotation.y=2.25
func _landing() -> void:
 # The expedition releases the escort before this landing is rebuilt. Stage the
 # rescued Kaya between the speakers, with Emily's glove moving with her mouth.
 rescue_dog=preload("res://rivals.gd").new(); set_root.add_child(rescue_dog); rescue_dog.call("setup","kaya")
 rescue_dog.position=Vector3(.20,0,-1.55); rescue_dog.rotation.y=2.02
 var carried:=Node3D.new(); carried.name="CarriedGlove"; rescue_dog.get("bones")["Muzzle"].add_child(carried); carried.position=Vector3(0,-.12,-.25); carried.scale=Vector3.ONE*.68
 _glove(carried,Vector3.ZERO,Color("a84153"))
 var rack:=Vector3(-2.25,0,-2.65); _frame(set_root,rack,1.45,1.7); _drape(set_root,rack+Vector3(-.7,1.63,.03),rack+Vector3(.7,1.63,.03),.17,.035,BRASS)
 var g:=_hinge("glove",rack+Vector3(.13,1.22,.16)); _glove(g,Vector3.ZERO,TEAL)
 var crew:=_hinge("crew",Vector3(1.7,0,-3.7)); _worker(crew,Vector3.ZERO,1,.2,CLOTH); _worker(crew,Vector3(1,0,-.25),1,.05,RUST); _lamp(crew,Vector3(.48,.75,.13))
 for i in 3: _box(set_root,Vector3(1.8+i*.7,.09,-3.2-i*.43),Vector3(1.2,.18,.7),STEEL)
func _liftwell() -> void:
 var p:=Vector3(-2,0,-3.5); _frame(set_root,p,2.6,4.8)
 for x in [-1,1]: _bar(set_root,p+Vector3(x*1.02,0,0),p+Vector3(x*1.02,5,0),.046,BRASS)
 var lift:=_hinge("lift",p); _box(lift,Vector3(0,.15,.1),Vector3(2.16,.2,1.0),STEEL); _worker(lift,Vector3(-.58,.25,0),1,.9,CLOTH); _lamp(lift,Vector3(.85,1.6,0))
 var bed:=_hinge("bed",Vector3(.3,.4,.18),lift); _box(bed,Vector3(0,.75,0),Vector3(.62,1.48,.19),PALE)
 for x in [-1,1]: _bar(bed,Vector3(x*.34,-.13,.02),Vector3(x*.34,1.68,.02),.07,COPPER)
 for y in [.37,1.13]: _box(bed,Vector3(0,y,.13),Vector3(.70,.12,.06),CLOTH)
 for i in 7: _box(set_root,Vector3(1.1+.32*i,.11+i*.15,-3.1),Vector3(.4,.22+.3*i,1.12),STEEL)
func _switchyard() -> void:
 var b:=Vector3(-1.95,1.1,-2.65); _panel(set_root,b,Vector2(1.65,1.85),IRON)
 for i in [-1,1]:
  _ring(set_root,b+Vector3(i*.48,.44,.13),.2,.07,BRASS); _drape(set_root,b+Vector3(i*.48,.48,.02),b+Vector3(i*1.4,-.8,-.2),.27,.08,COPPER)
 var l:=_hinge("lever",b+Vector3(0,-.36,.18)); _bar(l,Vector3.ZERO,Vector3(0,.92,0),.15,COPPER); _box(l,Vector3.UP*.93,Vector3(.42,.2,.19),INK)
 var c:=_hinge("cart",Vector3(2.45,0,-3.25)); _cart(c,Vector3.ZERO); _box(c,Vector3(0,.62,0),Vector3(1.35,.17,.64),PALE); _worker(c,Vector3(1.31,0,0),-1,.25,CLOTH)
 if choice!=-1: _flecks(b+Vector3(-.46 if choice==0 else .46,.43,.25),1)
func _salt_road() -> void:
 for i in 6:
  var side:float=1 if i%2==0 else -1; var p:=Vector3(side*(1.9+i*.36),0,-2.5-i*.79)
  _box(set_root,p+Vector3.UP*.77,Vector3(.18,1.54,.23),PALE); _box(set_root,p+Vector3.UP*1.32,Vector3(.22,.19,.27),RUST); _lamp(set_root,p+Vector3.UP*1.8,choice==1)
 var c:=Vector3(-.15,0,-5.1); _cart(set_root,c); _box(set_root,c+Vector3.UP*.85,Vector3(1.22,.7,.68),RUST); _flecks(Vector3(0,.2,-3.7),0)
func _ribbon_cart() -> void:
 var p:=Vector3(-1.8,0,-2.9); _cart(set_root,p); _panel(set_root,p+Vector3(0,1.05,0),Vector2(1.68,1),IRON)
 for i in [-1,1]:
  var r:=_hinge("reel"+str(i),p+Vector3(i*.46,1.08,.21)); _ring(r,Vector3.ZERO,.32,.07,COPPER,5)
 _drape(set_root,p+Vector3(.46,1.37,.19),Vector3(2.1,1.95,-3.5),.75,.058,INK)
 var s:=_hinge("slip",Vector3(2.1,1.95,-3.5)); _panel(s,Vector3.ZERO,Vector2(.55,.29),PALE); _worker(set_root,Vector3(2.54,.2,-3.53),-1,1,STEEL)
func _bell_stair() -> void:
 var p:=Vector3(1.8,0,-3.5); _frame(set_root,p,2.7,3.45)
 var door:=_hinge("fallen",p+Vector3(-1.3,0,.1)); door.rotation.z=.33; _panel(door,Vector3(0,1.1,0),Vector2(.8,2.1),CLOTH)
 var bell:=_hinge("bell",Vector3(-2.05,2.9,-3.05)); _part(bell,"coat",Vector3(0,-.55,0),Vector3(1.2,1.12,1.2),COPPER); _part(bell,"drum",Vector3(0,-1.13,0),Vector3(1.36,.15,1.36),BRASS)
 _drape(set_root,Vector3(-3.9,3.4,-3.3),Vector3(-.8,3.65,-3.3),.62,.07,IRON)
 var q:=_hinge("queue",p+Vector3(.2,0,-.3)); _worker(q,Vector3.ZERO,-1,.3,CLOTH); _worker(q,Vector3(1.2,0,-.45),-1,.12,RUST)
func _chalk_wall() -> void:
 var p:=Vector3(-2.25,1.45,-3.4); _panel(set_root,p,Vector2(3.85,2.65),INK)
 # Oversized Kaya at the mime's eye level, chalk contour and two tiny companions.
 var pts:=[Vector2(-1.63,.24),Vector2(-1.32,.04),Vector2(-1.04,.32),Vector2(.14,.35),Vector2(.45,.68),Vector2(.53,1.02),Vector2(.77,.73),Vector2(1.03,.95),Vector2(.98,.55),Vector2(1.42,.36),Vector2(1.3,.19),Vector2(.81,.16),Vector2(.56,-.16),Vector2(.52,-.68),Vector2(.29,-.68),Vector2(.25,-.24),Vector2(-.64,-.21),Vector2(-.92,-.64),Vector2(-1.17,-.64),Vector2(-1.02,-.16),Vector2(-1.38,-.13),Vector2(-1.63,.24)]
 for i in pts.size()-1: _bar(set_root,p+Vector3(pts[i].x,pts[i].y,.115),p+Vector3(pts[i+1].x,pts[i+1].y,.115),.046,PALE,.018)
 for x in [-.3,.75]:
  _ring(set_root,p+Vector3(x,-.72,.12),.093,.027,TEAL); _bar(set_root,p+Vector3(x,-.82,.12),p+Vector3(x-.05,-1.12,.12),.055,TEAL)
 var q:=_hinge("chalk",p+Vector3(1.23,.22,.14)); _bar(q,Vector3.ZERO,Vector3(.22,.13,.06),.065,PALE); _flecks(Vector3(0,.18,-4.3),0)
func _glass(n:Node3D,p:Vector3,w:float,h:float) -> void:
 _panel(n,p,Vector2(w,h),CLOTH); _bar(n,p+Vector3(-w*.40,-h*.33,.12),p+Vector3(w*.4,h*.33,.12),.052,PALE,.015); _bar(n,p+Vector3(-w*.29,-h*.38,.12),p+Vector3(w*.41,h*.22,.12),.023,TEAL,.015)
 for i in [-1,1]: _ball(n,p+Vector3(i*w*.54,0,0),Vector3.ONE*.14,BRASS)
func _mirrors() -> void:
 for i in 5:
  var x:float=(i-2)*1.05; var m:=_hinge("mirror%d"%i,Vector3(x,1.6,-4.3+absf(x)*.32)); _glass(m,Vector3.ZERO,.82,2.35); _bar(set_root,m.position-Vector3.UP*1.63,m.position-Vector3.UP*.86,.10,IRON)
  for j in 3: _box(m,Vector3(-.31+j*.03,-.62+j*.11,.155),Vector3(.26,.033,.02),PALE)
func _load_out() -> void:
 var c:=_hinge("cart",Vector3(-1.9,0,-2.85)); _cart(c,Vector3.ZERO); _worker(c,Vector3(-1.3,0,0),1,.35,STEEL)
 var g:=_hinge("glass",Vector3(.05,1.42,.09),c); _glass(g,Vector3.ZERO,.92,1.24); _bar(g,Vector3(0,-.69,0),Vector3(0,-1,0),.15,COPPER)
 var p:=Vector3(2.15,0,-3.5); _box(set_root,p+Vector3.UP*.8,Vector3(1.65,.16,.73),RUST)
 for i in [-1,1]: _box(set_root,p+Vector3(i*.68,.38,0),Vector3(.16,.76,.58),IRON)
 _part(set_root,"drum",p+Vector3(.43,.96,0),Vector3(.43,.16,.43),ROSE); _lamp(set_root,p+Vector3(-.56,1.13,.1))
func _rain_index() -> void:
 var p:=Vector3(0,0,-4.3); _frame(set_root,p,5.5,3.6)
 for i in 11:
  var x:float=(i-5)*.44; var y:=2.55+.16*sin(i*.8); _bar(set_root,p+Vector3(x,3.55,0),p+Vector3(x,y,0),.027,BRASS); _panel(set_root,p+Vector3(x,y-.35,0),Vector2(.32,.68),CLOTH)
  for j in (3 if choice==0 else 1): _box(set_root,p+Vector3(x,y-.21-.12*j,.12),Vector3(.21-j*.037,.027,.018),TEAL)
 _flecks(Vector3(0,.2,-4),2)
 var crew:=_hinge("runners",Vector3(1.6,0,-3.4)); _worker(crew,Vector3.ZERO,1,.2,STEEL)
 if choice==1: _worker(crew,Vector3(1,0,0),1,.1,RUST)
func _grounded_coil() -> void:
 var p:=Vector3(-1.9,0,-3.25); var spool:=_hinge("coil",p+Vector3.UP*1.55)
 for i in 7: _ring(spool,Vector3(0,0,i*-.09),.73,.065,BRASS if i%2==0 else COPPER)
 _box(set_root,p+Vector3.UP*.25,Vector3(1.8,.49,1.17),IRON)
 var table:=Vector3(1.95,.96,-2.6); _box(set_root,table,Vector3(1.46,.14,.69),CLOTH); _bar(set_root,table,table-Vector3.UP*.95,.21,STEEL)
 _part(set_root,"drum",table+Vector3(0,.24,.05),Vector3(.36,.36,.36),BRASS); _ring(set_root,table+Vector3(.23,.25,.05),.115,.049,COPPER,0,PI*1.21)
 var steam:=_hinge("steam",table+Vector3.UP*.43); _drape(steam,Vector3.ZERO,Vector3(.12,.44,0),.13,.026,PALE)
func _gasket(opening_passage:bool) -> void:
 var p:=Vector3(0,0,-3.45); _frame(set_root,p,4.9,3.6)
 for i in [-1,1]:
  var f:=_hinge("leaf"+str(i),p+Vector3(i*2.42,0,0)); _panel(f,Vector3(-i*.58,1.66,0),Vector2(1.14,3.17),STEEL if opening_passage else CLOTH)
  # The solid panels meet through an iron inspection grille; the crossing is visible behind it.
  for y in [.24,2.52,3.22]: _bar(f,Vector3(-i*1.13,y,0),Vector3(-i*2.4,y,0),.095,IRON,.13)
  for j in 4: _bar(f,Vector3(-i*(1.36+.345*j),.24,0),Vector3(-i*(1.36+.345*j),3.22,0),.046,STEEL,.075)
  for j in 3: _bar(f,Vector3(-i*.91,.66+j*.95,.12),Vector3(-i*.27,.86+j*.95,.12),.09,COPPER)
  _ring(f,Vector3(-i*.58,1.55,.19),.31,.07,BRASS); _ball(f,Vector3(-i*.58,1.55,.18),Vector3(.24,.28,.12),TEAL)
 var c:=_hinge("crossing",Vector3(-1.85,0,-4.6)); _worker(c,Vector3.ZERO,1,.18,RUST); _worker(c,Vector3(.97,0,.09),1,.75,CLOTH); _worker(c,Vector3(1.91,0,-.27),1,.3,STEEL)
 _drape(c,Vector3(.48,1.04,.12),Vector3(2.39,1.06,.06),.17,.047,BRASS)
 # The answering knock is on Emiru's leaf. Keep each pulse on that handle
 # as the door swings; the opposite leaf is outside her close-up.
 var side:=1 if opening_passage else -1
 for j in 2:
  var r:=_hinge("knock%d"%j,Vector3(-side*.58,1.55,.25),pieces["leaf"+str(side)]); _ring(r,Vector3.ZERO,.38,.045,TEAL)
func _crown() -> void:
 var p:=Vector3(0,.35,-4.15); var w:=_hinge("crown",p+Vector3.UP*1.37); _ring(w,Vector3.ZERO,1.27,.14,COPPER,6)
 for i in 12:
  var a:=TAU*i/12; var ray:=Vector3(cos(a),sin(a),0); _bar(w,ray*1.3,ray*(1.58 if i%2==0 else 1.45),.105,BRASS)
 for side in [-1,1]: _drape(set_root,p+Vector3(side*.8,1.4,0),p+Vector3(side*3.4,.6,.1),.65,.068,COPPER); _lamp(set_root,p+Vector3(side*3.4,.76,.1),false)
func _last_light() -> void:
 if choice==0:
  # A section of dark water across the spent copper dial, with wave crests and
  # a colored shore light: the deckhand is out at sea, not standing on the plaza.
  var sea:=Vector3(.26,.34,-5.6); _box(set_root,sea,Vector3(6.9,.14,4.4),Color("315b66")); _bar(set_root,Vector3(-3.4,.33,-3.25),Vector3(3.9,.33,-3.25),.13,COPPER)
  for j in 4: _part(set_root,"drum",Vector3(-3.3+2.35*j,.24,-3.25),Vector3(.17,.49,.17),IRON)
  for j in 14:
   var x:float=-3+j*.48; var z:=-1.3+3.31*fposmod(j*.618,1); _bar(set_root,sea+Vector3(x,.091,z),sea+Vector3(x+.28,.094,z+.04),.025,TEAL)
  var s:=_hinge("boat",Vector3(.24,.85,-4)); var hull:=[Vector3(-1.53,.68,0),Vector3(-.94,.07,0),Vector3(.86,.07,0),Vector3(1.36,.58,0)]
  for i in 3: _bar(s,hull[i],hull[i+1],.22,IRON,.77)
  for j in 4: _bar(s,hull[1].lerp(hull[0],j*.25),hull[2].lerp(hull[3],j*.25),.17,STEEL if j%2==0 else IRON,.61)
  _bar(s,hull[0],hull[-1],.15,BRASS,.65); _bar(s,Vector3(-.3,.6,0),Vector3(-.3,2.45,0),.1,COPPER); _drape(s,Vector3(-.3,2.4,0),Vector3(1.16,.63,0),.1,.039,STEEL)
  _worker(s,Vector3(.34,.67,.05),-1,.84,CLOTH); var lamp:=_hinge("decklight",Vector3(-.24,1.62,.22),s); _lamp(lamp,Vector3.ZERO)
  for j in 4: _bar(set_root,Vector3(.6+j*.54,.08,-3.6-j*.13),Vector3(1.35+j*.54,.08,-3.6-j*.13),.045,TEAL)
 elif choice==1:
  for i in 4:
   var p:=Vector3(-3.15+2.05*i,.0,-3.7-.41*(i%2)); var h:=2.12+.45*(i%2)
   _box(set_root,p+Vector3.UP*h*.5,Vector3(1.24,h,.61),IRON if i%2==0 else STEEL); _bar(set_root,p+Vector3(-.76,h,0),p+Vector3(0,h+.48,0),.13,COPPER,.78); _bar(set_root,p+Vector3(0,h+.48,0),p+Vector3(.76,h,0),.13,COPPER,.78)
   var l:=_hinge("reply%d"%i,p+Vector3(0,h*.65,.34)); _box(l,Vector3.ZERO,Vector3(.59,.49,.08),LIGHT); _box(l,Vector3.BACK*.06,Vector3(.056,.5,.035),IRON)
   if i<3: _drape(set_root,p+Vector3(.43,h,.4),Vector3(p.x+1.65,2.12+.45*((i+1)%2),-3.7-.41*((i+1)%2)+.4),.44,.047,COPPER)
 else: _crown()
 # At the final scratch the attention returns from the distant consequence
 # to a domestic door. A thin seam of warm light widens; no speaking double.
 var threshold:=Vector3(2.6,0,-2.75); _frame(set_root,threshold,1.12,1.65)
 _panel(set_root,threshold+Vector3(0,.82,-.18),Vector2(1.02,1.55),BRASS)
 var h:=_hinge("hatch",threshold+Vector3(.52,.02,.02)); _panel(h,Vector3(-.52,.8,0),Vector2(1.01,1.54),IRON); _glove(h,Vector3(-.83,.90,.14),TEAL)
 for j in 2: _bar(h,Vector3(-.61+j*.09,.34,.125),Vector3(-.53+j*.09,.47,.125),.024,PALE,.018)

func step(dt:float, subtitle:String) -> void:
 if not is_instance_valid(set_root): return
 if subtitle!=last_line:
  beat+=1; line_time=0; last_line=subtitle
  if "knock" in subtitle.to_lower(): knock_at=clock
 clock+=maxf(dt,0); line_time+=maxf(dt,0); _animate()
func _animate() -> void:
 var q:=smoothstep(.35,4.2,clock); var b:=smoothstep(1.5,7.3,clock)
 match scene_id:
  0:
   pieces.gate.position.y=.22+q*.22; pieces.wheel.rotation.z=-.78*q; pieces.shadow.rotation.z=-.83-.075*q; rescue_dog.call("pose","special" if clock<1.8 else "idle",fmod(clock*.62,1))
  1:
   rescue_dog.call("pose","idle",fmod(clock*.55,1.0))
   pieces.glove.rotation.z=.12*sin(clock*2.1)*exp(-.25*clock); pieces.crew.position.x=1.25+1.9*b; pieces.crew.position.z=-3.7-.95*b
  2: pieces.lift.position.y=.67*b; pieces.bed.rotation.z=.83*(1-q)+.08
  3: pieces.lever.rotation.z=(.55 if choice==0 else (-.55 if choice==1 else 0.0))*smoothstep(0,.68,clock); pieces.cart.position.x=2.45-b*.85
  5: pieces["reel-1"].rotation.z=q*2.5; pieces.reel1.rotation.z=-q*2.5; pieces.slip.rotation.z=-.23+.19*sin(clock*1.7)
  6: pieces.bell.rotation.z=.13*cos(clock*1.1)*exp(-clock*.12); pieces.queue.position.x=2.2-b*.85
  7: pieces.chalk.position.y=1.67+.09*q; pieces.chalk.position.x=-1.02+.14*q
  8:
   for i in 5: pieces["mirror%d"%i].rotation.y=(i-2)*(-.18-.31*smoothstep(i*.32,3.65+i*.32,clock))
  9: pieces.glass.rotation.z=-.36+q*.54; pieces.glass.position.y=1.52-q*.2; pieces.cart.position.x=-1.9+b*.53
  10: pieces.runners.position.x=1.6+b*1.45
  11: pieces.coil.position.y=1.55-.51*q; pieces.coil.rotation.z=q*.69; pieces.steam.rotation.z=.21*sin(clock*1.9)
  12,13:
   var closing:=scene_id==13; var open:=smoothstep(2.7,5.25,clock) if closing else 0.0
   pieces["leaf-1"].rotation.y=-open*.98; pieces.leaf1.rotation.y=open*.98
   pieces.crossing.position.x=-2.7+smoothstep(.45,8.2,clock)*(4.3 if closing else 2.45)
   for j in 2:
    var age:=clock-knock_at-.37-j*.21; var r:Node3D=pieces["knock%d"%j]; r.visible=age>=0 and age<.58; r.scale=Vector3.ONE*(1.0+clampf(age/.58,0,1)*.94)
  14: pieces.crown.rotation.z=.18*q
  15:
   pieces.hatch.rotation.y=.96*smoothstep(0.45,2.1,line_time) if beat>=1 else 0.0
   if choice==0: pieces.boat.position.y=.39+.048*sin(clock*1.15); pieces.boat.rotation.z=.034*sin(clock*1.07); pieces.decklight.position.y=1.59+.35*q; pieces.decklight.rotation.y=-.9+1.1*q
   elif choice==1:
    for i in 4: pieces["reply%d"%i].visible=clock>=.2+i*.63
 for i in strides.size(): strides[i].rotation.z=sin(clock*4.7+floori(i/2.0)*1.13+(i%2)*PI)*.24*sin(PI*b)
 if dust!=null: _drift()
