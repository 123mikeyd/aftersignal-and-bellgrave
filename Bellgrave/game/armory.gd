extends RefCounted

const TITLE = preload("res://title.ttf")
const BODY = preload("res://body.ttf")
const GOLD = Color("eabf78")
const IVORY = Color("fff0d8")
const DUST = Color("c0b5a6")
const INK = Color("0c0c12")
const RULE = Color("675342")
const STEEL = Color("87919a")
const POWER = [1.0, 0.81, 0.92]
const PERIOD = [1.0, 0.76, 0.94]
const HARM = [1.0, 0.91, 0.84]

func _text(c, x, y, s, size, color, title=false, right=false):
 var font = TITLE if title else BODY
 if right: x -= font.get_string_size(s,0,-1,size).x
 c.draw_string(font,Vector2(roundf(x),roundf(y)),s,0,-1,size,color)

func _line(c,x,y,u,v,color,width=1.0):
 c.draw_line(Vector2(x,y),Vector2(u,v),color,width,true)

func _plate(c,coords,fill,edge=null):
 var points=PackedVector2Array()
 for i in range(0,coords.size(),2):points.append(Vector2(coords[i],coords[i+1]))
 c.draw_colored_polygon(points,fill)
 if edge!=null:
  points.append(points[0])
  c.draw_polyline(points,edge,1.4,true)

func _gem(c,x,y,r,color):
 _plate(c,[x,y-r,x+r,y,x,y+r,x-r,y],color)

func _fit(s,size,width):
 while size>16 and BODY.get_string_size(s,0,-1,size).x>width:size-=1
 return size

func draw(c:Control,g):
 var w=g.w
 var rows=g.choices()
 var right=c.size.x-90
 c.draw_rect(Rect2(Vector2.ZERO,c.size),Color("101016"))
 c.draw_rect(Rect2(0,0,967,c.size.y),Color("151419"))
 for x in [961,968]:_line(c,x,0,x,c.size.y,RULE)
 for y in [53,c.size.y-53]:
  _line(c,72,y,right+18,y,RULE)
  for x in [72,964,right+18]:_gem(c,x,y,5,GOLD)
 _text(c,90,115,"THE LAST COMPANY     /     ARMORY",21,GOLD,true)
 _text(c,930,115,"Vigor %d    ·    Strength %d    ·    Endurance %d"%w.stats,24,DUST,false,true)
 _text(c,87,194,"Equipment",68,IVORY,true)
 _text(c,930,184,"%d ash"%w.coins,32,GOLD,false,true)
 _text(c,180,236,"Loadout",18,DUST,true)
 _text(c,472,236,"Effect",18,DUST,true)
 _text(c,906,236,"State",18,DUST,true,true)
 var effect="%+.1f%% power   ·   %+.1f%% swing time"%[(w.weapon_power()-1)*100,(w.weapon_delay()-1)*100]
 if w.weapon_power()==1.0 and w.weapon_delay()==1.0:effect="Standard power and swing time"
 var effects=["Full power   ·   Normal swing","−19% power   ·   −24% swing time","−8% power   ·   −6% time   ·   +7 wrath","18% less harm taken","Heal 12 HP per kill" if w.rune!=2 else "Rune already heals 23 per kill","+25% strike and art damage",effect,["No harm reduction","9% less harm taken","16% less harm taken"][w.armor],"Keep this loadout"]
 var available=[]
 for j in g.BLADES.size():
  if w.unlocked(j):available.append(j)
 for i in rows.size():
  var y=295+75*i
  var selected=i==g.menu
  var locked=i>=3 and i<6 and i-3 not in w.chests
  var worn=i==w.style or (i>=3 and i<6 and i-3==w.oath)
  var tone=GOLD if selected or worn else (Color("ac9f94") if locked else DUST)
  var name=rows[i].get_slice("/",1 if i in [6,7] else 0).strip_edges()
  if i==6:name+="  +%d"%w.temper[w.weapon]
  if selected:
   c.draw_rect(Rect2(90,y-45,840,74),Color("572629"))
   c.draw_rect(Rect2(90,y-45,840,74),GOLD,false,1.5)
   _plate(c,[90,y-21,101,y-8,90,y+5],GOLD)
  elif i in [0,3,6,8]:_line(c,90,y-45,930,y-45,RULE)
  else:_line(c,176,y-45,930,y-45,Color("353138"))
  _icon(c,Vector2(137,y-8),i,tone)
  _text(c,180,y,name,_fit(name,33,274),tone if locked else IVORY)
  _text(c,472,y,effects[i],_fit(effects[i],25,326),IVORY if selected else DUST)
  var state="Locked" if locked else ("Worn" if worn else "")
  if i<3 and worn:state="Active"
  if i==6:state="Cycle" if available.size()>1 else "Only set"
  if i==7:state="Cycle" if w.unlocked(1) or w.unlocked(2) else "Only set"
  _text(c,906,y,state,18,tone,true,true)
 _line(c,90,926,930,926,RULE)
 var hint=""
 if g.menu<3:
  var preview=_build(w,g.menu)
  hint="%s   /   Light %.1f in %.2f s     Heavy %.1f in %.2f s     %d wrath per hit"%[w.STYLES[g.menu],preview.light,0.48*preview.time,preview.heavy,0.91*preview.time,preview.wrath]
 if g.menu in [3,4,5]:
  var j=g.menu-3
  hint="Blue coffer   /   "+g.Story.NAMES[j] if j not in w.chests else ["Take fewer wounds. Replaces your current oath.","Kill to recover health. Does not stack with the healing rune.","Boost every strike and weapon art. Replaces your current oath."][j]
 elif g.menu==6:
  hint="Weapons unlocked   %d / %d"%[available.size(),g.BLADES.size()]
  if available.size()>1:
   var next=available[(available.find(w.weapon)+1)%available.size()]
   hint+="     ·     Next   /   %s +%d   ·   %s"%[g.BLADES[next],w.temper[next],w.TECH[next]]
  else:hint+="     ·     Search the mines, vaults and palace."
 elif g.menu==7:
  hint="Find Salt knight in the mines or Royal mail at the palace."
  for step in [1,2]:
   var next=(w.armor+step)%3
   if w.unlocked(next):
    hint="Next   /   %s     ·     Harm taken   %.1f%%  to  %.1f%%     ·     Same swing time"%[g.PLATE[next],100*_harm(w,w.armor),100*_harm(w,next)]
    break
 elif g.menu==8:hint="Return with your current equipment."
 _text(c,90,968,hint,_fit(hint,27,840),GOLD)
 _text(c,90,1005,"Enter   /   Select or cycle                  Esc   /   Return",23,DUST)
 var center=(970+right-264)*0.5
 _knight(c,Vector2(center,469),w)
 var relic="No relic"
 if w.relic>=0:
  var rank=int(w.relic/4)
  var bonus=["+%.1f%% swing power"%(4+2.5*rank),"−%d%% swing time"%(8+2*rank),"−%d%% harm"%(10+3*rank),"+%d wrath per hit"%(3+rank)]
  relic=g.Relics.TITLES[w.relic]+"   /   "+bonus[w.relic%4]
 _center(c,center,1000,relic,24,DUST)
 _technique(c,center,w)
 _stats(c,w,right)

func _center(c,x,y,s,size,color):
 size=_fit(s,size,540)
 _text(c,x-BODY.get_string_size(s,0,-1,size).x/2,y,s,size,color)

# War.strike applies these to direct hits, including arts, but not to burn ticks.
func _strike(w,force):
 var factor=1.0+0.085*w.skills[1]+0.03*w.prayers.count(1)
 if w.decisions.size()>=4:factor*=1.0+0.023*w.decisions.count(1)
 if w.rune==1 and w.hp<w.maxhp()*0.5:factor*=1.35
 if w.rune==3 and force>=2:factor*=1.18
 return factor*(1.25 if w.oath==2 else 1.0)

func _build(w,stance):
 # First frontal swing against an alert foe. No combo, ambush or large-target bonus.
 var power=(1.0+w.stats[1]*0.115+w.flame*0.15)*POWER[stance]*w.weapon_power()
 var duration=PERIOD[stance]*w.weapon_delay()
 if w.rage>0:
  power*=1.45
  duration/=1.3
 var wrath=17 if stance==2 else 10
 if w.relic>=0 and w.relic%4==3:wrath+=3+int(w.relic/4)
 return {"light":38*power*_strike(w,1),"heavy":81*power*_strike(w,2),"time":duration,"wrath":wrath}

func _harm(w,armor):
 var harm=HARM[armor]*(0.82 if w.oath==0 else 1.0)*(0.65 if w.aid else 1.0)*(1+0.22*w.cycle)
 if w.relic>=0 and w.relic%4==2:harm*=0.9-0.03*int(w.relic/4)
 if w.ward>0:harm*=0.22 if w.order_id==0 else 0.44
 return harm

func _technique(c,x,w):
 var id=w.weapon
 var effect=["Strike a line ahead for 8 m","Sweep 5 m around you   ·   +8 stamina per hit","Pierce a line ahead for 15 m","Freeze foes ahead within 4.5 m for 1.7 s","Break poise in a 9 m line, then dash forward","Sweep 6 m around you   ·   3 poise damage","Reap a 5 m circle   ·   +7 HP per hit","Stagger all foes within 8 m for 1.25 s"][id]
 var damage=[145,111,124,95,123,126,106,158][id]*(1+w.stats[1]*0.084+w.flame*0.1)*_strike(w,2)
 var cooldown=[10,9,10,8,9,10,11,13][id]
 _center(c,x,882,"X    /    "+w.TECH[id],33,GOLD)
 _center(c,x,920,effect,26,IVORY)
 _center(c,x,956,"%.1f damage    ·    36 stamina    ·    %d s cooldown"%[damage,cooldown],25,DUST)

func _stats(c,w,right):
 var x=right-254
 var build=_build(w,w.style)
 var reach=[0.0,-0.17,0.27,-0.15,0.8,0.25,0.6,-0.12][w.weapon]
 var oath="Unbound" if w.oath<0 else w.GIFTS[w.oath].get_slice("/",0).strip_edges()
 _text(c,x,120,"On the field",26,GOLD,true)
 _text(c,x,172,w.STYLES[w.style],37,IVORY)
 _text(c,x,209,oath,29,DUST)
 var sections=[
  [["Health",str(w.maxhp())],["Stamina",str(w.maxsp())],["Harm taken","%.1f%%"%(100*_harm(w,w.armor))],["Wrath / hit",str(build.wrath)]],
  [["Damage","%.1f"%build.light],["Swing","%.2f s"%(0.48*build.time)],["Reach","%.2f m"%(3.05+reach)]],
  [["Damage","%.1f"%build.heavy],["Swing","%.2f s"%(0.91*build.time)],["Reach","%.2f m"%(3.6+reach)]]]
 var y=232
 for n in 3:
  _line(c,x,y,right,y,RULE)
  _gem(c,x,y,4,GOLD)
  _text(c,x,y+34,["Vitals","Light   /   16 SP","Heavy   /   29 SP"][n],21,GOLD,true)
  y+=71
  for pair in sections[n]:
   _text(c,x,y,pair[0],27,DUST)
   _text(c,right,y,pair[1],29,IVORY,false,true)
   y+=40
  y+=4
 _line(c,x,y,right,y,RULE)
 _text(c,x,y+31,"Blade +%d   ·   Temper +%d"%[w.flame,w.temper[w.weapon]],23,GOLD)
 var penalty=w.road.get('ransom',-1)==2 and not w.cleared[0]
 _text(c,x,y+62,"Capital: −15% swing power" if penalty else "Capital: no penalty",22,Color("ffa58e") if penalty else DUST)
 _text(c,x,y+93,"First hit   ·   Alert foe",22,DUST)
 var active=[]
 if w.rage>0:active.append("Frenzy")
 if w.ward>0:active.append("Ward")
 if w.rune==1 and w.hp<w.maxhp()*0.5:active.append("Low HP")
 if w.rune==3:active.append("Heavy rune")
 var status="  ·  ".join(active)
 _text(c,x,y+124,status,_fit(status,22,254),GOLD)

func _icon(c,pos,i,color):
 c.draw_set_transform(pos)
 match i:
  0,6:
   c.draw_set_transform(pos,0.65 if i==6 else 0.0)
   _plate(c,[0,-23,5,-14,3,7,0,12,-3,7,-5,-14],color)
   _line(c,-11,6,11,6,color,3)
   _line(c,0,6,0,19,color,3)
   _gem(c,0,18,4,color)
  1:
   for s in [-1,1]:
    _line(c,-14*s,16,17*s,-18,color,2.5)
    _line(c,-15*s,3,-2*s,15,color,3)
  2:
   c.draw_arc(Vector2.ZERO,14,0,TAU,40,color,2,true)
   _plate(c,[0,-23,4,-4,17,0,4,4,0,23,-4,4,-17,0,-4,-4],color)
  3:
   _plate(c,[0,-15,15,-18,13,5,0,19,-13,5,-15,-18],INK,color)
   _line(c,0,-11,0,12,color,3)
  4:
   _plate(c,[0,-21,13,2,12,11,6,17,0,19,-8,16,-13,9,-12,1],color)
   _line(c,-7,3,-5,11,INK,2)
  5:
   for s in [-1,1]:_plate(c,[0,19,s*17,-14,s*4,-5,0,-22],color)
  7:
   _plate(c,[-8,-18,0,-11,8,-18,19,-11,11,0,13,14,0,19,-13,14,-11,0,-19,-11],INK,color)
   for s in [-1,1]:_line(c,0,7,10*s,1,color,2)
  8:
   _line(c,-16,0,16,0,color,2)
   for s in [-1,1]:_line(c,-16,0,-4,12*s,color,2)
 c.draw_set_transform(Vector2.ZERO)

# Half-patterns cut along the spine. The far side stays in shadow.
func _knight(c,origin,w):
 c.draw_set_transform(origin)
 var halo=Vector2(0,-128)
 for r in [274,258,231,146,140,112]:
  c.draw_arc(halo,r,0,TAU,144,Color(GOLD,0.26),1.2,true)
 for i in 96:
  var d=Vector2.from_angle(i*TAU/96)
  c.draw_line(halo+d*146,halo+d*(252 if i%4==0 else 220),Color(GOLD,0.20),1,true)
  if i%4==0:c.draw_circle(halo+d*266,2,GOLD)
 _line(c,-209,380,209,380,RULE)
 var cloth=[Color("922f2b"),Color("26638a"),Color("433749")][w.armor]
 var metal=[STEEL,Color("bbd7e7"),Color("d7a358")][w.armor]
 for s in [-1,1]:
  c.draw_set_transform(origin,0,Vector2(s,1))
  var mid=metal.darkened(0.16 if s<0 else 0.48)
  var light=metal.lightened(0.36) if s<0 else metal
  var shade=metal.darkened(0.68)
  # Torn mantle, fitted chausses and articulated greaves.
  _plate(c,[0,-260,120,-235,178,36,223,315,178,279,185,331,136,312,117,357,0,293],cloth.darkened(0.53),cloth)
  for j in 6:
   var x=92+j*17
   _plate(c,[90,-183,x+17,284-j%3*42,x,251],cloth.darkened(j*0.09))
  _plate(c,[11,0,88,7,95,171,109,311,72,340,42,203,31,139],shade,INK)
  _plate(c,[43,181,98,171,110,209,100,301,115,330,69,336],mid,light)
  _plate(c,[70,197,102,190,91,294,103,321,79,314],shade)
  _line(c,71,209,79,310,light,3)
  _plate(c,[35,165,56,139,98,152,114,180,83,207,47,196],mid,GOLD)
  _plate(c,[43,170,71,154,86,189,65,184],light)
  _plate(c,[64,314,103,308,123,342,166,362,168,376,63,373],shade,mid)
  for j in 5:_line(c,71+j*10,328+j*8,106+j*8,320+j*9,mid,4)
  # Mail skirt and overlapping tassets.
  _plate(c,[0,-60,79,-62,98,102,18,163,0,151],cloth,INK)
  _line(c,33,146,17,8,GOLD,2)
  for j in range(5,-1,-1):
   var y=-39+j*24
   _plate(c,[26,y,84+j*5,y-14,94+j*5,y+14,38,y+41],mid,INK)
   _line(c,40,y+35,90+j*5,y+11,light,2)
   c.draw_circle(Vector2(48,y+24),2,GOLD)
  # Ribbed breastplate and fluted pauldrons.
  _plate(c,[0,-257,103,-236,114,-179,74,-79,86,-42,0,-17],mid,INK)
  for j in 5:
   var y=-179+j*27
   _plate(c,[0,y,85,y-36,75,y-9,0,y+33],shade,INK)
   _line(c,0,y+24,75,y-13,mid,5)
  _plate(c,[0,-244,75,-240,99,-209,78,-171,0,-119],mid,light)
  for j in 7:_line(c,9,-134-j*5,70-j*5,-183-j*4,light,1.5)
  _plate(c,[88,-206,150,-178,165,-64,111,-42,89,-116],shade,INK)
  for j in range(3,-1,-1):
   var y=-241+j*23
   _plate(c,[69+j*9,y,109,y-16,147,y+4,166,y+47,126,y+34,84+j*6,y+55],mid,INK)
   _line(c,88+j*6,y+48,127,y+28,light,2)
   _line(c,127,y+28,158,y+39,GOLD,2)
   c.draw_circle(Vector2(125,y+20),3,GOLD)
  for j in 11:_line(c,102+j*4,-247+j*2,121+j*3,-219+j,light)
  # Gorget, close helm and pierced visor.
  _plate(c,[0,-281,59,-281,80,-235,0,-196],cloth,INK)
  for j in 4:_line(c,1,-207-j*8,67,-234-j*6,cloth.lightened(0.23),2)
  _plate(c,[0,-370,32,-356,53,-332,56,-293,41,-243,0,-220],mid,light)
  _plate(c,[0,-366,20,-352,33,-322,0,-315],light)
  _plate(c,[0,-314,60,-330,50,-304,0,-287],INK,GOLD)
  _line(c,9,-304,43,-313,Color("e47945"),2)
  _plate(c,[0,-302,51,-297,41,-253,0,-222],mid,light)
  for j in 6:_line(c,8+j*6,-285,8+j*6,-249-j*3,INK,3)
  _line(c,0,-365,0,-224,GOLD,2)
  # Vambraces slope inward to the grip.
  _plate(c,[163,-95,148,-47,23,-62,15,-110,120,-124],mid,INK)
  for j in 6:
   var x=37+j*18
   _line(c,x,-108-j*2,x+13,-67+j*2,shade,5)
   _line(c,x+4,-108-j*2,x+17,-67+j*2,light,1.5)
  _plate(c,[119,-127,155,-133,180,-97,154,-50,136,-77],shade,GOLD)
  _gem(c,153,-96,10,mid)
 c.draw_set_transform(origin)
 if w.weapon>=3:
  _vault_weapon(c,w.weapon)
 elif w.weapon==1:
  _line(c,0,-156,0,369,Color("925539"),15)
  for s in [-1,1]:
   c.draw_set_transform(origin,0,Vector2(s,1))
   _plate(c,[0,252,60,233,104,191,117,273,99,344,63,372,54,314,0,292],STEEL,IVORY)
   _plate(c,[0,262,65,247,100,213,98,285,72,340,64,302,0,285],Color("353946"),GOLD)
  c.draw_set_transform(origin)
 else:
  for j in 20:
   var y=-24+j*20
   var a=sin(j*1.45)*8 if w.weapon==2 else 0.0
   var b=sin((j+1)*1.45)*8 if w.weapon==2 else 0.0
   var r=minf(19,(20-j)*5)
   var t=minf(19,(19-j)*5)
   _line(c,a,y,b,y+20,STEEL,6)
   for s in [-1,1]:
    _plate(c,[a,y,a+s*r,y,b+s*t,y+20,b,y+20] if t>0 else [a,y,a+s*r,y,b,y+20],IVORY if s<0 else STEEL)
    _line(c,a,y,b,y+20,RULE,1.5)
  _line(c,0,-159,0,-31,Color("744933"),15)
  _plate(c,[-102,-51,-85,-48,0,-39,85,-48,102,-51,83,-32,0,-16,-83,-32],Color("a07643"),GOLD)
 _gem(c,0,-157,17,GOLD)
 _gem(c,0,-157,10,cloth if w.oath<0 else [STEEL,Color("cc3433"),Color("a2dbd7")][w.oath])
 for j in 7:
  var y=-126+j*12
  var x=-13 if j<4 else 13
  _plate(c,[x-24,y,x+20,y-3,x+27,y+8,x+18,y+15,x-23,y+12],metal.darkened(0.33),INK)
  _line(c,x-17,y+3,x+17,y+1,IVORY,1.5)
 c.draw_set_transform(Vector2.ZERO)

# Point-down vault arms share the knight's two-handed grip.
func _vault_weapon(c,id):
 var end=[-18,278,93,252,304][id-3]
 var iron=Color("353946")
 _line(c,0,-157,0,end,INK,22)
 _line(c,0,-157,0,end,Color("784332"),16)
 _line(c,-5,-151,-5,end,GOLD,2)
 for y in [-32,-22,end-14,end-4]:_line(c,-11,y,11,y,GOLD,4)
 match id:
  3: # Twin bevels, long fuller and swept quillons.
   for s in [-1,1]:
    _plate(c,[0,-24,35*s,3,27*s,48,21*s,301,0,377],STEEL if s>0 else IVORY,IVORY)
    _plate(c,[0,-21,21*s,6,11*s,50,7*s,297,0,351],iron,GOLD)
    _plate(c,[0,-34,86*s,-25,122*s,7,79*s,-5,0,-12],RULE,GOLD)
   for y in [10,36,62]:_gem(c,0,y,8,GOLD)
  4: # Axe, rear pick and spear point.
   _plate(c,[-7,209,-63,189,-113,138,-125,228,-92,301,-65,263,-7,247],STEEL,IVORY)
   _plate(c,[-7,218,-71,197,-105,167,-98,231,-83,268,-65,246,-7,237],iron,GOLD)
   _plate(c,[4,197,66,218,98,269,48,244,4,241],STEEL,IVORY)
   _plate(c,[0,377,-21,285,0,249,21,285],STEEL,IVORY)
   _line(c,0,260,0,362,IVORY,3)
   _gem(c,0,225,23,GOLD)
   _gem(c,0,225,14,iron)
  5:
   for j in 9:
    var r=10 if j%2==0 else 4
    _plate(c,[0,85+j*17,r,99+j*17,0,113+j*17,-r,99+j*17],iron,IVORY)
   var hub=Vector2(0,293)
   for j in 12:
    var d=Vector2.from_angle(j*TAU/12)
    c.draw_colored_polygon(PackedVector2Array([hub+d*83,hub+d.rotated(-0.23)*47,hub+d.rotated(0.23)*47]),IVORY)
   c.draw_circle(hub,54,iron)
   c.draw_circle(hub,53,GOLD,false,3,true)
   for j in 8:
    var p=hub+Vector2.from_angle(j*TAU/8)*36
    _gem(c,p.x,p.y,8,STEEL)
   _gem(c,0,293,22,GOLD)
   _gem(c,0,293,13,INK)
  6:
   _plate(c,[32,211,-4,188,-94,208,-154,257,-174,314,-151,371,-137,314,-100,284,-31,266,27,268],STEEL,IVORY)
   _plate(c,[25,218,-9,198,-91,217,-146,261,-167,312,-153,345,-149,302,-106,264,-34,243,20,250],iron,GOLD)
   _gem(c,0,230,18,GOLD)
  7:
   _plate(c,[-130,233,-107,213,0,233,107,213,130,233,130,327,107,347,0,327,-107,347,-130,327],STEEL,IVORY)
   _plate(c,[-98,229,0,244,98,229,98,331,0,316,-98,331],iron,GOLD)
   for s in [-1,1]:
    for x in [49,71,108]:_line(c,x*s,233,x*s,327,GOLD,3)
   _gem(c,0,280,47,GOLD)
   _gem(c,0,280,42,INK)
   c.draw_polyline(PackedVector2Array([Vector2(0,308),Vector2(0,254),Vector2(16,272),Vector2(-15,289)]),Color("87f3f2"),4,true)
