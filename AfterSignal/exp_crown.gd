extends Node3D
## Required company operations. Coordinates are room-local, Y=0 at the soles.
## Caller replaces the chapter world and owns the motor, camera, HUD and save.
const CAST = preload("res://rivals.gd")
const IRON := Color("354553")
const SHALE := Color("53656b")
const BRASS := Color("c98950")
const WOOD := Color("97765e")
const IVORY := Color("e0caaa")
const LAMP := Color("ffdc83")
const FOAM := Color("80eedc")
const RED := Color("bc5f4d")
const BRAKE := Vector3(-6,0,-4)
const CATCH := Vector3(6,0,-26)
const DIAL := Vector3(0,0,-23)
const GLASS := Vector3(0,0,-30)
const DRUM := Vector3(0,0,-8)
const CLEATS := [Vector3(-8,0,-8),Vector3(-8,0,-23),Vector3(-8,0,-30),Vector3(8,0,-30),Vector3(8,0,-8)]
var chapter_id := -1
var election := -1
var phase := 0
var time := 0.0
var window := -1.0
var load_fraction := 0.0
var bearing := 0
var peg := 0
var cooldown := 0.0
var afterglow := 0.0
var note := ""
var note_left := 0.0
var scenery:Node3D
var spans:Array[Rect2] = []
var deck_areas:Array[Rect2] = []
var batch:Dictionary = {}
var mats:Dictionary = {}
var shapes:Dictionary = {}
var signal_ring:MeshInstance3D
var bridge:Node3D
var basket:Node3D
var wheel:Node3D
var dog:Node3D
var porter:Node3D
var aerial:Node3D
var ray:MeshInstance3D
var vessel_light:MeshInstance3D
var boat:Node3D
var wire:MeshInstance3D
var knock:AudioStreamPlayer
var crown_coils:Array[MeshInstance3D] = []
var windows:Array[MeshInstance3D] = []

func setup(chapter:int, flags:Dictionary) -> void:
 if is_instance_valid(scenery):
  remove_child(scenery); scenery.free()
 scenery=Node3D.new(); add_child(scenery)
 chapter_id=chapter; election=-1
 var pick:Variant=flags.get('transmission')
 if typeof(pick) in [TYPE_INT,TYPE_FLOAT] and (float(pick)==0.0 or float(pick)==1.0): election=int(pick)
 phase=0; time=0; window=-1; load_fraction=0; bearing=0; peg=0; cooldown=0; afterglow=0; note=""; note_left=0
 spans.clear(); deck_areas.clear(); batch.clear(); windows.clear(); crown_coils.clear()
 _sky(); _sea()
 if chapter==6: _crossing()
 elif chapter==7: _crown()
 _flush()
 signal_ring=_prop(scenery,'ring',Vector3.ZERO,Vector3(1.35,.8,1.35),LAMP,true)
 signal_ring.position=target_position()+Vector3.UP*.12

func spawn() -> Vector3: return Vector3(0,0,5)

func passable(pos:Vector3) -> bool:
 if not pos.is_finite(): return false
 var point:=Vector2(pos.x,pos.z)
 for rect in spans:
  if rect.has_point(point): return true
 return chapter_id==6 and load_fraction>=1.0 and Rect2(-7.7,-21,3.4,15.5).has_point(point)

func target_position() -> Vector3:
 if chapter_id==6: return BRAKE if phase<2 else CATCH
 if election==0: return DIAL if phase==0 else GLASS
 if election==1:
  if phase==0: return DRUM
  return CLEATS[mini(peg,CLEATS.size()-1)]
 return spawn()

func step(dt:float, player:Node3D, input:Dictionary) -> Dictionary:
 dt=clampf(dt,0,.15); time+=dt; cooldown=maxf(0,cooldown-dt); note_left-=dt
 var here:=player.position
 var near:=here.distance_to(target_position())<2.1
 var objective:=""; var hint:=""; var done:=false
 if chapter_id==6:
  if phase==0:
   objective="Last Crossing · Answer Ludwig at the brake drum"
   window-=dt
   hint="West drum: knock twice with Light [J]. Leave a beat between knocks."
   if near and input.get('light',false):
    knock.pitch_scale=.86 if window>0 and window<1.31 else 1.10; knock.play()
    if window>0 and window<1.31:
     phase=1; _say("Ludwig: That's the signal. Keep the drum from running away!",2)
    else:
     window=1.55; _say("One knock. Answer it with Light [J] again.",1.45)
  elif phase==1:
   objective="Hold the brake for Kaya's rescue basket · %d%%"%roundi(load_fraction*100)
   hint="Hold Guard [L] at the west drum until the crew reaches the landing."
   var pulling:bool=near and input.get('guard',false)
   load_fraction=clampf(load_fraction+dt*(.16 if pulling else -.065),0,1)
   if load_fraction>=1.0:
    phase=2; _say("Kaya made it. The span is down. Cross it and free Ludwig's sleeve.",4)
  elif phase==2:
   objective="Cross the lowered span and unhook Ludwig"
   hint="Follow the left span, then turn right at the striped catch. Interact [E]."
   if near and input.get('interact',false):
    phase=3; _say("Ludwig: My hand's free. Your turn at the door.",3)
  else:
   afterglow+=dt; objective="The last basket is ashore"; hint="Ludwig takes his hand off the catch."; done=afterglow>=2.2
  bridge.rotation.x=lerpf(.5*PI,0,load_fraction)
  basket.position=Vector3(1,lerpf(-.22,.02,load_fraction)+sin(time*2)*.055,-22+18.3*load_fraction)
  wheel.rotation.z=load_fraction*TAU*1.5+(sin(time*14)*.05 if window>0 and phase==0 else 0.0)
  dog.call('pose','run' if phase==1 else 'idle',fmod(time*1.5,1))
  porter.call('pose','guard' if phase<3 else 'run',fmod(time,1))
  if phase==3: porter.position=porter.position.move_toward(Vector3(3,0,-24),dt*1.6)
 elif election==0:
  if phase==0:
   objective="Sea Crown · Aim the one-call reflector"
   hint="At the brass dial: Light [J] turns left, Heavy [K] right. Find the green trawler."
   if near and cooldown<=0:
    if input.get('light',false) or input.get('heavy',false):
     bearing=clampi(bearing+(-1 if input.get('light',false) else 1),-2,2); cooldown=.25
    elif input.get('special',false):
     if bearing==2:
      phase=1; _say("One warning sent. Go to the lookout and watch her lamp.",3)
     else: _say("Only open sea in the sight. Turn right toward the trawler.",2)
   if near:
    hint="Sight %s · J left / K right · U sends when the trawler is in the sight."%["ON TRAWLER" if bearing==2 else ["far left","left","dead ahead","right"][bearing+2]]
  elif phase==1:
   objective="Look for the trawler's answering lamp"; hint="Walk to the seaward glass. Interact [E] to sight the reply."
   if near and input.get('interact',false): phase=2
  else:
   afterglow+=dt; done=afterglow>=2.4; objective="The trawler turns for shore"; hint="One green lamp swings round. The crown goes dark."
  aerial.rotation.y=lerp_angle(aerial.rotation.y,-bearing*.205,1-exp(-dt*5))
  ray.visible=phase<2; vessel_light.visible=phase>=1 or fmod(time,2.0)<.85
  if phase>=1: boat.rotation.y=lerp_angle(boat.rotation.y,1.1,dt*.45)
 elif election==1:
  if phase==0:
   objective="Sea Crown · Take the reply cable from the drum"; hint="Interact [E] at the split copper spool. The wards need a return line."
   if near and input.get('interact',false): phase=1
  elif phase==1:
   objective="Lay the return line · cleat %d of %d"%[peg+1,CLEATS.size()]
   hint=["Take the wire left to the white insulator.","Carry it up the west gallery; keep the water to your right.","Round the far west horn. The spool pays out as you walk.","Cross the lookout to the east horn.","Bring the end down the east gallery to the reply socket."][peg]
   _stretch(wire,DRUM+Vector3.UP*.17 if peg==0 else CLEATS[peg-1]+Vector3.UP*.17,here+Vector3.UP*.45,.06)
   if near:
    var start:Vector3=DRUM if peg==0 else CLEATS[peg-1]; var finish:Vector3=CLEATS[peg]
    var cable:=_prop(scenery,'box',Vector3.ZERO,Vector3.ONE,FOAM,true); _stretch(cable,start+Vector3.UP*.17,finish+Vector3.UP*.17,.09)
    windows[peg].visible=true; peg+=1
    if peg>=CLEATS.size(): phase=2; wire.hide()
  elif phase==2:
   objective="Seat the plug in the REPLY socket"; hint="Interact [E]. This line works in both directions."
   if near and input.get('interact',false): phase=3
  else:
   afterglow+=dt; done=afterglow>=2.8; objective="The first ward answers"; hint="Ward desk: Clean sheets? Send the cart. We've got a whole cupboard."
 else:
  objective="No transmission setting recorded"; hint="Return to the crown choice before operating the station."
 if chapter_id==7:
  for i in crown_coils.size():
   # The warning spends the charge; the ward route actually strips the metal.
   crown_coils[i].visible=election!=1 or peg<2*i+1
   if election==0 and phase>0: crown_coils[i].material_override=_material(SHALE,false)
 signal_ring.position=target_position()+Vector3.UP*(.10+.03*sin(time*4)); signal_ring.visible=not done
 return {'objective':objective,'hint':note if note_left>0 else hint,'distance':here.distance_to(target_position()),'done':done}

func _say(line:String,seconds:float) -> void: note=line; note_left=seconds

func _sky() -> void:
 var env:=Environment.new(); var sky:=Sky.new(); var atmosphere:=ProceduralSkyMaterial.new()
 atmosphere.sky_top_color=Color('374668') if chapter_id==6 else Color('1a374b'); atmosphere.sky_horizon_color=Color('e9af89') if chapter_id==6 else Color('d4c7a9'); atmosphere.ground_horizon_color=atmosphere.sky_horizon_color; atmosphere.ground_bottom_color=Color('263851'); sky.sky_material=atmosphere
 env.sky=sky; env.background_mode=Environment.BG_SKY; env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color=Color('cad7de'); env.ambient_light_energy=.95
 var world:=WorldEnvironment.new(); world.environment=env; scenery.add_child(world)
 var sun:=DirectionalLight3D.new(); sun.rotation_degrees=Vector3(-40,-36,0); sun.light_color=Color('ffe7c5'); sun.light_energy=1.25; scenery.add_child(sun)

func _sea() -> void:
 var sea:=MeshInstance3D.new(); var plane:=PlaneMesh.new(); plane.size=Vector2(420,420); sea.mesh=plane; scenery.add_child(sea); sea.position=Vector3(0,-3,-25)
 var shader:=Shader.new(); shader.code="shader_type spatial; render_mode unshaded; varying vec2 sea_coord; void vertex(){sea_coord=VERTEX.xz;} void fragment(){vec2 p=sea_coord; float flow=p.y+0.38*sin(p.x*0.7+TIME*.5)+0.69*sin(p.x*.19+p.y*.32);float a=sin(flow*3.8+TIME*1.3);float b=sin(p.x*.65-p.y*.4+TIME*.37);float crest=smoothstep(.86,.99,a)*smoothstep(-.1,.8,b)*(.5+.3*sin(flow*7.3));vec3 sea=mix(vec3(.055,.20,.23),vec3(.39,.61,.59),crest+.08*a);ALBEDO=mix(sea,vec3(.45,.61,.61),smoothstep(28.,108.,length(p))*.8); }"
 var material:=ShaderMaterial.new(); material.shader=shader; sea.material_override=material

func _shape(kind:String) -> Mesh:
 if not shapes.has(kind):
  var m:Mesh
  match kind:
   'ring','hoop':
    var r:=TorusMesh.new(); r.inner_radius=.95 if kind=='hoop' else .76; r.outer_radius=1; r.rings=48; r.ring_segments=8; m=r
   'drum':
    var c:=CylinderMesh.new(); c.top_radius=.5;c.bottom_radius=.5;c.height=1;c.radial_segments=16;c.rings=1;m=c
   'point':
    var c:=CylinderMesh.new(); c.top_radius=0;c.bottom_radius=.5;c.height=1;c.radial_segments=6;c.rings=1;m=c
   _: m=BoxMesh.new()
  shapes[kind]=m
 return shapes[kind]

func _material(color:Color,lit:bool) -> Material:
 var key:=color.to_html()+str(lit)
 if not mats.has(key):
  var m:=StandardMaterial3D.new(); m.albedo_color=color; m.roughness=.76
  if lit: m.emission_enabled=true; m.emission=color; m.emission_energy_multiplier=.6
  mats[key]=m
 return mats[key]

func _prop(parent:Node3D,kind:String,at:Vector3,size:Vector3,col:Color,lit:=false) -> MeshInstance3D:
 var m:=MeshInstance3D.new(); m.mesh=_shape(kind); m.material_override=_material(col,lit); parent.add_child(m); m.position=at; m.scale=size; return m

func _static(kind:String,at:Vector3,size:Vector3,col:Color,orientation:=Basis.IDENTITY) -> void:
 var key:=kind+col.to_html(); if not batch.has(key): batch[key]=[kind,col,[]]
 batch[key][2].append(Transform3D(orientation.scaled_local(size),at))

func _flush() -> void:
 for item in batch.values():
  var mm:=MultiMesh.new(); mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=_shape(item[0]);mm.instance_count=item[2].size()
  for i in mm.instance_count: mm.set_instance_transform(i,item[2][i])
  var m:=MultiMeshInstance3D.new(); m.multimesh=mm;m.material_override=_material(item[1],item[1]==LAMP or item[1]==FOAM); scenery.add_child(m)
 batch.clear()

func _beam(a:Vector3,b:Vector3,w:float,col:Color) -> void:
 var d:=b-a; _static('box',(a+b)*.5,Vector3(w,d.length(),w),col,Basis(Quaternion(Vector3.UP,d.normalized())))

func _stretch(m:Node3D,a:Vector3,b:Vector3,w:float) -> void:
 var d:=b-a
 if d.length()<.001: m.hide();return
 m.show(); m.transform=Transform3D(Basis(Quaternion(Vector3.UP,d.normalized())).scaled_local(Vector3(w,d.length(),w)),(a+b)*.5)

func _deck(x:float,z:float,w:float,d:float,col:Color) -> void:
 var area:=Rect2(x-w/2,z-d/2,w,d)
 spans.append(area.grow(-.18))
 # Intersecting galleries share one surface, not several lifted slabs.
 var pieces:Array[Rect2]=[area]
 for prior in deck_areas:
  var remaining:Array[Rect2]=[]
  for p in pieces:
   var hit:=p.intersection(prior)
   if not hit.has_area():remaining.append(p);continue
   var lo:=p.position;var hi:=p.end;var a:=hit.position;var b:=hit.end
   for r:Rect2 in [Rect2(lo,Vector2(a.x-lo.x,p.size.y)),Rect2(b.x,lo.y,hi.x-b.x,p.size.y),Rect2(a.x,lo.y,hit.size.x,a.y-lo.y),Rect2(a.x,b.y,hit.size.x,hi.y-b.y)]:
    if r.has_area():remaining.append(r)
  pieces=remaining
 deck_areas.append(area)
 for p in pieces:
  _deck_piece(p,-.42,.84,col)
  for side in [-1,1]: _deck_piece(p.intersection(Rect2(x+side*(w*.5-.11)-.07,area.position.y,.14,d)),.02,.06,BRASS)
  for j in range(1,ceili(d/1.4)): _deck_piece(p.intersection(Rect2(x-(w-.5)*.5,area.position.y+j*1.4-.0225,w-.5,.045)),.008,.025,IRON)

func _deck_piece(r:Rect2,y:float,h:float,col:Color) -> void:
 if not r.has_area():return
 var at:=r.get_center();_static('box',Vector3(at.x,y,at.y),Vector3(r.size.x,h,r.size.y),col)

func _pole(x:float,z:float,h:float,col:Color) -> void:
 _static('box',Vector3(x,h*.5-2,z),Vector3(.48,h+4,.48),col); _static('drum',Vector3(x,h,z),Vector3(.7,.24,.7),BRASS); _static('point',Vector3(x,h+.36,z),Vector3(.48,.55,.48),LAMP)

func _actor(parent:Node3D,id:String,at:Vector3) -> Node3D:
 var actor:=CAST.new(); parent.add_child(actor); actor.setup(id);actor.position=at;return actor

func _crossing() -> void:
 knock=AudioStreamPlayer.new(); var clip:=AudioStreamWAV.new(); clip.format=AudioStreamWAV.FORMAT_16_BITS;clip.mix_rate=16000
 var bytes:=PackedByteArray();bytes.resize(4800);var rng:=RandomNumberGenerator.new();rng.seed=691
 for i in 2400:
  var t:=i/16000.0;var thud:=sin(t*(1220.-2700.*t))*exp(-t*47.)+rng.randf_range(-.35,.35)*exp(-t*115.)
  bytes.encode_s16(i*2,clampi(roundi(thud*15500),-32767,32767))
 clip.data=bytes;knock.stream=clip;scenery.add_child(knock)
 _deck(0,1.6,18,16.5,SHALE); _deck(0,-26.7,18,15.2,WOOD)
 # The whole bay between the landings is water except the latched west leaf.
 var hinge_z:=deck_areas[0].position.y
 var reach:=hinge_z-deck_areas[1].end.y
 bridge=Node3D.new();scenery.add_child(bridge);bridge.position=Vector3(-6,0,hinge_z);bridge.rotation.x=PI*.5
 _prop(bridge,'box',Vector3(0,-.25,-reach*.5),Vector3(3.85,.5,reach),WOOD)
 for i in 18: _prop(bridge,'box',Vector3(0,.02,-(i+.5)*reach/18.),Vector3(3.72,.05,.07),BRASS)
 for side in [-1,1]:
  _prop(bridge,'box',Vector3(side*1.88,-.27,-reach*.5),Vector3(.13,.65,reach),IRON)
  for z in [-6.2,-20.3]: _pole(1+side*2.6,z,6.8,IRON)
  _beam(Vector3(1+side*1.35,5.1,-3.5),Vector3(1+side*1.35,5.1,-26),.12,BRASS)
 for z in [-6.2,-20.3]:
  _beam(Vector3(-1.6,6.5,z),Vector3(3.6,6.5,z),.42,IRON)
  for s in [-1,1]: _beam(Vector3(1+s*2.5,4.2,z),Vector3(1+s*.3,6.45,z),.23,BRASS)
 wheel=Node3D.new();scenery.add_child(wheel);wheel.position=BRAKE+Vector3(-1.25,1.12,-.65)
 var wh:=_prop(wheel,'ring',Vector3.ZERO,Vector3(.86,.6,.86),BRASS); wh.rotation.x=PI/2
 for i in 3:
  var spoke:=_prop(wheel,'box',Vector3.ZERO,Vector3(.10,1.54,.15),IVORY);spoke.rotation.z=i*PI/3
 _static('box',wheel.position+Vector3(0,-.55,-.2),Vector3(.86,1.16,.55),IRON)
 basket=Node3D.new();scenery.add_child(basket);basket.position=Vector3(1,0,-22)
 _prop(basket,'box',Vector3(0,-.1,0),Vector3(3.1,.24,3.3),BRASS)
 for x in [-1.4,1.4]:
  _prop(basket,'box',Vector3(x,.46,0),Vector3(.12,.92,3.2),RED)
  _prop(basket,'box',Vector3(x,2.55,0),Vector3(.09,5.05,.09),IRON)
 _prop(basket,'box',Vector3(0,5.07,0),Vector3(3.05,.2,.45),BRASS)
 dog=_actor(basket,'kaya',Vector3(-.58,0,.65)); dog.rotation.y=PI
 # A wet blanket, the patient's face, and a runner's orange hood clear the gunwale.
 _prop(basket,'box',Vector3(.55,.48,0),Vector3(.92,.68,1.94),IVORY)
 _prop(basket,'drum',Vector3(.55,.85,-.72),Vector3(.43,.34,.41),WOOD)
 _prop(basket,'box',Vector3(-.65,.75,-.68),Vector3(.64,1.42,.4),RED)
 _prop(basket,'point',Vector3(-.65,1.57,-.68),Vector3(.52,.60,.52),BRASS)
 porter=_actor(scenery,'ludwig',CATCH+Vector3(.9,0,-.35));porter.rotation.y=PI
 _static('box',CATCH+Vector3(1.66,.60,-.55),Vector3(.65,1.2,.55),BRASS)
 for side in [-1,1]:
  for j in 6:
   var x:float=side*(16+j%2*3);var z:float=6-j*9
   _pole(x,z,7+(j%3)*2,SHALE);_beam(Vector3(x,4,z),Vector3(x+side*2,-2,z-7),.5,IRON)
 for i in 3: _static('ring',Vector3(0,7-i*.6,-40-i*3),Vector3(7.7-i*.3,2.3,7.7-i*.3),BRASS if i==0 else IRON,Basis(Vector3.RIGHT,PI/2))

func _crown() -> void:
 # A horseshoe gallery around a tidal well. The sea route gets a central aiming jetty;
 # the wards must physically go around the well and back to close their circuit.
 _deck(0,0,5.4,19.3,SHALE);_deck(0,-8,19.4,3.9,WOOD)
 _deck(-8,-19,3.6,23.8,SHALE);_deck(8,-19,3.6,23.8,SHALE);_deck(0,-30,19.4,4,WOOD)
 if election==0: _deck(0,-19.2,3.4,23.2,WOOD)
 for side in [-1,1]:
  for j in 5:
   var z:float=-9-j*5;_pole(side*10.25,z,1.1,IRON)
   _beam(Vector3(side*9.8,-.5,z),Vector3(side*7,-4,z+2.5),.27,BRASS)
 # Broken salmon-brick breakwater and ward gables, each with an independently lit window.
 for i in 13:
  var x:float=(-1 if i%2==0 else 1)*(15+float(i%3)*3);var z:float=-3-(i*.5)*5.2;var h:float=3.2+i%4
  _static('box',Vector3(x,h/2-2,z),Vector3(4,h+3,3.4),RED.darkened((i%3)*.13));_static('point',Vector3(x,h, z),Vector3(6.3,3.4,5.7),IRON)
  _static('box',Vector3(x,h*.53,z+1.72),Vector3(1,.88,.08),IRON)
  if i<5: var pane:=_prop(scenery,'box',Vector3(x,h*.53,z+1.80),Vector3(.83,.7,.10),FOAM,true);pane.hide();windows.append(pane)
 for i in 3:
  var r:=8.8-i*1.15;var hoop:=_prop(scenery,'hoop',Vector3(0,9.8+i*.6,-36-i*.6),Vector3(r,1.5,r),BRASS,true);hoop.rotation.x=PI/2;crown_coils.append(hoop)
 for side in [-1,1]:
  for j in 4:
   var angle:float=(j+.5)*PI/4;var radial:=Vector3(side*sin(angle),cos(angle),0)
   _beam(Vector3(0,9.8,-36)+radial*8.6,Vector3(0,11,-37.2)+radial*6.4,.15,IRON)
 for side in [-1,1]: _beam(Vector3(side*9,-3,-36),Vector3(side*7,11,-36),.8,IRON)
 if election==0:
  aerial=Node3D.new();scenery.add_child(aerial);aerial.position=DIAL+Vector3(0,0,-1.3)
  _prop(aerial,'drum',Vector3(0,.36,0),Vector3(1.65,.72,1.65),IRON);_prop(aerial,'box',Vector3(0,1.05,0),Vector3(.35,1.4,.35),BRASS)
  var glass:=_prop(aerial,'ring',Vector3(0,1.8,-.4),Vector3(1.1,.75,1.1),BRASS);glass.rotation.x=PI/2
  ray=_prop(aerial,'box',Vector3(0,1.77,-13.5),Vector3(.055,.055,25),FOAM,true)
  boat=Node3D.new();scenery.add_child(boat);boat.position=Vector3(14.4,-2.2,-57.6)
  _prop(boat,'drum',Vector3(0,0,0),Vector3(3.1,1.5,7.6),IRON);_prop(boat,'box',Vector3(0,1,0),Vector3(2.1,1.5,2.9),IVORY);_prop(boat,'box',Vector3(0,3,0),Vector3(.18,6,.18),BRASS);vessel_light=_prop(boat,'drum',Vector3(0,5.95,0),Vector3(.92,.8,.92),FOAM,true)
  _static('drum',GLASS+Vector3(1.1,.67,-.5),Vector3(.32,1.35,.32),BRASS);_static('box',GLASS+Vector3(1.1,1.4,-.5),Vector3(.48,.37,.92),IRON)
 else:
  _static('drum',DRUM+Vector3(0,.5,.9),Vector3(1.1,1.0,1.1),BRASS)
  for j in 5: _static('ring',DRUM+Vector3(0,.18+j*.17,.9),Vector3(.63,.65,.63),IRON if j%2==0 else BRASS)
  for p:Vector3 in CLEATS:
   _static('drum',p+Vector3(.78,.45,-.65),Vector3(.5,.9,.5),IVORY);_static('ring',p+Vector3(.78,.77,-.65),Vector3(.36,.7,.36),BRASS)
  wire=_prop(scenery,'box',Vector3.ZERO,Vector3.ONE,BRASS);wire.hide()
