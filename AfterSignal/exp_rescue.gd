extends Node3D
## Insert after the final corridor objective, before its chapter film. Local floor is y=0.
## The same input edge must not be carried into the first or next stage by the caller.
const INK := Color("334349")
const BRASS := Color("bd8651")
const MILK := Color("f3dfab")
const AQUA := Color("75e6dc")
const RED := Color("cb554e")
const REACH := 2.15
var chapter_id:int
var phase:int
var power_lift:bool
var clock:float
var count:int
var attached:bool
var notice:String
var notice_left:float
var scenery:Node3D
var floorplan:Array[Rect2]=[]
var mats:Dictionary={}
var marker:Node3D
var pin:Label3D
var arrow:Node3D
var shutter:Node3D
var inner_gate:Node3D
var cage:Node3D
var tether:MeshInstance3D
var teeth:Array[MeshInstance3D]=[]
var inspector:Node3D
var truck:Node3D
var jaw:Node3D
var tow_last:Vector3
var caught:bool
var won:bool
var ring:MeshInstance3D
var ripple:Node3D
var patient:Node3D
var observer:Node3D

func spawn()->Vector3: return Vector3(0,0,5)
func _at(x:float,z:float)->Vector3: return Vector3(x,0,z)
func _side()->float: return -10.0 if power_lift else 10.0
func setup(chapter:int,flags:Dictionary)->void:
 if is_instance_valid(scenery): scenery.free()
 chapter_id=chapter; phase=0; count=0; clock=0; attached=false; notice=""; notice_left=0; caught=false; won=false
 power_lift=int(flags.get("power",0))==0
 floorplan.clear(); mats.clear(); teeth.clear(); scenery=Node3D.new(); add_child(scenery)
 _light()
 if chapter_id==0: _heist_set()
 else: _flood_set()
 _silhouette()
 tether=_box(scenery,Vector3.ZERO,Vector3(.048,.048,1),MILK); tether.hide()
 marker=_node(scenery,Vector3.ZERO); ring=_ring(marker,Vector3.UP*0.065,1.07,MILK,true)
 pin=_label(marker,"",Vector3.UP*2.65,27); pin.no_depth_test=true
 arrow=_node(scenery,Vector3.ZERO)
 var head=CylinderMesh.new(); head.top_radius=0; head.bottom_radius=0.22; head.height=0.55; head.radial_segments=3
 var tip=_mesh(arrow,head,Vector3(0,0,-0.2),MILK,true); tip.rotation.x=-PI/2
 _marker(spawn())

func _node(parent:Node3D,at:Vector3)->Node3D:
 var n=Node3D.new(); parent.add_child(n); n.position=at; return n
func _material(color:Color,glow:bool)->StandardMaterial3D:
 var key=str(color)+str(glow)
 if mats.has(key): return mats[key]
 var m=StandardMaterial3D.new(); m.albedo_color=color; m.roughness=0.8
 if glow: m.emission_enabled=true; m.emission=color; m.emission_energy_multiplier=0.42
 mats[key]=m; return m
func _mesh(parent:Node3D,mesh:Mesh,at:Vector3,c:Color,glow:=false)->MeshInstance3D:
 var n=MeshInstance3D.new(); n.mesh=mesh; n.material_override=_material(c,glow); parent.add_child(n); n.position=at; return n
func _box(p:Node3D,at:Vector3,sz:Vector3,c:Color,glow:=false)->MeshInstance3D:
 var b=BoxMesh.new(); b.size=sz; return _mesh(p,b,at,c,glow)
func _ring(p:Node3D,at:Vector3,r:float,c:Color,glow:=false)->MeshInstance3D:
 var m=TorusMesh.new(); m.inner_radius=r*0.85; m.outer_radius=r; m.rings=32; m.ring_segments=8; return _mesh(p,m,at,c,glow)
func _label(p:Node3D,text:String,at:Vector3,size:int)->Label3D:
 var l=Label3D.new(); l.text=text; l.billboard=BaseMaterial3D.BILLBOARD_ENABLED; l.font_size=size; l.pixel_size=0.009; l.outline_size=6; l.modulate=MILK; p.add_child(l); l.position=at; return l
func _light()->void:
 var we=WorldEnvironment.new(); var env=Environment.new(); env.background_mode=Environment.BG_COLOR
 env.background_color=Color("435465") if chapter_id==0 else Color("3e6272"); env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color=Color("e1e6db"); env.ambient_light_energy=0.82; we.environment=env; scenery.add_child(we)
 var sun=DirectionalLight3D.new(); scenery.add_child(sun); sun.rotation_degrees=Vector3(-48,-26,0); sun.light_color=Color("ffe5c3"); sun.light_energy=1.1; sun.shadow_enabled=true; sun.directional_shadow_max_distance=58
func _floor(x:float,z:float,w:float,d:float,color:Color)->void:
 floorplan.append(Rect2(x-w/2,z-d/2,w,d)); _box(scenery,Vector3(x,-0.39,z),Vector3(w,0.78,d),color)
func _inside(q:Vector2)->bool:
 for f in floorplan:
  if f.has_point(q): return true
 return false
func passable(pos:Vector3)->bool:
 if not pos.is_finite(): return false
 var q=Vector2(pos.x,pos.z)
 if not (_inside(q+Vector2(0.37,0.37)) and _inside(q-Vector2(0.37,0.37)) and _inside(q+Vector2(0.37,-0.37)) and _inside(q+Vector2(-0.37,0.37))): return false
 if chapter_id==0 and phase<2 and absf(pos.z+24.0)<0.69: return false
 if chapter_id==1 and phase<2 and absf(pos.z+17.0)<0.69: return false
 if phase<5 and absf(pos.z+(48.0 if chapter_id==0 else 47.0))<0.69: return false
 return true
func _person(p:Node3D,at:Vector3,coat:Color,short_body:=false)->Node3D:
 var n=_node(p,at)
 for x in [-0.17,0.17]:
  _box(n,Vector3(x,.36,.04),Vector3(.21,.65,.25),INK); _box(n,Vector3(x,.12,.1),Vector3(.23,.19,.37),INK.darkened(.3))
 var jacket=CylinderMesh.new(); jacket.top_radius=.29; jacket.bottom_radius=.4; jacket.height=.79; jacket.radial_segments=7; _mesh(n,jacket,Vector3.UP*.99,coat)
 _box(n,Vector3(0,1.58,0),Vector3(.42,.45,.36),Color("bd8f72")); _box(n,Vector3(0,1.82,.02),Vector3(.48,.15,.42),coat.darkened(.35)); _box(n,Vector3(.13,1.24,.23),Vector3(.09,.27,.05),MILK)
 for x in [-.095,.095]: _box(n,Vector3(x,1.62,.19),Vector3(.055,.034,.03),INK)
 for x in [-0.36,0.36]: _box(n,Vector3(x,1,.01),Vector3(.16,.52,.21),coat)
 if short_body: n.scale=Vector3.ONE*.77
 return n
func _desk(at:Vector3,cap:String,c:Color)->void:
 var n=_node(scenery,at+Vector3(0,0,-1.36)); _box(n,Vector3.UP*.49,Vector3(1.55,.98,.85),INK); _box(n,Vector3.UP*1.04,Vector3(1.75,.12,.95),c); _label(n,cap,Vector3.UP*1.66,23)
func _gantry(x:float,z:float,w:float,cap:String)->void:
 for s in [-1,1]: _box(scenery,Vector3(x+s*w/2,2,z),Vector3(.3,4,.5),INK)
 _box(scenery,Vector3(x,4,z),Vector3(w+.3,.58,.56),BRASS); _label(scenery,cap,Vector3(x,4.05,z+.42),26)
func _bars(x:float,z:float,w:float)->Node3D:
 var n=_node(scenery,_at(x,z)); _box(n,Vector3.UP*2.5,Vector3(w,.22,.22),BRASS)
 for i in range(ceili(w/.56)):
  _box(n,Vector3(-w/2+.29+i*.56,1.25,0),Vector3(.10,2.5,.14),INK)
 return n
func _silhouette()->void:
 # Keep tall architecture outside the movement and shoulder-camera envelope.
 if chapter_id==0:
  for i in range(9):
   var z=6-i*8; var h=5.0+(i%3)*1.45
   for s in [-1,1]:
    var x=s*(20+(i%2)*2)
    _box(scenery,Vector3(x,h*.5-1,z),Vector3(4.4,h,6.8),Color("61585a")); _box(scenery,Vector3(x,h-1,z),Vector3(4.8,.34,7.2),INK)
    _box(scenery,Vector3(x-s*2.25,h-.25*h-1,z),Vector3(.12,.78,3.6),BRASS,true)
  for z in [-21,-19,-17,-15,-13,-11,-9,-7,-5]: _box(scenery,Vector3(0,.015,z),Vector3(.16,.03,.95),MILK)
  for x in [-12,-7,-2,3,8,13]: _box(scenery,Vector3(x,-.06,-36),Vector3(.12,.15,13),BRASS)
  for i in range(3): teeth.append(_box(scenery,Vector3(-9.42+i*.42,1.18,-37.4),Vector3(.22,.2,.3),BRASS))
 else:
  for z in [-7,-28,-52,-67]:
   for s in [-1,1]:
    var x=s*22; _box(scenery,Vector3(x,2,z),Vector3(3.1,8,5),Color("486773"))
    var stack=CylinderMesh.new(); stack.radial_segments=10; stack.top_radius=.9; stack.bottom_radius=1.15; stack.height=6.2
    _mesh(scenery,stack,Vector3(x,8,z-1.2),INK); _ring(scenery,Vector3(x,10.9,z-1.2),1.06,BRASS)
    _box(scenery,Vector3(x,4.18,z+2.53),Vector3(2.42,.25,.1),AQUA,true)
  for i in range(7):
   var z=-12-i*2; _box(scenery,Vector3(_side()-2.15,.08,z),Vector3(.22,.16,.96),BRASS)
  for z in [-42,-44,-46,-48,-50,-52]: _box(scenery,Vector3(-_side()+2.15,.08,z),Vector3(.22,.16,.96),MILK)
func _heist_set()->void:
 var tile=Color("88746b"); var brick=Color("785951")
 _floor(0,-7,30,32,tile); _floor(0,-24,6,8,brick); _floor(0,-35,30,19,tile); _floor(9,-48,6,12,brick); _floor(3,-57,22,11,tile)
 _gantry(0,-24,6,"DEAD LETTER OFFICE"); shutter=_bars(0,-24,6)
 _gantry(9,-48,6,"OUTWARD MAIL"); inner_gate=_bars(9,-48,6); _desk(_at(-10,-8),"CLAIMS  /  03",BRASS)
 _desk(_at(-9,-36),"DIE   •  ▰  •",RED); _desk(_at(-4,-58),"RECEIPTS",AQUA)
 _box(scenery,Vector3(9,.04,-16),Vector3(4,.08,4),INK); _ring(scenery,Vector3(9,.11,-16),1.8,BRASS)
 for i in range(5):
  var x=-14.8 if i%2==0 else 14.8
  var z=-4-i*3; _box(scenery,Vector3(x,1.7,z),Vector3(.45,3.4,2.8),brick)
  for row in range(3): _box(scenery,Vector3(x*.985,.7+row*.88,z),Vector3(.16,.57,2.35),BRASS.darkened(.38))
 for i in range(7):
  _box(scenery,Vector3(-14.9,1.9,-28-i*2.45),Vector3(.65,3.8,2.24),INK); _box(scenery,Vector3(-14.46,2.53,-28-i*2.45),Vector3(.15,.3,.72),BRASS)
 _person(scenery,_at(-11.5,-8),Color("9c6958")); inspector=_node(scenery,_at(0,-13)); _box(inspector,Vector3.UP*.66,Vector3(1.18,1.2,.82),INK)
 _box(inspector,Vector3.UP*1.48,Vector3(1,.39,.74),BRASS); _box(inspector,Vector3(0,1.48,.39),Vector3(.68,.1,.06),RED,true)
 jaw=_node(inspector,Vector3.UP*.83); _box(jaw,Vector3(0,0,.66),Vector3(1.12,.18,.64),BRASS); _label(inspector,"TICKET PRESS",Vector3.UP*2.1,20)
 for x in [-.64,.64]:
  var roller=_ring(inspector,Vector3(x,.3,.01),.3,BRASS); roller.rotation.z=PI/2
  _box(inspector,Vector3(x,1.17,.46),Vector3(.09,.91,.11),MILK)
 _box(jaw,Vector3(0,.14,.8),Vector3(.74,.05,.71),MILK)
 truck=_node(scenery,_at(-9,-36)); _box(truck,Vector3.UP*.25,Vector3(1.25,.26,1.8),BRASS); patient=_person(truck,Vector3(0,.38,0),Color("62888b"),true)
 cage=_node(scenery,_at(-9,-36)); _box(cage,Vector3.UP*2.06,Vector3(1.55,.15,2.02),RED)
 for x in [-.7,.7]:
  for z in [-.92,-.45,0,.45,.92]: _box(cage,Vector3(x,1.2,z),Vector3(.065,1.68,.065),INK)
 observer=_person(scenery,_at(-4,-59.8),Color("526e82")); _gantry(-4,-61,6,"DRY LANDING")
func _flood_set()->void:
 var deck=Color("5f7e80"); var side=_side()
 _floor(0,-2,30,20,deck); _floor(side,-20,5,19,Color("a08969")); _floor(0,-35,30,16,deck); _floor(-side,-47,5,12,Color("a08969")); _floor(0,-58,30,13,deck)
 _box(scenery,Vector3(0,-1.68,-24),Vector3(105,.42,120),Color("345e70")); ripple=_node(scenery,Vector3.ZERO)
 for i in range(19):
  var x=-26.0+float((i*17)%53); var z=4-i*3.8; _box(ripple,Vector3(x,-1.43,z),Vector3(2.0+(i%5),.03,.09),AQUA.darkened(.32))
 _gantry(side,-17,5,"LIFT  /  CAR A" if power_lift else "MANUAL HAUL"); shutter=_bars(side,-17,5)
 _gantry(-side,-47,5,"RELIEF MAIN"); _desk(_at(side,-9),"LIFT BRAKE" if power_lift else "SLING LOCKER",AQUA); _desk(_at(-side,-38),"BLEED VALVE",BRASS)
 inner_gate=_bars(-side,-47,5)
 _desk(_at(0,-60),"RECEIVING",AQUA); _person(scenery,_at(-3,0),Color("e8b989")); observer=_person(scenery,_at(0,-61.6),Color("698d67"))
 for z in [-32,-39,-54,-60]:
  for x in [-16.5,16.5]:
   _box(scenery,Vector3(x,.12,z),Vector3(2.4,3.1,3.2),INK); var wheel=_ring(scenery,Vector3(x,1.75,z),1.55,BRASS); wheel.rotation.x=PI/2
 truck=_node(scenery,_at(side,-31)); _box(truck,Vector3.UP*.44,Vector3(1.12,.27,2.15),INK); _box(truck,Vector3.UP*.64,Vector3(1.03,.17,1.9),MILK); _box(truck,Vector3(0,.86,-.54),Vector3(.44,.38,.43),Color("b68468")); _box(truck,Vector3(0,.85,.22),Vector3(.84,.35,1.15),RED)
 _box(truck,Vector3(0,.81,-.73),Vector3(.72,.18,.45),Color("d6cbbb")); _box(truck,Vector3(0,.99,-.71),Vector3(.45,.14,.14),INK); _box(truck,Vector3(0,.96,-.46),Vector3(.10,.22,.10),Color("b68468"))
 for x in [-.10,.10]: _box(truck,Vector3(x,1.057,-.56),Vector3(.083,.016,.027),INK)
 for z in [.02,.43]: _box(truck,Vector3(0,1.035,z),Vector3(.84,.028,.065),RED.lightened(.28))
 _box(truck,Vector3(.36,1.055,.04),Vector3(.17,.09,.3),Color("b68468")); _box(truck,Vector3(.36,1.11,.10),Vector3(.19,.021,.07),MILK)
 for x in [-.66,.66]:
  _box(truck,Vector3(x,.65,0),Vector3(.11,.12,2.45),BRASS)
  for z in [-.69,.69]:
   var wheel=_ring(truck,Vector3(x,.23,z),.22,INK); wheel.rotation.z=PI/2

func waypoint()->Vector3:
 if chapter_id==0:
  match phase:
   0: return _at(-10,-8)
   1: return _at(9,-16)
   2: return _at(0,-26)
   3: return _at(-9,-36)
   4: return truck.position if not attached else _at(9,-41)
   5: return truck.position if not attached else _at(9,-54)
   6: return truck.position if not attached else _at(-4,-58)
   _: return _at(-4,-58)
 match phase:
  0: return _at(-3,1)
  1: return _at(_side(),-9)
  2: return _at(_side(),-31)
  3: return truck.position if not attached else _at(-_side(),-38)
  4: return _at(-_side(),-38)
  5: return truck.position if not attached else _at(-_side(),-55)
  6: return truck.position if not attached else _at(0,-60)
  _: return _at(0,-60)
func _advance()->void:
 phase+=1; count=0; notice_left=0.0
 if chapter_id==0 and phase==4: cage.hide()
 if phase==5: inner_gate.position.y=3.65
func _say(s:String)->void: notice=s; notice_left=3.2
func _action(cmd:Dictionary)->bool: return cmd.get("interact",false) or cmd.get("light",false) or cmd.get("heavy",false) or cmd.get("special",false)
func _marker(p:Vector3)->void:
 var w=waypoint(); marker.position=w; ring.scale=Vector3.ONE*(1+.07*sin(clock*3)); pin.position.y=2.7+.09*sin(clock*3)
 var dir=w-p; dir.y=0
 arrow.visible=dir.length()>3 and not won; arrow.position=p+dir.normalized()*1.6+Vector3.UP*.16
 if arrow.visible: arrow.rotation.y=atan2(-dir.x,-dir.z)
 var hitch=truck.position+Vector3.UP*.62; var handle=p+Vector3.UP*.91; var rope=handle-hitch
 tether.visible=attached and rope.length()>.3
 if tether.visible:
  tether.position=(handle+hitch)*.5; tether.basis=Basis(Quaternion(Vector3.BACK,rope.normalized())).scaled_local(Vector3(1,1,rope.length()))
 for i in teeth.size(): teeth[i].position.y=1.36 if phase>3 or i<count else 1.18
func _tow(p:Vector3,cmd:Dictionary,needs_guard:bool)->bool:
 if not attached:
  if p.distance_to(truck.position)<=REACH and cmd.get("interact",false):
   if needs_guard and not cmd.get("guard",false): _say("Keep Guard held; then Interact to take the weight.")
   else: attached=true; tow_last=p; notice_left=0
  return false
 if needs_guard and not cmd.get("guard",false):
  attached=false; _say("The skids catch. Guard + Interact beside the bed to lift again."); return false
 var delta=p-tow_last; tow_last=p
 if delta.length()>0.001:
  var to=p-truck.position; to.y=0
  if to.length()>1.05:
   var next=truck.position.move_toward(p, minf(delta.length()*1.25,to.length()-1.05))
   if passable(next): truck.position=next; truck.rotation.y=atan2(to.x,to.z)
 if p.distance_to(truck.position)>3.35:
  attached=false; _say("The towline slipped. Return to the load and Interact."); return false
 return p.distance_to(waypoint())<=1.7 and truck.position.distance_to(waypoint())<3.1
func step(dt:float,player:Node3D,input:Dictionary)->Dictionary:
 var p=player.position; p.y=0
 dt=clampf(dt,0,.15); clock+=dt; notice_left-=dt
 if won: return _result(p)
 var near=p.distance_to(waypoint())<=REACH
 var use=bool(input.get("interact",false)); var brace=bool(input.get("guard",false))
 if chapter_id==0:
  match phase:
   0:
    if near and use: _advance()
   1:
    var to=p-inspector.position; to.y=0
    if to.length()>.46 and p.z<0:
     var dest=inspector.position.move_toward(p,4.25*dt); dest.x=clampf(dest.x,-13.5,13.5); dest.z=clampf(dest.z,-21.4,-1.0); inspector.position=dest; inspector.rotation.y=atan2(to.x,to.z)
    jaw.position.y=.89+.24*sin(clock*6)
    caught=inspector.position.distance_to(waypoint())<2.25
    if near and input.get("heavy",false):
     if caught: _advance(); inspector.rotation.z=-.31; shutter.position.y=3.65
     else: _say("The plate is empty. Lead the moving press onto the ring before Heavy.")
   2:
    if near: _advance()
   3:
    if near and _action(input):
     var key="heavy" if count==1 else "light"
     if input.get(key,false):
      count+=1; notice_left=0
      if count==3: _advance()
     else: count=0; _say("Bad impression. Start again: Light, Heavy, Light.")
   4,5:
    if _tow(p,input,false): _advance()
   6:
    if _tow(p,input,false) and use: attached=false; _advance(); observer.rotation.y=PI*.5
   7:
    if near and use: won=true
 else:
  ripple.position.x=sin(clock*.58)*.85
  match phase:
   0:
    if near and use: _advance()
   1:
    if near and _action(input):
     if (power_lift and brace and use) or (not power_lift and input.get("light",false)): shutter.position.y=3.65; _advance()
     else: _say("The brake springs back. Guard + Interact together." if power_lift else "The sling is sewn in wax. Light frees it without tearing.")
   2:
    if near and use:
     if power_lift or brace: attached=true; tow_last=p; _advance()
     else: _say("No motor. Hold Guard and Interact at the head rail.")
   3:
    if _tow(p,input,not power_lift): attached=false; _advance()
   4:
    if near and _action(input):
     var ok=(brace and input.get("special",false)) if power_lift else (input.get("heavy",false) if count==0 else input.get("special",false))
     if ok:
      count+=1; notice_left=0
      if power_lift or count==2: _advance()
     else: count=0; _say("The relief snaps shut. Brace and use Special." if power_lift else "Pressure returned. Heavy on the pin, then Special to vent.")
   5:
    if _tow(p,input,not power_lift): _advance()
   6:
    if _tow(p,input,not power_lift) and use: attached=false; _advance(); observer.rotation.y=PI*.5
   7:
    if near and use: won=true
 _marker(p)
 return _result(p)
func _result(p:Vector3)->Dictionary:
 var name:String; var hint:String
 if chapter_id==0:
  match phase:
   0: name="Find the claims clerk"; hint="Clerk: Kaya scratched at drawer seven. There's a girl inside. Talk to me [E]."
   1: name="Trap the wandering ticket press"; hint="Lure it onto the brass plate. Heavy [K] to drop the catch when it arrives."
   2: name="Slip under the archive grille"; hint="The press holds the grille up. Follow the gold arrow through the center arch."
   3: name="Forge the release ticket  ·  %d/3"%count; hint="Girl: The teeth go dot, bar, dot. Light [J], Heavy [K], Light [J]."
   4: name="Take the mail sled to the east siding"; hint="Interact [E] beside the girl to hitch her sled; walk it to the brass arrow."
   5: name="Guide the sled through Outward Mail"; hint="Stay on the east rail. Get the sled and its passenger over the threshold."
   6: name="Send word from the receipts desk"; hint="The girl is clear. Interact [E] to stamp her name back into the ledger."
   _: name="Return the girl's claim stub"; hint="Porter: My daughter. They filed her under lost things. [E] Give him the stub."
 else:
  match phase:
   0: name="Take the night nurse's call"; hint="Nurse: There's one bed left across the sump. Interact [E] for its bay."
   1: name="Catch the live lift brake" if power_lift else "Recover the east stair sling"; hint="The lift has power. Guard [L] + Interact [E] at the west brake." if power_lift else "Road lamps took the power. Cut the wax sling ties at the east locker: Light [J]."
   2: name="Collect the lift bed" if power_lift else "Sling the stranded bed"; hint="Cross the open span. Interact [E] at the carriage." if power_lift else "Cross the timber span. Hold Guard [L] and Interact [E] to lift."
   3: name="Roll the carriage to the relief main" if power_lift else "Bear the bed to the relief main"; hint="Take the carriage across the far bank to the valve." if power_lift else "Walk across the far bank with Guard [L] held. If you let go, relift with L + E."
   4: name="Bleed the live bypass" if power_lift else "Unpin the manual bypass"; hint="Hold Guard [L] and use Special [U] to open the loaded valve." if power_lift else ("Heavy [K] on the retaining pin, then Special [U] to vent." if count==0 else "Pin is free. Special [U] to vent.")
   5: name="Get the bed across the relief bridge"; hint="Rehitch with Interact [E], then steer across the bridge." if power_lift else "At the bed: Guard [L] + Interact [E]. Keep holding Guard across the bridge."
   6: name="Deliver the bed to receiving"; hint="Bring the patient to the receiving nurse. Interact [E] to sign the handover."
   _: name="Read the patient's wristband"; hint="Patient: Not bed six. Nell. [E] Write her name on the receiving card."
 var tow_phase:bool=phase in ([4,5,6] if chapter_id==0 else [3,5,6])
 if tow_phase and not attached: hint="Return to the load: hold Guard [L] and Interact [E]." if chapter_id==1 and not power_lift else "Interact [E] beside the load to hitch the towline."
 if chapter_id==0 and phase==1 and caught: hint="Press on plate! Heavy [K] drops the catch."
 var dist=p.distance_to(waypoint()); pin.text=("◆  "+name) if dist<15 else "◆"
 var result={"objective":name,"hint":notice if notice_left>0 else hint,"distance":dist,"done":won,"waypoint":waypoint()}
 if won: result["flag"]="claim_stub_returned" if chapter_id==0 else "nell_evacuated"; result["reward"]=1
 return result
