extends Node3D
const Legion=preload("res://legion.gd")
const Siege=preload("res://siege.gd")
const Fields=preload("res://battlefields.gd")
const City=preload("res://warcity.gd")
var g
var w
var raid
var figures=[]
var cargo=[]
var broken=0
var targets=[]
func setup(game):
 g=game
 w=g.w
 raid=w.raid
 var field=Fields.new() if raid.id<4 else City.new()
 field.kind=raid.id%4
 add_child(field)
 w.obstacles=(Fields.solids(field.kind) if raid.id<4 else City.solids(field.kind)).duplicate()
 for e in w.foes:e.at=w.bounded(e.at,true)
 for p in raid.points:
  var prop=Siege.new()
  prop.kind=[5,0,1,5,2,3,4,5][raid.id]
  prop.position=p
  add_child(prop)
  cargo.append(prop)
 if raid.id==0:
  for i in 3:
   var n=Legion.new()
   n.kind=5
   add_child(n)
   figures.append(n)
 if raid.id==2:
  var doctor=preload("res://props.gd").new()
  doctor.kind=3
  doctor.position=Vector3(2,0,0)
  add_child(doctor)
func populate():
 while g.actors.size()<w.foes.size():
  var e=w.foes[g.actors.size()]
  var node=Legion.new()
  node.kind=e.unit
  add_child(node)
  g.actors.append(node)
func update_scene():
 populate()
 while broken<raid.wrecks.size():
  cargo[raid.wrecks[broken]].ruin()
  broken+=1
 for i in figures.size():
  var n=figures[i]
  n.position=raid.convoy+Vector3((i-1)*1.24,0,i%2*1.6)
  n.animate("run" if raid.escort_speed>0 else "idle",fmod(g.clock+i*0.19,1),g.clock+i)
func panel(c,full):
 var mid=c.size.x*0.5
 var name0=g.Revolt.TITLES[raid.id]
 var desc=g.Revolt.ORDERS[raid.id]
 var target=raid.priority(w)
 if raid.interactable():target=raid.objective()
 if raid.id==0:target=raid.convoy if raid.convoy.distance_to(w.at)>7 else raid.objective()
 if full:
  c.rect(0,0,c.size.x,c.size.y,Color(0.035,0.027,0.04,0.94))
  c.txt(name0,mid,99,48,c.GOLD,true)
  c.txt(desc,mid,164,31)
  var center=Vector2(mid,553)
  c.draw_circle(center,328,Color("251b1d"))
  c.draw_arc(center,328,0,TAU,100,c.GOLD,2,true)
  for col in w.obstacles:c.draw_circle(center+Vector2(col.x,col.z)*7.6,col.y*7.6,Color("594338"))
  for i in raid.points.size():
   var pt=raid.points[i]
   var p=center+Vector2(pt.x,pt.z)*7.6
   c.draw_circle(p,12,c.GOLD if not i in raid.wrecks else c.DIM)
  for e in w.foes:
   if e.hp>0:c.draw_circle(center+Vector2(e.at.x,e.at.z)*7.6,7,c.RED)
  if raid.id==0:c.draw_circle(center+Vector2(raid.convoy.x,raid.convoy.z)*7.6,9,Color.CYAN)
  c.draw_circle(center+Vector2(w.at.x,w.at.z)*7.6,10,c.BONE)
  c.txt("White   You       Gold   Objective       Red   Hostile       Tab   Close",mid,973,30,c.GOLD)
  return
 c.txt("%02d    /    %s"%[raid.id+1,name0],mid,60,30,c.GOLD,true)
 c.txt(desc,mid,109,27)
 c.txt("%d / %d"%[raid.stage,raid.TOTAL[raid.id]],mid,151,24,c.GOLD,true)
 if raid.defend():
  c.meter(mid-190,169,380,10,raid.health*0.01,Color("5fb5b6"))
  if raid.id==0 and raid.convoy.distance_to(w.at)>9.5:c.txt("Return to the refugees",mid,232,27,c.RED)
 var distance=target.distance_to(w.at)
 var bearing=Vector3.FORWARD.rotated(Vector3.UP,g.yaw).signed_angle_to((target-w.at).normalized(),Vector3.UP)
 if distance>3.4:
  var x=mid-clampf(bearing,-1.7,1.7)*381
  c.txt("◆  %d m"%roundi(distance),x,282,24,c.GOLD)
 if raid.can_use(w):c.txt("E   /   "+raid.USE[raid.id],mid,c.size.y-168,35,c.GOLD)
 c.txt("Tab   Tactical map      /      E   Interact      /      Q   Lock      /      Esc   Pause",mid,c.size.y-42,25)
