extends Node3D
## The two service passages below the stage and the rain index. No camera, HUD or save ownership.
const INK := Color("202738")
const WOOD := Color("734538")
const BRASS := Color("b88c53")
const SILVER := Color("a1c6d0")
const PAPER := Color("ede1bd")
const GOLD := Color("ffcf72")
const ROSE := Color("cb496c")
const BLUE := Color("78e2f3")
const FLOOR := Color("39495a")
const STREET := [Vector3(-3.7,0,-22),Vector3(3.7,0,-27)]
const GLYPHS := ["EYE","HAND","STAR"]
var opera := false
var voices := false
var phase := 0
var count := 0
var dial := 0
var clock := 0.0
var beat := 0.0
var vulnerable := 0.0
var feedback := ""
var hold := 0.0
var marker:Node3D
var diamond:MeshInstance3D
var tag:Label3D
var courier:Node3D
var second:Node3D
var foe:Node3D
var gate:Node3D
var strike_fx:MeshInstance3D
var telegraph:MeshInstance3D
var lightning:Node3D
var reels:Array[Node3D]=[]
var masks:Array[Node3D]=[]
var lamps:Array[MeshInstance3D]=[]
var rods:Array[MeshInstance3D]=[]
var legs:Dictionary={}
var mats:Dictionary={}
var unit:=BoxMesh.new()
var obstacle:Array[Rect2]=[]
var fx_left:=0.0
var goal:=Vector3.ZERO
var objective:=""
var hint:=""
var mark_text:=""

func spawn()->Vector3: return Vector3(0,0,3)

func setup(chapter:int,flags:Dictionary)->void:
 for n in get_children(): remove_child(n); n.queue_free()
 opera=chapter==4; voices=int(flags.get("record",1))==0
 phase=0; count=0; dial=0; clock=0; beat=0; vulnerable=0; hold=0; feedback=""; fx_left=0
 obstacle.clear(); legs.clear(); reels.clear(); masks.clear(); lamps.clear(); rods.clear(); second=null; foe=null
 _build_ground(); _horizon()
 if opera: _build_theatre()
 else: _build_index()
 var key:=DirectionalLight3D.new(); add_child(key); key.rotation_degrees=Vector3(-50,-32,0); key.light_color=Color("ffddba") if opera else Color("abbde4"); key.light_energy=.87
 marker=Node3D.new(); add_child(marker)
 diamond=_cyl(marker,Vector3(0,2.75,0),.24,0,.41,GOLD,4,true)
 _ring(marker,Vector3(0,.045,0),.63,.69,GOLD)
 tag=_sign(marker,"",Vector3(0,3.24,0),GOLD,30)
 strike_fx=_ring(self,Vector3.ZERO,.48,.58,PAPER); strike_fx.hide()
 telegraph=_ring(self,Vector3.ZERO,1.08,1.18,ROSE); telegraph.hide()
 _guide(); _mark()

func passable(pos:Vector3)->bool:
 if absf(pos.x)>5.5 or pos.z>5.5 or pos.z< -55.5: return false
 for r in obstacle:
  if r.has_point(Vector2(pos.x,pos.z)): return false
 if opera and (phase<4 or gate.position.y<2.1) and pos.z< -38.0: return false
 return true

func _mat(c:Color,lit:bool=false)->StandardMaterial3D:
 var id=c.to_html()+str(lit)
 if not mats.has(id):
  var m:=StandardMaterial3D.new(); m.albedo_color=c; m.roughness=.58; m.metallic=.53 if c in [BRASS,SILVER] else .05
  if lit: m.emission_enabled=true; m.emission=c; m.emission_energy_multiplier=.78
  mats[id]=m
 return mats[id]

func _mesh(p:Node3D,m:Mesh,at:Vector3,c:Color,lit:bool=false)->MeshInstance3D:
 var n:=MeshInstance3D.new(); p.add_child(n); n.mesh=m; n.position=at; n.material_override=_mat(c,lit); return n

func _box(p:Node3D,at:Vector3,size:Vector3,c:Color,lit:bool=false)->MeshInstance3D:
 var n:=_mesh(p,unit,at,c,lit); n.scale=size; return n

func _cyl(p:Node3D,at:Vector3,b:float,t:float,h:float,c:Color,sides:int=12,lit:bool=false)->MeshInstance3D:
 var m:=CylinderMesh.new(); m.radial_segments=sides; m.rings=1; m.bottom_radius=b; m.top_radius=t; m.height=h
 return _mesh(p,m,at,c,lit)

func _ring(p:Node3D,at:Vector3,a:float,b:float,c:Color)->MeshInstance3D:
 var m:=TorusMesh.new(); m.inner_radius=a; m.outer_radius=b; m.rings=28; m.ring_segments=5
 return _mesh(p,m,at,c,true)

func _rod(p:Node3D,a:Vector3,b:Vector3,width:float,c:Color,lit:bool=false)->MeshInstance3D:
 var v:=b-a; var n:=_box(p,(a+b)*.5,Vector3(width,v.length(),width),c,lit); n.quaternion=Quaternion(Vector3.UP,v.normalized()); return n

func _sign(p:Node3D,text:String,at:Vector3,c:Color,size:int)->Label3D:
 var n:=Label3D.new(); p.add_child(n); n.text=text; n.position=at; n.font_size=size; n.pixel_size=.009; n.modulate=c; n.outline_size=6; n.billboard=BaseMaterial3D.BILLBOARD_ENABLED; n.double_sided=true; return n

func _pool(at:Vector3,c:Color)->void:
 var n:=OmniLight3D.new(); add_child(n); n.position=at; n.light_color=c; n.light_energy=2.5; n.omni_range=11

func _build_ground()->void:
 _box(self,Vector3(0,-.34,-25),Vector3(12.4,.67,64),WOOD if opera else FLOOR)
 for side in [-1,1]:
  var x:float=side*6.0
  _box(self,Vector3(x,.28,-25),Vector3(.27,.56,64),BRASS)
  _box(self,Vector3(side*1.12,.014,-25),Vector3(.052,.024,63),GOLD if opera else BLUE,true)
 for i in 21:
  var z:=4.0-i*2.9
  _box(self,Vector3(0,.006,z),Vector3(11.85,.009,.036),INK)
  if i%2==0:
   for s in [-1,1]: _rod(self,Vector3(s*.43,.033,z+.39),Vector3(0,.033,z),.049,GOLD if opera else BLUE,true)

func _horizon()->void:
 # Painted cyclorama behind the opera; storm cistern and rooflines over the viaduct.
 var sky:=Color("283047") if opera else Color("243e57")
 _box(self,Vector3(0,10,-88),Vector3(128,56,.6),sky,true)
 for s in [-1,1]:
  _box(self,Vector3(42*s,9,-26),Vector3(.4,60,126),sky,true)
  for i in 10:
   var z:=7.0-i*7.3; var h:=5.0+sin(i*7.8+s)*2.2
   _box(self,Vector3(s*(17+i%3*1.4),h*.5-3,z),Vector3(4.2,h,5.8),INK)
   _cyl(self,Vector3(s*(17+i%3*1.4),h-1.8,z),3.35,.52,2.45,WOOD if opera else FLOOR,4)
   for j in 2:
    _box(self,Vector3(s*(14.86+i%3*1.4),h-4,z+j*1.25),Vector3(.08,.7,.43),GOLD if opera else BLUE,true)
 if opera:
  var lune:=_cyl(self,Vector3(-9,10,-85),5.1,5.1,.20,PAPER,40,true); lune.rotation.x=PI/2
  var shade:=_cyl(self,Vector3(-7.0,11.25,-84.6),4.75,4.75,.20,sky,40,true); shade.rotation.x=PI/2
 else:
  for s in [-1,1]:
   _cyl(self,Vector3(s*10,3,-65),3.1,3.1,13.0,FLOOR,14)
   _cyl(self,Vector3(s*10,10.1,-65),3.65,1.4,1.2,BRASS,14)
   for j in 4: _ring(self,Vector3(s*10,j*2.3,-65),3.02,3.17,SILVER)

func _drape(at:Vector3,side:int)->void:
 var st:=SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for j in 24:
  var corners:Array[Vector3]=[]
  for k in [j,j+1]:
   var u:float=k/24.0; var fold:=cos(u*TAU*4.5)
   var top:=Vector3(side*(.32+.38*fold),7.36,-u*5.0)
   var hem:=Vector3(side*(.38+.63*fold),1.85+2.5*u+.24*fold,-u*5.0-.25)
   corners.append(top); corners.append(hem)
  for vi in [0,1,2,2,1,3]: st.add_vertex(corners[vi])
 st.generate_normals(); var fabric:=_mesh(self,st.commit(),at,ROSE.darkened(.42)); var m:=_mat(ROSE.darkened(.42)); m.cull_mode=BaseMaterial3D.CULL_DISABLED; fabric.material_override=m

func _person(at:Vector3,coat:Color,runner:bool)->Node3D:
 var n:=Node3D.new(); add_child(n); n.position=at
 var feet:Array=[]
 for s in [-1,1]:
  var knee:=Node3D.new(); n.add_child(knee); knee.position=Vector3(s*.145,.74,0); feet.append(knee)
  _box(knee,Vector3(0,-.34,0),Vector3(.16,.69,.18),INK); _box(knee,Vector3(0,-.66,.055),Vector3(.21,.13,.28),WOOD)
  _rod(n,Vector3(s*.31,1.34,0),Vector3(s*.39,1.0,.12),.13,coat)
  _rod(n,Vector3(s*.39,1.0,.12),Vector3(s*.24,.90,.22),.12,BRASS)
 legs[n]=feet
 _cyl(n,Vector3(0,1.06,0),.43,.30,.75,coat,7)
 _cyl(n,Vector3(0,1.56,0),.19,.22,.34,PAPER,8)
 _cyl(n,Vector3(0,1.78,0),.33,.23,.12,coat,9)
 _box(n,Vector3(0,1.55,.20),Vector3(.32,.058,.055),INK)
 if runner:
  _rod(n,Vector3(-.24,1.42,.22),Vector3(.26,.82,.28),.074,BRASS)
  _box(n,Vector3(.25,.81,.17),Vector3(.38,.27,.28),WOOD); _box(n,Vector3(.25,.83,.325),Vector3(.12,.08,.025),GOLD,true)
 else:
  _cyl(n,Vector3(0,1.37,0),.41,.22,.12,PAPER,8); _box(n,Vector3(0,1.14,.29),Vector3(.14,.18,.05),GOLD,true)
 return n

func _walk(n:Node3D,at:Vector3,speed:float,dt:float)->void:
 var prev:=n.position; n.position=n.position.move_toward(at,speed*dt); var v:=n.position-prev
 if v.length_squared()>.000001: n.rotation.y=atan2(v.x,v.z)
 var feet:Array=legs[n]; var swing:=sin(clock*9.4)*.38 if v.length_squared()>.000001 else 0.0
 feet[0].rotation.x=swing; feet[1].rotation.x=-swing

func _build_theatre()->void:
 # Softgoods hang in gathered folds outside the marked escape alley; no front curtain over camera.
 for i in 6:
  var z:=1.0-i*9.3
  for s in [-1,1]:
   var x:float=6.25*s
   _box(self,Vector3(x,4,z),Vector3(.4,8,.52),INK)
   _rod(self,Vector3(x,5,z),Vector3(x+s*2,7.5,z-3),.21,BRASS)
   _drape(Vector3(x,0,z),s)
   _cyl(self,Vector3(x,1.8,z),.31,.27,2.4,WOOD); _cyl(self,Vector3(x,3.1,z),.25,.12,.33,GOLD,9,true)
   if i%2==0:
    var glass:=_box(self,Vector3(5.38*s,1.6,z-3),Vector3(.19,2.72,2.0),SILVER); glass.rotation.z=-s*.10
    obstacle.append(Rect2(4.96 if s==1 else -6.05,z-4.24,1.09,2.48))
  _box(self,Vector3(0,8.0,z),Vector3(13.4,.27,.4),BRASS)
  if i%2==0: _pool(Vector3(3,3.1,z-2),Color("ff8790"))
 courier=_person(Vector3(1.3,0,-5),ROSE,true); _sign(courier,"FLY CAPTAIN",Vector3(0,2.07,0),PAPER,23)
 for i in 2:
  var n:=Node3D.new(); add_child(n); n.position=Vector3(-3.7 if i==0 else 3.7,0,-15 if i==0 else -23); reels.append(n)
  _box(n,Vector3(0,.59,0),Vector3(1.25,1.18,.63),WOOD); var wheel:=_ring(n,Vector3(0,1.3,.4),.44,.54,BRASS); wheel.rotation.x=PI/2
  _rod(n,Vector3(-.42,1.3,.41),Vector3(.42,1.3,.41),.08,GOLD)
  _rod(n,Vector3(0,1.5,0),Vector3(0,7.7,0),.036,BRASS)
  _sign(n,"I  /  HAND" if i==0 else "II  /  STAR",Vector3(0,2.12,0),PAPER,27)
 foe=_person(Vector3(0,0,-33),Color("403c71"),false); foe.scale*=1.27
 _rod(foe,Vector3(.33,.97,.18),Vector3(.72,2.06,.2),.085,SILVER,true)
 gate=Node3D.new(); add_child(gate); gate.position=Vector3(0,0,-38.65)
 for i in 12:
  _box(gate,Vector3(-5.5+i,.99,0),Vector3(.94,1.98,.31),ROSE.darkened(.32 if i%2==0 else .17))
 _box(gate,Vector3(0,2.04,0),Vector3(12,.1,.38),BRASS)
 _arch_exit("STAGE DOOR   /   STREET",ROSE)

func _arch_exit(title:String,c:Color)->void:
 for s in [-1,1]:
  _box(self,Vector3(s*2.4,2,-53.6),Vector3(.65,4,.8),c); _box(self,Vector3(s*2.4,3.5,-53.08),Vector3(.22,.42,.18),GOLD,true)
 _box(self,Vector3(0,4.15,-53.6),Vector3(5.5,.48,.85),BRASS); _sign(self,title,Vector3(0,3.72,-53.1),PAPER,28); _pool(Vector3(0,3,-52),GOLD)

func _build_index()->void:
 # An elevated canal of dispatch drawers, overhead trolley wires and folded letter canopies.
 for i in 7:
  var z:=2.0-i*8.1
  for s in [-1,1]:
   var x:float=s*6.05
   _box(self,Vector3(x,2,z),Vector3(.34,4,.5),BRASS)
   _rod(self,Vector3(x,.75,z),Vector3(x+s*2.7,-3.1,z),.42,INK)
   _box(self,Vector3(x+s*1.15,1.53,z-2.2),Vector3(2.1,3.05,3.6),INK)
   for j in 4:
    _box(self,Vector3(x+s*.075,.55+j*.68,z-2.2),Vector3(.14,.51,3.3),FLOOR.lightened(j*.044)); _box(self,Vector3(x-s*.013,.55+j*.68,z-2.14),Vector3(.085,.12,.48),GOLD if j==i%4 else BRASS,j==i%4)
   var sail:=_box(self,Vector3(x-s*.66,4.72,z-2.15),Vector3(2.8,.11,4.8),SILVER if i%2 else Color("7097a5")); sail.rotation.z=-s*.33
   _rod(self,Vector3(x,4,z),Vector3(x-s*1.8,5.2,z-2.2),.09,BRASS)
   _rod(self,Vector3(s*2.2,6.5,z),Vector3(s*2.2,6.5,z-8.1),.043,SILVER)
   var letter:=_box(self,Vector3(s*2.2,5.96,z-2.8),Vector3(.70,.88,.07),PAPER); letter.rotation.z=s*.16
   _rod(self,Vector3(s*2.2,6.4,z-2.8),Vector3(s*2.2,6.51,z-2.8),.09,BRASS)
  if i%2==0: _pool(Vector3(-2,3,z-1),BLUE)
 courier=_person(Vector3(0,0,-5),Color("246e7a"),true); _sign(courier,"NELL  /  DISPATCH",Vector3(0,2.1,0),PAPER,22)
 if voices:
  for i in 2:
   var n:=Node3D.new(); add_child(n); n.position=Vector3(-4 if i==0 else 4,1.2,-20-i*3); masks.append(n)
   _cyl(n,Vector3.ZERO,.39,.19,.74,PAPER,5); _box(n,Vector3(0,.02,.29),Vector3(.42,.1,.11),ROSE,true)
   for s in [-1,1]: _rod(n,Vector3(s*.15,0,0),Vector3(s*.91,.45,-.11),.16,ROSE)
   rods.append(_rod(self,n.position,Vector3(0,.9,-19),.04,ROSE,true)); rods[i].hide()
 else:
  second=_person(Vector3(1.45,0,-5.5),Color("975542"),true); _sign(second,"OLO  /  STREET RUNNER",Vector3(0,2.1,0),PAPER,22)
  for i in 2:
   var p:Vector3=STREET[i]; _cyl(self,p+Vector3.UP*.7,.37,.20,1.4,BRASS)
   lamps.append(_cyl(self,p+Vector3.UP*1.65,.28,.18,.49,WOOD,6)); _sign(self,"FERRY STREET" if i==0 else "TIN ROW",p+Vector3.UP*2.2,PAPER,22)
 for s in [-1,1]:
  _cyl(self,Vector3(s*3.8,2.0,-39),.49,.24,4,BRASS)
  for i in 4: _ring(self,Vector3(s*3.8,2+i*.54,-39),.38,.52,BLUE)
 lightning=Node3D.new(); add_child(lightning); lightning.hide()
 for s in [-1,1]:
  var p:=Vector3(s*3.8,3.84,-39)
  for point in [Vector3(s*2.2,2.45,-38.7),Vector3(s*2.45,2.51,-38.9),Vector3(s*.91,1.38,-38.8),Vector3(0,1.03,-39)]:
   _rod(lightning,p,point,.077,BLUE,true); p=point
 _arch_exit("NIGHT DISPATCH   /   OUTBOUND",BLUE)

func _guide()->void:
 if opera:
  match phase:
   0: _route_prompt("Find a way out backstage","Fly captain ahead · Interact to take the cue sheet.",courier.position,"FLY CAPTAIN")
   1,2:
    var i:=phase-1
    _route_prompt("Set the %s winch"%("prompt-side" if i==0 else "far-side"),"Light turns the dial. Interact at %s. Showing: %s."%[GLYPHS[i+1],GLYPHS[dial]],reels[i].position,"WINCH %s   /   %s"%[i+1,GLYPHS[dial]])
   3: _route_prompt("Take the doorkeeper's hook","Hold Guard inside the pink circle; Heavy or Special after the sweep.",foe.position,"STAGGERED" if vulnerable>0 else "HOOK SWEEP")
   4: _route_prompt("Escape through the stage door","The curtain is up. Follow the footlights; Interact at the street door.",Vector3(0,0,-52),"STAGE DOOR")
   _: _route_prompt("Company clear of the fly tower","The captain counts every hand outside.",Vector3(0,0,-52),"CLEAR")
 else:
  match phase:
   0: _route_prompt("Meet the night dispatch","Interact with Nell. "+("The voices identify exact doors, but copies can hear them." if voices else "Only streets remain. Two runners must knock on doors."),courier.position,"DISPATCH")
   1,3:
    var finish:=courier.position.move_toward(_leg_end(),3.0)
    _route_prompt("Walk Nell to the voice shelves" if phase==1 and voices else ("Walk both runners to the street index" if phase==1 else "Escort the satchel to the lightning gap"),"Stay within six paces of the satchel. Follow Nell's moving light.",finish,"WALK WITH NELL")
   2:
    if voices: _route_prompt("Cut the voice tethers","The copies trace the names. Light, Heavy or Special at each flying mask before it reaches Nell.",Vector3(masks[count].position.x,0,masks[count].position.z),"VOICE COPY  %d/2"%(count+1))
    else: _route_prompt("Mark both streets for the runners","No voices to trace. Interact at each brass lamp to mark a street for the pair.",STREET[count],"FERRY STREET" if count==0 else "TIN ROW")
   4: _route_prompt("Ground the storm beside Nell","Hold Guard beside the satchel for two discharges. Grounded: %d/2."%count,courier.position,"GROUND HERE   %d/2"%count)
   5: _route_prompt("Dispatch the dry satchel","Lead Nell beneath the outbound arch, then Interact to send the runners.",courier.position.move_toward(Vector3(0,0,-52),3.0),"OUTBOUND")
   _: _route_prompt("The runners are on their way","The satchel goes out under a dry coat.",Vector3(0,0,-52),"DELIVERED")

func _leg_end()->Vector3: return Vector3(0,0,-18.5 if phase==1 else -39.0)
func _route_prompt(o:String,h:String,g:Vector3,t:String)->void: objective=o; hint=h; goal=g; mark_text=t
func _mark()->void:
 marker.position=goal; diamond.position.y=2.75+sin(clock*3)*.12; diamond.rotation.y=clock*1.9; tag.text=mark_text
func _tell(s:String)->void: feedback=s; hold=2.0
func _flash(pos:Vector3,c:Color)->void:
 strike_fx.position=Vector3(pos.x,.16,pos.z); strike_fx.material_override=_mat(c,true); fx_left=.42; strike_fx.show()
func _flat(v:Vector3)->Vector3: return Vector3(v.x,0,v.z)

func step(dt:float,player:Node3D,input:Dictionary)->Dictionary:
 var pos:=_flat(player.position); clock+=dt; hold=maxf(0.0,hold-dt); fx_left=maxf(0.0,fx_left-dt)
 telegraph.hide(); strike_fx.visible=fx_left>0.0; strike_fx.scale=Vector3.ONE*(.45+(.42-fx_left)*5.1)
 if opera: _opera_step(dt,pos,input)
 else:
  _archive_step(dt,pos,input)
  lightning.visible=(phase==4 or phase==5) and fx_left>.19 and absf(strike_fx.position.z+39)<.5
 _guide(); _mark()
 return {"objective":objective,"hint":feedback if hold>0 else hint,"distance":pos.distance_to(goal),"done":phase>=(5 if opera else 6)}

func _opera_step(dt:float,pos:Vector3,cmd:Dictionary)->void:
 var near:=pos.distance_to(goal)<2.35
 match phase:
  0:
   if near and cmd.get("interact",false): phase=1; _tell("Captain: Hand on the near wheel. Star on the far wheel. Then the drop will lift.")
  1,2:
   if not near: return
   if cmd.get("light",false): dial=(dial+1)%3; reels[phase-1].get_child(2).rotation.z=dial*TAU/3; _flash(goal,GOLD); hold=0
   if cmd.get("interact",false):
    if dial==phase:
     _flash(goal,BLUE); phase+=1; dial=0; beat=0; _tell("The brake catches. The next cue is lit.")
    else: _tell("Wrong cue: showing %s. Light turns the wheel."%GLYPHS[dial])
  3:
   if not near: beat=0; vulnerable=0; foe.rotation.z=0; return
   if vulnerable>0:
    vulnerable=maxf(0,vulnerable-dt); foe.rotation.z=-.30
    if cmd.get("heavy",false) or cmd.get("special",false):
     phase=4; foe.rotation.z=-1.2; _flash(foe.position,GOLD); _tell("The hook skids under the curtain. The captain hauls it clear.")
   else:
    beat+=dt; foe.rotation.z=.13*sin(beat*3.6); _warning(foe.position,beat/1.8)
    if beat>=1.8:
     beat=0; _flash(foe.position,ROSE)
     if cmd.get("guard",false): vulnerable=1.6; _tell("Caught the sweep! Heavy or Special to disarm.")
     else:
      count+=1
      if count>=2:
       phase=2; count=0; dial=0; _tell("The hook trips the far brake! Reset the star winch.")
      else: _tell("The hook slips under the far brake. Guard the next sweep or lose the winch!")
  4:
   gate.position.y=move_toward(gate.position.y,5.5,dt*4.5)
   _walk(courier,Vector3(-1.5,0,minf(courier.position.z,pos.z+2.0)),5,dt)
   if near and cmd.get("interact",false): phase=5; hold=0

func _warning(at:Vector3,f:float)->void:
 telegraph.show(); telegraph.position=at+Vector3.UP*.07; telegraph.scale=Vector3.ONE*(2.1-.97*clampf(f,0,1))

func _escort(dt:float,pos:Vector3,dest:Vector3)->void:
 var next:=dest if pos.distance_to(courier.position)<6.5 else courier.position
 _walk(courier,next,3.45,dt)
 if is_instance_valid(second): _walk(second,courier.position+Vector3(1.2,0,.55),3.95,dt)

func _archive_step(dt:float,pos:Vector3,cmd:Dictionary)->void:
 match phase:
  0:
   if pos.distance_to(courier.position)<2.4 and cmd.get("interact",false): phase=1; _tell("Nell: Walk with me. I won't take this bag past the blue rail alone.")
  1,3:
   var dest:=_leg_end(); _escort(dt,pos,dest)
   if courier.position.distance_to(dest)<.06 and pos.distance_to(dest)<4.2:
    phase+=1; count=0; beat=0; hold=0
    if phase==2 and voices: _reset_masks()
  2:
   if voices:
    var n:=masks[count]; var dest:=courier.position+Vector3.UP*1.28
    n.position=n.position.move_toward(dest,.73*dt); n.position.y=1.25+.09*sin(clock*4); n.rotation.y=sin(clock*3)*.43
    var beam:=rods[count]; var delta:=dest-n.position
    if delta.length()>.02:
     beam.show(); beam.position=(n.position+dest)*.5; beam.scale=Vector3(.055,delta.length(),.055); beam.quaternion=Quaternion(Vector3.UP,delta.normalized())
    if pos.distance_to(_flat(n.position))<2.5 and (cmd.get("light",false) or cmd.get("heavy",false) or cmd.get("special",false)):
     _flash(n.position,GOLD); n.hide(); beam.hide(); count+=1; hold=0
     if count==2: phase=3; count=0; _tell("Nell: They can still say the names. They can't follow them now.")
    elif _flat(n.position).distance_to(courier.position)<.37:
     _flash(courier.position,ROSE); phase=1; count=0; courier.position=Vector3(0,0,-14); _reset_masks(); _tell("The copy caught Nell. Regroup by the satchel and try the shelves again.")
   else:
    _walk(courier,STREET[0]+Vector3(-.62,0,.64),2.8,dt)
    if count>0: _walk(second,STREET[1]+Vector3(.65,0,.64),3.7,dt)
    if pos.distance_to(STREET[count])<2.35 and cmd.get("interact",false):
     lamps[count].material_override=_mat(BLUE,true); _flash(STREET[count],BLUE); count+=1
     if count==2: phase=3; count=0; _tell("Olo: You take Ferry Street. I'll start with the doors on Tin Row.")
     else: _tell("Nell marks Ferry Street. Olo still needs the Tin Row lamp.")
  4:
   beat+=dt; _warning(courier.position,beat/2.15)
   if beat>=2.15:
    beat=0; _flash(courier.position,BLUE)
    if pos.distance_to(courier.position)<2.65 and cmd.get("guard",false):
     count+=1; _tell("One arc grounded. Stay beside Nell.")
     if count>=2: phase=5; hold=0
    else: count=maxi(0,count-1); _tell("The charge jumps to the bag! Hold Guard beside Nell until it passes.")
  5:
   var dest:=Vector3(0,0,-52); _escort(dt,pos,dest)
   if pos.distance_to(dest)<2.4 and courier.position.distance_to(dest)<2.4 and cmd.get("interact",false): phase=6; hold=0; _flash(dest,GOLD)

func _reset_masks()->void:
 for i in masks.size():
  masks[i].position=Vector3(-4.6 if i==0 else 4.6,1.25,-22.0-i*2); masks[i].show(); rods[i].hide()
