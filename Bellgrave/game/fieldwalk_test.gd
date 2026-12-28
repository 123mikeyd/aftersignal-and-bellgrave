extends SceneTree
# Run in an imported scratch clone: godot --headless --fixed-fps 60 -s res://fieldwalk_test.gd
# Continuous simulation inputs, not keyboard capture or a human playtime estimate.
const DT = 1.0 / 60.0
const TALK = Vector3(-3,0,0)
const CHEST = Vector3(4,0,-4)
var m
var w
var ticks = 0
var riding = 0
var distance = 0.0
var foot_distance = 0.0
var raids = []
var aggro = 0
var attacks = 0
var damage = 0.0
var contacts = 0
var solids = {}
var max_step = 0.0
var detours = 0
var failure = ""
var phase = "entry"
var target = Vector3.ZERO
var started

func _initialize():
 call_deferred("run")

func fail(reason):
 if failure.is_empty():
  failure = reason
  print("FIELDWALK_FAIL ",reason," phase=",phase," tick=",ticks," at=",w.at," target=",target," mode=",m.mode," hp=",w.hp," solids=",w.obstacles)
 return false

func walk(point):
 target = point
 var best = w.at.distance_to(point)
 var progress = ticks
 var deadline = ticks + int(60*(10+best/4))
 while w.at.distance_to(point) > 0.28:
  if ticks >= deadline or ticks-progress > 120:return fail("navigation stalled")
  var before = w.at
  var hp = w.hp
  var dir = before.direction_to(point)
  if ticks-progress == 24:
   detours += 1
   print("FIELDWALK_DETOUR ",phase," at=",before," raid=",m.frontier.raid," foes=",w.foes.size()," solids=",w.obstacles.size())
  if ticks-progress >= 24 and ticks-progress < 40:
   dir = dir.rotated(Vector3.UP,PI/2)
  var horse = w.mounted
  # Same order as main._physics_process, with the normal input loop disabled by testing.
  w.tick(DT,dir,dir,"",false,true)
  m.consume()
  m.frontier.advance(DT)
  ticks += 1
  var delta = before.distance_to(w.at)
  max_step = maxf(delta,max_step)
  distance += delta
  if horse:riding += 1
  else:foot_distance += delta
  damage += maxf(0,hp-w.hp)
  if m.frontier.raid >= 0 and m.frontier.raid not in raids:raids.append(m.frontier.raid)
  var hostile = false
  for e in w.foes:
   if e.hp > 0 and e.hate:hostile = true
  if hostile:aggro += 1
  for event in w.events:
   if event[0] in ["bolt","enemy","slam"]:attacks += 1
  for c in w.obstacles:
   solids[c] = true
   if w.at.distance_to(Vector3(c.x,0,c.z)) <= c.y+0.501:
    contacts += 1
    break
  if w.dead or w.arena or not w.over or m.mode != "play":return fail("travel interrupted")
  if delta > 1.5:return fail("discontinuous movement")
  var remaining = w.at.distance_to(point)
  if remaining < best-0.05:
   best = remaining
   progress = ticks
 return true

func travel(src,dst):
 if src == dst:return true
 var a = w.site(src)
 var b = w.site(dst)
 if not walk(a):return false
 m.press(KEY_B)
 if not w.mounted:return fail("mount")
 # Ride adjacent roads straight. For longer legs leave on an axial street,
 # skirt intermediate towns/lairs, and enter through the destination street.
 if a.distance_to(b) > 201:
  var x = 32*signf(b.x-a.x) if b.x != a.x else 32
  var z = 32*signf(b.z-a.z) if b.z != a.z else 32
  for point in [a+Vector3(x,0,0),Vector3(a.x+x,0,b.z-z),b-Vector3(0,0,z)]:
   if not walk(point):return false
 if not walk(b):return false
 m.press(KEY_B)
 if w.mounted or m.frontier.current != dst:return fail("arrival")
 return true

func interact(q,stage,site):
 var relic = stage == 2
 if not walk(w.site(site)+(CHEST if relic else TALK)):return false
 var tip = m.frontier.prompt()
 if m.frontier.current != site or not tip.begins_with("Inspect" if relic else "Talk"):return fail("wrong prompt: "+tip)
 var here = w.at
 m.press(KEY_E)
 if w.quests[q] != stage or m.mode != "read":return fail("contract interaction")
 m.press(KEY_ESCAPE)
 if w.at != here or m.mode != "play":return fail("dialogue exit")
 return true

func run():
 m = load("res://main.tscn").instantiate()
 m.testing = true
 root.add_child(m)
 m.music.mute(true) # Avoid queuing real-time voices during accelerated play.
 m.change("play")
 w = m.w
 w.at = m.find_prop(18) # Sole fixture placement, before world entry.
 m.press(KEY_E)
 started = Time.get_ticks_msec()
 var src = 12
 if not w.over or m.frontier.current != src or w.finished() != 0:fail("seed")
 for q in [7,6,2,0,1,3,4,5,8,13,15,12,11,10,9,14]:
  if failure:break
  var town = w.TOWNS[q]
  var dest = w.destination(q)
  var start = ticks
  var prior = distance
  var reward = w.charms
  var encounters = raids.size()
  phase = str(q)+" accept"
  if not travel(src,town) or not interact(q,1,town):break
  var accepted = ticks
  phase = str(q)+" relic"
  if not travel(town,dest) or not interact(q,2,dest):break
  var claimed = ticks
  phase = str(q)+" return"
  if not travel(dest,town) or not interact(q,3,town):break
  if w.charms != reward+1:
   fail("missing reward")
   break
  src = town
  print("FIELDWALK q=%d sites=%d>%d>%d approach_s=%.2f outbound_s=%.2f return_s=%.2f distance=%.2f new_raids=%d hp=%.1f" % [q,town,dest,town,(accepted-start)*DT,(claimed-accepted)*DT,(ticks-claimed)*DT,distance-prior,raids.size()-encounters,w.hp])
  await process_frame
 if w.finished() != 16 or w.charms != 16 or riding == 0 or riding == ticks or solids.is_empty():fail("coverage")
 print("FIELDWALK_SUMMARY ",JSON.stringify({"contracts":w.finished(),"ticks":ticks,"simulation_s":ticks*DT,"horse_s":riding*DT,"foot_s":(ticks-riding)*DT,"wall_ms":Time.get_ticks_msec()-started,"distance":distance,"foot_distance":foot_distance,"raids":raids,"aggro_s":aggro*DT,"enemy_attack_events":attacks,"kills":w.kills,"damage":damage,"deaths":w.deaths,"solid_centers":solids.size(),"contact_ticks":contacts,"max_step":max_step,"failure":failure}))
 print("FIELDWALK_DETOURS ",detours)
 if failure.is_empty():print("FIELDWALK_PASS")
 m.shutdown()
 OS.delay_msec(400) # Let the audio thread retire stopped voices before accelerated teardown.
 if failure:
  await create_timer(0.20).timeout
  quit(1)
