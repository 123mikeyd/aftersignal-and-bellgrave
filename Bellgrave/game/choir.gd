extends RefCounted

# Lark, Nen, Oda. Outcomes run mercy first, then ruthlessness.
const ARC = [
	{
		"title": "The Spoon Test",
		"start": [
			"Lark: Rusk's dead and I've still got a ward full of men too frightened to sleep.",
			"Lark: Last night a carter sat up and asked me to rub his bad foot. Called me Little Hen.",
			"Lark: Nine years I slept with Pell and never could break him of calling me that.",
			"Lark: I need my silver spoon. The fallen knight with the hare on his breast keeps it under his tongue.",
			"Lark: When a man's too far gone to feel a quill at his nose, you watch for mist on the silver."
		],
		"found": [
			"Lark: See the two little clouds? The quick one comes when the carter breathes.",
			"Pell: Hen, get your cold bloody spoon out of my mouth.",
			"Lark: I could sit up all night talking to him. Look how blue the carter's getting."
		],
		"choice": ["How long can the carter spare his breath?", "Wake him now", "Let Lark have the night"],
		"result": [
			[
				"Lark: Easy, lad. Get it up. That's it. Spit right into my hand.",
				"Carter: I was driving a load of linen and every rut I hit somebody groaned.",
				"Lark: I'll sit with you till the shaking goes. I've had that dream myself."
			],
			[
				"Lark: Did you know I was there at the end, love? Could you feel me washing you?",
				"Pell: I was hoping if I lay very still you'd get back into bed.",
				"Lark: It's light. Lad? Open your eyes for me. Oh, lad, I've let your tongue go black."
			]
		]
	},
	{
		"title": "A Son by the Cup",
		"start": [
			"Nen: You killed my father. Keep eating. I've had a good while to think what to do about it.",
			"Nen: Orret had two boys by blood. I was twenty-eight when he took me for a son over a cup of ale.",
			"Nen: He'd just seen me try to cut my meat with one hand. That's how quick he could love a man.",
			"Nen: I drove the linen cart for Lark. The fallen knight on escort still guards my ox horn.",
			"Nen: Give me that horn and I'll show you what brought the dead up sitting in their sheets."
		],
		"found": [
			"Nen: One long blast for the wounded. Two short for the dead. Saved us stopping to count.",
			"Oda: Don't put your lips to it. I can feel the first note coming through my dressings.",
			"Nen: There's a whole cartload sewn into clean linen out there. We could call them up for questioning."
		],
		"choice": ["Who should answer for the cart?", "Hear Nen under oath", "Sound the call for the dead"],
		"result": [
			[
				"Nen: On the cup I drank from. I heard a woman begging for a piss and I gave the two short blasts.",
				"Nen: If I took another wounded soul they'd send me back for a second load.",
				"Oda: I wet myself long before you stopped. That was somebody else."
			],
			[
				"Nen: Steady. One at a time. Which of you was alive when I gave the signal?",
				"Oda: Get his hand off that horn. There are people tearing their stitches out to answer you.",
				"Nen: I thought there'd be one. I could have borne one."
			]
		]
	},
	{
		"title": "Six Ells to a Body",
		"start": [
			"Oda: Take the loose end, will you? Walk backwards. I'll turn till we come to the bit that sticks.",
			"Oda: At thirty I could wind a corpse alone in the time it took the priest to find his place.",
			"Oda: Then I took a kettle of pitch across the breast. My own girls wound me up for burial.",
			"Oda: A fallen knight keeps my box of brass pins. Little ducks on the heads. My wife cast them.",
			"Oda: Find me the one with a crooked bill. I put it in her shroud the morning before I got burnt."
		],
		"found": [
			"Oda: Here's my duck. Hear that little squeal when I turn it? That's the noise Sella made yawning.",
			"Lark: There's a strip of somebody's bedding caught in the hinge. I know that blue darn.",
			"Oda: The girls pinned us all together. If I draw this through my skin I might hear her speak."
		],
		"choice": ["Oda offers you the pin. What will you do?", "Ease the cloth free", "Pin Sella to her breast"],
		"result": [
			[
				"Oda: Slowly. There's new skin there. It comes away like the top of the milk.",
				"Lark: There. Just the length of a finger, but it's healed all the way across.",
				"Oda: She'd have had to kiss that bit first. She was particular about kissing things better."
			],
			[
				"Sella: Have the girls had their money, Od? You promised to see to their money.",
				"Oda: I thought she'd want to know what happened to my face.",
				"Lark: Leave the pin alone. Every time she opens her mouth you come apart a little further down."
			]
		]
	},
	{
		"title": "The Blue Darn",
		"start": [
			"Lark: Pell kicked through our sheet with his good heel. I mended it with blue wool off his hose.",
			"Lark: When the clean stuff ran out I tore that sheet into bands for the men's chins.",
			"Oda: We were paid by the piece. Give us a chin tied up and we'd wind the rest without asking.",
			"Lark: There's a fallen knight guarding my bed sack. Feel in the ticking for a little bone bobbin.",
			"Lark: I want to see how far that wool goes when you pull it."
		],
		"found": [
			"Lark: Turn the bobbin once. There. The carter's jaw goes up and the next man's comes down.",
			"Nen: My father had a saint on his cup working a pair of shears. This is how she held the thread.",
			"Lark: If I wind hard I can get Pell into one throat. Somebody will have to give up speaking."
		],
		"choice": ["What shall Lark do with the blue wool?", "Pay it out between the sick", "Wind it tight on a prisoner"],
		"result": [
			[
				"Lark: Pass it down. Leave enough slack for each man to open his mouth as wide as he likes.",
				"Nen: That one's singing. Can't you give him a little less?",
				"Lark: First thing he's managed since I took the shaft out. I'm going to let him finish."
			],
			[
				"Pell: It's a fine deep voice you've got me, Hen. What's the fellow doing with his hands?",
				"Lark: He's asking for chalk. He wants to tell us something.",
				"Pell: Well, give it him. He's worn his nails right down writing on the boards."
			]
		]
	},
	{
		"title": "The Drink Left Over",
		"start": [
			"Nen: Father always poured the last of his ale down his sleeve. Said the saint liked a wet cuff.",
			"Nen: When he made me his son he poured it down my empty one. Both of us roared.",
			"Nen: That night I felt my missing hand close round a woman's wrist. I could feel her pulse.",
			"Oda: Tell me which hand. My wife wore a chain on the left. Little links like barleycorns.",
			"Nen: We'll need my oath cup. The fallen knight who stood witness has both thumbs through the ears."
		],
		"found": [
			"Nen: Fill it to the saint's knees. See her shears open? There's writing between the blades.",
			"Oda: ‘For every son delivered, another hand to do his service.’ Who put Sella's mark here?",
			"Nen: I did. A dead woman's years seemed cheap enough. Now her hand's coming through my sleeve."
		],
		"choice": ["Sella's fingers close on the cup. Whose hand is it?", "Let Sella put it down", "Make her take up a sword"],
		"result": [
			[
				"Nen: She's set it down. What's she doing now?",
				"Oda: Wait. Let her get the hair out of my eyes. She'll want to tuck it behind my ear.",
				"Nen: Could you lean in a little? I can't reach as far as she remembers."
			],
			[
				"Nen: I'd forgotten the weight of a good blade in that hand. Give me room to turn.",
				"Oda: She was a founder. She'd hold hot brass steadier than you hold that sword.",
				"Nen: I know why she's shaking. I can feel her trying to turn the point on me."
			]
		]
	},
	{
		"title": "What the Girls Were Owed",
		"start": [
			"Oda: Sella and I had a quarrel the last morning. She wanted the winding girls paid before us.",
			"Oda: I wanted a door with a bolt. We'd had fifteen years of coughing politely before we went in.",
			"Oda: I took their wages in brass. Sella died with the mould for that bolt still hot.",
			"Nen: Rusk paid the folders of the dead in years of service. I saw him weigh the brass against a book.",
			"Oda: Then find my little balance. A fallen knight stands guard over it with a penny on each eyelid."
		],
		"found": [
			"Oda: My scale won't come level. Here's the weight of the bolt and here's what the girls are owed.",
			"Lark: Take your thumb off, Od.",
			"Oda: That's as much as I can earn in seven years. They'll take my hands for it when I'm dead."
		],
		"choice": ["Who will work off the missing wages?", "Put Oda down for seven living years", "Bind the girls for seven more"],
		"result": [
			[
				"Oda: Read it back. Does it say I get feast days? Good. I'll make my cross.",
				"Nen: Why feast days? You never kept one in your life.",
				"Oda: I mean to learn to cast. I'd like to make something of hers without her having to lend a hand."
			],
			[
				"Oda: Put the eldest down as mistress. Give her the keys. She used to beg me for them.",
				"Nen: She wants to know if the years keep running when she's big with child.",
				"Oda: Tell her yes. If anyone comes to measure her belly tell her to send for me."
			]
		]
	},
	{
		"title": "A Fault in the Glass",
		"start": [
			"Lark: The eldest girl remembers Pell. Says he had a bit of green glass in his cheek when she washed him.",
			"Lark: He used to bring me samples. Hold one up to the sun and ask if I could see to sew by it.",
			"Lark: I picked a green one full of little bubbles. He said I had the taste of a bishop.",
			"Oda: We gave your green shard to a fallen knight to guard. He said the saint could see through it.",
			"Lark: Fetch it. I want to look at the marks I made on the men I sent away with Nen."
		],
		"found": [
			"Lark: Through the glass my crosses look like open shears. See the little legs kicking between them?",
			"Lark: I marked the men who couldn't be moved. I thought they'd be left for me to come back to.",
			"Nen: Rusk had us take those first. There's a man here with your cross still on him. He wants to see."
		],
		"choice": ["What will the wounded man see through the glass?", "Show him Lark's mark", "Burn the mark off him"],
		"result": [
			[
				"Lark: Yes, that's my cross. Yes, I heard you when you called. I was doing a breech birth.",
				"Lark: No, neither of them. I went on trying with the little one till the cart had gone.",
				"Lark: He wants me to write that down. Will you sharpen a pen?"
			],
			[
				"Lark: Give him the thick end of the strap. That buckle will go through his teeth.",
				"Nen: He'd stopped asking to see it before you even got the iron hot.",
				"Lark: I heard him. I heard him the first time too."
			]
		]
	},
	{
		"title": "A Team of Four",
		"start": [
			"Nen: You'd think a cart so heavy would leave a rut a man could follow. We ran on bare stone.",
			"Nen: Four of us in harness. Rusk had taken the oxen for beef. I went near side, in front.",
			"Nen: When a wheel struck a lip I'd feel that barley chain bite into my wrist and up we'd go.",
			"Oda: So that's what she was doing while I lay there thinking she'd gone on ahead of me.",
			"Nen: A fallen knight guards my leather collar. The other three put their marks inside it."
		],
		"found": [
			"Nen: A bee, a comb, a hive. Three brothers. They brought honey for the sores under my arm.",
			"Lark: Their marks are turning black. The saint's taking up the traces again.",
			"Nen: If I buckle in alone she'll drag me on my knees. Give me the brothers and I can stand."
		],
		"choice": ["How will Nen bear the pull of the cart?", "Kneel and brace him", "Yoke the brothers again"],
		"result": [
			[
				"Nen: Get behind me. Foot against my heel. Now when I say heave, you let me fall backwards.",
				"Oda: You've split the leather clean through. There's a twist of paper in the stuffing.",
				"Nen: Give me a breath before you read it. I know what I paid to have put in there."
			],
			[
				"Nen: Up with it, lads. One more lip. There's honey in it for the first man over.",
				"Oda: The little one's gone under the wheel. Cut the collar! There's paper under the leather.",
				"Nen: I know what it says. Get him up before his brothers see what I've done."
			]
		]
	},
	{
		"title": "The Hand That Signed",
		"start": [
			"Oda: ‘I, Sella, freely give my hand.’ Nen, you even got the blot where she used to rest her little finger.",
			"Nen: I paid a penny for her mark. The woman who sold it had a rag over her mouth.",
			"Oda: That was me. I could still walk the first hour after the pitch hit. I went looking for a surgeon.",
			"Lark: I remember the penny. You held it out so long I had to cool it before I could take it.",
			"Oda: A fallen knight guards my horn inkpot. There's a second bargain scratched into the bottom."
		],
		"found": [
			"Oda: Sella wrote this when we wed. ‘If either be taken for service the other may go in her stead.’",
			"Nen: The saint's put her blade through ‘may’. Listen. That's your voice coming out of the hinge.",
			"Oda: I can call her to us. I have to say which of us she can have when she comes."
		],
		"choice": ["Whom will Oda pledge to the saint?", "Offer her own service", "Sell Sella a second time"],
		"result": [
			[
				"Oda: Me, then. Oda, daughter of Mat. Thirty-six last haymaking. Sound in both hands.",
				"Sella: You always did make yourself a year younger when you were after work.",
				"Oda: Thirty-seven. Oh, there you are, my heart. I wondered what would bring you out."
			],
			[
				"Oda: Sella the founder. Good for another twenty years if you keep the smoke out of her eyes.",
				"Sella: I was there when you spent the penny, Od. I'd have given you that one.",
				"Oda: Don't say any more. She's opening those things wider every time you speak."
			]
		]
	},
	{
		"title": "Little Hen",
		"start": [
			"Lark: Can you hear her coming? Like a whole row of sheep being clipped in the dark.",
			"Lark: The saint's got my old linen cap between her shears. Pell put a red comb on it for a joke.",
			"Lark: I wore it the night we had to decide which men to leave. They could pick me out by it.",
			"Oda: There's a fallen knight guarding the cap. Look at the size of her. He's standing in her palm.",
			"Lark: Get him off it. When I put it on she'll have to show me who she's got doing my work."
		],
		"found": [
			"Lark: Pell? You've got the needle backwards, love. Here, you push with the side of your finger.",
			"Pell: Every time you tie a jaw I have to sew the name into it. Hen, my fingers are so sore.",
			"Lark: She's offering me the shears. One snip and he'll never have to put his hand to linen again."
		],
		"choice": ["Where will Lark close the saint's shears?", "Cut Pell's apron strings", "Cut the fingers from his hand"],
		"result": [
			[
				"Lark: Slip it over my head, love. I'll do the unpicking. You can go back to your place on the roll.",
				"Pell: You'll want a good light for that. Did I ever tell you what I meant to buy?",
				"Lark: Tell me now. Start with how much you had and tell it very slowly."
			],
			[
				"Pell: Get me a bowl, Hen. You can put them back if we get them all in a bowl.",
				"Lark: She can't make you sew now. She'll have to take somebody else.",
				"Pell: I know what you meant by it. Will you please get down and help me look?"
			]
		]
	},
	{
		"title": "Room for a Third",
		"start": [
			"Nen: The saint's walking on her knuckles now. There's a pike sticking out of every joint.",
			"Nen: See the strip of oxhide round the longest one? That's my sword belt. Father cut it to fit me.",
			"Nen: I was on cart duty when he shut the line. I spent years thinking he'd have made room for me too.",
			"Oda: A fallen knight's got the buckle in his fist. She keeps trying to snip his wrist with her shears.",
			"Nen: Break his grip first. There's a tally on the back for every son my father meant to save."
		],
		"found": [
			"Nen: Two. I knew there'd be two. Give me a moment to do up the belt.",
			"Orret: You were a grown man, Nen. I needed a man I could trust to bring the cart behind.",
			"Nen: She's got his voice down to the little whistle in his nose. She'll cut me a third notch for a life."
		],
		"choice": ["What answer will Nen give his father?", "Refuse a place through the pikes", "Trade a driver for the third notch"],
		"result": [
			[
				"Nen: You should have asked me, Father. I'd have brought it round if you'd asked me.",
				"Orret: Well, I'm asking now, son.",
				"Nen: No. God, that came out easy. I thought I'd have to shout to get it out."
			],
			[
				"Nen: Take the one with the hive. He can manage a team on his own.",
				"Orret: Come on through, son. Mind your head on the points.",
				"Nen: Say it once more while I do the buckle up. I want him to hear what he bought me."
			]
		]
	},
	{
		"title": "The Bolt on the Inside",
		"start": [
			"Oda: I know that little clack. Sella used to try a bolt a hundred times before she'd let it go.",
			"Oda: She finished ours after she died. The saint's got it running through the joint of her shears.",
			"Nen: There's one fallen knight left on guard. He's got our cart across his shoulders like a yoke.",
			"Lark: Every mouth under those sheets is opening. If she gets them all to answer before the last bell...",
			"Oda: Then give me a lift up when the knight falls. I know which way my wife sets a bolt."
		],
		"found": [
			"Oda: Look down her throat. All those people standing two abreast, waiting to be let into our bed.",
			"Sella: Draw the bolt and the blades fall apart. They'll go back to their own dead and I'll go with them.",
			"Oda: And if I shoot it home, love? Just the two of us inside and the whole choir to keep the door?"
		],
		"choice": ["Which way will Oda slide the bolt?", "Let the choir scatter", "Lock the dead into service"],
		"result": [
			[
				"Sella: Mind your feet. That's a lot of good steel coming down.",
				"Oda: There's a mark on the brass under my thumb. Two ducks asleep with their bills under their wings.",
				"Oda: Sella? Oh. I was still looking at it when she went."
			],
			[
				"Oda: There. Try the latch from your side. Give it a good hard shake.",
				"Sella: Od, you've shut me in with you. I thought at least one of us would have a key.",
				"Oda: Hush a moment. Hear them all coughing to let us know they're coming in?"
			]
		]
	}
]

# Indexed by the chapter being opened. The first three remember company
# service; thereafter each speaker remembers their own previous pact.
const RECALL = [
	[
		"Lark: You gave the knife Pell's clean linen. I knew every darn in the shirt you cut up for Pell. I kept feeling for dirt in the seams.",
		"Lark: You kept the linen for Pell. I was glad of it. Then he asked what the knife had wanted before he died."
	],
	[
		"Nen: You left the grain in town. I heard what Linn shook out of the sacks for supper. Try thanking a hungry woman for your bread.",
		"Nen: You filled your packs first. A woman at the ford offered her wedding ring for the scrapings. I keep wondering what I'd have offered."
	],
	[
		"Oda: You carried the boy home to his mother. They say you tucked him in by the wall. I'd have wanted him where I could reach him.",
		"Oda: You left the boy with the priest and took his shoes away in your pocket. I'd have gone back. I couldn't bear the knocking."
	],
	[
		"Lark: You had me wake the carter. I sat holding his hand till it stopped shaking. A good while after, too. I wanted him to call me Hen again.",
		"Lark: You gave me the night with Pell. Come morning the carter's tongue was black. I knew the colour before I drew the curtain."
	],
	[
		"Nen: You took my oath about the horn. I thought I knew the woman I'd left for dead till Oda said it wasn't her. Now I listen for a stranger.",
		"Nen: You had me sound the call for the dead. I can still hear the stitches popping. I used to think I'd done it to just the one."
	],
	[
		"Oda: You eased the cloth off my breast. I had a finger's breadth of good skin to show Sella and no way to tell her.",
		"Oda: You pinned Sella to my breast. She asked after the girls' pay. I let the wound open a bit more in case she'd ask after me."
	],
	[
		"Lark: You had me pay out the blue wool. That lad sang all the verses. Between every two I was listening for Pell.",
		"Lark: You had me wind the wool tight on the prisoner. I could hear his nails on the boards even when Pell was talking."
	],
	[
		"Nen: You let Sella put the cup down. When she reached for Oda's hair I felt how far short my arm came. I miss that hand worse now.",
		"Nen: You made Sella take the sword. I felt her turn the point on me. For a moment I was so pleased to have a grip again I let her."
	],
	[
		"Oda: You put me down for seven years. I counted up the feast days twice. That's all the time I've got to learn my wife's trade.",
		"Oda: You bound the girls for seven more years. I gave the eldest the keys. She had to ask me if carrying a child counted as time served."
	],
	[
		"Lark: You showed him my cross. He wanted it in writing that I'd heard him call. I wore through the paper under the word ‘heard’.",
		"Lark: You had me burn the cross off him. He'd stopped asking to see it. I still put the strap between his teeth."
	],
	[
		"Nen: You knelt and braced my heel till the collar split. I had to let myself fall. I'd sooner pull that cart another mile than ask you again.",
		"Nen: You yoked the brothers again. When the little one went under the wheel I looked to see who'd noticed before I looked to see where he hurt."
	],
	[
		"Oda: You had me offer my own service. Sella caught me lying about my age. For a breath I was glad I'd signed up, just to hear her scold.",
		"Oda: You had me sell Sella again. She'd have forgiven me the penny. I stood there pricing another twenty years of her while she told me so."
	]
]

# JSON saves decode choices as floats; Array.has distinguishes 1.0 from 1.
static func _choice(value) -> bool:
	return value in [0, 1, 0.0, 1.0]

static func recall(w, id: int, chapter: int) -> Array:
	if chapter < 0 or chapter >= ARC.size() or id != chapter % 3:
		return []
	var history: Array = w.service if chapter < 3 else w.pacts
	var prior := id if chapter < 3 else chapter - 3
	if prior >= history.size() or not _choice(history[prior]):
		return []
	return [RECALL[chapter][int(history[prior])]]

# Ossia cuts only the sight of the sale. Lark keeps the ward, the march
# and her own decisions. Each opening can be her first after the voyage.
const SALE_MEMORY = [
	[
		"Lark: I saw both your hands holding Istra steady. I'll tell them that. Now wash up. I need you in the ward.",
		"Lark: You said you tried to stop Istra. I shut my eyes and there's a gap where you ought to be. Come wash up."
	],
	[
		"Lark: Hold the end for me. Funny. I can see those hands on Istra as plain as I see them on the sheet.",
		"Lark: Hold the end for me. I can see every stitch I put in that sheet. Where you stood at the sale, I have to ask you."
	],
	[
		"Lark: I'll put my name to what I saw you do. Both hands on Istra. I ought to do the same for the men I marked.",
		"Lark: I can't swear to what you did at the sale. What I did to the wounded, I can put my name to that."
	],
	[
		"Lark: You looked straight at me when you held Istra for the hammer. You could pick me out in the dark.",
		"Lark: You said you tried to stop her. Could you see me from there? I know what I wore. I can't see you."
	]
]

static func testimony_lines(w, id: int, chapter: int, lines: Array) -> Array:
	if w.laws.size() < 4 or not _choice(w.laws[3]):
		return lines
	var law := int(w.laws[3])
	var result := lines.duplicate()
	# Lark also speaks in other companions' scenes. Match the witness's
	# actual claims, not every mention of hands, the night or the wounded.
	if law == 1:
		for i in range(result.size()):
			if not result[i].begins_with("Lark:"):
				continue
			if "I saw both your hands" in result[i] or "You looked right at me. I thought you were going to stop it" in result[i]:
				result[i] = "Lark: You told me you tried to stop Istra. I can't see it for myself."
	if id == 0 and chapter in [0, 3, 6, 9] and ARC[chapter].start[0] in lines:
		result.push_front(SALE_MEMORY[chapter / 3][law])
	return result

# Per companion: redeemed, condemned. The final bell has yet to sound.
const CODA = [
	[
		[
			"Lark: I've told the sick what my cross meant. Three have asked for another surgeon.",
			"Lark: I've shown the eldest winding girl how to set a bone. She's got a lovely light hand.",
			"Lark: I lay down in the bed she made me and slept till somebody wanted hot water.",
			"Lark: I was halfway up before I heard her say she'd see to it. So I lay down again."
		],
		[
			"Lark: I have to wear the cap to bed now. Otherwise they can't find me in the dark.",
			"Lark: Each one wants to know if he was past saving. I put the spoon to his mouth.",
			"Lark: They all breathe. Every last one of them puts a little mist on the silver.",
			"Lark: By morning I've rubbed it so hard I can see the bones of my hand through it."
		]
	],
	[
		[
			"Nen: Hett asked what name she should put above my account of the cart.",
			"Nen: I said Nen, sworn son of Orret. She said I'd have an easier time if I left the last bit off.",
			"Nen: Then she cut my meat for me without asking. I damn near put my head in her lap.",
			"Nen: I left it on. There'll be folk looking for me who only know me by his name."
		],
		[
			"Nen: I can do up my own belt now. There's a hand comes out of the sleeve for every little job.",
			"Nen: One for shaving. One for dealing cards. One that knows how to take a hive apart.",
			"Nen: When I get to sleep they all come out together and lift me by the shoulders.",
			"Nen: I wake with my mouth full of leather and a good day's journey behind me."
		]
	],
	[
		[
			"Oda: The girls asked me to show them how Sella and I used to dance when we were courting.",
			"Oda: You hook your thumbs together. That's all the touching the old women would stand for.",
			"Oda: Halfway through I had to stop. I'd got so hot under the linen I thought I'd faint.",
			"Oda: So I took a turn of it off, right there in front of them, and we finished the dance."
		],
		[
			"Oda: There's a woman comes to wind me every evening. She has to ask which end my head is at.",
			"Oda: I used to think she did it to be cruel. Last night I felt her feeling for my ears.",
			"Oda: She's got a little chain of barleycorns. I know every link of it against my cheek.",
			"Oda: Tonight I'll say my name before she starts. Perhaps she'll know me then."
		]
	]
]
