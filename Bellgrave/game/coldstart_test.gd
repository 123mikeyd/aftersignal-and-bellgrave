extends SceneTree
# Run in a disposable copy, APPDATA and LOCALAPPDATA redirected to empty
# scratch folders, --fixed-fps 60 --script res://coldstart_test.gd.
# Set BELLGRAVE_COLD to the scratch parent for the safety check and PNGs.
var m
var w
var down = {}
var out = OS.get_environment('BELLGRAVE_COLD').replace('\\','/').simplify_path()
var rendered = DisplayServer.get_name() != 'headless'
var shots_ok = true

func _initialize():
 call_deferred('run')

func key(k, pressed):
 if down.has(k) == pressed: return
 if pressed: down[k] = true
 else: down.erase(k)
 var event = InputEventKey.new()
 event.keycode = k
 event.physical_keycode = k
 event.pressed = pressed
 Input.parse_input_event(event)
 Input.flush_buffered_events()

func release():
 for k in down.keys(): key(k,false)

func tap(k):
 key(k,true)
 await physics_frame
 key(k,false)
 await physics_frame

func capture(label):
 if not rendered: return
 await RenderingServer.frame_post_draw
 if root.get_texture().get_image().save_png(out.path_join(label+'.png')) != OK: shots_ok = false

func expect(mode,label):
 print(label,' mode=',m.mode,' pos=',w.at,' HP=',w.hp)
 if m.mode != mode:
  fail('expected '+mode)
  return false
 await capture(label)
 return true

func fail(reason):
 release()
 print('COLDSTART FAIL ',reason)
 quit(1)

func walk(direction):
 var v = direction.rotated(Vector3.UP,-m.yaw)
 key(KEY_W,v.z < -0.38)
 key(KEY_S,v.z > 0.38)
 key(KEY_A,v.x < -0.38)
 key(KEY_D,v.x > 0.38)

func approach(dest):
 for i in 400:
  if w.at.distance_to(dest) < 0.7:
   release()
   return true
  walk(w.at.direction_to(dest))
  await physics_frame
 fail('walk stalled at '+str(w.at)+' toward '+str(dest))
 return false

func run():
 var data = OS.get_user_data_dir().replace('\\','/').simplify_path()
 print('profile ',data)
 if out.is_empty() or not out.is_absolute_path() or not data.begins_with(out+'/') or not DirAccess.get_files_at('user://').is_empty():
  fail('need fresh isolated user data under BELLGRAVE_COLD')
  return
 if change_scene_to_file(ProjectSettings.get_setting('application/run/main_scene')) != OK:
  fail('main scene')
  return
 await scene_changed
 m = current_scene
 w = m.w
 for i in 12: await physics_frame
 if not await expect('title','01_title'): return
 if m.saved or m.choices()[0] != 'New pilgrimage':
  fail('fresh menu')
  return
 await tap(KEY_ENTER)
 if not await expect('origins','02_origins'): return
 var initial = m.order_selection
 await tap(KEY_RIGHT)
 if initial == m.order_selection:
  fail('order navigation')
  return
 await tap(KEY_LEFT)
 await tap(KEY_ENTER)
 w = m.w # New pilgrimage replaces the title world.
 for i in 90: await physics_frame
 if not await expect('intro','03_intro'): return
 await tap(KEY_ESCAPE)
 for i in 30: await physics_frame
 if not await expect('play','04_camp'): return
 if not w.home or not w.past:
  fail('first camp')
  return
 await tap(KEY_H)
 if not await expect('controls','05_help'): return
 await tap(KEY_ESCAPE)
 await tap(KEY_TAB)
 if not await expect('bonds','05_tab'): return
 await tap(KEY_ESCAPE)
 if not await approach(Vector3(-5,0,4)): return
 if not await approach(m.find_prop(14)): return
 await capture('06_tern')
 await tap(KEY_E)
 if not await expect('friend','07_friend'): return
 await tap(KEY_ESCAPE)
 if not await expect('promise','08_promise'): return
 await tap(KEY_ENTER)
 if w.token != 2:
  fail('Tern not pledged')
  return
 if not await approach(m.find_prop(15)): return
 await capture('09_istra')
 await tap(KEY_E)
 for i in 80: await physics_frame
 if not await expect('march','10_march'): return
 if w.march_id != 0:
  fail('wrong mission')
  return
 await tap(KEY_ESCAPE)
 if not await expect('orders','11_orders'): return
 await tap(KEY_ESCAPE)
 if not await expect('play','12_battle'): return
 await orchard()
func orchard():
 var start = w.at
 var attacks = {}
 var hits = {}
 var goals = 0
 for t in 5400:
  if w.dead or m.mode != 'play' or w.raid.won: break
  if w.raid.can_use(w):
   release()
   await capture('horn_'+str(goals))
   print('horn ',goals,' tick=',t,' pos=',w.at,' kills=',w.kills)
   await tap(KEY_E)
   goals += 1
   continue
  var e = w.closest(100)
  var dest = w.raid.goal if e == null else e.at
  var dist = w.at.distance_to(dest)
  var close_enough = e != null and dist < 3.1 and w.clear_path(w.at,dest,0)
  walk(w.steer(w.at,dest) if not close_enough or dist > 2.25 else Vector3.ZERO)
  if e != null and w.focus == null and dist < 18:
   key(KEY_Q,true)
   key(KEY_Q,false)
  var heal = w.hp < 48 and w.flasks > 0
  key(KEY_R,heal and t%15 == 0)
  var light = not hits.has('light')
  key(KEY_J,not heal and close_enough and light)
  key(KEY_K,not heal and close_enough and not light)
  var before = e.hp if e != null else 0
  await physics_frame
  if w.used and w.pose in ['light','heavy']:
   attacks[w.pose] = attacks.get(w.pose,0)+1
  if e != null and e.hp < before and w.pose in ['light','heavy'] and w.events.any(func(event):return event[0]==w.pose):
   print('damage ',w.pose,' tick=',t,' hp=',before,' -> ',e.hp,' p=',w.p)
   if not hits.has(w.pose): await capture('hit_'+w.pose)
   hits[w.pose] = true
  if t%300 == 0: print('battle ',t,' pos=',w.at,' goal=',dest,' hp=',w.hp,' pose=',w.pose)
 release()
 print('attacks=',attacks,' damage during=',hits,' kills=',w.kills,' objectives=',goals)
 if not await expect('verdict','13_verdict'): return
 if not w.raid.won or goals != 3 or w.at.distance_to(start)<40 or not attacks.has_all(['light','heavy']) or not hits.has_all(['light','heavy']):
  fail('incomplete battle evidence')
  return
 await tap(KEY_ENTER)
 if not await expect('read','14_aftermath'): return
 await tap(KEY_ESCAPE)
 if w.procession:
  if m.mode!='march' or w.march_id!=1 or w.home:fail('unwanted camp after orchard');return
  print('PASS orchard verdict > breach without camp')
  m.shutdown()
  return
 if not await expect('play','15_return'): return
 if not w.home or w.service.size()!=1 or not shots_ok:
  fail('return or capture')
  return
 print('COLDSTART PASS')
 m.shutdown()
