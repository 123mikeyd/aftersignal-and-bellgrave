extends Node3D
const Tale=preload('res://abyss.gd')
const Props=preload('res://hollowprops.gd')
var w
var g
var c
var objects=[]
var gates=[]
var lost
var last=-1
func make(game):
 g=game
 w=g.w
 c=w.hollow
 var chamber=preload('res://underkeep.gd').new()
 add_child(chamber)
 chamber.make(c.rooms)
 var path=preload('res://underpass.gd').new()
 add_child(path)
 path.make(c.rooms,c.links)
 for i in 12:
  var kind=2 if i%3==2 else (1 if i%2==0 else 5)
  objects.append(prop(kind,c.rooms[i]+Vector3.LEFT*4))
 for edge in c.links:
  var v=(c.flat(edge.y)-c.flat(edge.x)).normalized()
  var p=prop(0,c.rooms[edge.x]+v*12.85)
  p.rotation.y=atan2(v.x,v.z)
  gates.append(p)
 if w.lost_zone==-300 and w.lost>0:
  lost=preload('res://props.gd').new()
  lost.kind=5
  add_child(lost)
  lost.position=g.lifted(w.grave)
 refresh()
func prop(k,pos):
 var n=Props.new()
 n.kind=k
 n.position=pos
 add_child(n)
 return n
func refresh():
 for i in c.links.size():gates[i].visible=not c.pass_link(w,c.links[i])
 for i in 12:objects[i].visible=i in w.echoes
func populate():
 while g.actors.size()<w.foes.size():
  var e=w.foes[g.actors.size()]
  var n
  if e.k>=3:
   n=preload('res://hollowactors.gd').new()
   n.kind=e.reflection
  else:
   n=preload('res://snowfolk.gd').new() if c.current%2 else preload('res://hunt.gd').new()
   n.kind=e.k
  add_child(n)
  g.actors.append(n)
func use():
 if w.recover():
  if is_instance_valid(lost):lost.queue_free()
  g.save_game()
  return
 var i=c.current
 if not i in w.echoes or w.at.distance_to(c.flat(i)+Vector3.LEFT*4)>3.6:return
 if i%3==2 and i not in w.opened:
  g.change('decree')
  return
 c.remember(w)
 refresh()
 g.save_game()
 g.dialogue('read',Tale.NAMES[i],Tale.ECHOES[i])
func choose(i):
 var idx=int(c.current/3)
 c.verdict(w,i)
 refresh()
 g.save_game()
 var text=Array(Tale.ECHOES[c.current]).duplicate()
 text.append_array(Tale.OUTCOMES[idx][i])
 g.dialogue('reckoning',Tale.BOSSES[idx],text)
func intro():
 var idx=int(c.current/3)
 if idx==3:g.dialogue('mirror','',[''])
 else:g.dialogue('read',Tale.BOSSES[idx],Tale.CHALLENGE[idx])
func draw_panel(h,full):
 var mid=h.size.x/2
 var i=c.current
 if full:
  h.rect(0,0,h.size.x,h.size.y,Color(h.BLACK,0.94))
  h.txt('The Hollow Crown',mid,120,55,h.GOLD,true)
  var ctr=Vector2(mid,532)
  for j in c.links.size():
   var e=c.links[j]
   var a=c.flat(e.x)
   var b=c.flat(e.y)
   var col=h.GOLD if c.pass_link(w,e) else Color('672d2a')
   h.draw_line(ctr+Vector2(a.x*9,(a.z+84)*3.45),ctr+Vector2(b.x*9,(b.z+84)*3.45),col,4,true)
  for j in 12:
   var pos=c.flat(j)
   var pt=ctr+Vector2(pos.x*9,(pos.z+84)*3.45)
   h.rect(pt.x-212,pt.y-48,424,96,Color('42232a') if j==i else Color('1d1a20'))
   h.txt('%02d    /    '%[j+1]+('Bound' if j in w.opened else ('Mirror' if j%3==2 else 'Echo')),pt.x,pt.y-8,20,h.GOLD,true)
   h.txt(Tale.NAMES[j],pt.x,pt.y+27,25,h.BONE)
  h.txt('Gold   Open     /     Red   Sealed     /     Tab   Close',mid,978,28)
  return
 h.txt(Tale.NAMES[i],mid,65,33,h.GOLD,true)
 if c.warning!='':h.txt(c.warning,mid,128,25,h.RED)
 if w.dead:return
 if w.lost_zone==-300 and w.lost>0 and w.grave.distance_to(w.at)<3:h.txt('E   /   Reclaim ash',mid,h.size.y-154,33,h.GOLD)
 if c.encounter<0:
  var target=c.flat(i)+Vector3.LEFT*4
  var s='Find the echo'
  if i in w.echoes and w.at.distance_to(target)<3.6:s='E   /   Witness'
  elif i in w.opened and i<11:
   target=c.flat(i+1)
   s='Continue to '+Tale.NAMES[i+1]
  var bearing=Vector3.FORWARD.rotated(Vector3.UP,g.yaw).signed_angle_to((target-w.at).normalized(),Vector3.UP)
  h.txt(s,mid,119,27)
  h.txt('◆   %d m'%roundi(target.distance_to(w.at)),mid-clampf(bearing,-1.7,1.7)*310,170,24,h.GOLD)
  h.txt('Tab    Plan of the keep      /      X    Weapon art      /      E    Interact',mid,h.size.y-50,27)
