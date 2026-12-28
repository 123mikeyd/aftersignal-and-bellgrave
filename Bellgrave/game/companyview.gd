extends Node3D
var g
var w
var r
var marks=[]
var done=0
func setup(game):
 g=game
 w=g.w
 r=w.raid
 var kit=preload('res://muster.gd') if r.id<3 else preload('res://assault.gd')
 var field=kit.new()
 field.kind=r.id%3
 add_child(field)
 w.obstacles=kit.solids(field.kind).duplicate()
 g.captain=preload('res://companions.gd').new()
 add_child(g.captain)
 for pair in r.ROUTES[r.id]:
  var obj=preload('res://standard.gd').new()
  obj.kind=r.id
  obj.position=Vector3(pair[0],0,pair[1])
  add_child(obj)
  marks.append(obj)
func populate():
 while g.actors.size()<w.foes.size():
  var e=w.foes[g.actors.size()]
  e.at=w.bounded(e.at,true)
  var n=preload('res://companions.gd').new() if e.k>=3 else preload('res://legion.gd').new()
  n.kind=(1 if r.id==3 else 2) if e.k>=3 else e.k
  add_child(n)
  g.actors.append(n)
func update_scene():
 populate()
 while done<r.stage:
  marks[done].activate()
  done+=1
 for i in marks.size():marks[i].visible=i<=r.stage
 g.captain.position=r.captain
 g.captain.rotation.y=atan2(-r.aim.x,-r.aim.z)
 g.captain.animate('strike' if r.swing>0 else ('run' if r.pace>0 else 'idle'),1-r.swing/0.65 if r.swing>0 else fmod(g.clock*1.32,1),g.clock)
func panel(c,full):
 var mid=c.size.x/2
 var goal=r.goal
 var title=g.Company.TITLES[r.id]
 var order=r.TASKS[r.id]
 var enemy=w.closest(100)
 if enemy!=null:
  goal=enemy.at
  order='Protect the wounded' if r.id==4 else 'Break their line'
 if full:
  c.rect(0,0,c.size.x,c.size.y,Color(0.035,0.027,0.04,0.94))
  c.txt(title,mid,99,48,c.GOLD,true)
  c.txt(order,mid,164,31)
  var center=Vector2(mid,553)
  c.draw_circle(center,328,Color('251b1d'))
  c.draw_arc(center,328,0,TAU,100,c.GOLD,2,true)
  for col in w.obstacles:c.draw_circle(center+Vector2(col.x,col.z)*7.6,col.y*7.6,Color('594338'))
  for e in w.foes:
   if e.hp>0:c.draw_circle(center+Vector2(e.at.x,e.at.z)*7.6,7,c.RED)
  c.draw_circle(center+Vector2(r.goal.x,r.goal.z)*7.6,12,c.GOLD)
  c.draw_circle(center+Vector2(r.captain.x,r.captain.z)*7.6,8,Color.SKY_BLUE)
  c.draw_circle(center+Vector2(w.at.x,w.at.z)*7.6,9,c.BONE)
  c.txt('White   You       Blue   Istra       Gold   Objective       Red   Hostile       Tab   Close',mid,973,30,c.GOLD)
  return
 var d=goal-w.at
 if r.id==0 and r.stage==0:
  goal=r.goal
  order='Sound the warning horn'
  d=goal-w.at
 preload('res://bearing.gd').mark(c,g,goal,enemy!=null and goal!=r.goal)
 var side=g.camera.global_basis.x.dot(d)
 var ahead=-g.camera.global_basis.z.dot(d)
 var label='Ahead' if ahead>absf(side) else ('Behind' if -ahead>absf(side) else ('Left' if side<0 else 'Right'))
 # Leave room for Ash, memories and the optional vow in the upper right.
 var top=190
 var center_x=c.size.x-305
 c.rect(center_x-255,top,510,139,Color(0.04,0.025,0.03,0.84))
 c.txt(title,center_x,top+41,29,c.GOLD,true)
 c.txt(order+'    '+str(mini(r.stage+1,marks.size()))+' / '+str(marks.size()),center_x,top+82,28)
 c.txt(label+'   '+str(roundi(d.length()))+' m     /     Tab   Field map',center_x,top+118,24,c.GOLD)
 if r.can_use(w):c.txt('E    /    '+r.TASKS[r.id],mid,c.size.y-195,34,c.GOLD)
 elif r.id==4:c.txt('Refugee morale   '+str(ceili(r.guard))+'%    /    Fled   '+str(r.fled),mid,175,28,c.GOLD)
