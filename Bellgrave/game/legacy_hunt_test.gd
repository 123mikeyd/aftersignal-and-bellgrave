extends SceneTree
func _initialize():
 var w=load('res://war.gd').new()
 w.fresh()
 var old=w.pack()
 old.erase('hunts')
 old.cleared=[true,true,false,false,true]
 old.seen=[0,1,4]
 old.road={'bosses':[5,11]}
 old.tides={'bosses':[5]}
 old.winter_seen=[7,15]
 old.after_seen=[2]
 old.insignia=[1,5]
 w.restore(old)
 assert(w.hunts==[0,1,4,5,6,9,14,15,18,23,27])
 print('PASS legacy bestiary reconstruction')
 quit()
