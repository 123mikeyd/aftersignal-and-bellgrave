extends 'res://rebel_test.gd'
func finish_route():
 m.press(KEY_3)
 m.press(KEY_ESCAPE)
 if not check(w.under,'post-credits'):return
 for i in 12:
  var center=w.hollow.flat(i)
  for t in 14000:
   if w.dead:break
   var target=w.closest(33)
   var d=(target.at if target!=null else center)-w.at
   var a=''
   if w.hp<w.maxhp()*0.53 and w.flasks:a='drink'
   elif w.danger():a='roll'
   elif w.tech_cd<=0 and target!=null and d.length()<4:a='art'
   elif w.fury==100 and target!=null and d.length()<5:a='cast'
   elif target!=null and d.length()<3.3:a='heavy'
   step(d.normalized() if target==null or d.length()>2.65 else Vector3.ZERO,d.normalized(),a)
   if m.mode=='read' or m.mode=='mirror':m.press(KEY_ESCAPE)
   if t%80==0:await process_frame
   if i in w.echoes and center.distance_to(w.at)<0.6:break
  if not check(not w.dead and i in w.echoes,'room '+str(i)):return
  for goal in [center+Vector3.LEFT*4,center]:
   for j in 180:
    var d=goal-w.at
    if d.length()<0.32:break
    step(d.normalized(),d.normalized(),'')
   if goal!=center:
    m.press(KEY_E)
    if m.mode=='decree':m.press(KEY_1)
    m.press(KEY_ESCAPE)
   if m.mode=='lastfilm':break
  print('Room ',i,'  ',w.hp,' health, ',w.kills,' kills')
 if not check(m.mode=='lastfilm' and w.hollow.outcome==2,'mercy'):return
 m.press(KEY_ESCAPE)
 m.press(KEY_ESCAPE)
 if not check(m.mode=='credits' and w.dismissed,'final credits'):return
 print('PASS new game to final mercy without stat, position or progression edits; ',w.time,' simulated seconds')
 m.shutdown()
