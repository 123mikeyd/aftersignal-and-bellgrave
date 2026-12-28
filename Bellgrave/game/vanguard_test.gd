extends 'res://coldstart_test.gd'
func run():
 if out.is_empty() or not OS.get_user_data_dir().replace('\\','/').begins_with(out+'/'):fail('isolate saves');return
 change_scene_to_file('res://main.tscn')
 await scene_changed
 m=current_scene
 await tap(KEY_ENTER)
 await tap(KEY_ENTER)
 w=m.w
 if m.mode!='play' or not w.rebellion:fail('expected playable battlefield before soup');return
 var seen=[]
 var locked=false
 var swapped=false
 var guard=false
 var ran=false
 var rolled=false
 var light=false
 var heavy=false
 for t in 6600:
  await physics_frame
  if w.dead:fail('death');return
  if m.mode=='intro':break
  var r=w.raid
  var s=r.stage
  if s==8 and 8 not in seen:
   release()
   await tap(KEY_ESCAPE)
   await tap(KEY_7)
   await tap(KEY_ENTER)
   w=m.w
   if m.mode!='play' or w.ford!=8:fail('retreat resume');return
   r=w.raid
   m.yaw=PI
   await capture('behind')
   m.yaw=0
  if s not in seen:
   release()
   seen.append(s)
   print('STAGE ',s,' ',w.at,' ',w.hp)
   await capture('stage'+str(s))
  if t==110:await capture('opening')
  if t<220:continue
  if s==4 and not locked:
   release();await tap(KEY_Q);locked=w.focus!=null;continue
  if s==4 and not swapped:
   var first=w.focus
   await tap(KEY_T);swapped=w.focus!=null and w.focus!=first;continue
  if s==4 and not guard:
   key(KEY_L,true)
   for j in 62:
    await physics_frame
    guard=guard or w.blocking
   release();continue
  if s==2 and not rolled:
   release();key(KEY_W,true);await tap(KEY_SPACE);rolled=w.pose=='roll';continue
  if r.can_use(w):release();await tap(KEY_E);continue
  var e=w.focus if w.focus!=null and w.focus.hp>0 else w.closest(90)
  if t%240==0:print(t,' ',s,' ',w.at,' ',w.hp,' ',w.pose,' ',locked,' ',swapped)
  var goal=e.at if e!=null else r.goal
  var dist=w.at.distance_to(goal)
  var attack=e!=null and dist<2.75
  key(KEY_J,attack and not light)
  key(KEY_K,attack and light)
  if w.pose=='light' and w.p>0.47:light=true
  if w.pose=='heavy':heavy=true
  key(KEY_SHIFT,s>=2 and dist>5)
  ran=ran or w.sprinting
  walk(w.at.direction_to(goal) if dist>2.1 else Vector3.ZERO)
 release()
 print(seen,' ',[locked,swapped,guard,ran,rolled,light,heavy],m.mode)
 if m.mode!='intro' or false in [locked,swapped,guard,ran,rolled,light,heavy] or w.charms!=1:fail('route');return
 if not 8 in seen or not 12 in seen:fail('missing village');return
 if '--skip' in OS.get_cmdline_user_args():await tap(KEY_ESCAPE)
 else:
  while m.mode=='intro':
   if abs(m.playhead-(m.runtime-1.0))<0.009:await capture('arrow')
   await physics_frame
 if m.mode!='play' or w.home or w.march_id!=0:fail('orchard');return
 await capture('ambush')
 print('PASS battlefield > retreat > soup > immediate orchard')
 await orchard()
