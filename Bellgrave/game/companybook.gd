extends RefCounted

const TITLES = [
	"Windfalls", "The Width of Two", "The Ferry Underfoot",
	"A Penny a Day", "The Sisters' Laundry", "The Prince of Singles"
]

const BEFORE = [
	[
		"You take the bowls down to the orchard to scour them with snow.",
		"A knife goes through the bottom of yours.",
		"‘That's her,’ a man calls. ‘The prince pays double for her face.’",
		"Istra takes up the other bowl. ‘How many can you see?’"
	],
	[
		"By thaw the prince has starved the town down to its seed corn.",
		"His men have opened a breach just wide enough for two.",
		"Istra tries three times to buckle her chin strap. You do it for her.",
		"‘I'm frightened,’ she says. ‘Will you come in beside me?’"
	],
	[
		"The ferry lies belly up. The prince's archers watch the bank.",
		"‘Empty,’ says Venn, Istra's first mate. ‘I saw them all go under.’",
		"Tern stamps twice on the hull. Two small knocks come back.",
		"‘Get them out,’ says Istra. She wades in with the axe."
	],
	[
		"The ferryman saw Venn cut the cable. You corner him at the mint.",
		"‘I sold the prince your road,’ he says. ‘You walked it alive.’",
		"Istra holds out her hand. ‘And the ferry, Venn? What did that fetch?’",
		"He draws steel. Behind him lies a winter's pay for the prince's army."
	],
	[
		"The ferry folk have hung their washing in the abbey garth.",
		"Linn sees spearheads coming up between the little shirts.",
		"‘Get the families inside. I'll hold the steps,’ says Istra.",
		"You take your place beside her. ‘Plenty of room here.’"
	],
	[
		"Fourth winter. Two armies stand knee deep in dead oats.",
		"The prince offers single combat for the road out of the valley.",
		"You step forward. Istra catches you by the chin strap.",
		"‘Look at me. He changes hands when he bows.’"
	]
]

const AFTER = [
	[
		"The hired knives scatter. Istra tips the snow out of her bowl.",
		"‘We'll have to share,’ you say. ‘How awful for you.’",
		"She puts it on your head and leads you back by the ears."
	],
	[
		"The town pours through the breach to strip the abandoned siege camp.",
		"‘I nearly ran,’ you tell her. ‘I had one foot turned already.’",
		"‘I know. I was standing on it.’"
	],
	[
		"On shore you lay the living on their sides. One boy stays blue.",
		"‘I heard him first,’ you say. ‘I took the easy ones.’",
		"Istra kneels in the mud and helps you get his sleeves right."
	],
	[
		"You take the pay chest. Istra cuts the first mate's braid off Venn.",
		"‘I sent him to the ferry. He knew I'd take his word.’",
		"You sit with her on the chest till she can tell the ferryman herself."
	],
	[
		"The steps are clear. A girl comes out to claim her father's shirt.",
		"‘I love you,’ you say, wringing blood out of the linen together.",
		"‘Could you say it again when I've got a hand free?’"
	],
	[
		"The prince's sword sticks point down in the oats. His ranks part.",
		"Istra comes running. You get as far as ‘I love’ against her mouth.",
		"‘You too,’ she says, and goes on holding you while both armies pass."
	]
]

const VOW = [
	["A wounded knife begs for Pell's last length of clean linen.", "Bind the assassin's thigh", "Keep it for Pell"],
	["The town wants the siege grain. Our packs are empty too.", "Leave the grain in town", "Fill our packs first"],
	["The boy's mother wants him home. The mint guard changes at dusk.", "Carry him up the hill", "Leave him with the priest"],
	["The chest holds the pressed men's wages too. Their wives wait outside.", "Give the wives their due", "Take the entire chest"],
	["The abbey carts can carry the bedridden or our winter stores.", "Lift the sick aboard", "Load the stores"],
	["His wounded lie across the road. We have daylight enough to get clear.", "Stay and help Lark", "March while it's light"]
]

const RESULT = [
	[
		["Pell gives you the linen. ‘Mind the pins.’", "That night you cut the tail off your shirt to dress his stump."],
		["Pell wakes with a clean dressing. The knife dies among the trees.", "‘Did he ask for anything?’ Pell says. You busy yourself with the pins."]
	],
	[
		["The mill wheel turns before you reach the ford.", "Linn makes supper of the flour she shakes out of the sacks."],
		["You eat hot porridge on the march.", "At the ford a woman offers Linn a wedding ring for the scrapings."]
	],
	[
		["His mother shows you the bed. You tuck him in on the wall side.", "By the time you come down, the fresh guard is at the mint."],
		["The priest lends you his mule. You beat the change of guard.", "Halfway there you remember the boy's shoes in your pocket."]
	],
	[
		["Each wife knows to the penny what she's owed.", "Pell takes a sliver off his pay stick to quiet Istra's rattling guard."],
		["For once there's silver enough to hire carts and buy good oats.", "Pell turns a penny over. ‘His wife scratched his name on it.’"]
	],
	[
		["The sisters pack six to a cart and sing to cover the jolts.", "Istra walks the whole way with a sack of beans across her neck."],
		["The sisters stay to nurse the sick. You leave them the keys.", "At every bend Istra looks back for smoke."]
	],
	[
		["Lark sets a prince's man to holding the ends of your thread.", "By dark he's good enough to sew. He does your palm himself."],
		["The last cart clears the ruts before they freeze.", "You can hear the wounded calling all the way up the hill."]
	]
]

# Only the dead speak these lines. Choice order matches VOW and RESULT.
const GHOST = [
	[
		"Pell: I knew that shirt by the darns. Lark's work outlasted both of us.",
		"Pell: You can tell me now. What did he ask for under the trees?"
	],
	[
		"Linn: Shake my sleeve over the pot. There might be a little flour yet.",
		"Linn: I gave her the scrapings for nothing. Why have I got her ring?"
	],
	[
		"Tern: Put me on the wall side too. Then I know where to turn.",
		"Tern: I heard those little shoes knock together every step you took."
	],
	[
		"Pell: When she drew on us I knew my bit of wood was holding firm.",
		"Pell: His wife got a whole name on a penny. Look how much skin they took for mine."
	],
	[
		"Linn: I tried the cart song. You can't sing round a bell.",
		"Linn: No smoke, love. I watched the abbey till the water took me."
	],
	[
		"Tern: Give me the hand that lad sewed up. I'll know you by the stitches.",
		"Tern: I thought if I called loud enough you'd come back down the hill."
	]
]
