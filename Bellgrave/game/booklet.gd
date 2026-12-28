extends RefCounted

# The host owns navigation and pause state. Each leaf has three short readings.
const TITLE = preload("res://title.ttf")
const BODY = preload("res://body.ttf")
const INK = Color("2b1e1c")
const RED = Color("792630")
const GOLD = Color("a06b2b")
const NIGHT = Color("243440")
const VELLUM = Color("f2dfb6")
const ROMAN = ["I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI", "XII", "XIII", "XIV", "XV", "XVI"]
const BOOK = [
 ["Controls", "First steps", "At the fire",
  ["W A S D   /   Mouse", "Move with the keys and turn the camera with the mouse. Shift sprints; Space rolls. F6 toggles Yard keys: Shift guards, tap Space to roll or hold it while moving to run."],
  ["E   /   Interact", "Walk close until a prompt appears. Press E to speak, read or rest. In menus, use the arrows to choose and Enter to confirm."],
  ["Tab   /   Find your way", "Open the local map, battle plan or atlas. At home, Tab opens your bonds instead. Press H in the field to read this book."],
  ["Rest and grow", "Spend ash on Vigor for health, Strength for damage or Endurance for stamina. Rest refills flasks but brings fallen soldiers back."],
  ["R   /   Drink", "Make room before you drink. Speak to Lark in each of the three main lands to carry another flask. After death, use E at your grave before you fall again."],
  ["Esc   /   Pause", "Change equipment, check the company ledger or save and quit to title. Settings offers Mercy for less incoming damage. F11 toggles fullscreen; M mutes."]],
 ["Combat", "Steel", "The unseen arts",
  ["J   /   K     Cut and cleave", "Left click or J cuts for 16 stamina. Right click or K cleaves for 29. Leave 21 for a roll. Q or middle click locks on; T or the wheel changes targets."],
  ["L   /   Ctrl     Guard", "Face the attacker. Hold to block or raise your guard just before impact to riposte. Lower it between blows to recover stamina faster."],
  ["X   /   Weapon art", "Each weapon has its own art. Set aside 36 stamina and wait for the art to recover before using it again. Try a different blade in Equipment."],
  ["1   /   2   /   3     Spells", "1 fires a projectile with a clear shot (23 stamina). 2 raises a shield (32). 3 casts a nova around you (44 stamina and 55 fury)."],
  ["F   /   G     Full fury", "Spend a full gauge once. F unleashes Wrath against nearby foes. G starts Frenzy, trading health for a burst of speed and stronger strikes."],
  ["Z   /   Talents", "Use arrows and Enter to invest. R resets for 150 ash. Earn two points on your first win at each trial altar. Try south of Hearth Village centre."]],
 ["Companion", "A token to carry", "The company",
  ["Before you leave", "At the home fire, approach each friend and press E. Hear them out and accept a promise to carry their token. Only one token is active at a time."],
  ["Tab   /   Bonds", "At home, select a pledged friend with Enter. Choose Walk alone to put the token away. Return home through the west arch by a gate fire."],
  ["Side by side", "Your companion fights without orders. Stay within ten paces of a foe and give your ally a clear path. Draw enemies away from corners and pillars."],
  ["Pell   /   A second wind", "Look west of the fire. When Pell lands a blow you recover 10 stamina. Leave him room to close in before you start a long chain of cuts."],
  ["Linn   /   A steady hand", "Look east of the fire. Linn restores 3 health to you with each successful strike. Keep a flask ready for wounds that cannot wait."],
  ["Tern   /   Covering fire", "Look northwest of the fire. Tern hangs back and shoots from range. Bring the fight into open ground so nothing blocks the shot."]],
 ["Craft", "At the forge", "Four inlays",
  ["Y   /   Call the smith", "Equip the weapon you want to improve. Press Y in the camp menu or visit Ysabel on the east side of a Dominion town. Choose Guide for her notes."],
  ["Ore and ash", "Press E at a deposit for five pieces. Short on one material? The trader west of town centre sells two each of iron, bone, glass and salt for 50 ash."],
  ["Temper   /   Five ranks", "The first rank costs 3 iron, 2 bone and 80 ash. Each next rank adds 2 iron, 1 bone and 80 ash to the price. Each rank adds 8% of base weapon power."],
  ["One seat per weapon", "Bring 3 glass and 2 salt to set an inlay. Changing it costs the same and replaces the old effect. Switching weapons leaves each inlay with its blade."],
  ["Cinder   /   Hoarfrost", "Cinder keeps burning after a hit. Strike and step back while it works. Hoarfrost chills the target, giving you time to line up another blow."],
  ["Marrow   /   Storm", "Marrow gives health back when you hit. Storm can arc to a second nearby enemy. Pick a target in the middle of a group."]],
 ["Open world", "The Dominion", "Off the road",
  ["Beyond the arch", "Choose Dominion at a camp or take the east arch near a gate fire. Hearth Village lies in the centre of the atlas. The northern gate leads to Arrears."],
  ["B   /   Saddle up", "Press B in open country to mount or dismount. Hold Shift to gallop. Attacking or rolling puts you back on foot. You cannot mount in an arena."],
  ["Tab   /   Atlas", "Move with the arrows and mark a site with Enter. To travel instantly, select a town you’ve visited and press F away from enemies and arenas."],
  ["Q   /   Follow a contract", "Talk to a local west of town centre. On the atlas, Q cycles active jobs. Find the gilded coffer at the marked destination and return to your employer."],
  ["Lanterns and vaults", "Rest southeast of town centre to bind your return. Northwest, look for stairs. In the vault, press Tab for a survey and find the key before heading north."],
  ["The great beasts", "Prepare before approaching a titan. Once battle begins you cannot ride away. V cycles runes won from titans. C cycles relics from vaults."]],
 ["Story branches", "Roads untaken", "The red standard",
  ["Six memories", "In Arrears, the Abbey and Bell Bridge, look west early and east farther along. Read both memories with E. Check the ledger for gaps."],
  ["Two side roads", "Take the east path in Arrears to Salt Below. Seek Pell on the west side. In the Abbey, take the western stair near the vigil fire to the Royal Keep."],
  ["Leave a door open", "Hear Istra out and consider mercy. Those meetings and all six memories matter together. If a choice is locked at the end, select Keep searching."],
  ["Join the rebellion", "Clear the Field of Arrears. Press E at the red standard just east of the far gate, or enlist at the gate itself. Return to the standard for further orders."],
  ["Eight decisions", "Tab shows the battle plan. Follow the objective and give your verdict after each victory. Finish all eight before looking for the three witnesses."],
  ["N   /   Witness journal", "In the Dominion outside battle, press N. Pick Lark, Nen or Oda with arrows and Enter. Meet them, witness the memory and report back."]],
 ["Winter", "The Long Winter", "Across the ice",
  ["Passage north", "In the Dominion, mark Hearth Village in the centre of the atlas. Go just north of the village centre to the ship. Press E at the sailing prompt."],
  ["Tab   /   City chart", "Start at the Salt Quay. Follow the distance marker through four districts of eight wards each. On the chart, red marks a keeper and cyan marks a fire."],
  ["Hold a ward", "Finish the waves before trying to rest. Use E to bind a cleared fire and replenish your supplies. This also adds the fire to your sled routes."],
  ["F   /   Take the sled", "Outside a fight, open the chart and select a bound fire with the arrows. Press F to travel. Select a record you’ve found and press Enter to read it again."],
  ["Wheels and bridges", "Use E at a shortcut wheel to open a lower bridge. If the eastern crossing stays shut, check the last ward of the district for unfinished business."],
  ["At the throne", "Defeat the keeper, approach the throne and press E to give your judgment. Cross east to the next district. At the last throne, look for the way home."]],
 ["Postgame", "Beyond the bell", "Another turn",
  ["At the credits", "Choose Beyond the bell to continue into the Hollow Crown with this character. Leave New Game + for when you want to start the pilgrimage again."],
  ["Tab   /   Plan of the keep", "Twelve chambers lie ahead. Gold paths are open and red paths are sealed. Follow the distance marker to the next echo. Clear the room first."],
  ["E   /   Witness", "After battle, look west of the chamber centre. Press E at the echo. If the path stays sealed, check the plan for a room not yet bound."],
  ["Every third chamber", "A mirror stands at the end of each group of three. Approach it after battle and make your choice. The plan marks a finished chamber as Bound."],
  ["A last look", "After the final vision and farewell, return to the credits. Choose Replay the final vision to watch again without beginning another journey."],
  ["New Game +", "This starts a harder cycle. You keep your stats, ash, fighting style and camp blade temper. Story choices and individual forge work start fresh."]],
 ["Gamepad", "In the field", "Hold left trigger",
  ["Move and look", "Left stick moves. Click it to sprint. Right stick turns the camera; click to lock on. A interacts, B rolls, X drinks, Y spends wrath."],
  ["Strike and defend", "Right bumper attacks. Right trigger swings heavy. Left bumper guards. View unleashes frenzy. In films, Start pauses and B skips."],
  ["D-pad and menus", "Up calls the horse. Down opens the map. Left cycles relics, right cycles runes. A confirms, B returns. Y travels on the map or opens the forge at a fire."],
  ["Signs and weapon art", "Hold LT and tap A for a bolt, X for a ward or Y for a nova. LT and B performs your weapon art. LT and right stick changes target."],
  ["Orders and history", "Hold LT and tap left for talents or right for campaign records (U on keyboard). Use left and right to turn pages. In talents, X refunds ranks for 150 ash."],
  ["The two journals", "LT and up tracks witnesses in the Dominion. LT and down opens this guide. Release LT to use the ordinary controls again."]],
 ["Compass", "Reading the compass", "Two trails",
  ["Face the road", "Turn the camera with the mouse or right stick. The letter in the middle is the way you face. W or stick forward takes you that way."],
  ["A mark at the edge", "If the mark hugs the right edge, keep turning right. It may be behind you. Centre it, walk forward and watch the metres fall."],
  ["Q   /   Let go", "Locked on to an enemy? Press Q or click the right stick to free the camera. Look for a street or bridge before following a bearing across a wall."],
  ["Gold   /   Your destination", "In the Dominion, press Tab. Use the arrows and Enter to mark a site. Follow the gold dot to the site centre, then look around for the prompt."],
  ["Q   /   Contract trail", "On the atlas, Q marks an active contract. Use it again after taking the goods to find the way back. Check the name if you have several jobs."],
  ["Blue   /   A witness", "After the rebellion, use N in open country to choose a witness. Follow blue to the speaker, then the altar and back. Gold can point elsewhere."]],
 ["Pilgrimage", "Istra’s company", "The road to the bell",
  ["Before the first march", "Choose your order. At home, talk to the company around the fire. When ready, walk north of the fire and press E to march out."],
  ["Six orders", "Tab shows the battle plan. Press E at the objective when prompted. Give your verdict, then return to the same spot at home for the next march."],
  ["After the sixth", "Go north from the fire once more. The road through the capital begins at Blood Ditch. U opens the records. Use left and right to look back."],
  ["The Field of Arrears", "After the capital, cross the field and defeat its keeper. At the far gate you can take up the rebellion or carry on to the Abbey."],
  ["The Abbey", "Take the western stair for Istra’s judgment before you leave. The far gate beyond the Abbey keeper leads down to the sea, not to the winter ship."],
  ["Bell Bridge", "Climb out of the sea and fight to the last toll. Missing a choice? See Story branches for Pell and the memories. Read Postgame before starting over."]],
 ["Capital", "The capital roads", "Four rulers",
  ["Tab   /   Street plan", "Four wards hold six districts each. Open the plan to check the next task. Close it with Tab. Follow the heading and distance to the next turn."],
  ["A barred street", "Read the name at the barrier. Go back there and clear every patrol. Look again for an E prompt: the street may still need a rescue or a lever."],
  ["A hidden catch", "Search the corners of the Burnt Barns, Stonecarvers, Flooded Ossuary and Rose Arbor. After the fight, lift the false stone with E to open a back street."],
  ["The Governor and Gold Master", "Find the cart traces, help Kit’s mother and turn the prison sluice. After the Governor, take the flour book and work west to east through the next ward."],
  ["The Ash Pope", "Help the breathing woman, check Lark’s register and release the cell bolts. Rest with E along the way. Use Fast travel at a fire to revisit a bound fire."],
  ["The Faceless Steward", "Help the lovers, pull the press and hitch up the cart. Once all four rulers fall, go north in The Empty Masks. Use E to lead the survivors out."]],
 ["Undertow", "A lungful of air", "Fighting the flood",
  ["Tab   /   The sea chart", "From the Cut Reed Delta, cross five terraces of six sectors. Check the chart for the next crossing. Press E at a fire to rest and bind it for travel."],
  ["Watch your breath", "High water costs air outside shelter. At zero air you lose six health each second. Stay near a bell or fire until your breath returns."],
  ["E   /   Draw air", "At a bell, fill your lungs and take ten seconds of shelter with you. Ring it just before crossing an exposed causeway, not when you first arrive."],
  ["Turn the tide", "In battle, ring during high water or a flood call to force an ebb. This counter takes 18 seconds to recover. You can still draw air while it recovers."],
  ["Silence the singer", "If the flood countdown starts far from a bell, stagger the singer or break line of sight. When heavy plate turns Waterlogged, use light blows to stagger it."],
  ["Cut a diver’s line", "Press E to free a diver. Each rescue restores a flask if you’re short, widens the safe area and slows air loss. Recover lead pilgrims to slow it further."]],
 ["Sea passage", "The sluice wheels", "The last descent",
  ["Whaling Dock", "Press E to lower the harbour chain. Pass East Sluice Tower and face Halric in the Graveyard of Whales. Slip past the end of his sweeping chain."],
  ["Salt Baths", "Fill the baths first. Wait for low water at Ash Furnace, then quench it. At the Bone Theatre keep moving so Vaska’s leeches stay behind you."],
  ["Blind Lighthouse", "Prime the tidal wheel and free the diver at Blue Powder Arsenal before lighting the beacon. When Ulen calls the powder ring, close in on him."],
  ["Coral Cloister", "Flood the cloister, then drop the counterweight at high water in the Vault of Salt Roses. Slip through gaps between the Leviathan’s chords."],
  ["Garden of Black Pearls", "Admit the sea at high water. Drain the Court of Mouths at low water. Break the lock in the Theatre of Teeth. Find the bell before facing Salith."],
  ["Five judgments", "The first choice restores health and flasks and grants two charms. The second grants a talent point, 350 ash and full fury. After the fifth, use E to ascend."]],
 ["Armory", "Three blades", "Five vault prizes",
  ["Equipment   /   Weapon", "Start with Gravedigger. From camp or pause, open Equipment. Select Weapon and press Enter or A to cycle what you own. Armor cycles separately."],
  ["Tithe axe", "Take the east path in Arrears to Salt Below. Pass Pell and search the east side of the mine. Use E at the salt knight to take the axe and blue mantle."],
  ["Istra’s flamberge", "Take the Abbey’s west stair to the palace. Defeat Istra and give judgment. Either verdict unlocks her blade and the last armor set."],
  ["Below the towns", "Go downstairs northwest of town centre. Find the key, beat the guardian and take the relic with E. Its weapon equips at once. C cycles relics."],
  ["Oathsteel   /   Gallows halberd", "Try Fort Bridle for quick Oathsteel cuts or Madder Monastery for the long halberd. Hearth Village hides the heavy Iron penance."],
  ["Widow’s hook   /   The Last Word", "Search Rye End Village for the hook and Fort Hasp for The Last Word. Its swings take time. Try the Duelist stance to shorten them at a cost in damage."]],
 ["Melee", "The third blow", "Weapon arts",
  ["J   /   J   /   K", "Start each attack within 1.15 seconds of the last. The third swing deals 32% more damage. Two cuts and a cleave cost 61 stamina. Keep another 21 to roll."],
  ["Space   /   Break away", "Release attack to stop swinging. Once a cut or cleave is just over three fifths complete, roll out of recovery. Aim the roll with movement, even while locked on."],
  ["L   /   Turn the blade", "Face the blow and guard in the last fifth of a second. A parry grants 30 fury and hits back at close range. Lower guard before the next parry."],
  ["X   /   Line up the rank", "Spend 36 stamina with X or LT and B. Gravedigger hits a line eight metres long. Istra’s blade reaches fifteen. The halberd hits, then rushes ahead."],
  ["Fight in a crowd", "The axe art returns eight stamina per enemy struck. The hook restores seven health per foe. Both reach five metres around you. Walls stop the blow."],
  ["Make an opening", "Oathsteel stuns foes up close. Iron penance hits all around you out to six metres. The Last Word reaches eight but takes 13 seconds to recover."]]
]

func _diamond(c: Control, p: Vector2, w: float, h: float, color: Color):
 var a := Vector2(w,0)
 var b := Vector2(0,h)
 c.draw_colored_polygon(PackedVector2Array([p-a,p-b,p+a,p+b]),color)

func _label(c: Control, text: String, p: Vector2, fs: int, color: Color, width: int):
 c.draw_string(TITLE,p,text,HORIZONTAL_ALIGNMENT_CENTER,width,fs,color)

func _reading(c: Control, entry: Array, x: int, y: int):
 _diamond(c,Vector2(x+10,y-10),9,14,RED)
 _diamond(c,Vector2(x+10,y-10),4,7,VELLUM)
 c.draw_string(TITLE,Vector2(x+35,y),entry[0],HORIZONTAL_ALIGNMENT_LEFT,-1,29,RED)
 var line := ""
 for word in entry[1].split(" "):
  var next := line + " " + str(word)
  if BODY.get_string_size(next,HORIZONTAL_ALIGNMENT_LEFT,-1,35).x > 730:
   y += 39
   c.draw_string(BODY,Vector2(x,y),line,HORIZONTAL_ALIGNMENT_LEFT,-1,35,INK)
   line = word
  else:
   line = word if line.is_empty() else next
 c.draw_string(BODY,Vector2(x,y+39),line,HORIZONTAL_ALIGNMENT_LEFT,-1,35,INK)

func _plate(c: Control, origin: Vector2, page: int, side: int):
 var mid := origin + Vector2(365,51)
 var gilt := Color("efbf77")
 var blue := Color("72e3ee")
 c.draw_rect(Rect2(origin,Vector2(730,102)),NIGHT)
 for i in range(-16,17):
  _diamond(c,mid+Vector2(i*21,0),2,6 if i%4 else 14,GOLD)
 if page == 9:
  c.draw_line(mid-Vector2(340,0),mid+Vector2(340,0),gilt,2)
  for i in 3:
   _label(c,["W","N","E"][i],mid+Vector2(-240+i*190,-12),23,VELLUM,100)
  _diamond(c,mid+Vector2(0,31),7,12,VELLUM)
  c.draw_circle(mid+Vector2(105 if side else 0,0),9,gilt)
  if side: c.draw_circle(mid+Vector2(-63,12),9,blue)
 elif page == 11:
  # The main route, without the hidden cross streets.
  for row in 4:
   var a := mid+Vector2(-250,33-22*row)
   c.draw_line(a,a+Vector2(500,0),gilt,2)
   if row: c.draw_line(a,a+Vector2(0,22),gilt,2)
   for col in 6:
    var p := a+Vector2(100*col,0)
    _diamond(c,p,10,9,gilt)
    _diamond(c,p,6,6,RED if col==5 else NIGHT)
    if row==side*3 and col==side*5: c.draw_circle(p,5,VELLUM)
 elif page in [12,13]:
  for j in 3:
   for i in 18:
    c.draw_arc(mid+Vector2((i-8.5)*40,2+j*12),21,0.32,PI-0.32,20,Color(blue,0.4+j*0.25),2,true)
  if page == 12:
   var bell := mid-Vector2(0,13)
   c.draw_circle(bell-Vector2(0,24),7,gilt,false,3,true)
   c.draw_circle(bell,24,gilt,true,-1,true)
   c.draw_circle(bell+Vector2(0,29),8,VELLUM)
   c.draw_colored_polygon(PackedVector2Array([bell+Vector2(-24,0),bell+Vector2(24,0),bell+Vector2(36,27),bell+Vector2(-36,27)]),gilt)
   c.draw_line(bell+Vector2(-31,21),bell+Vector2(31,21),NIGHT,3)
   for d in [-1,1]:
    for r in [42,51,60]: c.draw_arc(bell,r,d*PI/2-2.05,d*PI/2-1.09,18,blue,2,true)
   c.draw_rect(Rect2(origin,Vector2(730,102)),GOLD,false,3)
   return
  var ship := mid+Vector2(115 if side else -115,0)
  c.draw_colored_polygon(PackedVector2Array([ship+Vector2(-80,2),ship+Vector2(80,2),ship+Vector2(49,23),ship+Vector2(-43,23)]),GOLD)
  for d in [-1,1]:
   c.draw_colored_polygon(PackedVector2Array([ship+Vector2(d*3,-45),ship+Vector2(d*3,-3),ship+Vector2(d*55,-3)]),VELLUM if d==1 else gilt)
  c.draw_circle(mid*2-ship-Vector2(0,19),19,gilt)
 else:
  var count := (5 if side else 3) if page==14 else (1 if side else 3)
  for i in count:
   var hilt := mid+Vector2((i-(count-1)*0.5)*112,23)
   var tip := hilt-Vector2(0,50+i*4)
   c.draw_line(hilt,hilt+Vector2(0,18),gilt,5)
   _diamond(c,hilt+Vector2(0,18),5,6,gilt)
   if page==14 and i==1:
    c.draw_line(hilt,tip,gilt,5)
    c.draw_colored_polygon(PackedVector2Array([tip,tip+Vector2(28,-10),tip+Vector2(33,5),tip+Vector2(28,22),tip+Vector2(0,13)]),VELLUM)
    if side: _diamond(c,tip,5,15,gilt)
    continue
   if page==14 and side and i==3:
    c.draw_line(hilt,tip+Vector2(0,21),gilt,5)
    c.draw_arc(tip+Vector2(17,21),17,PI,TAU+0.9,24,VELLUM,6,true)
    continue
   _diamond(c,hilt,22,4,gilt)
   c.draw_colored_polygon(PackedVector2Array([hilt-Vector2(7,5),tip+Vector2(-7,13),tip,tip+Vector2(7,13),hilt+Vector2(7,-5)]),VELLUM)
   c.draw_line(hilt-Vector2(0,5),tip+Vector2(0,10),GOLD,2)
   if page==15: c.draw_arc(hilt,59,-2.55,-0.59,30,gilt,2,true)
 c.draw_rect(Rect2(origin,Vector2(730,102)),GOLD,false,3)

# A miniature woodcut: gilded sky, moon, lancet windows and a pine fringe.
func _miniature(c: Control, origin: Vector2, page: int, side: int):
 if page >= 9 and page != 10:
  _plate(c,origin,page,side)
  return
 var rng := RandomNumberGenerator.new()
 rng.seed = 71 + page*17 + side
 var sky := Color("bbced0") if page == 6 else Color("e3bb79")
 var tone := NIGHT if side else RED
 c.draw_rect(Rect2(origin,Vector2(730,102)),sky)
 var moon := origin + Vector2(520 if side else 210,50)
 for j in 50:
  var v := Vector2.from_angle(TAU*j/50)
  c.draw_line(moon+v*30,moon+v*48,Color(GOLD,0.7),1,true)
 c.draw_circle(moon,29,VELLUM,true,-1,true)
 if page in [1,5,7]: c.draw_circle(moon+Vector2(10,-5),23,sky,true,-1,true)
 for i in 73:
  var h := 32+12*sin(i*0.16+page)+6*sin(i*0.36+side)
  c.draw_rect(Rect2(origin+Vector2(i*10,102-h),Vector2(10,h)),Color(tone,0.36))
 for j in 9:
  var x := 365 + (j-4)*25
  var h := 45 + rng.randi_range(0,28) if j!=4 else 96
  var base := origin+Vector2(x,102)
  var roof := base-Vector2(0,h-29)
  c.draw_rect(Rect2(roof-Vector2(10,0),Vector2(20,h-29)),tone)
  c.draw_colored_polygon(PackedVector2Array([roof+Vector2(-14,1),base-Vector2(0,h),roof+Vector2(14,1)]),tone)
  for k in [-4,4]: _diamond(c,roof+Vector2(k,11),2,7,sky)
 for i in 100:
  var x := rng.randf_range(0,710)
  var h := rng.randf_range(9,37)+35*pow(absf(x-355)/355,4)
  var p := origin+Vector2(x,102)
  c.draw_colored_polygon(PackedVector2Array([p,p+Vector2(10,-h),p+Vector2(20,0)]),INK)
 c.draw_rect(Rect2(origin,Vector2(730,102)),GOLD,false,3)

func paint(c: Control, g):
 var page := clampi(g.guide_page,0,BOOK.size()-1)
 var spread: Array = BOOK[page]
 c.draw_rect(Rect2(Vector2.ZERO,c.size),Color("100e14f7"))
 var scale := minf(c.size.x/1920,c.size.y/1080)
 c.draw_set_transform((c.size-Vector2(1920,1080)*scale)*0.5,0,Vector2.ONE*scale)
 c.draw_rect(Rect2(50,35,1820,941),Color("48202a"))
 c.draw_rect(Rect2(60,45,1800,921),GOLD,false,2)
 for side in 2:
  var x := 80 + side*880
  var paper := Rect2(x,57,880,888)
  for j in range(12,0,-3):
   c.draw_rect(Rect2(x+(j if side else -j),57+j,880,888),Color("b08a58") if j%2 else Color("765032"))
  c.draw_rect(paper,VELLUM)
  for i in 40:
   c.draw_rect(paper.grow(-i),Color(INK,0.12*(1-i/40.0)),false,1)
   c.draw_rect(Rect2(960+(i*2 if side else -2-i*2),57,2,888),Color(INK,0.45*pow(1-i/40.0,3)))
  c.draw_rect(paper.grow(-30),GOLD,false,2)
  c.draw_rect(paper.grow(-37),Color(GOLD,0.65),false,1)
  for a in [x+34,x+846]:
   for b in [91,911]:
    _diamond(c,Vector2(a,b),14,21,RED)
    _diamond(c,Vector2(a,b),7,11,VELLUM)
    _diamond(c,Vector2(a,b),4,6,GOLD)
  _miniature(c,Vector2(x+75,110),page,side)
  _label(c,spread[1+side],Vector2(x,271),48,NIGHT,880)
  c.draw_line(Vector2(x+75,291),Vector2(x+805,291),GOLD,2)
  for j in 3: _reading(c,spread[3+side*3+j],x+75,340+j*191)
  _label(c,"Bellgrave   /   Field guide" if not side else ROMAN[page]+"   /   "+spread[0],Vector2(x,890),22,RED,880)
 _label(c,"Left  /  Right     Turn page",Vector2(80,1041),29,VELLUM,530)
 _label(c,"%02d   /   %02d     %s" % [page+1,BOOK.size(),spread[0]],Vector2(610,1041),30,Color("efbf77"),700)
 _label(c,"Esc     Back",Vector2(1310,1041),29,VELLUM,530)
 c.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
