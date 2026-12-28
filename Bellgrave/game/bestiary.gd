extends RefCounted

# Stable hunt IDs, not the order in which the roads were travelled.
const START = [0,5,9,14,18,22,28]
const ROAD = ["The campaign", "The capital", "The sea", "Winter", "The keep", "The orders", "The fortress"]
const ROSTER = [preload("res://story.gd").BOSSES, preload("res://exilebook.gd").BOSSES,
 preload("res://tidebook.gd").LORDS, preload("res://snowbook.gd").KINGS,
 preload("res://abyss.gd").BOSSES, preload("res://orderbook.gd").NAMES,
 preload("res://fortbook.gd").LORDS]
const TITLE = preload("res://title.ttf")
const BODY = preload("res://body.ttf")
const INK = Color("19151a")
const GOLD = Color("e8ba77")
const BONE = Color("fae9cb")
const PAPER = Color("e0c394")
const RED = Color("a63726")
const WASH = Color("82634e")

# Observation, then response. Extra arena marks run independently of the attack cycle.
const NOTES = [
 ["The horns come first. A cut follows the charge, then the whole floor shakes under his fist.","Slip past the rush once he stops turning. Get six paces clear for the slam, then bait the last cut."],
 ["Five thorns at a time. She slips a cut between two fans and ends with a slam.","Move across the first fan. Let her close, dodge the cut and keep moving for the second volley."],
 ["Three seals on the bell. Each time one breaks, the old marks vanish and the toll draws a longer line.","Cross the line at a right angle. The second seal opens with burial; the last opens with a rush, a slam and another rush."],
 ["She fights in threes. A charge and two cuts; a slam, a charge and a fan of bolts.","Count the blows. She barely pauses between the first two. Answer after the second cut or the volley."],
 ["The first grave opens underfoot. The others wind out from it, four in all, then six when wounded.","Leave the spiral sideways. A rush follows the first burial. After the slam expect another burial, then bolts."],
 ["Five sluices open abreast across the line of his charge. At half strength the water comes back.","Back away across the row. The returning row falls nearer the Governor, so wait for it to break before closing."],
 ["The mint strikes your boots first. Each pair of presses lands farther out along the same line.","Step across the line, never down it. Read the next row afresh: the Master alternates length and breadth."],
 ["Eight censers make a ring around you. Later, four more swing in after the first eight fall.","Hold the little patch at the centre if his blade allows it. Let the inner censers fall before you run out."],
 ["One mark at your feet and four on the arms of a cross. The second cross turns through the gaps.","Take a gap to escape the first stroke. Once the arms fade, cut back onto one rather than waiting in the gap."],
 ["The hook drags seven links across the seabed. Each bites a little later than its neighbour.","Cross the chain near its bend. Move past the line of hooks instead of racing the sweep along it."],
 ["The surgeon stitches charges into your wake. Each step leaves a place the needle can find again.","Peel away from your old track. When Vaska is wounded, leave the point four paces ahead of your face clear too."],
 ["Ten powder kegs circle the spot where Ulen stood. Later he lays a wider ring with shorter fuses.","Stay in the eye of the barrage and watch his blade. If caught outside, wait for both rings to burst."],
 ["The second bank of pipes covers the gaps in the first. A wounded organ sounds a third note across both.","Thread the first row. Step onto a spent mark before the next row fires, then move off the centre line."],
 ["Seven pearls spiral out through the flood. No pearl in that spiral settles within four paces of the bell.","Head for the bell when the water rises. Three rescued divers can feed you air on her late surges. Watch for separate burial marks."],
 ["The diver closes in a rush. His first cut leads straight into a slam that reaches behind him.","Give the slam room. Walk back in to draw the last cut, then pass his shoulder as the blade comes down."],
 ["The rider charges twice in six blows. Two cuts follow the first charge; five bolts follow the second.","Do not chase the second charge in a straight line. Strafe the bolts, then close during the longer pause."],
 ["Two volleys frame a single close cut. Once the second fan has passed, the angel is waiting to slam.","Draw the slam at its outer edge and retreat. Step in after impact before she can raise another fan."],
 ["A rush and a slam, then bolts, a cut and burial. The web spreads to six marks below half strength.","Save a roll for the cut after the fan. Leave the first grave at once and watch for the next charge beyond the web."],
 ["The twins mark your position and two fixed points five paces either side of the room’s centre.","Leave the crossing along the open axis. Keep a little room for the rush that starts their four blows."],
 ["A string tugs at your feet. Five more pull tight in a row that shifts between three parts of the room.","Step out of the row, then run across the path of her bolts. The strings can catch you even between volleys."],
 ["Glass breaks where you stand, across the room at your mirror image, and four paces ahead of your gaze.","Move across your facing. A straight retreat through the centre can put you on the far mark just as it breaks."],
 ["The crown puts a mark under you every three heartbeats. Seven more turn around the throne.","Leave your mark without crossing the ring. Its stones burst in sequence; follow a spent stone out and expect burial after the cut."],
 ["The iron rite stamps three places across the floor. The middle falls first, then one on either side.","Cross the short row. Keep moving after the charge: the Preceptor cuts, slams and cuts again."],
 ["The blood rite reads your gaze. It cuts where you stand, then three and six paces straight ahead.","Sidestep the line. Count the two quick cuts after the rush before committing to an answer."],
 ["Seven frost marks run from one end of the line to the other. The outer marks reach nine paces each way.","Take the short path across the line. Strafe the fan of bolts, draw the close cut and look for a second fan."],
 ["The surgeon lays three marks in a crooked elbow. Burial scatters a second pattern around your feet.","Leave by the open diagonal. Keep a roll for the rush after burial; the following slam hits on every side."],
 ["Seven sparks close a circle four paces from your boots. The ground inside stays dark.","Hold the eye for the sparks, but move for burial. The rite returns faster below half strength, every four seconds or so."],
 ["The monk names three graves: your place, the place opposite you, and the very centre of the hall.","Circle the centre instead of crossing it. Let the charge go by, draw the cut and back out of the slam."],
 ["Six vents scald a straight trough from Sennett’s side of the yard through your boots and out behind you.","Step sideways, then cut diagonally away. His late echo runs across the trough unless you freed the prisoner in the Sawdust Pit."],
 ["Seven trip hammers sweep across the floor with your boots in the middle. Each sweep starts at the other end.","Cross the row towards Hobbett, then veer off his line. Free the prisoner in the Prison Chapel to stop the second row."],
 ["Eight drops of hot wax stamp a seal around you. The second seal turns a little and bites closer in.","Hold the eye of the seal until the wax cools. Free the prisoner in the Hall of Laws and only the outer ring will fall."],
 ["The bell strikes your boots first. Six more blows fall around you like spokes. The wheel turns with each toll.","Slip through a gap and keep going. The late echo fills the gaps nearer the hub unless you freed the prisoner in the Royal Bedchamber."]
]
const COUNT = len(NOTES)

func paint(c:Control,g):
 var id:int=g.beast_index
 var known:bool=id in g.w.hunts
 var chapter=0
 while chapter+1<START.size() and START[chapter+1]<=id:chapter+=1
 var scale_factor=minf(c.size.x/1920.0,c.size.y/1080.0)
 var origin=(c.size-Vector2(1920,1080)*scale_factor)*0.5
 c.draw_rect(Rect2(Vector2.ZERO,c.size),Color("100e13"))
 c.draw_set_transform(origin,0,Vector2.ONE*scale_factor)
 c.draw_rect(Rect2(80,150,1760,712),INK)
 c.draw_rect(Rect2(80,150,1760,712),WASH,false,2)
 _text(c,100,104,"Field bestiary",57,GOLD,TITLE)
 _text(c,1450,100,"Encountered   %02d / %02d"%[g.w.hunts.size(),COUNT],32,BONE,TITLE)
 _text(c,920,240,"%02d    /    %s"%[id+1,ROAD[chapter]],31,GOLD,TITLE)
 if known:
  var name_text:String=ROSTER[chapter][id-START[chapter]]
  if chapter==5:name_text="Preceptor  /  "+name_text
  var fs=55
  while TITLE.get_string_size(name_text,0,-1,fs).x>850:fs-=1
  _text(c,918,330,name_text,fs,BONE,TITLE)
  _paragraph(c,425,NOTES[id][0])
  _text(c,920,606,"Countermeasure",29,GOLD,TITLE)
  _paragraph(c,666,NOTES[id][1])
 else:
  _text(c,918,330,"Unwritten",55,BONE,TITLE)
  _paragraph(c,425,"Only a witness may break the seal. Face this foe in battle to record its likeness and tactics.")
 c.draw_line(Vector2(920,365),Vector2(1760,365),WASH,2)
 var spacing=1686.0/(COUNT-1)
 for j in COUNT:
  var x=117+j*spacing
  var col=GOLD if j in g.w.hunts else WASH
  c.draw_circle(Vector2(x,923),8,col,j in g.w.hunts,-1 if j in g.w.hunts else 2,true)
  if id==j:c.draw_arc(Vector2(x,923),19,0,TAU,40,BONE,3,true)
  if j in START and j>0:c.draw_line(Vector2(x-spacing/2,909),Vector2(x-spacing/2,937),WASH,2)
 _text(c,100,1016,"Arrow keys    /    Turn page",32,BONE)
 _text(c,1650,1016,"Esc    /    Back",32,BONE)
 c.draw_set_transform(origin+Vector2(490,504)*scale_factor,0,Vector2.ONE*scale_factor*3)
 _plate(c,id if known else -1)
 c.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func _text(c,x,y,s,fs,col,font=BODY):
 c.draw_string(font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,col)

func _paragraph(c,y,s):
 var line=""
 for word in s.split(" "):
  var next=word if line.is_empty() else line+" "+word
  if BODY.get_string_size(next,0,-1,36).x>840:
   _text(c,920,y,line,36,BONE)
   y+=44
   line=word
  else:line=next
 _text(c,920,y,line,36,BONE)

# Woodcuts are drawn in a local compass of radius 100. Paired contours run
# from the upper centre seam down the right edge, then return in reverse.
func _cut(c,a,col=INK,paired=true):
 var pts=PackedVector2Array()
 for i in range(0,a.size(),2):pts.append(Vector2(a[i],a[i+1]))
 if paired:
  for i in range(a.size()-2,-1,-2):
   if a[i]!=0:pts.append(Vector2(-a[i],a[i+1]))
 c.draw_colored_polygon(pts,col)

func _stroke(c,a,col=INK,width=1.3):
 for side in [-1,1]:
  var pts=PackedVector2Array()
  for i in range(0,a.size(),2):pts.append(Vector2(side*a[i],a[i+1]))
  c.draw_polyline(pts,col,width,true)

func _ring(c,x,y,r,col,w=1.0):
 c.draw_arc(Vector2(x,y),r,0,TAU,96,col,w,true)

func _plate(c,id):
 c.draw_circle(Vector2.ZERO,104,PAPER)
 _ring(c,0,0,108,GOLD,0.6)
 _ring(c,0,0,100,INK)
 for j in 96:
  var ray=Vector2.RIGHT.rotated(j*TAU/96)
  c.draw_line(ray*(89 if j%4==0 else 95),ray*99,WASH,0.62,true)
 if id<0:
  _cut(c,[15,15,31,71,13,58,5,79,2,25],RED,false)
  _cut(c,[-15,15,-31,71,-13,58,-5,79,-2,25],RED,false)
  c.draw_circle(Vector2.ZERO,43,RED)
  _ring(c,0,0,38,PAPER)
  _stroke(c,[0,-24,20,0,0,24],PAPER,2)
  _stroke(c,[0,-13,9,0,0,13],PAPER,1)
  return
 c.draw_circle(Vector2(0,-13),66,RED)
 for j in 33:
  var y=j*4-64
  var span=sqrt(66*66-y*y)
  c.draw_line(Vector2(-span,y-13),Vector2(span,y-13),Color(INK,0.33),0.5,true)
 # Mantle and incised folds.
 _cut(c,[19,0,38,19,69,30,79,48,52,56,33,74,0,91])
 for j in 8:
  _stroke(c,[19+j*2,24+j*2,68-j*4,43+j*2],WASH,0.7)
 _stroke(c,[45,49,28,64,0,80],PAPER,1.2)
 _stroke(c,[31,52,0,70],WASH,1)
 _crest(c,id)
 if id in [4,11,12,14,17,18,20,25,29,30,31]:return
 # Carved mask with a dark cheek, slotted brow and riveted bevor.
 _cut(c,[0,-44,26,-31,31,-9,24,27,0,51])
 _cut(c,[0,-39,22,-29,26,-11,17,19,0,40],PAPER)
 _cut(c,[0,-39,22,-29,26,-11,17,19,0,40],WASH,false)
 _cut(c,[0,-8,27,-19,21,1,9,7,0,26])
 _stroke(c,[7,-5,20,-11],GOLD,2.2)
 _stroke(c,[2,-28,0,-11],INK,1)
 for j in 4:_stroke(c,[4+j*4,22-j*5,4+j*4,34-j*5],INK,2)
 if id in [1,3,7,13,16,19,23,27]:
  _cut(c,[0,4,22,9,34,51,21,42,16,62,0,75])
  for j in 5:_stroke(c,[2+j*4,12+j,5+j*5,64-j*5],WASH,0.9)
 if id in [3,5,15,21]:
  _cut(c,[0,-63,12,-35,36,-55,25,-21,0,-15],GOLD)
  _cut(c,[0,-48,6,-31,0,-20],RED)
 if id in [10,19]:
  _cut(c,[0,-9,12,4,0,63],PAPER)
  _stroke(c,[0,-7,10,5,0,56],INK,1.4)
 if id in [13,21,27]:
  c.draw_circle(Vector2(0,-25),10,INK)
  c.draw_circle(Vector2(0,-25),7,BONE if id==13 else RED)

func _crest(c,id):
 match id:
  0: # bull
   _cut(c,[0,-51,34,-41,66,-53,77,-76,74,-39,54,-15,0,-4])
   _stroke(c,[22,-31,55,-40,70,-56,59,-34,35,-23],PAPER,2)
   _ring(c,0,49,14,GOLD,3)
  1: # thorn boughs
   _cut(c,[0,-65,26,-43,40,2,60,39,28,27,0,48])
   for j in 5:
    _stroke(c,[25+j*7,5-j*11,36+j*7,-7-j*11,33+j*7,-31-j*11],INK,4)
    _stroke(c,[35+j*7,-11-j*11,53+j*7,-10-j*11],INK,3)
  2: # bell tower
   _cut(c,[0,-96,5,-71,28,-60,42,-25,64,-11,0,0])
   _stroke(c,[0,-65,21,-55,35,-21,49,-15],GOLD,2)
   _ring(c,0,56,11,GOLD,3)
  3: # purchased diadem
   for j in 4:
    _stroke(c,[26+j*8,-21,30+j*8,-58+j*9,42+j*8,-71+j*12],INK,4)
    c.draw_circle(Vector2(30+j*8,-58+j*9),4,GOLD)
    c.draw_circle(Vector2(-30-j*8,-58+j*9),4,GOLD)
  4: # annelid maw
   for j in 24:
    var a=j*TAU/24
    var v=Vector2.RIGHT.rotated(a)
    c.draw_line(v*35,v*(84 if j%2 else 93),INK,8,true)
   for r in [68,48,28]:
    c.draw_circle(Vector2.ZERO,r,INK)
    _ring(c,0,0,r-2,WASH,2)
    for j in 18:
     var v=Vector2.RIGHT.rotated(j*TAU/18+r)
     var t=v.orthogonal()*r*0.12
     c.draw_colored_polygon(PackedVector2Array([v*(r-5)+t,v*(r-5)-t,v*(r-19)+t]),PAPER)
  5: # sunken gates
   for j in 4:
    _stroke(c,[31+j*9,34,31+j*9,-56+j*8,36+j*9,-65+j*8],INK,6)
   _stroke(c,[0,11,50,-11,78,-6,90,-17],INK,6)
  6: # coin press
   _cut(c,[0,-82,54,-53,48,-17,0,0])
   for j in 3:
    _stroke(c,[0,-75+j*9,47,-49+j*9],GOLD,2)
   for x in [-47,47]:
    c.draw_circle(Vector2(x,-5),21,INK)
    _ring(c,x,-5,16,GOLD,2)
    _ring(c,x,-5,10,GOLD,1)
  7: # mitre and smoke
   _cut(c,[0,-97,34,-59,25,-8,0,0])
   _stroke(c,[0,-86,26,-55,22,-33],GOLD,2)
   _stroke(c,[4,-73,4,-35],GOLD,2)
   for j in 3:_stroke(c,[38+j*7,25,60+j*7,-7,45+j*7,-30,52+j*7,-52],INK,3)
  8: # broken mirrors
   for j in 3:
    _stroke(c,[18+j*10,25,38+j*13,-44+j*12,28+j*12,-69+j*9],INK,7)
   _cut(c,[0,-86,18,-52,0,-18])
  9: # whale flukes
   _cut(c,[0,-16,34,-58,64,-66,90,-45,62,-44,41,-11,0,13])
   for j in 5:_stroke(c,[28+j*4,-26,50+j*3,-52,62+j*3,-55],PAPER,1)
   for j in 5:
    for side in [-1,1]:_ring(c,side*(34+6*j),-12+11*j,7,INK,3)
  10: # leeches
   for j in 3:
    _stroke(c,[29+j*10,32,54+j*11,-1,36+j*12,-41,22+j*12,-52,29+j*12,-63],INK,8)
    _stroke(c,[29+j*10,32,54+j*11,-1,36+j*12,-41],PAPER,1)
  11: # admiral's bicorne
   _cut(c,[0,-69,34,-38,88,-47,55,-8,33,-5,24,27,0,58])
   _stroke(c,[0,-57,28,-30,73,-38,50,-17,0,-9],GOLD,2)
   _stroke(c,[3,0,22,-4,9,5],PAPER,2)
   for j in 5:_stroke(c,[3+j*4,13,2+j*4,44-j*5],WASH,2)
   _ring(c,0,-33,8,GOLD,2)
  12: # pipe organ
   for j in 6:
    var x=6+j*12
    var y=-89+j*10
    _stroke(c,[x,y,x,43],INK,11)
    _stroke(c,[x-3,y+4,x-3,27],GOLD,1)
    _stroke(c,[x-3,y+11,x+3,y+7],PAPER,2)
   _cut(c,[0,-12,82,-17,42,39,0,66])
   for j in 6:_stroke(c,[4+j*10,-2,3+j*8,42-j*6],PAPER,3)
  13: # pearl shell
   for j in 9:
    var ray=Vector2.UP.rotated(0.2*j)*90
    _stroke(c,[0,30,ray.x,ray.y],INK,6)
    _stroke(c,[0,30,ray.x,ray.y],GOLD,1)
  14: # diving helm
   for x in [-56,56]:c.draw_circle(Vector2(x,-9),18,INK)
   c.draw_circle(Vector2(0,-10),61,INK)
   for r in [41,45,55]:_ring(c,0,-10,r,GOLD,1.5)
   for j in range(-3,4):
    var h=sqrt(40*40-100*j*j)
    c.draw_line(Vector2(10*j,-10-h),Vector2(10*j,-10+h),WASH,4,true)
   _stroke(c,[0,-8,27,-17],GOLD,3)
  15: # iron spurs
   for side in [-1,1]:
    var hub=Vector2(side*46,-1)
    _ring(c,hub.x,hub.y,34,INK,7)
    for j in 10:c.draw_line(hub,hub+Vector2.RIGHT.rotated(j*TAU/10)*44,INK,3,true)
  16: # seraph
   _ring(c,0,-43,40,GOLD,3)
   for j in 6:
    _stroke(c,[25,19+j*5,59+j*4,-25+j*10,67+j*4,-68+j*15],INK,8)
    _stroke(c,[26,18+j*5,59+j*4,-25+j*10,67+j*4,-68+j*15],PAPER,1)
  17: # arachnid
   for j in 4:
    _stroke(c,[5,26,42+10*j,-67+23*j,56+11*j,-18+17*j,50+9*j,34+4*j],INK,6)
   _cut(c,[0,-79,9,-46,29,-64,33,-21,41,1,16,20,8,52,0,33])
   for j in 3:
    for side in [-1,1]:c.draw_circle(Vector2(side*(10+j*8),-16+j*7),5,GOLD)
   _stroke(c,[8,14,10,31],PAPER,2)
  18: # twins
   for side in [-1,1]:
    var x=side*31
    c.draw_circle(Vector2(x,-19),34,INK)
    _cut(c,[x-27,-15,x+27,-15,x+16,21,x,40,x-16,21],INK,false)
    c.draw_line(Vector2(x-24,-14),Vector2(x+24,-14),PAPER,4,true)
    for j in range(-2,3):c.draw_line(Vector2(x+j*6,-3),Vector2(x+j*6,23-abs(j)*4),WASH,2,true)
   _stroke(c,[42,-36,65,-49,68,-72],INK,9)
  19: # marionette
   _stroke(c,[0,-52,66,-67],INK,7)
   for j in 4:
    _stroke(c,[29+j*10,-56-2*j,38+j*10,22+j*5],INK,1.5)
    _stroke(c,[32+j*10,12+j*5,42+j*10,21+j*5],INK,6)
  20: # chamfron
   _cut(c,[0,-41,41,-77,31,-23,44,-8,22,23,18,62,0,71])
   _stroke(c,[0,-33,23,-15,0,54],PAPER,2)
   _stroke(c,[13,-10,33,-15,19,-3],GOLD,3)
   _stroke(c,[7,55,13,47],PAPER,3)
   for j in 4:_stroke(c,[29,18+j*8,56+j*7,-41+j*14,51+j*8,-15+j*15],INK,5)
  21: # mirrored crown
   for j in 3:_stroke(c,[0,-92+j*12,79-j*10,0,0,88-j*9],INK,3)
  22: # iron shoulders
   _cut(c,[0,-52,42,-45,43,-5,71,-22,88,20,43,48,0,62])
   for j in 5:_stroke(c,[35,8+j*7,67,-12+j*7,78,15+j*5],WASH,2)
  23: # paired rapiers
   _stroke(c,[37,55,75,-56],INK,6)
   _stroke(c,[37,55,75,-56],PAPER,1)
   _stroke(c,[28,15,72,31],INK,5)
   _cut(c,[0,-80,28,-53,20,-27,0,-11])
  24: # bow and fletching
   _stroke(c,[0,-76,45,-50,78,3,64,36],INK,6)
   for j in 3:_stroke(c,[28,25,50+j*12,-69+j*20],INK,3)
   _cut(c,[0,-72,41,-9,27,32,0,58])
  25: # plague bill
   _cut(c,[0,-65,37,-53,48,-28,86,-17,38,-12,0,73])
   _cut(c,[0,-8,14,10,0,70],PAPER)
   for x in [-19,19]:
    _ring(c,x,-3,13,GOLD,2)
    _ring(c,x,-3,9,WASH,1)
   _stroke(c,[0,-55,30,-47,34,-32],WASH,2)
  26: # forked lightning
   _cut(c,[0,-85,14,-40,8,-33,0,-12])
   for j in 2:_stroke(c,[27,25+j*9,62+j*19,-28+j*20,42+j*19,-21+j*20,58+j*19,-74+j*29],INK,7)
  27: # rosary
   _cut(c,[0,-73,31,-54,59,43,0,69])
   for j in 9:
    var v=Vector2.UP.rotated(0.27*j)*73
    for side in [-1,1]:
     var bead=Vector2(v.x*side,v.y)
     c.draw_circle(bead,8,INK)
     c.draw_circle(bead,4,GOLD)
  28: # Sennett’s transverse horsehair crest and cheek guards
   _cut(c,[0,-92,32,-86,59,-66,81,-29,49,-18,28,-44,0,-52])
   for j in range(-8,9):
    var v=Vector2.UP.rotated(0.135*j)
    c.draw_line(v*52,v*87,GOLD if j%3==0 else WASH,2,true)
   _cut(c,[0,-57,29,-46,41,-17,36,32,19,47,0,29])
   _stroke(c,[0,-51,25,-41,36,-15,31,29,21,37],GOLD,2)
   _stroke(c,[0,-51,31,-23,42,-21],PAPER,2)
  29: # Hobbett’s barred hood and swinging axe
   _cut(c,[0,-80,33,-52,46,7,61,36,0,68])
   _stroke(c,[0,-70,26,-48,39,12],WASH,2)
   _cut(c,[0,-39,28,-30,23,9,0,22],WASH)
   _cut(c,[0,-34,24,-27,19,6,0,17])
   _stroke(c,[5,-12,19,-16],GOLD,3)
   for j in 3:_stroke(c,[4+j*7,-33+j*2,4+j*6,16-j*3],PAPER,1.6)
   for j in 7:_ring(c,57-j*4,-64+j*13,7,INK,3)
   _cut(c,[22,13,37,17,43,34,71,38,47,60,9,71,-28,57,10,47],PAPER,false)
   _cut(c,[24,17,34,20,40,37,62,40,41,55,8,63,-17,57,13,49],INK,false)
   _ring(c,29,32,6,GOLD,2)
  30: # Librarian’s stitched vellum face above an open folio
   _cut(c,[0,-81,40,-61,57,-22,36,30,0,50])
   _cut(c,[0,-67,32,-51,26,-4,0,24],PAPER)
   _cut(c,[0,-67,32,-51,26,-4,0,24],WASH,false)
   for side in [-1,1]:_cut(c,[6*side,-27,27*side,-39,19*side,-24,9*side,-21],INK,false)
   for j in 8:_stroke(c,[0,-59+j*9,4,-61+j*9],INK,1.3)
   _cut(c,[0,17,25,4,78,-6,69,41,0,66])
   _cut(c,[0,22,24,10,71,0,62,35,0,58],PAPER)
   for j in 5:_stroke(c,[5,25+j*6,25,15+j*6,63-j*2,6+j*6],INK,1.4)
   c.draw_circle(Vector2(0,47),15,RED)
   _ring(c,0,47,11,GOLD,1.4)
   _stroke(c,[0,39,5,47,0,55],GOLD,1.5)
  31: # Caldrin’s balance, struck coins and pointed beard
   _cut(c,[0,-94,11,-65,30,-80,24,-42,35,-15,21,34,0,76])
   _stroke(c,[0,-82,9,-57,24,-69,20,-44],GOLD,1.8)
   _cut(c,[0,-37,23,-32,16,6,0,20],WASH)
   _cut(c,[0,-18,24,-26,17,-7,0,-1])
   _stroke(c,[5,-13,16,-17],PAPER,2)
   for j in 4:_stroke(c,[3+j*4,9-j*2,2+j*3,61-j*8],GOLD,1)
   _stroke(c,[0,-48,65,-40,72,-47],INK,6)
   _stroke(c,[0,-48,65,-40,72,-47],GOLD,1)
   _stroke(c,[43,10,65,-40,87,10],INK,2)
   for side in [-1,1]:_cut(c,[40*side,8,90*side,8,77*side,23,64*side,27,51*side,23],INK,false)
   _stroke(c,[46,12,83,12],GOLD,2)
   for x in [-65,0,65]:
    var y=-48 if x==0 else -2
    c.draw_circle(Vector2(x,y),10,INK)
    _ring(c,x,y,7,GOLD,2)
    _ring(c,x,y,3,GOLD,1)
