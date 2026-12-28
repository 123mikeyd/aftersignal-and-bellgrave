extends RefCounted
## AfterSignal is a fictional realm. The four rival fights end in surrender.
## Save choice indices (0/1) under objective.flag, not the localized option text.
## Use chapters() for the chapter list; resolve_chapter(index, saved_flags) when
## entering/resuming a level. It returns a fresh chapter with previous decisions
## applied. Sequence length and objective indices never change across branches.
## Optional chapter.consequences rows: {flag,value,beat,objective,replacement}.
## The resolver replaces opening[0] with beat and objectives[objective] with
## replacement. Each replacement includes its own position, caption and foe IDs.
## Beat.seconds is the subtitle hold, not an input delay during play. Beat.who
## is a display name; ally, foes and escort.npc use lowercase actor catalog IDs.

static func _beat(who:String, text:String, gesture:String, seconds:float) -> Dictionary:
	return {"who":who,"speaker":who,"text":text,"gesture":gesture,"action":gesture,"seconds":seconds}

static func _objective(kind:String, x:float, z:float, label:String, speaker:String, line:String, foes:Array[String]=[]) -> Dictionary:
	var o := {"type":kind,"at":Vector3(x,0,z),"label":label,"foes":foes,"speaker":speaker,"line":line}
	if kind == "escort": o["npc"] = "kaya"
	return o

static func _choice(x:float, z:float, label:String, speaker:String, line:String, flag:String, a:String, b:String) -> Dictionary:
	var o := _objective("choice",x,z,label,speaker,line)
	o.merge({"flag":flag,"options":[a,b]})
	return o

static func _variant(flag:String, value:int, beat:Dictionary, index:int, replacement:Dictionary) -> Dictionary:
	return {"flag":flag,"value":value,"beat":beat,"objective":index,"replacement":replacement}

static func chapters() -> Array:
	return [
		{
			"title":"Gatehouse", "place":"The buckled ticket gate", "ally":"esfand",
			"brief":"AfterSignal, a fictional realm. Its signal tower has fallen across Kaya's way home. Open the service hatch for her.",
			"line":"Rest your hand on the rail. Feel that? Somebody's lifting from the other side.",
			"opening":[
				_beat("Emiru","That's Kaya. She scratches twice when she wants in.","idle",3.0),
				_beat("Esfand","The tower came down on the wicket. See that sword under it? Ludwig's still there.","guard",4.1)],
			"objectives":[
				_objective("fight",-2,-13,"Clear the ticket turnstile","Esfand","The coat's empty. Hear that wheel? Ludwig's still at it.",["husk"]),
				_objective("interact",3,-34,"Lift the gate with Ludwig","Ludwig","That old sword makes a fine lever. There! The rollers have the weight."),
				_objective("interact",-3,-51,"Open Kaya's service hatch","ExtraEmily","Here, girl. Smell the cuff. That's the glove you stole off my line."),
				_objective("escort",2,-82,"Secure Kaya’s route to the dry landing","Ludwig","She made the dry landing. Two knocks, girl. That means I've got the door.")],
			"closing":[
				_beat("Emiru","That's Emily's good glove. Look how gently Kaya holds it by the cuff.","idle",3.6),
				_beat("Ludwig","There's another crew down by the pumps. I'll go back for them.","run",3.8),
				_beat("Emiru","Leave your blue glove on the bell stair, Lud. We'll know which way you went.","idle",3.6)]
		},
		{
			"title":"Floodworks", "place":"The two-throw switch", "ally":"tectone",
			"brief":"A single battery feeds either the tenement lift or the lamps along the salt road. The old switch fuses on contact.",
			"line":"Look at the carabiners. Somebody's been hauling people up these stairs by hand.",
			"opening":[
				_beat("Tectone","Seven floors. A stretcher won't go round that bend unless we stand it on end.","guard",4.0),
				_beat("xQc","There's a cart halfway across the salt, too. Can't even see the driver from here.","idle",4.0)],
			"objectives":[
				_objective("interact",4,-17,"Read the lift's brass load plate","ExtraEmily","Four people or one bed. The blanket's already tucked into the straps."),
				_objective("fight",-3,-42,"Free the battery trolley","Tectone","All that fuss over an empty rack. The live cell's here on wheels.",["warden","husk"]),
				_choice(1,-76,"Throw the battery switch","Tectone","Lift the beds or light the road. Once this copper melts, it stays put.","power","Run the lift; leave the road dark","Light the road; carry beds upstairs")],
			"closing":[
				_beat("Tectone","That's the smell of the contacts welding. No second throw.","idle",3.2),
				_beat("ExtraEmily","Nell's at receiving. Leave the cart for the next bed.","run",3.2)]
		},
		{
			"title":"Salt Causeway", "place":"The white mileposts", "ally":"xqc",
			"brief":"Find the stranded post cart. Its ribbon carries the last calls received before the tower fell.",
			"line":"No, that's not snow. Salt grows on the windward side. Follow the bare faces of the posts.",
			"opening":[
				_beat("xQc","The cart stopped at post nine. You can still see the rut.","idle",3.1),
				_beat("Emiru","There's a mail slot on that cart. If anyone called in, the ribbon will still be there.","idle",4.4)],
			"objectives":[
				_objective("fight",-2,-26,"Reach the stranded post cart","xQc","The post horn is calling things out of the brine.",["husk","warden"]),
				_objective("interact",4,-51,"Wind the cart's black ribbon","Emiru","Listen. An address, then a breath, then another address. These aren't old programs."),
				_objective("escort",-2,-80,"Secure Kaya’s route to the bell stair","ExtraEmily","Lud's blue glove on the step. That's how she found the bell stair in all this salt.")],
			"closing":[
				_beat("xQc","West Wind. That's the name she asked us to pass on.","idle",3.5),
				_beat("Emiru","Then West Wind goes on the board. Her door number stays off it.","guard",3.7)],
			"consequences":[
				_variant("power",0,_beat("xQc","Lift's moving behind us. Out here I can barely see the next post.","idle",3.7),0,
					_objective("fight",-4,-26,"Find the cart by its horn","xQc","Left rut. The coats heard the horn before we did.",["husk","husk","warden"])),
				_variant("power",1,_beat("xQc","Every road lamp's on. In the last tenement window they're still carrying a bed.","idle",4.2),0,
					_objective("fight",4,-26,"Cut off the lamp sentinel","xQc","The driver followed the lamps to the east verge. So did that sentinel.",["sentinel"]))]
		},
		{
			"title":"Mime Belfry", "place":"The bell with no tongue", "ally":"emiru",
			"brief":"A little mime beetle holds an invisible wall across the bell stair. His chalk arrows point both ways.",
			"line":"Look at the arrows from down here. They're directions for people coming out, not going in.",
			"opening":[
				_beat("Emiru","Mizkif's blocking the stairs. Why mime a door when there's a real one behind him?","guard",4.0),
				_beat("Esfand","Real one's off its hinges. He's been the door since last night.","idle",3.5)],
			"objectives":[
				_objective("interact",-4,-20,"Turn the arrow to the public stairs","Esfand","There. Even from the bottom stair you can see which way is out."),
				_objective("fight",1,-54,"Win passage from Mizkif","Emiru","He's lowered his hands. The wall's gone. He's got a bit of chalk for you.",["mizkif"]),
				_objective("interact",3,-78,"Take the chalk from his open hand","Emiru","He drew a curtain, a wing and a little square of soap. Mirror Opera. Of course.")],
			"closing":[
				_beat("Esfand","He drew us on the wall. Look how big he made the dog.","idle",3.4),
				_beat("Emiru","From where he stands? That's about right.","idle",2.6)]
		},
		{
			"title":"Mirror Opera", "place":"The dressing-room relay", "ally":"extraemily",
			"brief":"Pokimane has turned the opera mirrors inward. A distress call played in here need never leave the room.",
			"line":"That's a dressing mirror. The silver wears off right where people put a hand to steady themselves.",
			"opening":[
				_beat("Pokimane","I can make a hundred copies of that ribbon. I can't call one back.","special",3.7),
				_beat("ExtraEmily","Some people gave a door number because nobody knew their name. Don't lose their doors.","idle",4.2)],
			"objectives":[
				_objective("interact",4,-21,"Uncover the call desk mirror","ExtraEmily","The desk copied the voices onto glass. Touch the rim, not the silver."),
				_objective("fight",-2,-48,"Pass Pokimane's winged reflections","Pokimane","I yield. My wings can cover the glass, but I can't choose for the callers.",["pokimane"]),
				_choice(3,-80,"Set the archive copy","Pokimane","Keep the voices with their door numbers, or wipe the voices and keep only the streets.","record","Keep voices and exact doors","Erase voices; keep street names")],
			"closing":[
				_beat("Pokimane","This little mirror never learned to talk. I'd like to keep it.","idle",3.0),
				_beat("ExtraEmily","Keep it. There's room on the cart.","idle",2.4)]
		},
		{
			"title":"Thunder Archive", "place":"The rain index", "ally":"asmongold",
			"brief":"HasanAbi is keeping the index alive with his own storm. The master coil needs to come down to open the tower.",
			"line":"He's writing in water. When the charge goes, all those letters go with it.",
			"opening":[
				_beat("HasanAbi","Give me the copy. I can keep the ink up until your runners get here.","special",3.8),
				_beat("Asmongold","Your fingers have gone white. Who's going to hold the storm when you sleep?","idle",3.9)],
			"objectives":[
				_objective("fight",2,-23,"Carry the copy through the index","Asmongold","Those shelves had feet. Check the satchel. Is the copy still there?",["warden","choir"]),
				_objective("interact",-3,-45,"Put the copy on the reading stand","HasanAbi","It's dry under the lip. Slide it in there; don't fold it."),
				_objective("fight",1,-77,"Ground HasanAbi's storm","HasanAbi","The coil's earthed. I can let go. Get the satchel to dispatch.",["hasanabi"])],
			"closing":[
				_beat("HasanAbi","My hands won't open.","guard",2.2),
				_beat("Asmongold","Here. Wrap them round this mug. The handle's broken but it holds heat.","idle",3.9),
				_beat("HasanAbi","Hear that pair of knocks from the tower door? Ludwig's still there.","idle",3.6)],
			"consequences":[
				_variant("record",0,_beat("HasanAbi","Exact door numbers. Good. Bad news: the choir's learned the callers' voices.","guard",3.8),0,
					_objective("fight",3,-23,"Silence the copies at the voice shelves","Asmongold","Two mouths borrowed the same voice. Neither had lungs.",["choir","choir"])),
				_variant("record",1,_beat("HasanAbi","Only street names. Send the runners in pairs; someone's got to knock on every door.","idle",4.2),0,
					_objective("fight",-4,-23,"Open the street atlas to the runners","Asmongold","Here's the atlas. Two runners to a street, one for each side.",["sentinel","husk"]))]
		},
		{
			"title":"The Double Knock", "place":"The gasket door", "ally":"esfand",
			"brief":"Ludwig, the jelly regent, holds the last tower door shut until the crossing crew can get clear.",
			"line":"I know those dents in the stone. That's where he puts his heels when he's afraid he'll slip.",
			"opening":[
				_beat("Ludwig","Two knocks. Remember?","guard",2.5),
				_beat("Emiru","That's the wrong side of the door, Lud.","idle",2.8),
				_beat("Ludwig","Not for the people behind me. They're still crossing the transmitter floor.","guard",3.7)],
			"objectives":[
				_objective("escort",-2,-24,"Secure Kaya’s route to the waiting bench","ExtraEmily","My red glove beside Lud's blue one. Wet pawprints lead from the bench to the basket."),
				_objective("interact",4,-46,"Read the needle on the floor circuit","Emiru","It's climbing with the switch off. If we wait here, the tower sends by itself."),
				_objective("fight",0,-73,"Break Ludwig's hold on the door","Ludwig","I yield. Take the door. I'll catch the last basket from the other side.",["ludwig"])],
			"closing":[
				_beat("Ludwig","Kaya's basket made it. Count the crew?","hit",2.5),
				_beat("Emiru","Two knocks. I've got the door. Go on, count them.","guard",3.1),
				_beat("Ludwig","Every last one. Kaya's ashore with them. I'll take the night shift.","run",3.0)]
		},
		{
			"title":"Last Transmission", "place":"The copper crown", "ally":"emiru",
			"brief":"The transmitter has charge for one long call. Strip its crown instead, and the copper will link the neighborhoods to each other.",
			"line":"The old switchboard still has a socket marked REPLY. Someone stuffed it with paper years ago.",
			"opening":[
				_beat("Ludwig","The crew's outside with Kaya. The transmitter floor is clear.","idle",3.3),
				_beat("Emiru","Wait. There's copper enough here for a line between every ward.","idle",3.5),
				_beat("Ludwig","And the boats beyond the salt? This mast is the only thing they can hear.","guard",4.0)],
			"objectives":[
				_objective("fight",2,-24,"Clear the automatic announcers","Esfand","The last bulletin was an all-clear. Don't let those mouths send it again.",["choir","warden","choir"]),
				_objective("interact",-4,-50,"Pull the all-clear card from the reader","Emiru","Blank on the back. Enough room to write a true sentence."),
				_choice(0,-83,"Spend the copper crown","xQc","One call to the boats, or lines the wards can answer. We can't have the copper twice.","transmission","Send the warning out to sea","Wire the wards for replies")],
			"closing":[
				_beat("Emiru","Listen. No machinery this time.","idle",2.7),
				_beat("ExtraEmily","That's Kaya scratching at the door. My hands are full. Would you let her in?","idle",4.1)]
		}
	]

# JSON restores integer choices as floats. Missing/invalid is not a vote for 0.
static func _pick(flags:Dictionary, key:String) -> int:
	var value:Variant = flags.get(key)
	if typeof(value) in [TYPE_INT,TYPE_FLOAT] and (value == 0 or value == 1): return int(value)
	return -1

static func resolve_chapter(index:int, flags:Dictionary) -> Dictionary:
	var book := chapters()
	if index < 0 or index >= book.size(): return {}
	var c:Dictionary = book[index]
	for rule in c.get("consequences",[]):
		if _pick(flags,rule.flag) == rule.value:
			c.opening[0] = rule.beat
			c.objectives[rule.objective] = rule.replacement
	return c

static func ending(flags:Dictionary) -> String:
	var lines := PackedStringArray()
	match _pick(flags,"transmission"):
		0: lines.append("At sea, a deckhand hears the warning and turns her lamp to shore. On land the tower is spent; tomorrow's news must travel on foot.")
		1: lines.append("The first call on the ward line is a request for clean sheets. Three wards answer. Out at sea, the deck radios stay quiet.")
		_: lines.append("The copper crown is still on the tower. Nobody has thrown the last switch.")
	match _pick(flags,"power"):
		0: lines.append("The lift crew chalks the last bed off its list. Across the salt, the post driver never takes the dark road alone again.")
		1: lines.append("The post driver makes it home by lamplight. The lift crew keeps the carrying straps; there are seven flights back down.")
	match _pick(flags,"record"):
		0: lines.append("Runners find the right doors on their first round. At the archive, a woman waits for the clerk to return the only copy of her voice.")
		1: lines.append("No shelf in the archive can repeat a caller's voice. The runners knock on whole streets, and some people wait until morning.")
	lines.append("On the night shift Ludwig hears two scratches. He opens the door. Kaya drops the red glove on his boot. He leaves the latch up. She could go out again; tonight she stays.")
	return "\n\n".join(lines)
