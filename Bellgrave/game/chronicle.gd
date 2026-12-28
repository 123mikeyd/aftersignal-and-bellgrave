extends RefCounted

const HEAD = preload('res://title.ttf')
const BODY = preload('res://body.ttf')
const Company = preload('res://companybook.gd')
const Revolt = preload('res://revolt.gd')
const Feast = preload('res://feast.gd')
const Choir = preload('res://choir.gd')
const Winter = preload('res://snowbook.gd')
const Hollow = preload('res://abyss.gd')
const Survivors = preload('res://survivors.gd')
const TideBook = preload('res://tidebook.gd')
const FortBook = preload('res://fortbook.gd')
const Fortress = preload('res://fortress.gd')
const INK = Color('302128')
const RUBY = Color('802631')
const GOLD = Color('e9c074')
const PAPER = Color('f0deb6')
const NIGHT = Color('101621')
const NUM = ['I','II','III','IV','V','VI','VII','VIII','IX']
const TITLES = ['Company Service','The Rebellion','Companions','The Dominion','The Long Winter','The Hollow Crown','Capital Record','Undertow','Fortress of Debts']
const SEALED = 9

# Separate the testimony from the painting. No live raid, city or mirror is
# needed to read a finished campaign after returning to the road.
func _leaf(w, page:int) -> Dictionary:
 var rows=[]
 var notes=[]
 var rescued=[]
 var hint=''
 var title=TITLES[page]
 var heading=''
 var known=not w.past
 match page:
  0:
   known=true
   heading='Orders carried out'
   for i in w.service.size():
    var a=w.service[i]
    rows.append([Company.TITLES[i]+'   /   '+Company.VOW[i][a+1],Company.RESULT[i][a][0]])
   notes.append('%d of 6 marches   ·   %d fled the ranks'%[w.service.size(),w.deserters])
   if w.service.size()>0:
    notes.append('The knife lived. Pell made do with a strip of your shirt.' if w.service[0]==0 else 'Lost: the wounded knife. Pell kept the clean linen.')
   if w.service.size()==6:
    notes.append('By dusk a prince’s man could stitch a wound.' if w.service[5]==0 else 'The carts made it out before the ruts froze.')
   if w.past:
    hint='Find Istra at the feast to take orders.' if w.march_id<0 else 'Clear the fighting at each mark, then use the objective.'
   else:
    hint='Return to camp. The company remembers what you did on the march.'
  1:
   heading='Orders and their cost'
   for i in w.decisions.size():
    var a=w.decisions[i]
    rows.append([Revolt.DECISIONS[i][a+1],Revolt.FALLOUT[i][a]])
   if known:
    notes.append('%d of 8 battles   ·   %d acts of mercy'%[rows.size(),w.compassion()])
    if rows.size()==8:
     notes.append('Survived: Bram and Kit.' if w.decisions[7]==0 else 'Lost: Bram and Kit. You ordered both hanged.')
     notes.append(Revolt.EPILOGUES[w.rout][0])
    elif rows.size()>4:
     notes.append('Six bakers came out alive.' if w.decisions[4]==0 else 'The siege crews were walled in with the dead.')
    hint='Ride east into the Dominion. Press N to follow a witness.' if rows.size()==8 else ('Return to the red standard at the far end of the Field.' if w.cleared[0] else 'Defeat the Bull Knight in the Field of Arrears.')
  2:
   known=true
   heading='The muster roll'
   notes.append('Token carried: '+(Feast.NAMES[w.token] if w.token>=0 else 'none'))
   for i in 3:
    var state='At the feast' if w.past else 'Lost'
    var text='No token pledged.'
    if i in w.paid:
     state+='   /   Debt paid'
     text=Feast.PRICE[i]
    elif i in w.kept:
     state+='   /   Promise kept'
     text=Feast.VOW[i]
    elif i in w.met:
     state+='   /   Pledged'
     text=Feast.VOW[i]
    rows.append([Feast.NAMES[i]+'   /   '+state,text])
   if not w.past:
    notes.append('Lost at the feast: Pell, Linn and Tern.')
    if w.pell:rows.append(['Pell’s testimony','The name on the bargain was carved backwards on his rib.'])
    if w.verdict:rows.append(['Istra   /   '+('Spared' if w.verdict==1 else 'Executed'),preload('res://drama.gd').FORGIVE[0] if w.verdict==1 else preload('res://drama.gd').EXECUTE[0]])
    if w.ending:notes.append(['','You took the crown. The dead still answer the roll.','You called the roll in full. The company went free.','You and Istra broke the bargain. Freedom cost you both your voices.'][w.ending])
   hint='Speak to the three beside the fire before leaving camp.' if w.past else 'Carry a token through a victory. Return to its owner at camp to settle the debt.'
  3:
   heading='Witnesses and vows'
   if known:
    notes.append('Sites visited: %d   ·   Contracts paid: %d'%[w.visited.size(),w.finished()])
    notes.append('%d titans felled   ·   %d relics found'%[w.conquered.size(),w.relics.size()])
    for i in 3:
     var choices=[]
     for j in 4:
      var idx=j*3+i
      var a=w.pacts[idx]
      if a>=0:choices.append(Choir.ARC[idx].choice[a+1])
     if choices.size()>0 or w.active_thread==i:
      var body='  ·  '.join(choices) if choices.size()>0 else 'A testimony has begun.'
      rows.append([w.PILGRIMS[i]+'   /   %d of 4 accounts settled'%w.threads[i],body])
      if w.threads[i]==4:rows.append(['Afterward   /   '+w.PILGRIMS[i],Choir.CODA[i][0 if w.mercies(i)>=3 else 1][0]])
    hint='Take the east arch. Open the atlas with Tab and visit the settlements.' if w.decisions.size()<8 else 'Press N in open country to follow a witness.'
    if w.active_thread>=0:
     var sites=w.quest_sites(w.active_thread)
     hint='Seek '+w.PILGRIMS[w.active_thread]+' at '+sites[0]+'.' if w.quest_step!=1 else 'Follow the trail to '+sites[1]+'.'
    elif w.threads==[4,4,4]:hint='Use the atlas to track unfinished contracts between settlements.'
  4:
   known=w.north or not w.winter_seen.is_empty() or not w.won_wards.is_empty() or not w.laws.is_empty()
   heading='Laws of the north'
   if known:
    notes.append('%d wards won   ·   %d laws sworn'%[w.won_wards.size(),w.laws.size()])
    for i in w.laws.size():
     var a=w.laws[i]
     rows.append([Winter.VOW[i][a+1],Winter.VERDICT[i][a][1 if i==2 and a==1 else 0]])
    if rows.size()>0:notes.append('Forty survived the shaft.' if w.laws[0]==0 else 'Forty left below the sealed hatch.')
    if rows.size()>1:notes.append('Venn rode free.' if w.laws[1]==0 else 'Venn was hanged.')
    if rows.size()==4:
     var mercy=w.laws.count(0)
     rows.append(['Bell Bridge',Winter.WINTER_END[0 if mercy<2 else (1 if mercy==2 else 2)][1]])
    hint='Read the blue records after securing each ward.' if w.north else 'Sail again from Hearth Village.'
   elif not w.past:hint='Look for passage north in Hearth Village, at the centre of the Dominion.'
  5:
   known=w.under or not w.echoes.is_empty() or not w.judgments.is_empty()
   heading='Judgments below'
   if known:
    notes.append('%d echoes silenced   ·   %d passages opened'%[w.echoes.size(),w.opened.size()])
    for i in w.judgments.size():
     var a=w.judgments[i]
     rows.append([Hollow.DECISION[i][a+1],Hollow.OUTCOMES[i][a][0]])
    if rows.size()==4 and w.dismissed:
     var mercy=w.judgments.count(0)
     var ending=0 if mercy<2 else (1 if mercy==2 else 2)
     notes.append(Hollow.FINAL[ending][0])
     rows.append(['The last impression',Hollow.FINAL[ending][[4,3,4][ending]]])
    hint='Touch the mirror after the fighting stops. A remembered room can open a shortcut.'
   elif w.ending:hint='Return to the credits and follow the road beyond the bell.'
   elif not w.past:hint='Seek two memories on each of the three main roads. Then face the bell.'
  6:
   var road=w.road
   known=w.crossing or not road.is_empty()
   heading='Names from the capital'
   if known:
    var answers=road.get('answers',{})
    for i in w.RESCUES.size():
     var a=answers.get(i,-1)
     if a in [0,1]:
      var line=[2,2,0,2,1,2][i] if a==0 else [0,2,1,2,2,1][i]
      rows.append([Survivors.NAMES[i]+'   /   '+Survivors.CHOICES[i][a+1],Survivors.RESULT[i][a][line]])
     elif w.RESCUES[i] in road.get('tasks',[]):
      rows.append([Survivors.NAMES[i],'Still waiting for your answer.' if road.get('pending',-1)==i else 'No answer recorded.'])
    notes.append('Survivors reached: %d of 6   ·   Mercies: %d'%[rows.size(),answers.values().count(0)])
    notes.append('Captains beaten: %d of 4   ·   Caches: %d of 4'%[road.get('bosses',[]).size(),road.get('secrets',[]).size()])
    if road.has('ransom'):
     var gate=road.ransom
     var price=['You slipped out with 450 ash. The gate fell behind you.','A few got through. You paid up to 350 ash.','All got through. Your blade lost 15% power until the Bull Knight fell.' if w.cleared[0] else 'All got through. Your blade loses 15% power until the Bull Knight falls.']
     rows.append(['The gate   /   '+Survivors.EXIT[gate+1],price[gate]])
     hint='Ask your companions at camp what became of the people you met.'
    else:hint='Search the side streets. A voice can carry farther than a lantern.'
   elif not w.past:hint='No account of the crossing survives.'
  7:
   var sea=w.tides
   var mercy=w.seals.count(0)
   known=w.drowned or not sea.is_empty() or mercy+w.seals.count(1)>0
   heading='The price of passage'
   if known:
    for i in w.seals.size():
     var a=w.seals[i]
     if a in [0,1]:rows.append([TideBook.JUDGMENT[i][a+1],' '.join(TideBook.EFFECT[i][a])])
    notes.append('Divers freed: %d of 5   ·   Salvage: %d of 5'%[sea.get('divers',[]).size(),sea.get('secrets',[]).size()])
    notes.append('Seals judged: %d of 5   ·   Mercies: %d'%[rows.size(),mercy])
    notes.append('Courts visited: %d of %d'%[sea.get('seen',[]).size(),TideBook.NAMES.size()])
    hint='Cut the divers’ lines. Each freed hand gives you longer to breathe.'
    if sea.get('escaped',false) and rows.size()==5:
     var end=0 if mercy<2 else (1 if mercy<4 else 2)
     rows.append(['At Bell Bridge',TideBook.EPILOGUE[end][0]])
     hint=TideBook.OUTRO.back()
   elif not w.past:hint='Listen at the foot of the abbey stair.'
  8:
   var keep=w.keep if 'keep' in w else {}
   var deeds=w.deeds if 'deeds' in w else []
   var pending='debt' in w and w.debt>=0
   # A legacy pass to the abbey is not evidence of a siege.
   known=('fort_active' in w and w.fort_active) or pending or keep.get('complete',false)
   for key in ['seen','clear','fires','keys','switches','freed','relics','defeated']:
    if not keep.get(key,[]).is_empty():known=true
   var recorded=0
   var mercies=0
   var freed=keep.get('freed',[]).map(func(id):return int(id))
   var seen=keep.get('seen',[]).map(func(id):return int(id))
   for i in Fortress.PRISONERS.size():
    var cell=Fortress.PRISONERS[i]
    if cell in freed:
     rescued.append(i)
     rows.append([['Rook boy','Sacristan','Binder','Chorister'][i]+'   /   '+FortBook.NAMES[cell],Fortress.MERCY[i]])
    if i<deeds.size() and (deeds[i]==0 or deeds[i]==1):
     var a=int(deeds[i])
     recorded+=1
     if a==0:mercies+=1
     var line=[1,0,0,1][i] if a==0 else [1,1,2,2][i]
     rows.append([FortBook.LORDS[i]+'   /   '+FortBook.CHOICE[i][a+1],FortBook.RESULT[i][a][line]])
   known=known or recorded>0
   if known:
    heading='Prisoners and deeds'
    notes.append('Prisoners freed: %d of 4   ·   Relics: %d of 4'%[rescued.size(),keep.get('relics',[]).size()])
    notes.append('Deeds recorded: %d of 4   ·   Mercies: %d'%[recorded,mercies])
    notes.append('Rooms visited: %d of %d'%[seen.size(),FortBook.NAMES.size()])
    hint='A ward key opens a lock in an earlier room.'
    if keep.get('complete',false):hint=FortBook.OUTRO[3]
    elif pending:hint='A deed awaits your answer.'
    elif rescued.size()<4:
     hint='Optional: free a prisoner to silence the second strike of that wing’s traps.'
     for i in Fortress.PRISONERS.size():
      if i not in rescued and [3,9,14,21][i] in seen:
       hint='Optional: look for a prisoner in '+FortBook.NAMES[Fortress.PRISONERS[i]]+'.'
       break
   elif not w.past:hint='No account of this road survives.'
 if not known:
  title='Sealed leaf'
  heading='Still unwritten'
  if hint.is_empty():hint='Complete your service and speak with Istra at the feast.'
  notes.append('The ink ends here.')
 return {'title':title,'heading':heading,'rows':rows,'notes':notes,'hint':hint,'known':known,'rescued':rescued}

func _text(c, font, s, x, y, size, width, color, align=HORIZONTAL_ALIGNMENT_LEFT):
 while size>17 and font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>width:size-=1
 c.draw_string(font,Vector2(x,y),s,align,width,size,color)

func _para(c,s,x,y,width,size,color):
 var line=''
 for word in s.split(' ',false):
  var next=word if line=='' else line+' '+word
  if BODY.get_string_size(next,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>width:
   _text(c,BODY,line,x,y,size,width,color)
   y+=size+4
   line=word
  else:line=next
 _text(c,BODY,line,x,y,size,width,color)
 return y+size+4

func _star(c,p,r,col):
 var points=PackedVector2Array()
 for i in 8:points.append(p+Vector2.UP.rotated(i*PI/4)*r*(1 if i%2==0 else 0.28))
 c.draw_colored_polygon(points,col)

# A woodcut in three plates. Local seed keeps the flecks still and leaves
# combat randomness untouched. A sealed leaf bears no chapter iconography.
func _plate(c,id,rescued=[]):
 var rng=RandomNumberGenerator.new()
 var landscape=6 if id==SEALED else id
 rng.seed=912+landscape
 var sky=Color(['af4934','822134','ad6844','39716d','5b829e','5a426e','ce5733','238587','be5735','50444d'][id])
 var sun=Vector2(445,344)
 for i in 92:c.draw_rect(Rect2(132,222+i*4,626,4),NIGHT.lerp(sky,i/92.0))
 for i in 57:_star(c,Vector2(rng.randf_range(153,737),rng.randf_range(242,421)),rng.randf_range(1,5),GOLD)
 for i in 48:
  var v=Vector2.UP.rotated(TAU*i/48)
  c.draw_line(sun+v*84,sun+v*(116 if i%2==0 else 97),Color(GOLD,0.58),1.3,true)
 c.draw_arc(sun,81,0,TAU,96,GOLD,2,true)
 c.draw_circle(sun,74,GOLD,true,-1,true)
 if id==5:c.draw_circle(sun+Vector2(15,-7),65,NIGHT)
 for layer in 3:
  var hill=PackedVector2Array([Vector2(132,590)])
  for i in 63:
   var y=453+layer*45-absf(i-31)*2.5+sin(i*0.26+landscape+layer)*17+rng.randf_range(-9,9)
   hill.append(Vector2(132+626*i/62.0,y))
  hill.append(Vector2(758,590))
  c.draw_colored_polygon(hill,sky.lerp(NIGHT,0.38+layer*0.31))
  if layer==0 and id in [1,3,5,6]:
   for j in 9:
    var x=327+j*30
    var h=rng.randi_range(30,100)+(54 if j==4 else 0)
    c.draw_rect(Rect2(x,468-h,28,h+24),NIGHT)
    c.draw_colored_polygon([Vector2(x-5,468-h),Vector2(x+13,420-h),Vector2(x+33,468-h)],NIGHT)
    for k in 3:c.draw_rect(Rect2(x+5+7*k,481-h,3,11),GOLD)
 for side in [-1,1]:
  for i in 14:
   var x=445+side*rng.randf_range(191,304)
   var h=rng.randf_range(48,165)
   c.draw_line(Vector2(x,546),Vector2(x,521-h),NIGHT,4)
   for j in 5:
    var p=Vector2(x,512-h+j*h*0.16)
    var d=Vector2(8+j*3,h*0.34)
    c.draw_colored_polygon([p,p+d,p+Vector2(-d.x,d.y)],NIGHT)
 if id in [0,1,2]:
  for i in (3 if id==2 else 1):
   var p=Vector2(420+i*77-(76 if id==2 else 0),291+abs(i-1)*26)
   c.draw_line(p,p+Vector2(0,250),NIGHT,8)
   c.draw_line(p,p+Vector2(0,241),GOLD,2)
   _star(c,p,16,GOLD)
   c.draw_colored_polygon([p+Vector2(3,12),p+Vector2(83,26),p+Vector2(51,49),p+Vector2(70,83),p+Vector2(3,69)],RUBY)
   _star(c,p+Vector2(27,46),16,GOLD)
 if id==4:
  for i in 153:c.draw_circle(Vector2(rng.randf_range(139,750),rng.randf_range(236,575)),rng.randf_range(1,3),PAPER)
 if id==SEALED:
  c.draw_circle(sun,58,RUBY)
  _star(c,sun,47,GOLD)
 elif id==6:
  # A half-raised portcullis, with the road running out of the frame.
  c.draw_colored_polygon([Vector2(434,460),Vector2(456,460),Vector2(570,590),Vector2(320,590)],sky)
  for side in [-1,1]:
   var x=445+side*162
   c.draw_rect(Rect2(x-42,276,84,300),NIGHT)
   for j in 4:c.draw_rect(Rect2(x-42+j*22,258,17,22),NIGHT)
   c.draw_rect(Rect2(x-16,303,32,102),RUBY)
   _star(c,Vector2(x,342),15,GOLD)
   for j in 8:c.draw_line(Vector2(x-32,425+j*16),Vector2(x+32,425+j*16),Color(sky,0.45),2)
  c.draw_rect(Rect2(320,278,250,20),NIGHT)
  for j in 11:
   var p=Vector2(335+j*22,295)
   c.draw_line(p,p+Vector2(0,46),NIGHT,6)
   c.draw_colored_polygon([p+Vector2(-8,44),p+Vector2(8,44),p+Vector2(0,65)],NIGHT)
  c.draw_line(Vector2(317,329),Vector2(573,329),NIGHT,7)
 elif id==8:
  # Prison windows above a causeway. Each freed hand carries a light out.
  for side in [-1,1]:
   var x=445+side*175
   c.draw_rect(Rect2(x-64,301,128,236),NIGHT)
   for j in 5:c.draw_rect(Rect2(x-64+j*28,281,16,23),NIGHT)
   for j in 3:
    c.draw_rect(Rect2(x-39+j*35,330,8,37),GOLD)
    c.draw_rect(Rect2(x-39+j*35,330,8,37),RUBY,false,2)
   c.draw_line(Vector2(x,287),Vector2(x,244),NIGHT,4)
   c.draw_colored_polygon([Vector2(x,244),Vector2(x+53,255),Vector2(x,266)],RUBY)
  c.draw_rect(Rect2(321,385,248,154),NIGHT)
  for j in 9:c.draw_rect(Rect2(325+j*28,372,16,18),NIGHT)
  c.draw_circle(Vector2(445,462),56,sky)
  c.draw_colored_polygon([Vector2(389,462),Vector2(501,462),Vector2(700,589),Vector2(190,589)],sky)
  for i in rescued:
   var p=Vector2(325+80*i,491+[19,0,5,11][i])
   var lamp=p+Vector2(30,19)
   c.draw_circle(lamp,25,Color(GOLD,0.26))
   c.draw_circle(p,12,NIGHT)
   c.draw_colored_polygon([p+Vector2(-10,9),p+Vector2(10,9),p+Vector2(24,64),p+Vector2(-25,64)],NIGHT)
   c.draw_line(p+Vector2(-8,12),p+Vector2(11,24),RUBY,5)
   c.draw_line(p+Vector2(6,28),lamp,NIGHT,7)
   _star(c,lamp,16,GOLD)
   c.draw_circle(lamp,5,PAPER)
 elif id==7:
  # The air bell, suspended below a skiff.
  c.draw_rect(Rect2(133,373,624,216),sky.darkened(0.48))
  for i in 15:
   var wave=PackedVector2Array()
   for j in 79:wave.append(Vector2(133+j*8,378+i*14+4*sin(j*0.6+i)))
   c.draw_polyline(wave,Color(PAPER,0.55-i*0.03),2,true)
  c.draw_colored_polygon([Vector2(344,349),Vector2(551,349),Vector2(518,382),Vector2(375,382)],NIGHT)
  c.draw_line(Vector2(445,265),Vector2(445,436),NIGHT,5)
  c.draw_colored_polygon([Vector2(451,274),Vector2(451,343),Vector2(523,343)],RUBY)
  c.draw_circle(Vector2(445,479),48,NIGHT)
  c.draw_rect(Rect2(397,479,96,47),NIGHT)
  c.draw_rect(Rect2(384,522,122,9),GOLD)
  c.draw_circle(Vector2(445,478),25,GOLD)
  _star(c,Vector2(445,478),21,NIGHT)
  for i in 16:c.draw_circle(Vector2(520+sin(i)*12,516-i*8),2+i%5,PAPER,false,1.4,true)
 for i in 100:
  var p=Vector2(rng.randf_range(144,701),rng.randf_range(546,584))
  c.draw_line(p,p+Vector2(rng.randf_range(3,40),-3),Color(GOLD,0.22),1,true)
 c.draw_rect(Rect2(132,222,626,368),GOLD,false,2)
 c.draw_rect(Rect2(126,216,638,380),Color(GOLD,0.5),false,1)

func paint(c:Control,g):
 var page=posmod(g.record_page,TITLES.size())
 var leaf=_leaf(g.w,page)
 c.draw_rect(Rect2(Vector2.ZERO,c.size),Color('0b0c12'))
 c.draw_rect(Rect2(66,62,1788,926),Color('462028'))
 c.draw_rect(Rect2(77,73,1766,904),GOLD,false,2)
 c.draw_rect(Rect2(88,84,714,880),NIGHT)
 c.draw_rect(Rect2(802,84,1030,880),PAPER)
 for i in 62:
  c.draw_rect(Rect2(802+i,84,1,880),Color(INK,0.43*pow(1-i/62.0,2)))
  c.draw_rect(Rect2(801-i,84,1,880),Color(Color.BLACK,0.55*pow(1-i/62.0,2)))
  c.draw_rect(Rect2(1831-i,84,1,880),Color(RUBY,0.15*pow(1-i/62.0,2)))
 c.draw_rect(Rect2(831,109,975,829),Color('996435'),false,2)
 for x in [831,1806]:
  for y in [109,938]:_star(c,Vector2(x,y),16,RUBY)
 _text(c,HEAD,'Campaign Journal     /     '+NUM[page],123,139,21,644,GOLD,HORIZONTAL_ALIGNMENT_CENTER)
 _text(c,HEAD,leaf.title,120,194,44,650,PAPER,HORIZONTAL_ALIGNMENT_CENTER)
 _plate(c,page if leaf.known else SEALED,leaf.rescued)
 var y=651
 for note in leaf.notes:y=_para(c,note,138,y,614,30,PAPER)+9
 c.draw_line(Vector2(134,810),Vector2(756,810),Color(GOLD,0.55),1)
 _star(c,Vector2(146,844),10,GOLD)
 _text(c,HEAD,'In the margin',171,852,23,528,GOLD)
 _para(c,leaf.hint,138,893,611,27,PAPER)
 _text(c,HEAD,leaf.heading,877,179,40,868,RUBY,HORIZONTAL_ALIGNMENT_CENTER)
 c.draw_line(Vector2(878,204),Vector2(1757,204),Color('996435'),2)
 _star(c,Vector2(1317,204),12,RUBY)
 var n=leaf.rows.size()
 if n==0:
  c.draw_arc(Vector2(1317,477),81,0,TAU,96,RUBY,3,true)
  c.draw_circle(Vector2(1317,477),73,RUBY)
  _star(c,Vector2(1317,477),60,GOLD)
  _text(c,BODY,'No entries yet.' if leaf.known else 'This leaf is still under seal.',890,620,36,854,INK,HORIZONTAL_ALIGNMENT_CENTER)
 y=254
 for i in n:
  var row=leaf.rows[i]
  var small=n>=7
  _text(c,HEAD,NUM[i],859,y,23,62,RUBY,HORIZONTAL_ALIGNMENT_CENTER)
  _text(c,HEAD,row[0],935,y,25 if small else 28,822,RUBY)
  if small:
   _text(c,BODY,row[1],935,y+34,26,828,INK)
   y+=86
  else:
   y=_para(c,row[1],935,y+35,825,26 if n==6 else 27,INK)+(18 if n==6 else (27 if n==5 else 48))
  if i+1<n:c.draw_line(Vector2(933,y-32),Vector2(1758,y-32),Color(INK,0.18),1)
 for i in TITLES.size():_star(c,Vector2(820+i*40,1033),12 if i==page else 6,GOLD if i==page else Color('806343'))
 _text(c,HEAD,'Left  /  Right     Turn page',93,1042,23,642,GOLD)
 _text(c,HEAD,'Esc     Close',1280,1042,23,548,GOLD,HORIZONTAL_ALIGNMENT_RIGHT)
