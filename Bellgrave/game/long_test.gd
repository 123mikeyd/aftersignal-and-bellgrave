extends 'res://rebel_test.gd'
func journey():
 m=load('res://main.tscn').instantiate()
 m.testing=true
 root.add_child(m)
 m.change('play')
 w=m.w
 w.decisions=[1,0,1,0,1,0,0,0]
 w.stats=[8,8,5]
 w.cleared[0]=true
 w.roam(12)
 m.build()
 for i in 12:
  var channel=i%3
  m.press(KEY_N)
  if not check(m.mode=='chronicle','journal'):return
  while m.story_selection!=channel:m.press(KEY_RIGHT)
  await process_frame
  m.press(KEY_ENTER)
  if not check(w.chapter()==i,'chapter'):return
  w.at=m.frontier.story_target()
  m.frontier.stream()
  m.press(KEY_E)
  await process_frame
  if not check(m.mode=='testimony','talk'):return
  m.press(KEY_ESCAPE)
  if not check(w.quest_step==1,'quest active'):return
  if i==0:
   w.at=w.site(12)
   for j in 900:
    w.mounted=true
    var dest=Vector3(0,0,-65) if w.at.z> -64 else m.frontier.story_target()
    var dir=(dest-w.at).normalized()
    w.tick(1.0/60,dir,dir,'',false,true)
    m.consume()
    m.frontier.advance(1.0/60)
    if w.arena:break
    if j%45==0:await process_frame
  else:
   w.at=m.frontier.story_target()+Vector3.BACK*11
   m.frontier.stream()
  if not check(w.hunting,'guardian'):return
  for n in 15000:
   if w.dead or not w.arena:break
   var v=w.foes.back().at-w.at
   var a='drink' if w.hp<w.maxhp()*0.5 and w.flasks else ('roll' if w.danger() else ('art' if w.tech_cd<=0 and v.length()<4.1 else ('heavy' if v.length()<3.25 else '')))
   step(v.normalized() if v.length()>2.6 else Vector3.ZERO,v.normalized(),a)
   if n%45==0:await process_frame
  if not check(not w.dead and i in w.recovered,'guardian slain'):return
  for j in 500:
   var v=m.frontier.story_target()-w.at
   if v.length()<2.5:break
   step(v.normalized(),v.normalized(),'')
  m.press(KEY_E)
  if not check(m.mode=='testimony','memory'):return
  m.press(KEY_ESCAPE)
  await process_frame
  if not check(m.mode=='pact','pact'):return
  m.press(KEY_1 if i%3!=1 else KEY_2)
  if i==0:
   m.restore_game()
   w=m.w
  w.at=m.frontier.story_target()
  m.frontier.stream()
  m.press(KEY_E)
  if not check(m.mode=='testimony','turn in'):return
  m.press(KEY_ESCAPE)
  if w.threads[channel]==4:
   if not check(m.mode=='witness' and m.variant_id==channel*2+int(channel==1),'companion ending'):return
   m.playhead=22
   await process_frame
   await m.snap('witness'+str(channel))
   m.press(KEY_ESCAPE)
   if not check(m.mode=='play' and m.movie==null,'cleanup'):return
  w.flasks=w.potions()
  w.hp=w.maxhp()
  print('VOW ',i,' ',w.threads)
 if not check(w.threads==[4,4,4] and w.mercies(1)==0 and w.mercies(2)==4,'codas'):return
 print('PASS all twelve quests, two moral paths, in-progress load')
 m.shutdown()
