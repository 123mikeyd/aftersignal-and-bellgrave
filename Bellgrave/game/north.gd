extends Node3D
const BOOK=preload("res://snowbook.gd")
const QUARTERS=[preload("res://frostport.gd"),preload("res://bastions.gd"),preload("res://spires.gd"),preload("res://corona.gd")]
const Merchant=preload("res://winterprops.gd")
const Districts=["The Salt Quay","Iron Rampart","Choir of Ice","The High Crown"]
var w
var c
var g
var gates=[]
var buildings=[]
var icons=[]
var wheel=[]
var current=0
var focus=0
var grave
var painter=preload("res://weather.gd").new()
var cycle=0
func make(game):
 g=game
 w=g.w
 c=w.city
 add_child(preload("res://sea.gd").new())
 for i in 4:
  var block=QUARTERS[i].new()
  add_child(block)
  block.make(c.points.slice(i*8,i*8+8))
  buildings.append(block)
 var bridges=preload("res://viaduct.gd").new()
 add_child(bridges)
 bridges.make(c.lanes)
 add_child(painter)
 for edge in c.links:
  var vec=(c.flat(edge.y)-c.flat(edge.x)).normalized()
  var gate=place(2,c.points[edge.x]+vec*24.2)
  gate.rotation.y=atan2(vec.x,vec.z)
  gates.append(gate)
 for i in 32:
  var center=c.points[i]
  var group=[]
  group.append(place(1,center+Vector3(-5,0,-4)))
  group.append(place(0,center+Vector3(5,0,4)))
  if i%8 in [5,6,7]:group.append(place(3,center+Vector3(5,0,-4)))
  if i%8==7:group.append(place(4,center+Vector3(0,0,-9)))
  if i==0:group.append(place(5,center+Vector3(-5,0,4)))
  icons.append(group)
 if w.lost_zone==-200 and w.lost>0:
  grave=preload("res://props.gd").new()
  grave.kind=5
  add_child(grave)
  grave.position=g.lifted(w.grave)
 refresh()
func place(k,p):
 var marker=Merchant.new()
 marker.kind=k
 add_child(marker)
 marker.position=p
 return marker
func refresh():
 for i in c.links.size():gates[i].visible=not c.unlocked(w,c.links[i])
 for i in 32:
  for item in icons[i]:
   item.visible=i in w.won_wards and c.flat(i).distance_to(w.at)<130
   if item.kind==3 and i in w.wheels:item.visible=false
func populate():
 while g.actors.size()<w.foes.size():
  var e=w.foes[g.actors.size()]
  var n=preload("res://wardens.gd").new() if e.k>=3 else preload("res://snowfolk.gd").new()
  n.kind=e.winter_kind
  add_child(n)
  g.actors.append(n)
func tick():
 populate()
 painter.update(g.lifted(w.at),w.time)
 cycle+=1
 if cycle%12==0:refresh()
func action():
 if w.dead:return -1
 if is_instance_valid(grave) and w.at.distance_to(w.grave)<3:return 6
 var i=c.current
 if i<0 or not i in w.won_wards:return -1
 for obj in icons[i]:
  if obj.visible and obj.position.distance_to(g.lifted(w.at))<3.7:return obj.kind
 return -1
func use():
 var i=c.current
 var k=action()
 if k<0:return
 match k:
  0:
   w.camp_city(i)
   g.music.play("rest")
   g.change("camp")
  1:
   if not i in w.stories:
    w.stories.append(i)
    w.coins+=90
   g.dialogue("read",BOOK.NAMES[i],BOOK.CHRONICLE[i])
  3:
   if not i in w.wheels:w.wheels.append(i)
   g.music.play("open")
   g.notify("The lower bridge opens")
   refresh()
  4:
   if w.laws.size()==int(i/8):g.change("law")
   elif i==31:leave()
   else:g.notify("Cross the eastern bridge")
  5:leave()
  6:
   if w.recover():
    grave.queue_free()
    grave=null
    g.notify("Recovered your ash")
 g.save_game()
func leave():
 w.roam(12)
 g.build()
 g.change("play")
 g.save_game()
func verdict(choice):
 var i=w.laws.size()
 if i>=4:return
 w.swear(choice)
 refresh()
 if i==3:
  g.dialogue("winterend",BOOK.KINGS[i],[""])
 else:
  var lines=BOOK.VERDICT[i][choice].duplicate()
  lines.append("The seal breaks. The next district lies to the east.")
  g.dialogue("read",BOOK.KINGS[i],lines)
 g.save_game()
func last_law(w)->Array:
 var lines=[]
 if w.laws.size()>=4:lines.append_array(BOOK.VERDICT[3][int(w.laws[3])])
 lines.append("The throne gate leads home. Your place at the fire is still warm.")
 return lines
func map_key(k):
 if k in [KEY_ESCAPE,KEY_TAB]:g.change("play");return
 if k in [KEY_LEFT,KEY_A,KEY_W,KEY_UP]:focus=posmod(focus-1,32)
 if k in [KEY_RIGHT,KEY_D,KEY_DOWN,KEY_S]:focus=(focus+1)%32
 if k==KEY_F and focus in w.sleds and c.encounter<0:
  w.at=c.flat(focus)+Vector3.BACK*9
  w.ally=w.at+Vector3.RIGHT
  w.focus=null
  c.current=focus
  g.change("play")
  refresh()
 if k==KEY_ENTER and focus in w.stories:g.dialogue("read",BOOK.NAMES[focus],BOOK.CHRONICLE[focus])
func chart(h):
 var mid=h.size.x/2
 h.rect(0,0,h.size.x,h.size.y,Color(h.BLACK,0.94))
 h.txt("The Long Winter",mid,108,56,h.GOLD,true)
 h.txt("%d / 32    held       ·       %d records       ·       %d vows"%[w.won_wards.size(),w.stories.size(),w.laws.size()],mid,168,29)
 var center=Vector2(mid,496)
 for i in 4:h.txt(Districts[i],mid+(i-1.5)*400,245,24,h.GOLD,true)
 for i in c.links.size():
  var edge=c.links[i]
  var a=c.flat(edge.x)
  var b=c.flat(edge.y)
  h.draw_line(center+Vector2(a.x*2,a.z*1.21),center+Vector2(b.x*2,b.z*1.21),h.GOLD if c.unlocked(w,edge) else Color("633d39"),4,true)
 for i in 32:
  var p=c.flat(i)
  var pt=center+Vector2(p.x*2,p.z*1.21)
  h.draw_circle(pt,35,Color("1b1419"))
  h.draw_arc(pt,35,0,TAU,48,h.GOLD if i in w.won_wards else (h.RED if i%8==7 else h.DIM),2,true)
  if i==focus:h.draw_arc(pt,43,0,TAU,48,h.BONE,4,true)
  h.txt(str(i+1).pad_zeros(2),pt.x,pt.y+8,24,h.BONE,true)
  if i in w.sleds:h.draw_circle(pt+Vector2(0,-34),6,Color.CYAN)
 h.draw_circle(center+Vector2(w.at.x*2,w.at.z*1.21),8,h.BONE)
 h.txt(BOOK.NAMES[focus],mid,811,38,h.GOLD,true)
 h.txt("Elevation %d m   /   "%c.points[focus].y+("F   Fast travel" if focus in w.sleds else "Not bound to a fire")+("   /   Enter   Read record" if focus in w.stories else ""),mid,873,29)
 h.txt("←   →    Select       ·       Cyan   Fire       ·       Red   Keeper       ·       Tab   Close",mid,988,26,h.DIM)
func panel(h):
 var mid=h.size.x/2
 var i=c.current
 if i<0:return
 h.txt(BOOK.NAMES[i],mid,61,32,h.GOLD,true)
 var label=""
 if c.encounter>=0:label="Hold the district   /   Wave %d"%[1+c.stage]
 elif i%8==7 and w.laws.size()==int(i/8):label="Approach the throne to pass judgment"
 elif i==31:label="Return through the throne"
 else:label="Next   /   "+BOOK.NAMES[c.guide(w)]
 h.txt(label,mid,104,25)
 if c.omen()!="":h.txt(c.omen(),mid,145,24,h.GOLD)
 if not w.arena:
  var a=action()
  if a>=0:h.txt("E    /    "+["Rest and bind fire","Read record","Seal","Open shortcut","Approach throne","Return by sea","Recover ash"][a],mid,h.size.y-158,34,h.GOLD)
  var t=c.flat(c.guide(w))-w.at
  var angle=Vector3.FORWARD.rotated(Vector3.UP,g.yaw).signed_angle_to(t.normalized(),Vector3.UP)
  if t.length()>8:h.txt("◆  %d m"%roundi(t.length()),mid-clampf(angle,-1.4,1.4)*400,190,25,h.GOLD)
  h.txt("Tab   City chart      /      E   Interact      /      Shift   Sprint      /      X   Weapon art",mid,h.size.y-43,25)
