extends SceneTree
var m
var w
func _initialize():call_deferred("run")
func advance(move,aim,act):
 w.tick(1.0/60,move,aim,act,false,true)
 m.consume()
 if m.mode=="winterking":
  assert(w.arena and w.city.current%8==7)
  m.press(KEY_ESCAPE)
 if w.over:m.frontier.advance(1.0/60)
func walk(pos):
 for i in 2100:
  if w.at.distance_to(pos)<0.5:break
  var v=(pos-w.at).normalized()
  advance(v,v,'')
  if i%120==0:await process_frame
 if w.at.distance_to(pos)>1:
  print('STUCK ',w.at,' target ',pos)
  quit(1)
  return false
 return true
func run():
 m=load('res://main.tscn').instantiate()
 m.testing=true
 root.add_child(m)
 w=m.w
 w.stats=[7,7,7]
 w.roam(12)
 m.build()
 m.change('play')
 if not await walk(Vector3(0,0,-7)):return
 m.press(KEY_E)
 if m.mode=="voyage":m.press(KEY_ESCAPE)
 assert(w.north and m.mode=='read')
 m.press(KEY_ESCAPE)
 await process_frame
 for i in 32:
  var c=w.city
  var goal=c.flat(i)
  for frame in 18000:
   if w.dead:break
   var n=w.closest(40)
   var dest=n.at if n!=null else goal
   var v=dest-w.at
   if i in w.won_wards and w.at.distance_to(goal)<1:break
   var a='drink' if w.hp<w.maxhp()*0.5 and w.flasks else ('roll' if w.danger() else ('art' if w.tech_cd<=0 and v.length()<5 and n!=null else ('heavy' if v.length()<3.2 and n!=null else '')))
   advance(v.normalized() if n==null or v.length()>2.6 else Vector3.ZERO,v.normalized(),a)
   if frame%105==0:await process_frame
  if w.dead or not i in w.won_wards:
   print('FAIL ',i,' ',w.at,w.hp);quit(1);return
  if not await walk(goal+Vector3(-5,0,-4)):return
  m.press(KEY_E)
  assert(m.mode=='read' and i in w.stories)
  m.press(KEY_ESCAPE)
  if i%8 in [5,6,7]:
   if not await walk(goal+Vector3(5,0,-4)):return
   m.press(KEY_E)
   assert(i in w.wheels)
  if i%8==7:
   if not await walk(goal+Vector3(0,0,-9)):return
   m.press(KEY_E)
   assert(m.mode=='law')
   m.press(KEY_1 if i%3 else KEY_2)
   if m.mode=="winterend":m.press(KEY_ESCAPE)
   assert(m.mode=='read')
   m.press(KEY_ESCAPE)
  if not await walk(goal+Vector3(5,0,4)):return
  m.press(KEY_E)
  assert(m.mode=='camp')
  m.press(KEY_1)
  if not await walk(goal):return
  print(i,' ',w.kills,' ',w.stories.size(),' records')
 m.restore_game()
 w=m.w
 assert(w.snow_camp==31 and w.laws.size()==4 and w.wheels.size()==12 and w.winter_seen==[-1,7,15,23,31])
 m.press(KEY_TAB)
 await process_frame
 m.press(KEY_ESCAPE)
 if not await walk(w.city.flat(31)+Vector3(0,0,-9)):return
 m.press(KEY_E)
 assert(w.over and not w.north)
 print('PASS voyage, 32 districts and stories, 12 shortcuts, 4 laws, save/load, return')
 m.shutdown()
