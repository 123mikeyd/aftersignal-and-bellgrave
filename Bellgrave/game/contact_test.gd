extends SceneTree
func _initialize():
 var w=load('res://war.gd').new()
 w.fresh()
 w.march_out()
 var r=w.raid
 var victim=w.closest(100)
 r.captain=victim.at+Vector3.BACK*2
 var hp=victim.hp
 r.advance(w,0.01)
 assert(victim.hp==hp and r.swing>0)
 for i in 40:r.advance(w,0.01)
 assert(victim.hp==hp-12)
 print('PASS Istra contact, one strike')
 quit()
