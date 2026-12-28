extends SceneTree
# Run only in a disposable copy with config/name="BellgraveRecovery782":
# Godot 4.7.2 --headless --path <copy> -s res://recovery_test.gd
# Fixture placement skips traversal. Combat, interaction, death, menu and disk
# transitions use game handlers. A close request runs shutdown through its save;
# replace the scene before its delayed process exit so cases can share a run.
var g
var checks=0
var failures=0
var label=''
const War=preload('res://war.gd')
const REGIONS=[0,1,2,3,4,-2,-10,-100,-200,-300,-400,-500,-600,-700,-800]
func _initialize():call_deferred('run')
func check(ok,msg):
 checks+=1
 if not ok:
  failures+=1
  print('FAIL ',label,' ',msg)
func start():
 g=load('res://main.tscn').instantiate()
 g.testing=true
 root.add_child(g)
 g.process_mode=Node.PROCESS_MODE_DISABLED
func select_slot(id):
 g.press(KEY_F2)
 for j in posmod(id-g.slot_id,3):g.press(KEY_DOWN)
 g.press(KEY_ENTER)
 check(g.mode=='title' and g.slot_id==id and g.save_path==g.slots.TEST[id],'folio selection')
func disk():return g.slots.read_slot(g.slot_id)
func reopen():
 var id=g.slot_id
 g.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
 check(g.closing,'window close ignored')
 g.free()
 start()
 select_slot(id)
 check(g.saved,'missing slot after close')
 g.press(KEY_ENTER)
func enter(r):
 g.w=War.new()
 var w=g.w
 w.fresh()
 match r:
  -800:w.siege()
  -700:w.submerge()
  -600:w.begin_exile()
  -500:w.enter_home();w.march_out()
  -400:w.roam(12);w.duel(0)
  -300:w.ending=1;w.after()
  -200:w.sail()
  -100:w.cleared[0]=true;w.enlist()
  -10:w.roam(12);w.descend(0)
  -2:w.roam(12)
  _:w.travel(r,0)
 g.build()
 g.change('play')
 check(w.grave_region()==r,'entry')
func kill_player():
 var w=g.w
 w.events.clear()
 w.inv=0
 w.hurt(null,99999,Vector3.FORWARD)
 g.consume()
 check(w.dead and w.hp==0,'lethal hit')
func rise():
 g.press(KEY_ENTER)
 check(g.w.dead,'early respawn')
 g.w.tick(1.25,Vector3.ZERO,Vector3.ZERO,'',false,false)
 g.press(KEY_ENTER)
 check(not g.w.dead and g.w.hp==g.w.maxhp() and g.mode=='play','respawn')
func region(r,i):
 label='region '+str(r)
 print('CASE ',label)
 g.change('title')
 select_slot(i%3)
 var other=(i+1)%3
 var untouched=g.slots.read_slot(other)
 enter(r)
 var spawn=g.w.at
 var amount=700+i
 g.w.coins=amount
 g.w.at+=Vector3.RIGHT*1.5
 var grave=g.w.at
 kill_player()
 var data=disk()
 check(data.get('lost')==amount and data.get('lost_zone')==r and data.get('coins')==0 and data.get('grave')==grave,'death autosave')
 rise()
 check(g.w.at.is_equal_approx(spawn),'wrong checkpoint')
 g.press(KEY_ESCAPE)
 g.press(KEY_7)
 check(g.mode=='title','save and quit')
 select_slot(i%3)
 g.press(KEY_ENTER)
 check(g.mode=='play' and g.w.grave_region()==r and g.w.lost==amount and g.w.grave==grave and g.w.deaths==1,'continue with grave')
 var away=War.new()
 away.travel(1 if r==0 else 0,0)
 away.lost=g.w.lost
 away.lost_zone=g.w.lost_zone
 away.grave=grave
 away.at=grave
 check(not away.recover() and away.lost==amount,'foreign claim')
 g.w.at=grave
 g.press(KEY_E)
 check(g.w.lost==0 and g.w.coins==amount and not g.w.recover(),'claim exactly once')
 check(disk().get('coins')==amount and disk().get('lost')==0,'pickup autosave')
 g.press(KEY_ESCAPE)
 g.press(KEY_6)
 if r in [-400,-500,-100]:
  check(g.mode=='play' and not g.w.dead and g.w.coins==amount and not g.w.rebellion and g.w.trial<0 and (g.w.home if r==-500 else g.w.over if r==-400 else g.w.zone==0),'withdraw')
 else:
  check(g.confirm and not g.w.dead,'confirm return')
  g.press(KEY_ENTER)
  check(g.w.dead and disk().get('lost')==amount,'manual drop')
  reopen()
  check(g.mode=='play' and not g.w.dead and g.w.grave_region()==r and g.w.lost==amount and g.w.deaths==2,'quit while dead')
 check(untouched==g.slots.read_slot(other),'other slot changed')
func fight(r):
 enter(r)
 var w=g.w
 var expected='oath'
 if r in [-700,-800]:
  expected='debt' if r==-800 else 'toll'
  var map=w.fort if r==-800 else w.tide
  map.current=5
  map.fight=5
  w.at=map.points[5]
  map._deploy(w)
 elif r==3:expected='judgment'
 w.events.clear()
 w.strike(w.foes.back(),99999,4)
 g.consume()
 check(g.mode==expected,'boss choice not reached: '+g.mode)
 reopen()
 if r==3 and g.mode=='play':
  g.w.at=g.find_prop(7)
  g.press(KEY_E)
 check(g.mode==expected,'unresolved choice unavailable: '+g.mode)
 if g.mode!=expected:return
 g.press(KEY_2)
 var coins=g.w.coins
 reopen()
 check(g.mode=='play' and g.w.coins==coins,'resolved choice repeated')
 match r:
  -800:check(g.w.debt==-1 and g.w.deeds[0]==1 and g.w.keep.defeated.count(5)==1,'deed')
  -700:check(g.w.sentence==-1 and g.w.seals[0]==1 and g.w.tides.bosses.count(5)==1,'seal')
  -400:check(not g.w.pending_oath and g.w.insignia.count(0)==1 and g.w.over,'oath')
  3:check(g.w.verdict==2 and g.w.cleared[3],'Istra')
func verdict(r,leave_grave=false):
 enter(r)
 var w=g.w
 if leave_grave:
  w.coins=912
  kill_player()
  rise()
 if r==-500:
  for j in w.raid.ROUTES[0].size():
   for e in w.foes:
    if e.hp>0:w.strike(e,99999,4)
   w.at=w.raid.goal
   g.press(KEY_E)
 else:
  for j in w.raid.TOTAL[0]:w.raid.finish_stage(w)
  g.consume()
 check(w.raid.won and g.mode=='verdict','victory not reached')
 if leave_grave:
  g.press(KEY_1)
  reopen()
  check((g.w.service if r==-500 else g.w.decisions)==[0],'answered verdict lost')
  if r==-500:g.w.march_out()
  else:g.w.enlist()
  g.build()
  check(g.w.lost==0 or g.w.grave_region()==r,'answer before reclaim; next mission region=%s, stranded ash=%s region=%s'%[g.w.grave_region(),g.w.lost,g.w.lost_zone])
  return
 var stage=w.raid.stage
 reopen()
 check(g.mode=='verdict' and g.w.raid.won,'quit before verdict: stage %s -> %s, mode %s'%[stage,g.w.raid.stage,g.mode])
func cross():
 enter(0)
 g.w.coins=931
 kill_player()
 rise()
 var point=g.w.grave
 g.w.travel(1,0)
 g.build()
 reopen()
 g.w.at=point
 check(not g.w.recover() and g.w.lost==931 and g.w.lost_zone==0,'same position foreign zone')
 g.w.travel(0,0)
 g.build()
 g.w.at=point
 g.press(KEY_E)
 check(g.w.coins==931 and g.w.lost==0,'return to original grave')
 kill_player()
 rise()
 g.w.travel(1,0)
 g.build()
 g.w.coins=27
 kill_player()
 reopen()
 check(g.w.lost==27 and g.w.lost_zone==1 and g.w.recover() and g.w.coins==27,'second death replaces old grave')
func throne(r):
 label='throne '+str(r)
 enter(r)
 var winter=r==-200
 var area=g.w.city if winter else g.w.hollow
 var room=7 if winter else 2
 var choice='law' if winter else 'decree'
 var pos=area.flat(room)+(Vector3.FORWARD*9 if winter else Vector3.LEFT*4)
 g.w.at=pos
 area.tick(g.w,0.016)
 g.w.events.clear()
 g.w.strike(g.w.foes.back(),99999,4)
 area.tick(g.w,0.016)
 g.consume()
 g.press(KEY_E)
 check(g.mode==choice,'choice not reached: '+g.mode)
 reopen()
 if g.mode=='play':
  g.w.at=pos
  area=g.w.city if winter else g.w.hollow
  area.tick(g.w,0.016)
  if winter:g.cityview.refresh()
  g.press(KEY_E)
 check(g.mode==choice,'choice not recoverable: '+g.mode)
 if g.mode!=choice:return
 g.press(KEY_2)
 reopen()
 check((g.w.laws if winter else g.w.judgments)==[1],'ruling not retained')
func pact():
 label='pact'
 enter(-2)
 g.w.decisions=[0,0,0,0,0,0,0,0]
 g.press(KEY_N)
 g.press(KEY_ENTER)
 g.w.at=g.frontier.story_target()
 g.press(KEY_E)
 g.press(KEY_ESCAPE)
 check(g.w.quest_step==1,'hunt start')
 g.w.at=g.frontier.story_target()
 g.w.hunt_fight()
 g.w.events.clear()
 g.w.strike(g.w.foes.back(),99999,4)
 g.consume()
 for i in 2:
  g.w.at=g.frontier.story_target()
  g.press(KEY_E)
  g.press(KEY_ESCAPE)
  check(g.mode=='pact','altar decision '+str(i))
  if i==0:reopen()
 g.press(KEY_2)
 reopen()
 check(g.w.pacts[0]==1 and g.w.quest_step==2,'pact lost')
func road():
 label='exile'
 enter(-600)
 g.w.road.clear.append(3)
 g.w.at=g.w.exile._task(3)
 g.press(KEY_E)
 check(g.mode=='orders' and g.w.road.get('pending')==0,'rescue')
 reopen()
 check(g.mode=='rescue','pending rescue')
 g.press(KEY_2)
 reopen()
 check(g.w.road.get('answers',{}).get(0)==1 and not g.w.road.has('pending'),'resolved rescue')
 g.w.coins=912
 kill_player()
 rise()
 g.w.road.bosses=[5,11,17,23]
 g.w.at=g.w.exile.points[23]+Vector3.FORWARD*19
 g.press(KEY_E)
 check(g.mode=='ransom','exit')
 reopen()
 check(g.mode=='ransom','pending ransom')
 g.press(KEY_1)
 var earned=g.w.coins
 reopen()
 check(g.mode=='dawn' and g.w.road.ransom==0 and g.w.coins==earned,'ransom replay')
 g.press(KEY_ESCAPE)
 reopen()
 check(not g.w.crossing and g.w.zone==0 and g.w.coins==earned,'dawn exit')
 check(g.w.lost==0 or g.w.lost_zone==0,'leave before reclaim; stranded ash=%s region=%s'%[g.w.lost,g.w.lost_zone])
func finish_region(r):
 label='exit '+str(r)
 enter(r)
 g.w.coins=912
 kill_player()
 rise()
 if r==-800:
  g.w.keep.relics=g.w.fort.RELICS.duplicate()
  g.w.keep.defeated=[5,11,17,23]
  g.w.deeds=[0,0,0,0]
  g.w.at=g.w.fort._site(23,5)
 else:
  g.w.tides.bosses=[5,11,17,23,29]
  g.w.seals=[0,0,0,0,0]
  g.w.at=g.w.tide._exit()
 var movie='settlement' if r==-800 else 'pearlend'
 g.press(KEY_E)
 check(g.mode==movie,'exit film: '+g.mode)
 reopen()
 check(g.mode==movie,'missing film after quit')
 g.press(KEY_ESCAPE)
 reopen()
 check(g.mode=='play' and g.w.grave_region()==(1 if r==-800 else 2),'exit did not persist')
 check(g.w.lost==0 or g.w.lost_zone==g.w.grave_region(),'leave before reclaim; stranded ash=%s region=%s'%[g.w.lost,g.w.lost_zone])
func abandoned_trial():
 label='trial grave'
 enter(-400)
 g.w.coins=912
 kill_player()
 rise()
 g.w.at=Vector3.ZERO
 g.w.strike(g.w.foes.back(),99999,4)
 g.consume()
 check(g.mode=='oath','trial not won')
 g.press(KEY_1)
 reopen()
 g.w.at=g.w.site(12)+Vector3(-2,0,8)
 g.frontier.current=12
 var hint=g.frontier.prompt()
 g.press(KEY_E)
 check(g.w.lost==0 or g.w.trial==0,'win before reclaim, bind oath, reload, altar now '+hint+'; stranded ash='+str(g.w.lost)+' region='+str(g.w.lost_zone))
func backups():
 label='slot fallback'
 for i in 3:
  g.change('title')
  select_slot(i)
  var w=War.new()
  w.travel(i,0)
  w.coins=130+i
  check(g.slots.write_slot(i,w.pack()),'first generation')
  w.coins+=10
  check(g.slots.write_slot(i,w.pack()),'second generation')
  var file=g.slots.TEST[i]
  var bad=FileAccess.open(file,FileAccess.WRITE)
  bad.store_8(1)
  bad.close()
  check(g.slots.list_slots()[i].recovered and disk().get('coins')==130+i,'backup recovery')
  check(DirAccess.rename_absolute(file+'.bak',file+'.tmp')==OK and disk().get('coins')==130+i,'temporary recovery')
  check(g.slots.write_slot(i,w.pack()),'retry write')
 for i in 3:
  select_slot(i)
  g.press(KEY_ENTER)
  check(g.w.zone==i and g.w.coins==140+i,'slot mismatch '+str(i))
  g.press(KEY_ESCAPE)
  g.press(KEY_7)
func run():
 if OS.get_user_data_dir().get_file()!='BellgraveRecovery782' or DisplayServer.get_name()!='headless':
  print('REFUSED: isolated copy required');quit(2);return
 print('Recovery sandbox ',OS.get_user_data_dir())
 start()
 for i in REGIONS.size():
  region(REGIONS[i],i)
  await process_frame
 label='cross-region'
 cross()
 for r in [-800,-700,-400,3]:
  label='choice '+str(r)
  fight(r)
  await process_frame
 for r in [-200,-300]:throne(r)
 pact()
 road()
 for r in [-700,-800]:finish_region(r)
 backups()
 abandoned_trial()
 for r in [-500,-100]:
  label='verdict '+str(r)
  verdict(r)
  verdict(r,true)
  await process_frame
 g.free()
 await create_timer(0.35).timeout
 print('RECOVERY_COMPLETE regions=',REGIONS.size(),' checks=',checks,' failures=',failures)
 quit(1 if failures else 0)
