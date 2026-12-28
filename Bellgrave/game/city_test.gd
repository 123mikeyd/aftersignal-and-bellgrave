extends SceneTree
func _initialize():
 var w=load('res://war.gd').new()
 if not w.has_method('sail'):print('FAIL no city');quit(1);return
 w.fresh()
 w.stats=[7,7,7]
 w.sail()
 var c=w.city
 assert(c.points.size()==32 and c.links.size()>31)
 for edge in c.links:
  var a=c.points[edge.x]
  var b=c.points[edge.y]
  assert(abs(a.y-b.y)<=18)
  for j in 101:
   var p=c.flat(edge.x).lerp(c.flat(edge.y),j/100.0)
   assert(abs(c.elevation(p)-lerpf(a.y,b.y,clampf((j-26)/48.0,0,1)))<0.001)
 for i in 32:
  var goal=c.flat(i)
  for j in 18000:
   if w.dead:break
   var n=w.closest(40)
   var dest=n.at if n!=null else goal
   var v=dest-w.at
   if i in w.won_wards and w.at.distance_to(goal)<1:break
   var a='drink' if w.hp<w.maxhp()*0.5 and w.flasks else ('roll' if w.danger() else ('art' if w.tech_cd<=0 and v.length()<5 and n!=null else ('heavy' if v.length()<3.2 and n!=null else '')))
   w.tick(1.0/60,v.normalized() if n==null or v.length()>2.6 else Vector3.ZERO,v.normalized(),a,false,n==null)
  if w.dead or not i in w.won_wards:
   print('FAIL district ',i,w.at,w.hp,c.current);quit(1);return
  if i%8==7:w.swear(i%3%2)
  w.camp_city(i)
  print(i,' ',w.kills,' ',w.time)
 var clone=load('res://war.gd').new()
 clone.restore(w.pack())
 assert(clone.won_wards.size()==32 and clone.laws.size()==4 and clone.north)
 print('PASS 32 districts, bridges, gates, fights, laws and load')
 quit()
