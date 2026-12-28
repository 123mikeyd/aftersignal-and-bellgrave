extends Node3D
const Land=preload("res://wilds.gd")
const Lore=preload("res://dominion.gd")
const Town=preload("res://settlements.gd")
const Signs=preload("res://roadmarks.gd")
const GATE_NAMES=["Arrears","Briar Abbey","Bell Bridge","Royal Keep","Salt Below"]
var g
var w
var forest
var mist=preload("res://weather.gd").new()
var horse
var chunks={}
# Site scenery is bounded (25 sites). Keep it owned by this frontier, not the save.
var scenery={}
var altars={}
var ambush=[]
var raid=-1
var cursor=12
var current=-1
const ALTARS=[12,1,5,9,17,23]
var nodes={}
var deposit=-1
func vein(i):
 var p=w.site(w.TOWNS[int(i/4)])
 return p+Vector3.RIGHT.rotated(Vector3.UP,PI/4+(i%4)*PI/2)*46
func scan():
 deposit=-1
 for i in 64:
  var d=vein(i).distance_to(w.at)
  if d<78 and not nodes.has(i):
   var ore=preload("res://industry.gd").new()
   ore.kind=1+i%4
   nodes[i]=put(ore,floor_at(vein(i)),self)
   if w.harvest.has(i):ore.exhaust()
  if d>105 and nodes.has(i):
   nodes[i].queue_free()
   nodes.erase(i)
  if d<3.5 and not w.harvest.has(i):deposit=i
var witness
var chapel
var vow_key=""
func route_story():
 var id=w.active_thread
 var state=str([id,w.quest_step,w.chapter()])
 if state!=vow_key:
  if is_instance_valid(witness):witness.queue_free()
  if is_instance_valid(chapel):chapel.queue_free()
  witness=null
  chapel=null
  vow_key=state
  if id<0:return
  var p=w.site(w.town_for(id))+Vector3(-4.9,0,4.9)
  witness=preload("res://pilgrim.gd").new()
  witness.kind=id
  put(witness,floor_at(p),self)
  if w.quest_step==1:
   chapel=preload("res://chapels.gd").new()
   chapel.kind=id
   chapel.chapter=w.threads[id]
   put(chapel,floor_at(w.shrine_for(w.chapter())),self)
   chapel.fit(Land.height)
 if id<0:return
 var delta=w.at-w.site(w.town_for(id))-Vector3(-4.9,0,4.9)
 witness.visible=delta.length()<80
 if witness.visible:
  witness.rotation.y=atan2(-delta.x,-delta.z)
  witness.animate("idle",fmod(g.clock,1),g.clock)
 if w.quest_step!=1 or w.arena or w.chapter() in w.recovered:return
 if w.at.distance_to(w.shrine_for(w.chapter()))<17:
  clear_foes()
  w.hunt_fight()
  var guardian=preload("res://pilgrim.gd").new()
  guardian.kind=4 if w.threads[id]==3 else 3
  g.scene.add_child(guardian)
  g.actors.append(guardian)
  g.music.scene(1,true)
  g.music.play("roar")
func story_target():
 if w.active_thread<0:return Vector3.ZERO
 if w.quest_step==1:return w.shrine_for(w.chapter())
 return w.site(w.town_for(w.active_thread))+Vector3(-4.9,0,4.9)
var speaker=-1
var interval=0.0
var grave
var weather
var light
var flash=0.0
var water=0.0
func floor_at(pos):return pos+Vector3.UP*Land.height(pos.x,pos.z)
func put(n,p,parent):
 parent.add_child(n)
 n.position=p
 return n
func signpost(i,p,parent):
 var marker=Signs.new()
 marker.kind=i
 return put(marker,p,parent)
func init(game):
 g=game
 w=g.w
 add_child(Land.new())
 add_child(preload("res://vistas.gd").new())
 forest=preload("res://groves.gd").new()
 add_child(forest)
 add_child(mist)
 forest.plant(Land.height)
 horse=preload("res://steed.gd").new()
 add_child(horse)
 horse.visible=false
 for i in 25:
  if i%5!=4:ambush.append(w.site(i)+Vector3.RIGHT*100)
  if i<20:ambush.append(w.site(i)+Vector3.BACK*100)
 if w.lost>0 and w.lost_zone==-2:
  grave=preload("res://props.gd").new()
  grave.kind=5
  put(grave,floor_at(w.grave),self)
 weather=get_viewport().world_3d.environment
 light=g.scene.find_child("CelestialKey",true,false)
 # Bake procedural geometry during world entry, before the first playable frame.
 for i in 25:stage(i)
 warm(preload("res://industry.gd"),range(1,5))
 warm(preload("res://hunt.gd"),range(3))
 warm(preload("res://monsters.gd"),range(3))
 warm(preload("res://behemoths.gd"),range(w.LAIRS.size()))
 stream()
func warm(factory,kinds):
 # _ready populates each script's shared mesh library. Never reuse live rigs.
 for k in kinds:
  var model=factory.new()
  model.kind=k
  model.hide()
  add_child(model)
  model.free()
func town_kind(q):return posmod(q+1,4)
func stage(i):
 var node=Node3D.new()
 node.hide()
 node.process_mode=Node.PROCESS_MODE_DISABLED
 scenery[i]=put(node,floor_at(w.site(i)),self)
 var q=w.TOWNS.find(i)
 if q>=0:
  var town=Town.new()
  town.kind=town_kind(q)
  node.add_child(town)
  var npc=preload("res://heralds.gd").new()
  npc.kind=Lore.CONTRACTS[q][5]
  npc.rotation.y=PI
  put(npc,Vector3(-3,0,0),node)
  signpost(5,Vector3(4,0,-4),node)
  signpost(6,Vector3(3,0,4),node)
  if i in ALTARS:
   var altar=preload("res://altar.gd").new()
   altar.kind=ALTARS.find(i)
   put(altar,Vector3(-2,0,8),node)
   altars[i]=altar
  var smith=preload("res://industry.gd").new()
  smith.kind=0
  put(smith,Vector3(7,0,0),node)
  var trader=preload("res://industry.gd").new()
  trader.kind=5
  put(trader,Vector3(-7,0,0),node)
  if i==12:
   var ship=preload("res://winterprops.gd").new()
   ship.kind=5
   put(ship,Vector3(0,0,-7),node)
  var stairs=preload("res://cryptmarks.gd").new()
  stairs.kind=0
  put(stairs,Vector3(-5.5,0,-5.5),node)
 elif i in w.GATES:signpost(w.GATES.find(i),Vector3.ZERO,node)
 else:
  var pit=preload("res://holdfast.gd").new()
  pit.kind=w.LAIRS.find(i)
  node.add_child(pit)
func create(i):
 var node=scenery[i]
 chunks[i]=node
 node.process_mode=Node.PROCESS_MODE_INHERIT
 node.show()
 if altars.has(i) and altars[i].kind in w.insignia:altars[i].consecrate()
 var lair=w.LAIRS.find(i)
 if lair>=0:
  if lair not in w.conquered and not node.has_node("Titan"):
   var titan=preload("res://behemoths.gd").new()
   titan.kind=lair
   titan.name="Titan"
   node.add_child(titan)
   titan.rotation.y=PI
   titan.animate("idle",0,0)
func stream():
 var nearest=INF
 var site=-1
 w.obstacles.clear()
 for i in 25:
  var d=w.site(i).distance_to(w.at)
  if d<nearest:nearest=d;site=i
  if d<284 and not chunks.has(i):create(i)
  if d>345 and chunks.has(i):
   chunks[i].hide()
   chunks[i].process_mode=Node.PROCESS_MODE_DISABLED
   chunks.erase(i)
  if d<48 and i in w.TOWNS:
   for col in Town.solids(town_kind(w.TOWNS.find(i))):w.obstacles.append(w.site(i)+col)
 current=site if nearest<31 else -1
 if current>=0 and current not in w.visited:
  w.visited.append(current)
  g.banner=2.4
  if current in w.TOWNS:w.posted=current
  g.save_game()
 if w.dead:return
 scan()
 route_story()
 if current in w.LAIRS and nearest<18 and not w.arena:
  var k=w.LAIRS.find(current)
  if k not in w.conquered:
   clear_foes()
   w.engage(k,w.site(current))
   var n=chunks[current].get_node("Titan")
   n.reparent(g.scene)
   g.actors.append(n)
   g.music.scene(2,true)
   g.music.play("roar")
   g.life=0.0
 if w.arena:return
 if raid>=0:
  if w.closest(1000)==null:
   if not raid in w.cleansed:
    w.cleansed.append(raid)
    w.coins+=60
    g.notify("Road secured   /   +60 ash")
    g.save_game()
   raid=-1
  elif ambush[raid].distance_to(w.at)>46:clear_foes()
 if raid<0:
  for i in ambush.size():
   if i in w.cleansed or ambush[i].distance_to(w.at)>36:continue
   clear_foes()
   raid=i
   for j in 2+i%3:
    var k=(i+j)%3
    w.spawn(k,ambush[i]+Vector3.RIGHT.rotated(Vector3.UP,2*j)*4)
    var monster=preload("res://hunt.gd").new() if (i+j)%2 else preload("res://monsters.gd").new()
    monster.kind=k
    g.scene.add_child(monster)
    g.actors.append(monster)
   break
func clear_foes():
 raid=-1
 w.focus=null
 w.ally_enemy=null
 for n in g.actors:n.queue_free()
 g.actors.clear()
 w.foes.clear()
 w.shots.clear()
 w.marks.clear()
func advance(dt):
 interval-=dt
 if interval<=0:
  interval=0.13
  stream()
func render():
 forest.eye=floor_at(w.at)
 mist.update(forest.eye,w.time)
 if weather:
  weather.fog_density=0.0023
  var day=0.5+0.5*cos(w.time*TAU/780.0)
  weather.fog_light_color=Color("4d5879").lerp(Color("d8b99b"),day)
  if light:
   light.light_energy=0.77+2.51*day
   light.light_color=Color("93aeed").lerp(Color("ffe1af"),day)
 horse.visible=w.mounted and not w.dead
 if horse.visible:
  horse.position=floor_at(w.at)
  horse.rotation.y=g.avatar.rotation.y
  horse.animate(w.gallop,g.clock)
  g.avatar.animate("idle",0,g.clock)
  g.avatar.ride()
  g.avatar.position=horse.to_global(horse.seat())-Vector3.UP*0.92
 if current in w.LAIRS and not w.arena and chunks.has(current):
  var n=chunks[current].get_node_or_null("Titan")
  if n:n.animate("idle",fmod(g.clock,1),g.clock)
func prompt():
 if w.dead or w.arena:return ""
 if w.active_thread>=0 and w.at.distance_to(story_target())<3.7:
  if w.quest_step==1 and w.chapter() in w.recovered:return "Witness the memory"
  if w.quest_step!=1:return "Meet  ·  "+w.PILGRIMS[w.active_thread]
 if is_instance_valid(grave) and w.grave.distance_to(w.at)<3:return "Recover ash"
 if deposit>=0:return "Gather  ·  "+w.MATERIALS[deposit%4]
 if current<0:return ""
 var p=w.at-w.site(current)
 if current==12 and p.distance_to(Vector3(0,0,-7))<3:return "Sail to the Long Winter"
 if current in w.GATES and p.length()<5:return "Enter  ·  "+GATE_NAMES[w.GATES.find(current)]
 if not current in w.TOWNS:return ""
 if current in ALTARS and p.distance_to(Vector3(-2,0,8))<2.65:return ("Swear  ·  " if ALTARS.find(current) in w.insignia else "Trial  ·  ")+g.Book.NAMES[ALTARS.find(current)]
 if p.distance_to(Vector3(7,0,0))<2.65:return "Visit Ysabel’s forge"
 if p.distance_to(Vector3(-7,0,0))<2.35:return "Trade  ·  50 ash for mixed ore"
 if p.distance_to(Vector3(-5.5,0,-5.5))<3.1:return "Descend  ·  "+g.Relics.NAMES[w.TOWNS.find(current)]
 if p.distance_to(Vector3(-3,0,0))<3.4:return "Talk  ·  "+Lore.CONTRACTS[w.TOWNS.find(current)][1]
 if p.distance_to(Vector3(4,0,-4))<3.5:return "Inspect the reliquary"
 if p.distance_to(Vector3(3,0,4))<3.5:return "Rest at the lantern"
 return ""
func use():
 var tip=prompt()
 if tip=="":return
 w.mounted=false
 if tip.begins_with("Trial"):
  w.posted=current
  w.duel(ALTARS.find(current))
  g.build()
  g.dialogue("ritual","",[""])
 elif tip.begins_with("Swear"):
  w.profess(ALTARS.find(current))
  g.notify(g.Book.NAMES[w.order_id])
 elif tip.begins_with("Gather"):
  if deposit<0 or w.harvest.has(deposit):return
  w.harvest[deposit]=true
  w.stock[deposit%4]+=5
  nodes[deposit].exhaust()
  g.notify("+5 "+w.MATERIALS[deposit%4])
  deposit=-1
  g.music.play("open")
 elif tip.begins_with("Trade"):
  if w.coins<50:g.notify("Requires 50 ash");return
  w.coins-=50
  for i in 4:w.stock[i]+=2
  g.notify("Received two of each material")
  g.music.play("select")
 elif tip.begins_with("Visit"):g.open_smith()
 elif tip.begins_with("Sail"):
  w.sail()
  g.build()
  if -1 not in w.winter_seen:
   w.winter_seen.append(-1)
   g.dialogue("voyage","",[""])
  else:g.dialogue("read","The Long Winter",g.cityview.BOOK.INTRO)
 elif tip.begins_with("Meet") or tip.begins_with("Witness"):
  g.testimony()
 elif tip.begins_with("Recover"):
  w.recover()
  grave.queue_free()
  grave=null
  g.notify("Ash reclaimed")
 elif tip.begins_with("Descend"):
  w.descend(w.TOWNS.find(current))
  g.build()
  g.dialogue("read",g.Relics.NAMES[w.vault],[g.Relics.TALES[w.vault],"Find the key, then face the keeper in the north. Tab opens the survey."])
 elif current in w.GATES:
  var z=w.GATES.find(current)
  if z==2 and not w.cleared[1]:g.notify("Defeat the Abbess to unseal the bridge.");return
  if z==2 and not w.tides.get('escaped',false) and 4 not in w.camps:g.flood();return
  if z==1 and not w.cleared[0]:g.notify("Defeat the Bull Knight first.");return
  if z==1:g.abbey_road();return
  w.travel(z,0)
  g.build()
 elif tip.begins_with("Rest"):
  w.posted=current
  w.hp=w.maxhp()
  w.stamina=w.maxsp()
  w.flasks=w.potions()
  g.music.play("rest")
  g.change("camp")
 elif tip.begins_with("Talk"):
  var idx=w.TOWNS.find(current)
  var job=Lore.CONTRACTS[idx]
  var previous=w.quests[idx]
  var stage=w.contract(idx)
  var text=[job[2],job[3],"Bring the relic from "+Lore.SITES[w.destination(idx)][0]+". Look for the gilded coffer."] if stage==1 else [job[4],"Contract kept    /    +280 ash    /    +3 permanent vigor" if previous==2 else "The debt is settled."]
  g.dialogue("read",job[1],text)
 else:
  var job=w.claim(current)
  if job<0:g.notify("No matching contract. Speak to the locals.")
  else:
   g.music.play("open")
   g.dialogue("read",Lore.CONTRACTS[job][0],["Relic recovered. Return to "+Lore.CONTRACTS[job][1]+" in "+Lore.SITES[w.TOWNS[job]][0]+"."])
 g.save_game()
func map_input(k):
 match k:
  KEY_W,KEY_UP:cursor=posmod(cursor-5,25)
  KEY_S,KEY_DOWN:cursor=(cursor+5)%25
  KEY_A,KEY_LEFT:cursor=cursor-cursor%5+posmod(cursor%5-1,5)
  KEY_D,KEY_RIGHT:cursor=cursor-cursor%5+(cursor+1)%5
  KEY_ENTER,KEY_E:
   w.waypoint=cursor
   g.change("play")
  KEY_F:
   if cursor in w.visited and cursor in w.TOWNS and not w.arena and w.closest(18)==null:
    clear_foes()
    w.roam(cursor)
    stream()
    g.change("play")
    g.save_game()
  KEY_Q:
   for n in 16:
    var i=posmod(w.tracker+1+n,16)
    if w.quests[i] in [1,2]:
     w.tracker=i
     cursor=w.destination(i) if w.quests[i]==1 else w.TOWNS[i]
     w.waypoint=cursor
     break
  KEY_TAB,KEY_ESCAPE:g.change("play")
