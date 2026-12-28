extends Control
var g
var journal=preload("res://rumors.gd").new()
var portraits=preload("res://portraits.gd").new()
var armory=preload("res://armory.gd").new()
var atlas=preload("res://cartography.gd").new()
const GOLD=Color("edbf78")
const BONE=Color("fff0d8")
const RED=Color("ed553b")
const BLACK=Color("0c0a10")
const DIM=Color("bbaea0")
var roman=preload("res://title.ttf")
var body=preload("res://body.ttf")
var seal=preload("res://seal.svg")
func txt(s,x,y,fs=32,col=BONE,big=false,align=0):
 var f=roman if big else body
 var width=f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x
 var pos=Vector2(roundf(x-width*(align+1)*0.5),roundf(y))
 draw_string_outline(f,pos,s,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,5,Color(0,0,0,col.a*0.74))
 draw_string(f,pos,s,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,col)
func rect(x,y,w,h,c):draw_rect(Rect2(x,y,w,h),c)
func rule(x,y,w):
 rect(x,y,w,1,Color(GOLD,0.68))
 for n in [x,x+w]:draw_colored_polygon(PackedVector2Array([Vector2(n-5,y),Vector2(n,y-5),Vector2(n+5,y),Vector2(n,y+5)]),GOLD)
func grad(a,b,c,d,col):draw_polygon(PackedVector2Array([a,b,c,d]),PackedColorArray([col,col,Color(col,0),Color(col,0)]))
func meter(x,y,width,h,ratio,col):
 rect(x-2,y-2,width+4,h+4,BLACK)
 rect(x,y,width,h,Color("362728"))
 rect(x,y,width*clampf(ratio,0,1),h,col)
 rect(x,y,width*clampf(ratio,0,1),2,Color(BONE,0.52))
# The crest and the three sword-shaped channels share a tarnished brass edge.
const BRASS=Color("bb9259")
const STEEL=Color("343840")
const PALE=Color("f9dfae")
func _lozenge(p,rx,ry,c):
 var a=Vector2(rx,0)
 var b=Vector2(0,ry)
 draw_colored_polygon(PackedVector2Array([p-a,p-b,p+a,p+b]),c)

func _rail(y,length,depth,value,tint,lit=false):
 var x=184.0
 var tip=x+length
 var d=depth*0.5
 var edge=PALE if lit else BRASS
 # The point is a fixed finial, not part of the usable length.
 for i in [6,4,3,1]:
  var t=d+i
  var c=BLACK if i==6 or i==1 else (edge if i==4 else STEEL)
  draw_colored_polygon(PackedVector2Array([Vector2(x-9,y-t),Vector2(tip,y-t),Vector2(tip+t*1.45,y),Vector2(tip,y+t),Vector2(x-9,y+t)]),c)
 rect(x,y-d,length,depth,Color("291e21"))
 var end=x+length*clampf(value,0,1)
 if end>x:
  rect(x,y-d,end-x,depth,tint.darkened(0.39))
  grad(Vector2(x,y-d+1),Vector2(end,y-d+1),Vector2(end,y+d),Vector2(x,y+d),tint.lightened(0.16))
  rect(x,y-d+1,end-x,2,Color(PALE,0.52))
  rect(x,y+d-2,end-x,1,Color(tint,0.75))
  rect(maxf(x,end-2),y-d,minf(2,end-x),depth,Color(PALE,0.78))
 for i in range(1,4):
  var notch=Vector2(x+length*i/4.0,y-d-2)
  _lozenge(notch,4,5,BLACK)
  _lozenge(notch,2,3,edge)
 _lozenge(Vector2(tip+d*0.7,y),d*0.61,d*0.49,edge)

func _engraving(p,kind,tint,lit=false):
 _lozenge(p,22,21,BLACK)
 _lozenge(p,19,18,PALE if lit else BRASS)
 _lozenge(p,17,16,STEEL if lit else BLACK)
 var shape=PackedVector2Array()
 match kind:
  0:shape=PackedVector2Array([Vector2(0,-11),Vector2(6,0),Vector2(6,5),Vector2(3,8),Vector2(-3,8),Vector2(-6,5),Vector2(-6,0)])
  1:shape=PackedVector2Array([Vector2(0,-9),Vector2(8,-6),Vector2(6,3),Vector2(0,10),Vector2(-6,3),Vector2(-8,-6)])
  2:shape=PackedVector2Array([Vector2(-7,4),Vector2(-6,-4),Vector2(-3,-1),Vector2(1,-11),Vector2(4,-1),Vector2(7,-4),Vector2(6,5),Vector2(0,9)])
 for i in shape.size():shape[i]+=p
 draw_colored_polygon(shape,tint)
 shape.append(shape[0])
 draw_polyline(shape,PALE,1.25,true)
 if kind==1:
  draw_line(p+Vector2(0,-8),p+Vector2(0,8),BLACK,2,true)
  draw_line(p+Vector2(-6,-3),p+Vector2(6,-3),BLACK,2,true)
 else:draw_line(p+Vector2(-3,1),p+Vector2(-2,5),PALE,2,true)

func _keycap(letter,x,y,active=true):
 var p=Vector2(x,y)
 _lozenge(p,25,22,BLACK)
 _lozenge(p,22,20,BRASS if active else DIM)
 _lozenge(p,20,18,STEEL)
 txt(letter,x,y+8,23,PALE if active else DIM)

func _vitals(w):
 # Feather the action text into the scene, including over snow and bright skies.
 var base=194 if w.home and w.rage<=0 else 242
 var shade=Color(BLACK,0.48)
 var clear=Color(BLACK,0)
 for band in [[110,151,clear,shade],[151,base,shade,shade],[base,base+39,shade,clear]]:
  var a=band[0]
  var b=band[1]
  draw_polygon(PackedVector2Array([Vector2(0,a),Vector2(650,a),Vector2(650,b),Vector2(0,b)]),PackedColorArray([band[2],clear,clear,band[3]]))
 var hp=float(w.hp)/w.maxhp()
 var sp=float(w.stamina)/w.maxsp()
 var guarding=w.blocking and w.guarded>0
 var ready=w.fury>=100
 var ruby=Color("ee4035") if hp<=0.25 else Color("cc292a")
 var jade=PALE if guarding else Color("70bda0")
 var amber=Color("ffcb59") if ready else Color("df9337")
 _rail(49,417,21,hp,ruby,hp<=0.25)
 _rail(85,365,15,sp,jade,w.blocking)
 _rail(118,289,12,w.fury/100.0,amber,ready)
 var p=Vector2(86,84)
 draw_circle(p,60,BLACK,true,-1,true)
 draw_circle(p,57,BRASS,false,2,true)
 draw_circle(p,53,STEEL,false,5,true)
 draw_arc(p,54,PI,TAU,64,Color(PALE,0.65),1.5,true)
 draw_texture_rect(seal,Rect2(34,32,104,104),false,PALE)
 for i in 4:
  var stud=p+Vector2.RIGHT.rotated(PI*i/2)*57
  _lozenge(stud,6,7,BLACK)
  _lozenge(stud,4,5,GOLD)
 _engraving(Vector2(163,49),0,ruby,hp<=0.25)
 _engraving(Vector2(163,85),1,jade,w.blocking)
 _engraving(Vector2(163,118),2,amber,ready)
 _keycap("R",62,172,w.flasks>0)
 txt("Flask × %d"%w.flasks,94,181,27,BONE if w.flasks>0 else DIM,false,-1)
 if ready:
  _keycap("F",253,172)
  txt("Wrath",284,181,27,GOLD,false,-1)
  _keycap("G",401,172)
  txt("Frenzy",432,181,27,GOLD,false,-1)
 else:
  _lozenge(Vector2(242,172),5,7,BRASS)
  txt(w.STYLES[w.style],264,181,26,PALE,true,-1)
 if not w.home:
  var available=w.tech_cd<=0 and w.stamina>=36
  _keycap("X",62,218,available)
  txt(w.TECH[w.weapon]+("   %.1f s"%w.tech_cd if w.tech_cd>0 else ""),94,227,27,GOLD if available else DIM,false,-1)
 if w.rage>0:
  txt("Frenzy   %.1f"%w.rage,405,221,25,PALE,true,-1)
  meter(405,231,170,6,w.rage/7.5,RED)

func words(s,x,y,limit,fs):
 var row=""
 for word in s.split(" "):
  if body.get_string_size(row+word,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>limit:
   txt(row.strip_edges(),x,y,fs)
   row=""
   y+=fs+10
  row+=word+" "
 txt(row.strip_edges(),x,y,fs)
func _draw():
 if not g:return
 var w=g.w
 var s=g.mode
 if s=='folios':g.folios.paint(self,g);return
 if s=='bestiary':
  g.bestiary.paint(self,g)
  if w.home and g.beast_index in w.hunts:txt('Enter   /   Rehearse this fight',size.x*0.5,size.y-20,23,GOLD)
  return
 var h=size.y
 var r=size.x
 var cx=r/2
 if g.movie!=null:
  var bar=h*0.117
  rect(0,0,r,bar,Color.BLACK)
  rect(0,h-bar,r,bar,Color.BLACK)
  if g.caption!="":words(g.caption,cx,h-bar+43,r*0.77,35)
  if g.suspended:
   rect(0,0,r,h,Color(BLACK,0.54))
   txt("Paused",cx,h/2,48,GOLD,true)
   txt("Space   /   Resume",cx,h/2+65,26)
  if g.playhead<4 or g.suspended:txt("Space   Pause      Esc   Skip",r-58,68,24,DIM,false,1)
  var fade=1.0-clampf(minf(g.playhead,g.runtime-g.playhead)/0.55,0,1)
  if fade>0:rect(0,0,r,h,Color(0,0,0,fade))
  return
 if s=="artisan":
  g.forge.paint(self,g)
  return
 if s=="craftbook":
  g.forge.book(self,g)
  return
 if s=="chronicle":
  journal.paint(self,g)
  return
 if s in ["testimony","pact"]:
  rect(0,0,r,h,Color(BLACK,0.92))
  var who=g.speaker_id
  var voice=w.PILGRIMS[who]
  portraits.paint(self,who,Rect2(140,185,500,650),2 if s=="pact" else g.statement)
  txt(voice,390,910,40,GOLD,true)
  var xx=cx+290
  txt(g.header,xx,273,40,GOLD,true)
  rule(xx-454,319,908)
  if s=="pact":
   words(g.Choir.ARC[g.pact_index].choice[0],xx,405,924,34)
   for k in 2:
    var active=k==g.menu
    if active:rect(xx-456,610+86*k,912,65,Color("482329"))
    txt(str(k+1)+"   /   "+g.choices()[k],xx,654+86*k,32,GOLD if active else BONE)
   txt("↑ ↓   Choose         Enter   Commit",xx,892,26,DIM)
  else:
   words(g.lines[g.page],xx,488,925,39)
   txt("Enter    /    %d of %d"%[g.page+1,g.lines.size()],xx,867,28,GOLD,true)
  return
 if s=='records':
  g.history.paint(self,g)
  return
 if s in ["origins","talents"]:
  g.insignia_ui.paint(self,g)
  return
 if s=="controls":
  g.booklet.paint(self,g)
  return
 if s=="play":
  grad(Vector2.ZERO,Vector2(r,0),Vector2(r,192),Vector2(0,192),Color(BLACK,0.72))
  grad(Vector2(0,h),Vector2(r,h),Vector2(r,h-215),Vector2(0,h-215),Color(BLACK,0.72))
  if g.hurt>0:rect(0,0,r,h,Color(RED,g.hurt*0.55))
  _vitals(w)
  txt("%d   Ash"%w.coins,r-64,74,32,GOLD,true,1)
  txt("%d / 6   memories"%w.books.size(),r-64,116,27,BONE,false,1)
  if w.token>=0:txt(g.Feast.NAMES[w.token]+("   /   Vow kept" if w.token in w.kept else "   /   Sworn"),r-64,157,27,GOLD,false,1)
  if w.home:
   for point in g.props:
    var anchor=point.position+Vector3.UP*2.48
    if point.kind==15:continue
    if not g.camera.is_position_behind(anchor):
     var screen=g.camera.unproject_position(anchor)
     if point.position.distance_to(w.at)>2.8:txt(["Return", "Pell", "Linn", "Tern", "Istra", "Rest", "Vows"][point.kind-11],screen.x,screen.y,24,GOLD,true)
  if g.banner>0 and not w.fort_active and not w.drowned and not w.crossing and not w.under and not w.north and not w.rebellion and not w.dead and not w.arena and w.vault<0:
   txt((g.frontier.Lore.SITES[g.frontier.current][0] if g.frontier.current>=0 else "The Dominion") if w.over else ("The last supper" if w.past else "Company of ghosts") if w.home else g.Story.NAMES[w.zone],cx,255,60,BONE,true)
   rule(cx-294,280,588)
  for e in w.foes:
   if e.hp<=0:continue
   if e.k>=3 and w.arena:
    var boss_name="The Crown’s Executioner" if w.rebellion else (g.Relics.KEEPER[w.vault] if w.vault>=0 else (w.TITANS[w.wild_id] if w.over else g.Story.BOSSES[w.zone]))
    if w.march_id>=0:boss_name='The first mate' if w.march_id==3 else 'The duelist prince'
    if w.hunting:boss_name="Saint of Shears" if w.threads[w.active_thread]==3 else "Hart of Mercy"
    if w.north:boss_name=g.cityview.BOOK.KINGS[int(w.city.current/8)]
    if w.crossing:boss_name=g.ExileBook.BOSSES[e.ex_kind]
    if w.drowned:boss_name=g.TideBook.LORDS[e.tide_kind-6]
    if w.fort_active:boss_name=g.FortBook.LORDS[e.fort_kind-6]
    if w.under:boss_name=g.mirrors.Tale.BOSSES[int(w.hollow.current/3)]
    if w.trial>=0:boss_name="Preceptor   /   "+g.Book.NAMES[w.trial]
    if g.practice>=0:boss_name=g.practice_name
    txt(boss_name+("   /   III" if e.get('crown',0)==3 else ("   /   II" if e.phase else "")),cx,h-126,36,BONE,true)
    meter(cx-550,h-100,1100,16,e.hp/e.cap,Color("b73224"))
   if w.vault>=0 and not w.maze.line(w.at,e.at):continue
   if w.at.distance_to(e.at)>21:continue
   var pos=g.lifted(e.at)+Vector3.UP*[2.4,1.7,2.45,4.4,4.55,5.6,2.88,4.77][e.k]
   if g.camera.is_position_behind(pos):continue
   var pt=g.camera.unproject_position(pos)
   if e.k<3 and (e.hate or w.focus==e):meter(pt.x-56,pt.y,112,8,e.hp/e.cap,RED)
   if e.pose=="wind":
    var col=RED if e.timer<0.29 else GOLD
    txt(e.move.to_upper(),pt.x,clampf(pt.y-20,202,h-165),25,col,true)
    draw_arc(pt+Vector2(0,40),25,-PI/2,TAU*e.p-PI/2,42,col,4,true)
   if e==w.focus:
    var mark=g.camera.unproject_position(g.lifted(e.at)+Vector3.UP*(2.15 if e.k>=3 else 1.2))
    draw_circle(mark,9,Color(BLACK,0.7))
    draw_circle(mark,6,BONE)
  var n=g.nearest_prop()
  if n!=null and not w.dead:
   rect(cx-320,h-240,640,65,Color(BLACK,0.85))
   rule(cx-314,h-240,628)
   txt("E    /    "+["Rest at the fire","Recover memory","Open coffer","Speak with Lark","Cross the threshold","Reclaim ash","Enter the palace","Return to the road","Break Pell’s chain","Descend into salt","Take the tithe axe","Return to the road" if w.home else "Enter the ruined chapel","Speak to Pell","Speak to Linn","Speak to Tern","Follow Istra","Rest and level","Choose a companion","Ride into the Dominion","Join the rebellion"][n.kind],cx,h-195,33,GOLD)
  if not w.home and not w.dead:
   for index in 3:
    var name0=["Bolt","Ward","Nova"][index]
    var cooldown=w.cooldowns[index]
    txt(str(index+1)+"  "+(name0 if cooldown<=0 else "%.1fs"%cooldown),58+index*122,h-139,23,GOLD if cooldown<=0 and (index!=2 or w.fury>=55) else DIM,false,-1)
   txt("Z   Talents    /    %d"%w.points,58,h-104,23,BONE,false,-1)
   if w.ward>0:txt("Ward   %.1f"%w.ward,cx,270,26,GOLD)
  if g.practice>=0:
   g.drill.panel(self,g)
   return
  if w.fort_active and not w.dead:g.walls.panel(self,false)
  elif w.drowned and not w.dead:g.surf.panel(self,false)
  elif w.crossing and not w.dead:g.ruins.panel(self,false)
  elif w.under and not w.dead:g.mirrors.draw_panel(self,false)
  elif w.north and not w.dead:g.cityview.panel(self)
  elif w.rebellion and not w.dead:
   g.rebel_scene.panel(self,false)
   var counsel=w.raid.tip(w) if w.march_id>=0 else w.raid.consequence()
   if counsel!='':
    var baseline=h-100 if w.march_id<0 else h-56
    var span=minf(size.x-40,60+body.get_string_size(counsel,HORIZONTAL_ALIGNMENT_LEFT,-1,26).x)
    draw_rect(Rect2(cx-span/2,baseline-32,span,46),Color(0.03,0.021,0.018,0.87))
    txt(counsel,cx,baseline,26,GOLD)
  elif w.vault>=0:
   if not w.dead and not w.arena:
    txt(g.Relics.NAMES[w.vault],cx,84,36,GOLD,true)
    txt("Tab   Survey       /       C   Relics       /       "+("Ward open" if w.maze.open else "Seek the key"),cx,h-52,28,BONE)
    var hint=g.vault_hint()
    if hint!="":txt("E   /   "+hint,cx,h-146,34,GOLD)
  elif w.over and not w.dead:compass()
  elif not w.arena:
   if w.home:
    txt('Safe camp   /   Weapons sheathed       WASD   Move       E   Talk       Tab   Fellowship       H   Guide',cx,h-42,26)
    if w.past:
     var dest=g.find_prop(15)
     var aim=dest+Vector3.UP*2.9
     var off=g.camera.is_position_behind(aim)
     var spot=g.camera.unproject_position(aim) if not off else Vector2(cx,320)
     spot=spot.clamp(Vector2(215,304),Vector2(r-215,h-294))
     rect(spot.x-177,spot.y-30,354,46,Color(BLACK,0.94))
     txt('Turn around for Istra' if off else 'Captain Istra   ·   %d m'%ceili(dest.distance_to(w.at)),spot.x,spot.y,26,GOLD)
     if not off:txt('▼',spot.x,spot.y+40,28,GOLD)
     rect(cx-512,h-162,1024,82,Color(BLACK,0.94))
     var order='Leave camp with Istra' if w.service.size()<6 else 'Celebrate the victory with Istra'
     txt('ENTER    /    '+order,cx,h-125,34,GOLD)
     txt('Talk to your crew if you like. Promises are optional and cost nothing.',cx,h-91,24,BONE)
    else:txt('I   Bestiary and training    /    Blue arch returns you to the road',cx,h-108,28,GOLD)
   else:txt('WASD   Move     Shift   Sprint     Space   Roll     Q   Lock     J / K   Attack     L   Guard     Tab   Map     H   Guide     Esc   Menu',cx,h-44,27)
   if not w.home and w.at.z> -8:txt("East arch   /   Open country         North   /   Dungeon         West arch   /   Chapel",cx,h-108,28,GOLD)
  if w.dead:
   rect(0,0,r,h,Color(BLACK,0.58))
   txt("The bell remembers",cx,h/2,74,RED,true)
   if w.p>=1:txt("Enter   /   Return to the fire",cx,h/2+102,33)
 elif s=='fortmap':g.walls.panel(self,true)
 elif s=='tidemap':g.surf.panel(self,true)
 elif s=='roadmap':g.ruins.panel(self,true)
 elif s=="keepmap":g.mirrors.draw_panel(self,true)
 elif s=="tactics":g.rebel_scene.panel(self,true)
 elif s=="citymap":g.cityview.chart(self)
 elif s=="realm":world_map()
 elif s=="gear":armory.draw(self,g)
 elif s=="map" and w.vault>=0:survey()
 elif s=="map":atlas.draw(self,g)
 elif s in ["intro","talk","duel","end","mercy","friend","night"]:
  rect(0,0,r,88,BLACK)
  rect(0,h-112,r,112,BLACK)
  grad(Vector2(0,h-110),Vector2(r,h-110),Vector2(r,h-408),Vector2(0,h-408),Color(BLACK,0.97))
  txt(g.header,cx,h-268,31,GOLD,true)
  words(g.lines[g.page],cx,h-203,1390,39)
  txt("Enter   Continue       /       Esc   Skip",cx,h-40,24,DIM,true)
 elif s in ["read","ledger","orders","report","smith_voice","reckoning","farewell"]:
  rect(0,0,r,h,Color(BLACK,0.67))
  draw_texture_rect(seal,Rect2(cx-97,134,194,194),false,GOLD)
  var ledger=s=="ledger"
  var known=g.selected in w.books
  var title=(g.Story.LORE[g.selected][0] if known else "Lost memory") if ledger else g.header
  var line=(g.Story.LORE[g.selected][1] if known else "Look for the gold light near the edges of "+g.Story.NAMES[int(g.selected/2)]+".") if ledger else g.lines[g.page]
  txt(title,cx,436,55,GOLD,true)
  rule(cx-490,481,980)
  words(line,cx,584,1190,44)
  txt("←     %d  /  6     →       Esc   Back"%(g.selected+1) if ledger else "Enter    /    %d of %d"%[g.page+1,g.lines.size()],cx,h-124,30,GOLD,true)
 elif s=="controls":
  rect(0,0,r,h,Color(BLACK,0.89))
  txt("Field orders",cx,139,52,GOLD,true)
  for i in 10:txt(["WASD   Move    /    Mouse   Orbit    /    Shift   Sprint    /    Space   Roll","J or left click   Cut    /    K or right click   Cleave    /    Q   Lock    /    T   Switch enemy","Hold L or Ctrl to guard. Raise it as a blow lands to riposte.","R   Drink    /    F   Wrath    /    G   Frenzy trades health for speed and power    /    E   Interact","Rest to refill flasks and level up. Fallen soldiers rise again when you rest.","Death drops your ash. Recover it before dying again. Bosses stay dead.","Blue coffers hold seals. Gold journals recover the six names. Speak to Lark for flasks.","Controller:  A   Interact    B   Roll    X   Drink    Y   Wrath    RB / RT   Attack    LB   Guard","Right stick click   Lock     /     Left stick click   Sprint     /     D-pad   Menu","F11   Fullscreen    /    F3   Performance    /    M   Audio    /    Esc   Pause"][i],cx,245+i*69,33)
  txt("Press a key to return",cx,h-76,28,GOLD)
 else:
  var title=s=="title"
  grad(Vector2.ZERO,Vector2(0,h),Vector2(1330,h),Vector2(1330,0),Color(BLACK,0.97))
  if not title:rect(0,0,r,h,Color(BLACK,0.48))
  var heading={"enlist":"A war of our own","verdict":"Judgment","title":"Bellgrave","camp":"Vigil fire","pause":"The company","gear":"Equipment","settings":"Settings","travel":"Ash roads","bonds":"Fellowship","promise":"Give your word","judgment":"Istra kneels","choice":"The last toll","credits":"The end"}.get(s,"")
  var y=516 if title else 295
  if s=='debt':
   heading=g.FortBook.LORDS[w.debt]
   words(g.FortBook.CHOICE[w.debt][0],r*0.5,h*0.57,r*0.72,40)
   txt(['Restore health and flasks, +3 max health','240 ash, 4 iron and 3 bone'][g.menu],cx,h-163,30,GOLD)
  if s=='toll':
   heading=g.TideBook.LORDS[w.sentence]
   words(g.TideBook.JUDGMENT[w.sentence][0],r*0.5,h*0.57,r*0.72,40)
   txt(['Restore flasks and gain six health','Gain a talent point, full wrath and 350 ash'][g.menu],cx,h-163,30,GOLD)
  if s=='rescue':
   heading=g.Survivors.NAMES[w.road.pending]
   words(g.Survivors.CHOICES[w.road.pending][0],r*0.5,h*0.57,r*0.72,40)
   txt('Mercy   /   +3 health limit       •       Seizure   /   120 ash and 2 iron',cx,h-162,28,GOLD)
  if s=='ransom':
   heading='The price of passage'
   words(g.Survivors.EXIT[0],r*0.5,h*0.57,r*0.72,40)
   txt(['Take 450 ash','Pay up to 350 ash','Two talents; lose 15% weapon strength until Orret falls'][g.menu],cx,h-162,28,GOLD)
  if s=="verdict":words(g.Company.VOW[w.march_id][0] if w.march_id>=0 else g.Revolt.DECISIONS[w.raid.id][0],r*0.5,h*0.57,r*0.72,40)
  if s=="law":
   heading="Law of the crown"
   words(g.cityview.BOOK.VOW[w.laws.size()][0],r*0.5,h*0.57,r*0.72,40)
  if s=="oath":
   heading=g.Book.NAMES[w.trial]
   words(g.Book.VOW[w.trial][0],cx,h*0.57,r*0.72,40)
  if s=="decree":
   heading="The price"
   words(g.mirrors.Tale.DECISION[int(w.hollow.current/3)][0],r*0.5,h*0.57,r*0.72,40)
  if title:
   draw_texture_rect(seal,Rect2(330,70,176,176),false,GOLD)
   txt("BELLGRAVE",420,347,105,BONE,true)
   txt("T H E    H O L L O W    C R O W N",420,401,26,GOLD,true)
  else:txt(heading,105,151,65,BONE,true,-1)
  var subtitle={"camp":"%d ash    /    Next level: %d ash     /     Blade +%d"%[w.coins,w.cost(),w.flame],"pause":"%d health    /    %d stamina    /    %d ash"%[w.maxhp(),w.maxsp(),w.coins],"gear":"Each stance changes speed, damage and wrath.","credits":"%d slain    /    %d deaths    /    %d memories    /    %d min"%[w.kills,w.deaths,w.books.size(),int(w.elapsed()/60)],"choice":"The dead are listening."}.get(s,"")
  if s=='pause':txt('Journey    %02d:%02d:%02d       /       U    Records'%[int(w.elapsed()/3600),int(w.elapsed()/60)%60,int(w.elapsed())%60],r*0.25,h-132,27,GOLD)
  if not title:txt(subtitle,110,215,30,GOLD,false,-1)
  if s=="camp":txt("Y  /  Forge",r-110,h-62,30,GOLD,true,1)
  var rows=g.choices()
  for i in rows.size():
   var active=g.menu==i
   var line=rows[i]
   if s=="gear":
    if i==w.style or (i>=3 and i==w.oath+3 and w.oath>=0):line+="    /    equipped"
    elif i>=3 and i<6 and not i-3 in w.chests:line="Sealed    /    "+g.Story.NAMES[i-3]
   if active:
    grad(Vector2(94,y-43),Vector2(94,y+16),Vector2(810,y+16),Vector2(810,y-43),Color("774328"))
    rect(94,y-43,4,59,GOLD)
   txt(str(i+1).pad_zeros(2),126,y,23,GOLD,true,-1)
   txt(line,186,y,37 if active else 33,BONE if active else DIM,false,-1)
   y+=64 if s=="travel" else 75
  txt("↑ ↓    Choose       Enter    Accept       Esc    Back       F11    Fullscreen",110,h-62,27,DIM,false,-1)
 if g.life>0 and s=="play":txt(g.toast,cx,h-312,34,GOLD,true)
 if g.show_fps:txt(str(Engine.get_frames_per_second())+" FPS",r-38,h-12,21,GOLD,false,1)
func survey():
 var w=g.w
 var m=w.maze
 rect(0,0,size.x,size.y,Color(BLACK,0.96))
 var origin=Vector2(233,792)
 for cell in m.cells:
  var p=origin+Vector2(cell)*28
  rect(p.x-13,p.y-13,26,26,Color("704f35") if m.visited.has(cell) else Color("29222a"))
  if cell==m.key and not m.open:txt("K",p.x,p.y+9,27,GOLD,true)
  if cell==m.gate:txt("+" if m.open else "X",p.x,p.y+9,28,RED,true)
  if cell==m.sanctum:txt("B",p.x,p.y+9,28,GOLD,true)
  if cell==Vector2i.ZERO:txt("E",p.x,p.y+9,27,GOLD,true)
 var here=origin+Vector2(w.at.x,w.at.z)*3.5
 draw_circle(here,11,BLACK)
 draw_circle(here,8,BONE)
 draw_line(here,here+Vector2(-sin(g.yaw),-cos(g.yaw))*25,BONE,3)
 txt(g.Relics.NAMES[w.vault],1360,243,40,GOLD,true)
 rule(1060,290,605)
 words(g.Relics.TALES[w.vault],1360,366,610,33)
 txt("K   Key     /     X   Seal     /     B   Keeper     /     E   Exit",1360,630,28,GOLD)
 txt("%d of %d tiles charted"%[m.visited.size(),m.cells.size()],1360,729,32)
 txt("Hidden caches   /   %d of 3"%(3-g.hidden_loot.size()),1360,793,29,GOLD)
 txt("Tab   /   Return",1360,897,26,DIM,true)
func compass():
 var w=g.w
 var f=g.frontier
 var cx=size.x/2
 var h=size.y
 if not w.arena:
  txt("B   Horse      Shift   Gallop      Tab   Atlas      E   Interact      N   Journal      V   Rune      Q   Lock      Esc   Menu",cx,h-43,27)
  var label=f.prompt()
  if f.current==12 and label=="":txt("Sail north from the boat in Hearth Village",cx,h-109,26,GOLD)
  if label!="":
   rect(cx-365,h-219,730,68,Color(BLACK,0.88))
   txt("E    /    "+label,cx,h-174,32,GOLD)
  rule(cx-257,71,514)
  var dir=Vector3.FORWARD.rotated(Vector3.UP,g.yaw)
  for i in 4:
   var a=dir.signed_angle_to(Vector3.FORWARD.rotated(Vector3.UP,-i*PI/2),Vector3.UP)
   if abs(a)<1.55:txt(["N","E","S","W"][i],cx-a*163,60,24,DIM,true)
  if w.active_thread>=0:
   var v=f.story_target()-w.at
   var bearing=dir.signed_angle_to(v.normalized(),Vector3.UP)
   var blue=Color("72e3ee")
   draw_circle(Vector2(cx-clampf(bearing,-1.55,1.55)*163,82),8,blue)
   txt((w.DESTS[w.chapter()] if w.quest_step==1 else w.PILGRIMS[w.active_thread])+"   /   %d m"%roundi(v.length()),cx,155,26,blue)
  if w.waypoint>=0:
   var delta=w.site(w.waypoint)-w.at
   var a=dir.signed_angle_to(delta.normalized(),Vector3.UP)
   var xx=cx-clampf(a,-1.55,1.55)*163
   draw_circle(Vector2(xx,71),8,GOLD)
   txt(f.Lore.SITES[w.waypoint][0]+"   /   %d m"%roundi(delta.length()),cx,115,26,GOLD)
  if w.rune>=0:txt(w.RUNES[w.rune],size.x-64,200,26,GOLD,false,1)
func world_map():
 var w=g.w
 var f=g.frontier
 var c=f.cursor
 var name_site=f.Lore.SITES[c]
 rect(0,0,size.x,size.y,Color(BLACK,0.965))
 txt("Dominion",128,121,57,GOLD,true,-1)
 txt("%d / 25   found       %d / 16   contracts       %d / 4   titans"%[w.visited.size(),w.finished(),w.conquered.size()],1788,113,29,DIM,false,1)
 rule(128,153,1660)
 var center=Vector2(606,564)
 for j in 3:
  rect(130,182+j*252,952,252,[Color("1a2530"),Color("26251f"),Color("301c19")][j])
 for k in 5:
  var x=center.x+(k-2)*192
  var y=center.y+(k-2)*150
  draw_line(Vector2(x,center.y-300),Vector2(x,center.y+300),Color(GOLD,0.25),2)
  draw_line(Vector2(center.x-384,y),Vector2(center.x+384,y),Color(GOLD,0.25),2)
 for i in 25:
  var p=w.site(i)
  var at=center+Vector2(p.x*0.96,p.z*0.75)
  var col=GOLD if i in w.visited else DIM
  if i in w.LAIRS:col=RED if w.LAIRS.find(i) not in w.conquered else GOLD
  if i in w.GATES:col=Color("7dcede")
  draw_circle(at,29,BLACK)
  draw_arc(at,28,0,TAU,36,col,2,true)
  if i==w.waypoint:draw_arc(at,35,0,TAU,36,GOLD,2,true)
  if i in f.ALTARS:txt("✦",at.x+37,at.y-19,25,GOLD)
  if i==c:
   rect(at.x-76,at.y-54,152,108,Color(GOLD,0.17))
   rule(at.x-76,at.y-54,152)
   rule(at.x-76,at.y+54,152)
  var short_name="Keep" if i in w.TOWNS else ("Gate" if i in w.GATES else "Titan")
  if i in w.TOWNS:short_name=["Village","Fort","Abbey","Port"][f.town_kind(w.TOWNS.find(i))]
  txt(str(i+1).pad_zeros(2),at.x,at.y+9,24,col,true)
  txt(short_name,at.x,at.y+49,21,col,true)
 if w.active_thread>=0:
  var story=f.story_target()
  var marker=center+Vector2(story.x*0.96,story.z*0.75)
  draw_arc(marker,20,0,TAU,22,Color.CYAN,3,true)
 var player=center+Vector2(w.at.x*0.96,w.at.z*0.75)
 draw_circle(player,10,BLACK)
 draw_circle(player,7,BONE)
 if w.lost>0 and w.lost_zone==-2:draw_circle(center+Vector2(w.grave.x*.96,w.grave.z*.75),9,RED)
 var rx=1452
 txt("%02d   /   %d metres"%[c+1,roundi(w.at.distance_to(w.site(c)))],rx,236,26,DIM,true)
 txt(name_site[0],rx,304,mini(44,int(1010.0/name_site[0].length())),GOLD,true)
 words(name_site[1],rx,364,636,30)
 rule(rx-289,509,578)
 var info=""
 if c in w.GATES:info="Crossing    /    "+f.GATE_NAMES[w.GATES.find(c)]
 elif c in w.LAIRS:info=w.TITANS[w.LAIRS.find(c)]
 else:info=f.Lore.CONTRACTS[w.TOWNS.find(c)][1]
 txt(info,rx,569,33,BONE)
 if c in w.TOWNS:
  txt("F   /   Ride here" if c in w.visited else "Visit to unlock travel",rx,613,25,GOLD,true)
  txt("NW well    /    "+g.Relics.NAMES[w.TOWNS.find(c)],rx,655,25,DIM)
 if w.tracker>=0:
  var q=w.tracker
  txt(f.Lore.CONTRACTS[q][0],rx,710,30,GOLD)
  var job="Seek the relic at "+f.Lore.SITES[w.destination(q)][0] if w.quests[q]==1 else "Return to "+f.Lore.SITES[w.TOWNS[q]][0]
  words(job,rx,757,617,29)
 else:words("At settlements, look for the lantern. The locals trade ash for recovered relics.",rx,721,580,28)
 txt("%d / 40    road patrols defeated"%w.cleansed.size(),rx,891,28,DIM)
 rule(128,963,1660)
 txt("WASD    Select         Enter    Mark         F    Travel         Q    Track next contract         Tab    Close",size.x/2,1024,30,GOLD)