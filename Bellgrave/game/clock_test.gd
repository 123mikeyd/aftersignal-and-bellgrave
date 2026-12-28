extends SceneTree
func _initialize():
 var w=load('res://war.gd').new()
 if not w.has_method('record_time'):print('FAIL no player clock');quit(1);return
 w.fresh()
 for i in 600:
  w.record_time(0.1,'play',false,false)
  w.record_time(0.1,'read',false,false)
  w.record_time(0.1,'intro',true,false)
  w.record_time(0.1,'intro',true,true)
  w.record_time(0.1,'pause',false,false)
 assert(absf(w.elapsed()-180)<0.1)
 var b=load('res://war.gd').new()
 b.restore(w.pack())
 assert(b.watch==w.watch)
 var old=w.pack()
 old.erase('watch')
 old.time=100
 b.restore(old)
 assert(b.elapsed()==100)
 print('PASS active time, paused movie excluded, save and legacy clock')
 quit()
