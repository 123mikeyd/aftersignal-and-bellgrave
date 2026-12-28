extends Node3D
## Stage business on the shoulders of the playable road. The director owns all
## input, Kaya's marked escape routes, fights and save state. Nothing here can block a capsule.
const Heroes = preload("res://heroes.gd")
const Rivals = preload("res://rivals.gd")
const IRON="31414b"
const DARK="202630"
const BONE="f0dfb5"
const BRASS="d99a52"
const GOLD="ffcb79"
const COPPER="ae5942"
const BLUE="417da0"
const TEAL="46a6a1"
const LAMP="aaf6e2"
const RED="a84153"
const WINE="613d51"
const WOOD="84563f"
const SILVER="abbac1"
const INK="28263d"
const HERO_RIG_IDS=["asmongold","esfand","tectone","xqc","emiru","extraemily"]
var _ch:int
var _flags:Dictionary
var _index:=-1
var _clock:=0.0
var _slots:Array=[]
var _batch:Dictionary={}
var _meshes:Dictionary={}
var _scene:Dictionary={}
var _material:StandardMaterial3D

func setup(chapter:int,data:Dictionary,flags:Dictionary)->void:
 for node in get_children(): remove_child(node); node.free()
 _slots.clear(); _batch.clear(); _scene={}; _ch=chapter; _flags=flags; _clock=0; _index=-1
 for i in data.get("objectives",[]).size():
  var obj:Dictionary=data.objectives[i]
  var base:=_joint(self,"%02d %s"%[i+1,obj.label],obj.at)
  _scene={"base":base,"finished":false,"elapsed":0.,"approach":0.,"moving":[],"cast":[],"keys":{}}
  _slots.append(_scene)
  match chapter:
   0: _gate(i)
   1: _flood(i)
   2: _salt(i)
   3: _mime(i)
   4: _opera(i)
   5: _archive(i)
   6: _double(i)
   7: _crown(i)
 _flush()

func focus(index:int)->void:
 _index=index
 # The duel owns Mizkif until his surrender. Only then stage the chalk handoff.
 if _ch==3 and _slots.size()>2: _slots[2].keys.mime.visible=index>=2
 # Resume directly into the authored aftermath, without replaying past business.
 for i in mini(index,_slots.size()):
  if not _slots[i].finished:
   _slots[i].finished=true; _slots[i].elapsed=20.; _sample(i,Vector3.ZERO)

func cleared(index:int)->void:
 if index>=0 and index<_slots.size() and not _slots[index].finished:
  _slots[index].finished=true; _slots[index].elapsed=0.

func step(dt:float,player_pos:Vector3)->void:
 _clock+=maxf(dt,0.)
 for i in _slots.size():
  var sc:Dictionary=_slots[i]
  if sc.finished: sc.elapsed=minf(20.,sc.elapsed+maxf(dt,0.))
  if i==_index and player_pos.distance_squared_to(sc.base.position)<230.: sc.approach=minf(20.,sc.approach+maxf(dt,0.))
  if absf(sc.base.position.z-player_pos.z)<36. or i==_index: _sample(i,player_pos)

func _sample(i:int,player:Vector3)->void:
 var s:Dictionary=_slots[i]; var e:float=s.elapsed
 for m in s.moving:
  var u:=smoothstep(m[4],m[4]+m[5],e) if s.finished else 0.
  var n:Node3D=m[0]; n.set(m[1],m[2].lerp(m[3],u))
 for row in s.cast:
  var model:Node3D=row[0]; var act:String=row[2] if s.finished else row[1]
  if not model.visible: continue
  model.call("pose",act,fposmod(_clock*float(row[3])+float(row[4]),1.0))
 var k:Dictionary=s.keys
 match _ch*10+i:
  1: # Keep the pry blade under the iron while the guide rollers take the weight.
   k.sword.rotation.z=lerpf(-.39,.36,smoothstep(.04,1.18,e))+.012*sin(_clock*3.)*(1.-smoothstep(0.,1.,e))
   if is_inside_tree():
    for side in [-1,1]: _pry_grip(k.lud,k.sword,side)
  2:
   # Once the hatch is off camera, Kaya belongs to the marked escape route.
   # Walking back to Emily must not replay the handoff.
   if s.finished and _index>2 and player.z<s.base.position.z-13.: k["departed"]=true
   var dog:Node3D=k.dog; dog.visible=s.finished and e>.24 and not k.get("departed",false)
   if dog.visible: dog.call("pose","run" if e<1.7 else "light",fposmod(_clock*(1.5 if e<1.7 else .33),1.))
   # An offered sleeve, not the hero's combat stance.
   var nurse=k.nurse; nurse.pose("dodge",.45+.022*sin(_clock*.85));nurse.spine.rotation.z=-.10;nurse.spine.rotation.x=-.52;nurse.head.rotation.y=.08
   if is_inside_tree():
    var target:Vector3=k.dog.bones["Muzzle"].to_global(Vector3(0,-.04,-.24)) if dog.visible and e>1. else nurse.to_global(Vector3(.24,.66,-.47))
    nurse._reach(nurse.arm[1],nurse.elbow[1],nurse.hand[1],nurse.spine.to_local(target),Vector3(.9,-.2,.44),Basis.IDENTITY)
   k.sleeve.visible=e<1.88 and not k.get("departed",false);k.taken.visible=e>=1.88
  12:
   if s.finished:
    k.lift_feed.visible=_choice("power")==0;k.road_feed.visible=_choice("power")==1
  20:
   if k.has("lift"): k.lift.position.y=1.45+1.35*sin(_clock*.46)
   if k.has("lantern"): k.lantern.rotation.z=.09*sin(_clock*.89)
   if k.has("carry"):
    var progress:=smoothstep(.30,7.5,s.approach);var stride:=sin(progress*TAU*3.)
    k.carry.position=Vector3(-.89+progress*1.68,.44+progress*.70+.035*absf(stride),.39)
    for porter in k.porters:
     porter.get_node("LegL").rotation.x=.21*stride;porter.get_node("LegR").rotation.x=-.21*stride
  21:
   k.reel.rotation.z=-_clock*2.6 if i==_index and player.distance_to(s.base.position)<11. and not s.finished else -e*1.1
  31: k.leaf.rotation.z=.17+.025*sin(_clock*1.4)*(1.-smoothstep(0.,.9,e))
  42:
   if s.finished and _choice("record")==1: k.strip.scale.x=lerpf(1.,.025,smoothstep(.15,1.15,e))
  50:
   if k.has("cones"):
    for j in k.cones.size(): k.cones[j].scale=Vector3.ONE*(1.+.11*sin(_clock*4.3+j*2.7)*(1.-smoothstep(.0,1.,e)))
  52: k.spark.visible=not s.finished or e<.44; k.spark.scale.x=.75+.25*sin(_clock*17.)
  61: k.needle.rotation.z=lerpf(.84,-.66,clampf(.5+.29*sin(_clock*.53)+(.2 if i==_index else -.15),0,1))
  72:
   if s.finished:
    var ward:=_choice("transmission")==1; k.coil.scale.y=lerpf(1.,.18 if ward else .88,smoothstep(.12,1.5,e)); k.plugs.visible=ward; k.sea.visible=not ward

func _choice(key:String)->int:
 var v:Variant=_flags.get(key)
 return int(v) if typeof(v) in [TYPE_FLOAT,TYPE_INT] and v in [0,1] else -1

# Two-link reach measured against the existing jelly regent's arm bones.
# The sword, not a synchronized idle loop, determines where his palms go.
func _pry_grip(lud:Node3D,sword:Node3D,side:int)->void:
 var a:Node3D=lud.get("bones")["Arm"+str(side)];var b:Node3D=lud.get("bones")["Elbow"+str(side)]
 var dest:Vector3=sword.to_global(Vector3(-.63-side*.19,0,0));var v:Vector3=a.get_parent().to_local(dest)-a.position
 var axis:=v.normalized();var d:=clampf(v.length(),.05,.563);var pole:=Vector3(side,-.41,.35);var bend:=(pole-axis*pole.dot(axis)).normalized()
 var along:float=(.30*.30-.266*.266+d*d)/(2*d);var mid:=axis*along+bend*sqrt(maxf(0.,.09-along*along));var first:=Basis(Quaternion(Vector3.DOWN,mid.normalized()))
 a.basis=first;b.basis=first.transposed()*Basis(Quaternion(Vector3.DOWN,(axis*d-mid).normalized()))

func _joint(p:Node3D,title:String,at:=Vector3.ZERO)->Node3D:
 var n:=Node3D.new(); n.name=title.validate_node_name(); p.add_child(n); n.position=at; return n

# Place by world x and objective-relative z: keep authored furniture beside the
# actual action even when story.resolve_chapter moves its interaction point.
func _station(title:String,x:float,z:=0.)->Node3D:
 var base:Node3D=_scene.base
 return _joint(base,title,Vector3(x-base.position.x,0,z))

func _move(n:Node3D,field:String,to:Vector3,delay:=0.,duration:=1.)->void:
 _scene.moving.append([n,field,n.get(field),to,delay,duration])

func _shape(p:Node3D,kind:String,at:Vector3,size:Vector3,col:String,rot:=Basis.IDENTITY)->void:
 if not _batch.has(p): _batch[p]={}
 if not _batch[p].has(kind): _batch[p][kind]=[]
 _batch[p][kind].append([Transform3D(rot.scaled_local(size),at),Color(col)])

func _b(p:Node3D,x:float,y:float,z:float,w:float,h:float,d:float,c:String,roll:=0.)->void:
 _shape(p,"box",Vector3(x,y,z),Vector3(w,h,d),c,Basis(Vector3.BACK,roll))
func _oval(p:Node3D,x:float,y:float,z:float,w:float,h:float,d:float,c:String)->void:
 _shape(p,"oval",Vector3(x,y,z),Vector3(w,h,d),c)
func _dr(p:Node3D,x:float,y:float,z:float,w:float,h:float,d:float,c:String,kind:="tube",pitch:=0.)->void:
 _shape(p,kind,Vector3(x,y,z),Vector3(w,h,d),c,Basis(Vector3.RIGHT,pitch))
func _rod(p:Node3D,a:Vector3,b:Vector3,w:float,c:String,d:=0.)->void:
 var v:=b-a
 if v.length()<.001:return
 _shape(p,"box",(a+b)*.5,Vector3(w,v.length(),d if d>0 else w),c,Basis(Quaternion(Vector3.UP,v.normalized())))
func _wire(p:Node3D,points:Array,w:float,c:String)->void:
 for j in points.size()-1: _rod(p,points[j],points[j+1],w,c)
func _rim(p:Node3D,x:float,y:float,z:float,r:float,c:String,spokes:=0)->void:
 _dr(p,x,y,z,r*2.,r*2.,r*2.,c,"rim",PI*.5)
 for j in spokes:
  var a:=TAU*j/spokes
  _rod(p,Vector3(x,y,z),Vector3(x+r*.95*cos(a),y+r*.95*sin(a),z),maxf(.044,r*.085),c)
func _mesh(kind:String)->PrimitiveMesh:
 if _meshes.has(kind): return _meshes[kind]
 var m:PrimitiveMesh
 match kind:
  "box": m=BoxMesh.new()
  "oval":
   var o:=SphereMesh.new(); o.radius=.5;o.height=1.;o.radial_segments=12;o.rings=5;m=o
  "rim":
   var r:=TorusMesh.new();r.outer_radius=.5;r.inner_radius=.40;r.rings=24;r.ring_segments=6;m=r
  _:
   var c:=CylinderMesh.new();c.height=1.;c.radial_segments=12;c.rings=0;c.top_radius=.5;c.bottom_radius=.5
   if kind=="flare": c.top_radius=.5;c.bottom_radius=.17
   elif kind=="point": c.top_radius=0.;c.radial_segments=4
   elif kind=="cap": c.top_radius=.19
   m=c
 if not _material:
  _material=StandardMaterial3D.new();_material.vertex_color_use_as_albedo=true;_material.vertex_color_is_srgb=true;_material.roughness=.76
 m.material=_material;_meshes[kind]=m;return m
func _flush()->void:
 for p in _batch:
  for kind in _batch[p]:
   var arr:Array=_batch[p][kind];var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.use_colors=true;mm.mesh=_mesh(kind);mm.instance_count=arr.size()
   for j in arr.size(): mm.set_instance_transform(j,arr[j][0]);mm.set_instance_color(j,arr[j][1])
   var show:=MultiMeshInstance3D.new();show.multimesh=mm;p.add_child(show)
 _batch.clear()

func _actor(p:Node3D,id:String,at:Vector3,yaw:float,before:String,after:String,speed:=.44)->Node3D:
 var n=Heroes.new() if id in HERO_RIG_IDS else Rivals.new(); n.name=id.capitalize();p.add_child(n);n.position=at;n.rotation.y=yaw;n.setup(id);n.pose(before,.4)
 _scene.cast.append([n,before,after,speed,.13*_scene.cast.size()]);return n
func _glove(p:Node3D,x:float,y:float,z:float,col:String)->void:
 _oval(p,x,y,z,.25,.13,.33,col);_oval(p,x+.13,y+.012,z,.11,.09,.20,col)
 for j in 4: _oval(p,x-.085+j*.056,y,z+.16,.059,.08,.19-j*.012,col)
 _b(p,x,y+.015,z-.14,.28,.15,.075,BONE)
func _bed(p:Node3D)->void:
 _b(p,0,.69,0,1.13,.19,2.15,BONE);_b(p,0,.83,.17,1.16,.14,1.38,TEAL);_oval(p,0,.84,-.73,.85,.17,.47,BONE)
 for x in [-.66,.66]:
  _b(p,x,.67,0,.085,.09,2.74,SILVER)
  for z in [-.82,.82]: _rod(p,Vector3(x*.75,.12,z),Vector3(x,.66,-z),.059,IRON)
 for z in [-.21,.56]:_b(p,0,.917,z,1.19,.027,.09,WOOD);_b(p,.37,.937,z,.15,.035,.13,BRASS)
func _desk(p:Node3D,w:float,h:float,d:float)->void:
 _b(p,0,h,0,w,.14,d,WOOD);_b(p,0,h+.076,0,w*.96,.025,d*.91,IRON)
 for x in [-.41,.41]:
  for z in [-.35,.35]:_b(p,x*w,h*.49,z*d,.105,h,.12,BRASS)
func _horn(p:Node3D,r:float,c:String)->void:
 _dr(p,0,0,0,r*1.9,r*1.35,r*1.9,c,"flare",PI*.5);_dr(p,0,0,r*.68,r*1.56,.025,r*1.56,DARK,"tube",PI*.5);_oval(p,0,0,r*.70,r*.36,r*.36,.12,BRASS)
func _lantern(p:Node3D,x:float,y:float,z:float,lit:bool)->void:
 _dr(p,x,y,z,.49,.65,.49,LAMP if lit else "546470");_dr(p,x,y+.38,z,.73,.18,.73,IRON,"cap");_dr(p,x,y-.35,z,.62,.13,.62,BRASS)
 for j in 4:
  var a:=j*PI/2;_b(p,x+cos(a)*.24,y,z+sin(a)*.24,.037,.64,.037,IRON)
func _gate(i:int)->void:
 match i:
  0:
   var p:=_station("Ticket punch and torn roll",-4.7,1.92)
   _desk(p,1.83,.97,.80);_b(p,-.51,1.38,-.05,.61,.78,.52,BLUE);_b(p,-.51,1.43,.23,.46,.24,.045,DARK)
   var jaw:=_joint(p,"Jam freed",Vector3(-.5,1.70,.10));_b(jaw,.34,0,0,.82,.08,.16,BRASS,.21);_oval(jaw,.72,.09,0,.23,.21,.24,RED);_move(jaw,"rotation",Vector3(0,0,-.65))
   _b(p,.43,1.12,0,.51,.20,.48,BONE);_wire(p,[Vector3(-.53,1.37,.26),Vector3(-.54,1.23,.49),Vector3(-.65,.76,.65),Vector3(-.38,.38,.69)],.145,BONE)
   for n in 5:_b(p,.41,1.23+n*.018,.02-n*.05,.47,.014,.20,BONE,n*.035)
  1:
   var p:=_station("Counterweighted wicket",5.02,1.00)
   for x in [-1.36,1.36]:
    _b(p,x,1.74,0,.25,3.48,.52,IRON);_b(p,x,.18,0,.58,.36,.76,COPPER);_rim(p,x,3.31,.26,.24,BRASS,4)
   _b(p,0,3.49,0,3.12,.29,.58,BLUE);_b(p,0,3.48,.31,1.07,.11,.05,BONE)
   var leaf:=_joint(p,"Buckled lift leaf");for j in 9:_b(leaf,-1.12+j*.28,1.48+.025*j,0,.095,1.79,.18,SILVER,.025*(j-3))
   _b(leaf,0,.64,.01,2.58,.18,.30,IRON,.065);_b(leaf,0,2.39,.01,2.57,.23,.30,BLUE);_move(leaf,"position",Vector3(0,.79,0),.08,1.1)
   var blade:=_joint(p,"Sword used as a lifting bar",Vector3(-.13,1.00,.46));_scene.keys.sword=blade;blade.rotation.y=.38
   _b(blade,.48,0,0,1.35,.14,.115,SILVER);_b(blade,.51,.066,0,1.29,.027,.12,BONE);_b(blade,-.26,0,0,.086,.43,.14,BRASS);_b(blade,-.55,0,0,.51,.12,.13,WOOD);_oval(blade,-.84,0,0,.16,.19,.18,BRASS)
   _shape(blade,"point",Vector3(1.22,0,0),Vector3(.14,.21,.13),SILVER,Basis(Vector3.BACK,-PI/2));for j in 5:_b(blade,-.74+j*.08,0,0,.022,.127,.14,BRASS,.13)
   _dr(p,-.13,.47,.46,.44,.94,.44,COPPER,"cap");_dr(p,-.13,.97,.46,.46,.12,.46,IRON)
   var lud:=_actor(p,"ludwig",Vector3(-.87,0,.30),-2.83,"guard","guard");_scene.keys.lud=lud;lud.bones["Disk"].hide()
   for side in [-1,1]: _oval(lud.bones["Elbow"+str(side)],0,-.27,-.011,.19,.19,.20,BLUE)
  2:
   var p:=_station("Dry service tunnel",-4.85,-.92)
   for x in [-.97,.97]:_b(p,x,.72,-.31,.22,1.44,1.35,BLUE);_b(p,x,.12,.02,.32,.24,1.58,IRON)
   _b(p,0,1.51,-.32,2.17,.20,1.41,IRON);_b(p,0,.70,-1.02,1.83,1.4,.12,DARK)
   for x in [-1.02,1.02]:
    _b(p,x,.80,.42,.115,1.56,.115,BRASS);for j in 4:_dr(p,x,.25+j*.34,.48,.085,.040,.085,IRON,"tube",PI*.5)
   for j in 4:_b(p,0,1.65,-.86+j*.31,2.10,.083,.091,BLUE)
   _b(p,-.33,1.58,.45,.90,.16,.05,COPPER);for j in 4:_b(p,-.57+j*.15,1.58,.485,.075,.09,.026,BONE)
   var door:=_joint(p,"Louvered sliding hatch",Vector3(0,0,.32));_b(door,0,.76,0,1.76,1.32,.12,TEAL)
   for j in 5:_b(door,0,.41+j*.18,.073,1.31,.056,.052,IRON)
   _b(door,.63,.82,.14,.095,.37,.10,BRASS);_move(door,"position",Vector3(-1.67,0,.32),0,.72)
   var dog:=_actor(p,"kaya",Vector3(-.17,0,-.64),PI,"idle","idle");dog.hide();_scene.keys.dog=dog;_move(dog,"position",Vector3(-.06,0,1.62),.27,1.42);_move(dog,"rotation",Vector3(0,1.29,0),.84,.81)
   var nurse:=_actor(p,"extraemily",Vector3(-1.08,0,1.91),-1.74,"guard","idle");_scene.keys.nurse=nurse;nurse.grip.hide();nurse.off_grip.hide()
   var sleeve:=_joint(nurse.hand[1],"Glove offered palm down");_glove(sleeve,0,-.075,-.04,RED);_scene.keys.sleeve=sleeve;sleeve.hide()
   var taken:=_joint(dog.bones["Muzzle"],"Emily's glove",Vector3(0,-.11,-.23));taken.rotation.x=.85;_glove(taken,0,0,0,RED);_scene.keys.taken=taken;taken.hide()
   for j in 3: _b(p,-.30+j*.12,.028,.68,.045,.024,.38,BONE,j*.065)
  3:
   var p:=_station("Dry threshold and knocking rail",4.75,-1.)
   for n in 8:_b(p,0,.075,-1.1+n*.28,2.46,.15,.23,WOOD)
   for z in [-1.04,1.02]:_b(p,1.13,.84,z,.13,1.68,.13,IRON)
   _b(p,1.13,1.57,0,.13,.12,2.27,BRASS);_b(p,-.66,.54,-.91,.74,1.08,.20,BLUE);_rim(p,-.66,.65,-.75,.24,BRASS);_b(p,-.66,.95,-.78,.18,.21,.12,SILVER)
   # In the landing film the red glove is in Kaya's mouth, not on the boards.
   _lantern(p,.62,.61,-.97,true)
   var towel:=_joint(p,"Blanket folded back",Vector3(.12,.17,0));_b(towel,0,0,0,.72,.06,1.35,TEAL);_move(towel,"scale",Vector3(1.5,1,1.05))

# Municipal crew: short oilskins, peaked caps and numbered enamel armbands.
# Hands, elbows and planted boots are constructed around the job, not a T-pose.
func _crew(p:Node3D,at:Vector3,yaw:float,coat:String,job:String)->Node3D:
 var root:=_joint(p,job,at);root.rotation.y=yaw
 for s in [-1.,1.]:
  var leg:=_joint(root,"LegL" if s<0 else "LegR",Vector3(s*.105,.90,0));var z:float=s*.12;_oval(leg,s*.035,-.785,z-.075,.22,.23,.42,DARK)
  _rod(leg,Vector3(s*.035,-.71,z),Vector3(s*.05,-.36,z-.055),.15,IRON);_rod(leg,Vector3(s*.05,-.36,z-.055),Vector3.ZERO,.19,IRON)
 _dr(root,0,.89,0,.60,.39,.46,coat,"cap");_oval(root,0,1.19,-.035,.57,.70,.43,coat);_dr(root,0,1.48,-.05,.36,.115,.36,GOLD)
 _oval(root,0,1.65,-.068,.36,.43,.34,"b77c59");_oval(root,0,1.63,-.24,.10,.10,.11,"ce9371");_dr(root,0,1.83,-.05,.43,.16,.39,BLUE,"cap");_oval(root,0,1.79,-.18,.44,.055,.34,BLUE)
 _rod(root,Vector3(.20,1.44,-.095),Vector3(-.18,.95,-.20),.067,BONE);_b(root,-.185,.89,-.06,.23,.30,.29,WOOD)
 for s in [-1.,1.]:_oval(root,s*.076,1.69,-.209,.035,.048,.032,DARK);_oval(root,s*.176,1.65,-.062,.067,.086,.05,"ba8064")
 for s in [-1.,1.]:
  var a:=Vector3(s*.23,1.39,-.02); var b:=Vector3(s*.35,1.09,-.13);var end:=Vector3(s*.31,1.10,-.42)
  if job=="Post driver": end=Vector3(s*.28,1.36,-.33)
  elif job=="Street runner" and s<0: end=Vector3(-.48,1.55,-.40); b=Vector3(-.40,1.28,-.12)
  elif job=="Drain tender" and s>0: end=Vector3(.32,.98,-.52)
  _rod(root,a,b,.17,coat);_oval(root,b.x,b.y,b.z,.18,.18,.18,coat);_rod(root,b,end,.135,coat);_oval(root,end.x,end.y,end.z,.155,.14,.16,BONE)
 return root

func _flood(i:int)->void:
 match i:
  0:
   var p:=_station("Sling lift and load plate",5.53,-.56)
   _bed(p);for x in [-.89,.89]:
    _b(p,x,1.53,-.73,.12,3.06,.19,IRON);_rod(p,Vector3(x,2.89,-.7),Vector3(x*.70,.72,.56),.041,BRASS)
   _b(p,0,3.02,-.73,1.97,.12,.25,BLUE);_rim(p,0,2.83,-.61,.26,BRASS,4)
   _b(p,1.05,1.75,-.57,.87,.62,.12,BRASS);for j in 4:_oval(p,.79+j*.175,1.89,-.50,.085,.099,.05,IRON);_b(p,.79+j*.175,1.74,-.50,.10,.16,.05,IRON)
   _b(p,1.05,1.56,-.50,.62,.044,.045,BONE);_crew(p,Vector3(-1.23,0,.33),-1.27,TEAL,"Drain tender")
  1:
   var p:=_station("Live accumulator and empty rack",-5.43,-.40)
   var cart:=_joint(p,"Wheels unchocked");_b(cart,0,.43,0,1.75,.16,1.28,BLUE)
   for x in [-.65,.65]:
    for z in [-.59,.59]:_rim(cart,x,.28,z,.27,IRON,4)
   _b(cart,0,.90,0,1.36,.84,.96,TEAL)
   for j in 5:_b(cart,-.56+j*.28,.90,.50,.10,.69,.065,SILVER)
   for x in [-.47,.47]:_dr(cart,x,1.40,0,.22,.22,.22,BRASS);_dr(cart,x,1.56,0,.32,.10,.32,RED if x<0 else BLUE)
   _wire(cart,[Vector3(-.48,1.62,0),Vector3(-.12,1.82,.04),Vector3(.43,1.62,0)],.073,IRON);_move(cart,"position",Vector3(.42,0,.94),.10,1.3)
   for x in [-.77,.77]: _b(p,x,.89,-1.64,.15,1.79,.46,IRON)
   _b(p,0,.36,-1.64,1.67,.18,.70,COPPER);_b(p,0,1.69,-1.64,1.67,.16,.46,COPPER)
  2:
   var p:=_station("Fusible links and twin feeders",3.9,1.84)
   _b(p,0,.67,0,2.24,1.32,.52,BLUE);_b(p,0,1.01,.28,1.94,.46,.048,IRON)
   for j in 2:
    var x:float=(j-.5)*.91;_rim(p,x,1.02,.33,.19,BONE);_rod(p,Vector3(x,1.02,.35),Vector3(x+.10,1.12,.35),.026,RED)
    for y in [.30,.47,.64]:_b(p,x,y,.28,.52,.06,.04,SILVER)
    _dr(p,x,1.44,0,.31,.26,.31,BONE);_dr(p,x,1.62,0,.21,.16,.21,BRASS)
    _wire(p,[Vector3(x,1.72,0),Vector3(x*1.9,1.88,-.4),Vector3(x*2.4,.2,-.88),Vector3(x*2.4,.06,-1.53)],.073,COPPER)
   var strap:=_joint(p,"Fuse severed",Vector3(-.45,1.72,0));_b(strap,.42,0,0,.86,.06,.16,BRASS);_move(strap,"rotation",Vector3(0,0,-.82),0,.42)
   for j in 2:
    var glow:=_joint(p,"Welded contact",Vector3(-.455+j*.91,1.69,0));_oval(glow,0,0,0,.39,.16,.36,GOLD);_scene.keys["lift_feed" if j==0 else "road_feed"]=glow;glow.hide()

func _salt(i:int)->void:
 match i:
  0:
   var lit:=_choice("power")==1;var ax:float=_scene.base.position.x
   var p:=_station("Driver at the salt verge",clampf(ax+(-1.0 if ax<0 else 1.7),-6.0,6.),.90)
   var driver:=_crew(p,Vector3(0,0,0),.40 if lit else -.83,COPPER,"Post driver");_move(driver,"rotation",Vector3(0,2.83,0),.18,1.25)
   var lamp:=_joint(driver,"Hand lantern",Vector3(.28,1.09,-.36));lamp.scale=Vector3.ONE*.57;_lantern(lamp,0,0,0,not lit);_scene.keys.lantern=lamp
   for j in 4:
    var post:=_station("Road lamp %d"%j,7.8,.8-j*7.2);_b(post,0,1.53,0,.14,3.06,.14,IRON);_b(post,-.32,2.95,0,.80,.13,.13,IRON);_lantern(post,-.64,2.46,0,lit)
    if lit:
     var bulb:=OmniLight3D.new();post.add_child(bulb);bulb.position=Vector3(-.64,2.40,.22);bulb.light_color=Color("ffcc83");bulb.light_energy=2.8;bulb.omni_range=5.7
   # A cutaway landing at the far edge: the same bed travels by lift or by shoulder.
   var landing:=_station("Tenement exterior",-6.38,-12.40);landing.scale=Vector3.ONE*1.24;_b(landing,0,1.98,-1.11,2.66,3.96,.19,WOOD);_b(landing,0,4.03,-1.09,2.95,.25,.58,BLUE)
   for x in [-1.07,1.07]: _b(landing,x,1.91,-.72,.11,3.82,.15,IRON)
   var cradle:=_joint(landing,"Seven flights");cradle.scale=Vector3.ONE*.81;var litter:=_joint(cradle,"Strapped stretcher");litter.rotation.y=PI*.5;_bed(litter)
   if _choice("power")==0:
    _scene.keys.lift=cradle;_b(cradle,0,.12,0,2.71,.19,1.60,IRON);for x in [-1.22,1.22]:_b(cradle,x,1.51,0,.049,2.82,.05,BRASS)
   elif lit:
    for j in 6:_b(landing,-1.20+j*.43,.15+j*.15,.19,.46,.30+j*.30,1.37,IRON)
    cradle.rotation.z=.28;_scene.keys.carry=cradle;_scene.keys.porters=[]
    for x in [-1.07,1.07]:_scene.keys.porters.append(_crew(cradle,Vector3(x,0,.13),-1.53,TEAL,"Lift porter"))
    litter.position.y=.47
  1:
   var p:=_station("Field ribbon winder",5.43,.11);_desk(p,2.55,.94,1.06)
   _b(p,0,1.42,-.27,2.25,.88,.21,BLUE);var r:=_joint(p,"Take-up reel",Vector3(.57,1.64,-.04));_scene.keys.reel=r
   for side in [-1,1]:
    var hub=r if side==1 else _joint(p,"Supply reel",Vector3(-.62,1.64,-.04));_dr(hub,0,0,0,.77,.19,.77,INK,"tube",PI*.5);_rim(hub,0,0,.13,.43,BRASS,3);_dr(hub,0,0,.16,.18,.15,.18,SILVER,"tube",PI*.5)
   _b(p,-.045,1.27,.04,1.2,.065,.14,INK);_rod(r,Vector3.ZERO,Vector3(.14,.33,.19),.065,BRASS);_dr(r,.14,.33,.28,.12,.22,.12,RED,"tube",PI*.5)
   _wire(p,[Vector3(-.64,1.29,.07),Vector3(-.94,1.04,.44),Vector3(-.84,.59,.63),Vector3(-.48,.39,.67)],.12,INK)
  2:
   var p:=_station("Bell stair and familiar scent",-4.27,-1.32)
   for j in 4:_b(p,0,.092+j*.115,.68-j*.46,2.08,.18+j*.23,.48,WOOD)
   _b(p,-1.02,1.11,-.68,.13,2.22,.14,IRON);_rod(p,Vector3(-1.02,.56,1.06),Vector3(-1.02,1.94,-.72),.10,BRASS)
   _glove(p,-.65,.24,.70,BLUE);_rim(p,-.65,.20,.72,.19,BONE);_b(p,-.76,.23,.86,.13,.055,.41,BLUE,.35)
   var bell:=_joint(p,"Signal bell",Vector3(-.70,2.06,-.68));_b(p,-.81,2.20,-.69,.55,.09,.13,BRASS);_dr(bell,0,-.20,0,.52,.40,.52,BRASS,"cap");_oval(bell,0,-.42,0,.14,.14,.14,IRON);_move(bell,"rotation",Vector3(0,0,.48),0,.46)

func _mime(i:int)->void:
 match i:
  0:
   var p:=_station("Pivoted evacuation arrow",-5.25,1.18);_b(p,0,1.18,0,.17,2.36,.16,WOOD);_dr(p,0,.16,0,.64,.32,.62,IRON,"cap")
   var a:=_joint(p,"Reversible sign",Vector3(0,1.91,0));_b(a,0,0,0,1.59,.35,.16,BLUE);_b(a,.72,.125,0,.56,.17,.18,BLUE,-.55);_b(a,.72,-.125,0,.56,.17,.18,BLUE,.55)
   for z in [-.10,.10]:_b(a,0,0,z,1.15,.05,.04,BONE);_b(a,.48,.09,z,.31,.06,.04,BONE,-.54);_b(a,.48,-.09,z,.31,.06,.04,BONE,.54)
   _move(a,"rotation",Vector3(0,PI,0),0,.96)
   for j in 5:_oval(p,-.85+(j%2)*.18,.021,.36-j*.36,.16,.021,.31,BONE)
  1:
   var p:=_station("Unhung stage door",3.75,2.46);var leaf:=_joint(p,"Loose leaf on trestles",Vector3(.20,.32,0));_scene.keys.leaf=leaf
   _b(leaf,0,1.23,-.1,1.90,2.46,.20,WINE);for x in [-.77,.77]:_b(leaf,x,1.24,.03,.14,2.31,.12,BRASS)
   for y in [.23,1.14,2.24]:_b(leaf,0,y,.04,1.65,.12,.12,BRASS)
   _oval(leaf,-.63,1.19,.18,.18,.18,.22,BONE);for x in [-.8,.8]:_rod(p,Vector3(x,.03,.68),Vector3(x,.83,-.1),.14,WOOD)
   for j in 7:_b(p,-1.1+j*.33,.022,.95,.19,.026,.07,BONE)
  2:
   var p:=_station("Mime's pictogram slate",4.86,-.44);_b(p,0,1.10,-.38,2.46,2.13,.18,INK);_b(p,0,.20,-.19,2.60,.13,.50,WOOD)
   for x in [-1.26,1.26]:_b(p,x,1.11,-.38,.14,2.22,.29,COPPER)
   _b(p,-.81,1.60,-.25,.57,.06,.05,BONE);for j in 4:_rod(p,Vector3(-1.04+.11*j,1.59,-.24),Vector3(-.87+.07*j,1.06,-.24),.043,BONE)
   for j in 4:_rod(p,Vector3(-.26,1.02,-.24),Vector3(.40-.052*j,1.70-.15*j,-.24),.055,BONE)
   for y in [1.04,1.39]:_b(p,.75,y,-.24,.40,.043,.045,BONE);for x in [.55,.95]:_b(p,x,1.21,-.24,.044,.36,.045,BONE)
   var mime:=_actor(p,"mizkif",Vector3(-1.16,0,.68),-2.52,"guard","idle");mime.hide();_scene.keys.mime=mime;var chalk:=_joint(mime.bones["Elbow1"],"Chalk stub",Vector3(0,-.31,-.045));_b(chalk,0,0,0,.078,.25,.076,BONE,.30);_move(chalk,"scale",Vector3.ONE*.03,0,.24)

func _opera(i:int)->void:
 match i:
  0:
   # The existing call desk stays put. A three-panel dust cover actually
   # withdraws from its silver, collecting in pleats on the side rail.
   var p:=_station("Dressing mirror dust blind",6.6,-1.0);var blind:=_joint(p,"Drawn velvet",Vector3(-.91,1.37,-.16))
   for j in 9:_b(blind,.102+j*.203,.52+sin(j*1.3)*.029,.033*cos(j*PI),.21,1.02,.11,RED if j%2 else WINE);_b(blind,.102+j*.203,.047,.033*cos(j*PI)+.061,.21,.051,.04,BRASS)
   _move(blind,"scale",Vector3(.13,.99,1),0,1.05);_b(p,0,2.51,-.18,2.09,.08,.10,BRASS)
   var tray:=_station("Makeup stool",4.99,1.13);_dr(tray,0,.53,0,.74,.17,.63,WINE);_dr(tray,0,.27,0,.17,.49,.17,BRASS);_dr(tray,0,.07,0,.64,.10,.56,IRON);_oval(tray,-.17,.67,0,.25,.09,.19,BONE);_rim(tray,.16,.71,0,.155,BRASS)
  1:
   var p:=_station("Winged looking-glass screens",-4.13,.24)
   for side in [-1.,1.]:
    var wing:=_joint(p,"Hinged silver fan",Vector3(side*.18,.20,0));wing.rotation.y=side*.22
    for j in 5:
     var a:float=side*(.17+j*.165);var length:=2.36-j*.15;var dst:=Vector3(sin(a)*length,cos(a)*length,0)
     _rod(wing,Vector3.ZERO,dst,.18+(j%2)*.06,TEAL if j%2 else SILVER,.11);_oval(wing,dst.x,dst.y,0,.24,.36,.14,BONE);_rod(wing,Vector3.ZERO,dst*.80+Vector3(0,0,.065),.044,BRASS)
    _move(wing,"rotation",Vector3(0,side*.92,-side*.12),0,1.32)
   _dr(p,0,.15,0,1.85,.28,1.13,WINE,"cap");_oval(p,0,.52,.16,.49,.77,.28,BRASS)
  2:
   var p:=_station("Glass copy press and washing bath",4.94,-.37);_desk(p,2.86,1.03,1.21)
   for x in [-.93,.93]:_b(p,x,1.68,-.31,.14,1.17,.18,BRASS)
   _b(p,0,2.22,-.31,2.10,.18,.26,WOOD);var sheet:=_joint(p,"Numbered voice strip",Vector3(-.01,1.65,-.28));_scene.keys.strip=sheet
   _b(sheet,0,0,0,1.66,.85,.067,BLUE);for j in 18:_b(sheet,-.74+j*.085,.07,.04,.040,.10+absf(sin(j*1.75))*.45,.025,BONE)
   for j in 6:_b(sheet,-.67+j*.25,-.30,.043,.13,.06,.028,GOLD)
   _dr(p,.78,1.20,.14,.79,.23,.63,BRASS,"flare");_dr(p,.78,1.32,.14,.68,.027,.52,TEAL);_b(p,.83,1.37,.19,.25,.09,.16,BONE,.13)
   var handle:=_joint(p,"Press arm",Vector3(-.94,1.26,.12));_b(handle,0,.29,0,.10,.69,.10,COPPER);_oval(handle,0,.65,0,.19,.17,.19,RED);_move(handle,"rotation",Vector3(.96,0,0),0,.61)

func _archive(i:int)->void:
 match i:
  0:
   if _choice("record")==1:
    var p:=_station("Wet street atlas and paired runners",-5.32,.32);_desk(p,2.18,1.02,1.08)
    var map:=_joint(p,"Concertina atlas",Vector3(0,1.60,-.19));map.rotation.x=-.23;_b(map,0,0,0,2.06,1.13,.09,BONE)
    for j in 5:_b(map,-.80+j*.40,.025,.055,.055,1.01,.03,BLUE,.16 if j%2 else -.13)
    for j in 3:_b(map,0,-.37+j*.33,.062,1.93,.046,.032,RED,.045*j)
    for j in 9:_b(map,-.78+j*.18,-.15+sin(j)*.24,.068,.084,.115,.038,WOOD)
    for j in 2:
     var runner:=_crew(p,Vector3(-1.39+j*2.69,0,.62),-1.9 if j==0 else 1.65,RED if j==0 else TEAL,"Street runner");_move(runner,"rotation",Vector3(0,-.36 if j==0 else .45,0),.20+j*.28,.88)
   else:
    var p:=_station("Voice shelf repeater",5.03 if _choice("record")==0 else 4.14,-.43);var mouths:Array=[];_scene.keys.cones=mouths
    for x in [-1.15,1.15]:_b(p,x,1.13,-.29,.16,2.26,.63,IRON)
    for y in [.17,1.06,2.07]:_b(p,0,y,-.26,2.45,.13,.86,WOOD)
    for j in 4:
     var x:float=-.72+(j%2)*1.42;var y:float=.64+floorf(j*.5)*.94
     var m:=_joint(p,"Caller diaphragm",Vector3(x,y,.14));_horn(m,.42,BRASS);mouths.append(m);_b(p,x,y-.38,.20,.34,.11,.055,BONE);for h in 3:_b(p,x-.092+h*.083,y-.38,.236,.028,.077,.02,INK)
    _crew(p,Vector3(-1.46,0,.37),-1.91,WINE,"Index clerk")
  1:
   # Under the dry lip of the existing reading stand, not a second lectern.
   var p:=_station("Copy under the drip hood",-5.8,0.);for x in [-.99,.99]:_b(p,x,2.09,-.43,.10,1.12,.10,BRASS)
   _b(p,0,2.66,-.19,2.25,.14,1.35,BLUE);_b(p,0,2.56,.49,2.25,.14,.09,COPPER)
   var glass:=_joint(p,"Dry archive plate",Vector3(.23,1.75,.55));_b(glass,0,0,0,1.20,.065,.67,TEAL);_b(glass,0,.04,-.1,1.03,.025,.35,BONE);_move(glass,"position",Vector3(0,1.77,-.13),0,.70)
   for j in 4:_b(glass,-.37+j*.24,.058,-.11,.09,.016,.22,BLUE)
   var pot:=_station("Broken-handled mug",-4.39,.67);_dr(pot,0,.50,0,.63,.95,.63,WOOD);_dr(pot,0,1.09,0,.29,.23,.29,RED);_dr(pot,0,1.213,0,.23,.018,.23,INK);_b(pot,.17,1.13,0,.085,.05,.055,BRASS)
  2:
   var p:=_station("Master coil and earthing shoe",3.75,2.70)
   _b(p,0,.19,0,2.04,.38,1.56,IRON);_dr(p,0,1.37,0,.58,2.38,.58,BONE)
   for j in 8:_dr(p,0,.60+j*.25,0,1.15-.04*j,.12,1.15-.04*j,COPPER);_dr(p,0,.65+j*.25,0,.83,.045,.83,BRASS)
   _oval(p,0,2.72,0,.73,.56,.73,SILVER);_rod(p,Vector3(-.80,.38,.04),Vector3(-.80,2.26,.04),.13,BRASS)
   var fork:=_joint(p,"Grounding jaw",Vector3(-.80,2.25,.04));_rod(fork,Vector3.ZERO,Vector3(.22,.55,0),.115,SILVER);_move(fork,"rotation",Vector3(0,0,-.87),0,.41)
   var zap:=_joint(p,"Trapped discharge",Vector3(-.74,2.63,.1));_scene.keys.spark=zap;_wire(zap,[Vector3.ZERO,Vector3(.30,.16,0),Vector3(.22,-.09,0),Vector3(.66,.08,0)],.073,LAMP)

func _double(i:int)->void:
 match i:
  0:
   var p:=_station("Gloves on the waiting bench",-5.22,0.);_glove(p,-.43,.88,.07,RED);_glove(p,.32,.88,.15,BLUE)
   var bag:=_joint(p,"Half packed crossing bag",Vector3(1.12,.85,0));_oval(bag,0,.23,0,.54,.45,.46,WOOD);_rim(bag,0,.46,0,.146,BRASS);_b(bag,0,.24,.22,.14,.32,.04,BONE)
   var porter:=_crew(p,Vector3(1.60,0,.68),1.23,BLUE,"Door keeper");_move(porter,"rotation",Vector3(0,2.49,0),0,.8)
  1:
   var p:=_station("Needle circuit and dead switch",5.7,-.40);_b(p,0,1.05,-.12,1.60,2.10,.69,BLUE);_b(p,0,1.40,.25,1.42,1.19,.11,IRON);_dr(p,0,1.45,.33,1.10,.11,1.10,BONE,"tube",PI*.5)
   for j in 11:
    var a:=.23+j*.267;_rod(p,Vector3(cos(a)*.43,1.45+sin(a)*.43,.402),Vector3(cos(a)*.50,1.45+sin(a)*.50,.402),.027,RED if j<3 else INK)
   var arm:=_joint(p,"Live needle",Vector3(0,1.45,.422));_scene.keys.needle=arm;_b(arm,0,.19,0,.04,.45,.035,RED);_oval(arm,0,0,.03,.116,.116,.054,IRON)
   _b(p,0,.65,.26,.62,.28,.14,DARK);_b(p,0,.49,.41,.30,.31,.12,COPPER);_wire(p,[Vector3(.57,.24,.19),Vector3(.72,.06,.56),Vector3(.96,.044,1.70),Vector3(.34,.044,2.33)],.072,BRASS)
  2:
   var p:=_station("Refugee crossing behind the gasket",-4.08,-.62)
   for x in [-1.35,1.35]:_b(p,x,1.57,-.57,.25,3.14,.48,IRON);_b(p,x,1.54,-.28,.12,2.96,.16,TEAL)
   _b(p,0,3.13,-.56,2.96,.24,.47,BLUE);_b(p,0,.09,-.55,2.85,.18,1.15,IRON)
   var leaf:=_joint(p,"Flexible gasket",Vector3(-1.28,.16,-.49));for j in 8:_oval(leaf,.16+j*.313,1.33,-.02*cos(j),.45,2.78-.09*cos(j*1.24),.30,"556fa1" if j%2 else "52618d")
   _move(leaf,"scale",Vector3(.20,1,1),.18,1.19)
   for j in 2:
    var runner:=_crew(p,Vector3(-.60+j*1.22,0,-1.09-j*.47),PI-.19*j,TEAL if j==0 else RED,"Crossing steward");_move(runner,"position",runner.position+Vector3(.16,0,2.11),.64+j*.29,1.49)
   for j in 2:_oval(p,-.39+j*.47,.016,.72,.24,.02,.52,INK)

func _crown(i:int)->void:
 match i:
  0:
   var p:=_station("Automatic bulletin manifold",4.46,-.20);_b(p,0,.61,0,2.52,1.22,1.04,BLUE);_b(p,0,1.25,0,2.65,.14,1.17,BRASS)
   for j in 3:
    var x:float=(j-1)*.80;var y:float=2.38-.38*absf(j-1);_dr(p,x,(y+1.3)*.5,-.13,.17,y-1.30,.17,SILVER);var throat:=_joint(p,"Bulletin throat",Vector3(x,y,-.03));throat.rotation.y=(j-1)*.27;_horn(throat,.47,BRASS);_move(throat,"rotation",Vector3(.71,throat.rotation.y,0),.10*j,.9)
    for n in 5:_b(p,x,.44+n*.12,.55,.52,.048,.05,IRON)
  1:
   var p:=_station("All-clear card carriage",-6.70,-2.3);var card:=_joint(p,"Punch card",Vector3(0,1.46,.77));card.rotation.x=-.50
   _b(card,0,.19,0,.81,.54,.047,BONE);for j in 7:
    for r in 3:
     if (j+2*r)%4!=0:_b(card,-.30+j*.10,.12+r*.10,.03,.055,.062,.018,INK)
   _move(card,"position",Vector3(.10,1.82,1.01),0,.68);_move(card,"rotation",Vector3(-.30,1.98,.14),.44,.94)
   var bin:=_station("Spoiled bulletin basket",-5.11,-1.97);_dr(bin,0,.43,0,.90,.86,.75,IRON,"flare");for j in 5:_b(bin,-.26+j*.13,.86+.05*sin(j),0,.18,.15,.46,BONE,j*.19)
  2:
   var p:=_station("Crown winding bench",3.54,-.28);_desk(p,3.02,1.09,1.43)
   var coil:=_joint(p,"Recoverable copper",Vector3(-.52,1.17,0));_scene.keys.coil=coil;_dr(coil,0,.43,0,.39,.86,.39,IRON)
   for j in 7:_dr(coil,0,.09+j*.13,0,1.06,.11,1.06,BRASS if j%2 else COPPER)
   for j in 6:
    var a:=j*TAU/6;_rod(coil,Vector3(.44*cos(a),.87,.44*sin(a)),Vector3(.62*cos(a),1.29,.62*sin(a)),.085,BRASS);_oval(coil,.62*cos(a),1.31,.62*sin(a),.13,.15,.13,GOLD)
   _b(p,.75,1.63,-.17,1.12,.99,.32,BLUE)
   var plugs:=_joint(p,"Ward reply jumpers",Vector3(.75,1.65,.04));_scene.keys.plugs=plugs;plugs.hide()
   for j in 4:
    var x:float=-.39+j*.26;_rim(p,.75+x,1.76,.025,.093,BRASS);_wire(plugs,[Vector3(x,.11,.02),Vector3(x,.03,.23),Vector3(x-.05,-.28,.16),Vector3(x-.05,-.33,.0)],.052,TEAL if j%2 else RED)
   var sea:=_joint(p,"Marine signal lamp",Vector3(.75,2.30,-.14));_scene.keys.sea=sea;_lantern(sea,0,.2,0,true);sea.scale=Vector3.ONE*.54;sea.hide()


