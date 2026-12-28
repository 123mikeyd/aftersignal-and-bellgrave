extends RefCounted

# 3 Slum, 7 Gold Weavers, 12 Funeral Procession, 14 Physicians,
# 18 Lovers' Square, 22 Armored Palace. The palace groom tends horses.
const NAMES = ["Kit's mother", "Doss", "Edra", "Toll", "Sella", "Jory"]

const TALK = [
	[
		"Baker: Dust your hands before you touch that. It'll stick.",
		"You: You saved a lump of dough?",
		"Baker: My mam started it the winter I cut my first tooth. Smell.",
		"Baker: Watch took the flour. Left me enough in the cracks to feed it once."
	],
	[
		"Doss: Put my thumb on the cross. There. Feel that little tail?",
		"You: Your son will know it.",
		"Doss: So will the master's man. I put it to a paper when we bought our loom.",
		"Doss: He came round collecting while the roof was still coming in."
	],
	[
		"Edra: Come under here a minute. Mind you look properly dead.",
		"You: How many of you are awake?",
		"Edra: Well, I asked for a drink and four different men told me to shut up.",
		"Edra: The priests took the fifth. He sat up to give me his."
	],
	[
		"Toll: Bed seven. Porter by trade. Fit for light lifting.",
		"You: Lark left you in charge of her register?",
		"Toll: No. She told me to sit on it. I was fit for that too.",
		"Toll: Two clerks came for the addresses. One's gone to fetch a stick."
	],
	[
		"Sella: We had the square till noon. I paid for the whole morning.",
		"You: Shall I ask the others to give you a little room?",
		"Sella: Please. They keep stepping over him to get at the wine.",
		"Sella: When the arrows came he pushed me under the table. I tore his good cuff."
	],
	[
		"Jory: Stand by her good eye. She'll think you're a wall on the other side.",
		"You: How long have you had her?",
		"Jory: Twelve years in the queen's stable. Today she brought me a saddle full of arrows.",
		"Jory: I got one through the wrist taking it off. Here, feel under the collar."
	]
]

const CHOICES = [
	["The neighbors have flour but no leaven. Who gets the starter?", "Give each oven a pinch", "Keep it for our bread"],
	["The collector offers coin for proof Doss survived. Her son needs the mark too.", "Send the mark to her son", "Sell the collector a copy"],
	["The bearers can hide four men under the cloth or carry our wounded in their place. Who rides?", "Keep the four under cover", "Put our wounded in the cart"],
	["The clerks will let the ward go if Toll gives them the home addresses. Families are hiding there.", "Help Toll move the ward", "Trade the addresses"],
	["A carter will take the bride's ring for a ride out. She wants to bury her husband first.", "Dig with her. Walk out", "Pay him with the ring"],
	["The collar has rubbed the mare raw. A full load will get the cart clear before dark.", "Walk and lead her empty", "Load her up and drive hard"]
]

# Branch 0 is generous, branch 1 ruthless, in both tables.
const RESULT = [
	[
		[
			"The baker pinches the dough into little ears and lays one in each palm.",
			"Baker: Keep it next to your skin till you get home. Same as a new chick.",
			"You: What do we eat tonight?   Baker: You fond of crusts?"
		],
		[
			"She bolts the bakehouse. The women outside can see in through the cracks.",
			"Baker: Give me your knife. I'll cut it while it's hot.",
			"For once you get a piece as thick as your hand."
		]
	],
	[
		[
			"Doss picks a gold thread out of her skirt and sews the cross into your sleeve.",
			"Doss: Show him that if he doubts the ink. He spun it himself.",
			"The collector goes away with a stone rubbing that says she's dead."
		],
		[
			"The collector lays thin paper over the book. His penny holds the corner down.",
			"Doss: He's left the tail off. Oh, don't tell him, you fool.",
			"He adds the stroke and pays you. The loom passes to his master."
		]
	],
	[
		[
			"You shoulder a wounded man. At the turn he bites down on your collar.",
			"Under the cloth Edra starts a very quiet argument about whose foot that is.",
			"By the time the priests wave the cart through, all four men have had a say."
		],
		[
			"Your wounded lie flat for the first time since the ditch.",
			"The priests make the four men kneel in the gutter and open their mouths.",
			"Edra: I can see from here, thank you. Take your hand away."
		]
	],
	[
		[
			"Toll: Bed seven to the window. On its side, please. We'll need the width.",
			"You lower the patients into the yard in pairs. The last sheet splits.",
			"Toll catches a woman on his bad shoulder. You have to carry him out too."
		],
		[
			"The clerk tears out a narrow strip. The ward doors swing wide.",
			"Toll: Third house on the left. Green door. That's my wife's writing.",
			"By the time he gets his boots on, the watch is halfway up the street."
		]
	],
	[
		[
			"You prise up a paving stone. Sella scoops the earth out with a silver dish.",
			"Sella: I know he's gone. I just wanted to be his wife till noon.",
			"The hour strikes while the two of you are getting the stone back in."
		],
		[
			"The carter tests the gold with his teeth and lifts Sella onto the seat.",
			"Sella: Wait. I ought to tell his mother where to come.",
			"You look back. The men stripping the tables have already moved him."
		]
	],
	[
		[
			"Jory slips the collar off. The mare rests her great chin on his head.",
			"Jory: Very touching, old love. I could do with the use of my neck.",
			"You take the shafts. It's dark before the palace drops out of sight."
		],
		[
			"The mare gets the cart over the rise before the watch changes.",
			"On the downhill stretch her knees fold. Jory cuts the traces with his good hand.",
			"Jory: Go on. Leave me the knife a minute."
		]
	]
]

const FATES = [
	[
		"Kit's mother has six loaves cooling by the fire, each with a different baker's stamp.",
		"Kit's mother sends Kit to borrow flour. Every door in the row stays shut."
	],
	[
		"Doss and her son weave a strip of gold into the hem of every blanket they mend.",
		"Doss and her son sleep under the loom's old dust sheet. He reads her the terms of hire."
	],
	[
		"Four men hold up a sheet so Edra's daughter can see how big her mother wrote lying down.",
		"Edra's daughter brings her a cup. Edra makes room on the bench for the man who offered his."
	],
	[
		"Toll's wife ties his sling. He dictates a new register to her, beds by number, no streets.",
		"Toll props the green door against a tent. He hopes his wife will know it from the road."
	],
	[
		"Sella draws the way to the grave for his mother. They take turns wearing his ring.",
		"Sella and his mother go from fire to fire asking who cleared the square."
	],
	[
		"Jory sleeps standing up against the mare. Now and then she shifts a hoof to keep him upright.",
		"Jory brings back your knife. When the other horses smell his coat they crowd round him."
	]
]

const EXIT = [
	"The gate is falling. A shoulder buys time for a few. Your blade could wedge it open, but the teeth will strip the edge. Who gets through?",
	"Leave them. Slip through",
	"Brace it for a few",
	"Give up the edge. Save all"
]
