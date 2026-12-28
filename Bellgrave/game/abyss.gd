extends RefCounted

# After the credits: Bell God, empty bell, two silent witnesses.
const INTRO = [
	[
		"On your hundredth night as God you hear two taps against the inside of your skull.",
		"You finish the nightly roll. Tomorrow and every night after, it's still yours to call.",
		"Far below the roots of the mortal world your own voice calls a second muster.",
		"The crown's image of you has twelve memories under glass. Each answers in a borrowed voice.",
		"You climb down the clapper to hear what it orders them to do."
	],
	[
		"Lark is still waiting for you to pick a name when the empty bell hits bottom.",
		"The company is free. Two little taps come up through the soles of your feet.",
		"Through the hole in the bridge you see twelve memories under glass. Each has a voice.",
		"The crown's image of you beckons from below. Even the dirt under its nails is yours.",
		"‘Go on,’ says Lark, taking your weight on the rope. ‘I'll tell you if you get heavy.’"
	],
	[
		"Years after you dismiss Halwen, Istra wakes you by tapping twice on your wrist.",
		"In the washbasin the crown's image of you calls the muster in your old voice.",
		"The company is free. Twelve memories under glass answer in voices copied from the roll.",
		"Neither of you has spoken since Halwen left. ‘I'll go,’ you sign. ‘Hold it open.’",
		"Istra puts both hands through the water and holds the opening wide for you."
	]
]

const NAMES = [
	"Hospice of the Bitten Strap",
	"The Grey Mare's Yard",
	"Oubliette of the Iron Twins",
	"The Buckle Furnace",
	"Lark's Drowned Surgery",
	"The Hanging Library",
	"Pell's Landing",
	"Chapel of the Loose Rein",
	"The Glass Belfry",
	"Balcony of the Backward Sun",
	"The Choir of Facing Mirrors",
	"Coronation Hall Beneath the World"
]

const ECHOES = [
	[
		"First winter. Lark needs somebody to hold a sawyer down while she takes his hand off.",
		"‘Two taps on my wrist and I'll let go,’ you tell him. He tries it. You let go.",
		"‘Even halfway through?’",
		"You fetch a stool. It takes the better part of the afternoon."
	],
	[
		"A grey mare has gone through the ice over the horse trough. Her foreleg hangs by a strip of hide.",
		"Bram and Kit argue over who has to kill her. It'll be years before Bram signals the pikes shut.",
		"You do it. Kit asks if you can make it look as though he did.",
		"You bloody his sleeves up to the elbow. Bram holds the cuffs out for you."
	],
	[
		"Orret put both boys down the hole for lying. You took the watch above the grate.",
		"The big one sang till his father came and stamped on his fingers.",
		"All night the little one tapped the tune against your heel with a spoon.",
		"You knew the words. You waited till the changing of the guard to sing them."
	],
	[
		"The smith pays a farthing for every brass buckle you cut off a corpse.",
		"One evening a belt draws tight against your knife. A belly filling up with air.",
		"You carry the man all the way back to Lark with his breeches round his knees.",
		"He lives long enough to want to know who stole his purse."
	],
	[
		"The flood lifts the pallets. Lark stands on a stool with her chin just clear of the water.",
		"She has a gut thread tied from each finger to a different bed.",
		"‘That one there. Pull him in. He's been tugging at me for an hour.’",
		"You follow the thread down to a wedding ring wedged in the boards."
	],
	[
		"Vey hung her books on hooks to keep the rats off. You had to climb a ladder to read your wages.",
		"Pell steadied it while you looked up the worth of a hand lost in service.",
		"‘Left or right?’ you called down. The sawyer lifted his stump for you to see.",
		"The clerk had put him down for a glove."
	],
	[
		"Halfway up the bell stair Pell would sit and take the rag off the end of his crutch.",
		"‘Give us a spell,’ he'd say, and you'd stand there looking out at the barley.",
		"One day you caught him watching your chest rise and fall.",
		"You'd been clear of the lung fever a month before he let you do the stair in one go."
	],
	[
		"On the chapel wall somebody painted the first king riding into heaven.",
		"Linn gave you a damp rag and asked you to wash the soot off his horse.",
		"Under the saddle you found a man's ribs. Further down, a familiar pair of bloody sleeves.",
		"Linn shut the door. ‘Now do the king.’"
	],
	[
		"You and Istra once hid up here while the men went round the camp looking for their pay.",
		"She showed you where to set your feet if the bell swung loose.",
		"‘When they come up, tell them I made you stay.’",
		"It hurt you then that she thought anybody would believe it."
	],
	[
		"From the balcony you watched a red sun climb out of the west in Istra's little steel mirror.",
		"She was behind you, trying the weight of your sword in her bad hand.",
		"‘If they offered it to you,’ she asked, ‘would you take it?’",
		"You thought she meant the captaincy. You said you'd have to ask the others."
	],
	[
		"A hundred mirrors put you back among the company on the morning of the sale.",
		"In each one you hold Istra still while the hammer falls. Her teeth meet in your lip.",
		"Look down. There, on the inside of your wrist. Once. Twice.",
		"You remember thinking she could bear one more."
	],
	[
		"Here is the moment the crown remembers best. Your fingers close a little tighter.",
		"The gold takes an impression of your hand and grows an arm to fit it.",
		"By the last blow there's enough of you to sit a throne.",
		"Your image picks a bit of tooth out of its lip and stands to meet you."
	]
]

const BOSSES = [
	"The Iron Twins, Copies of Orret's Sons",
	"Dame Gutstring, Puppet Surgeon",
	"The Glass Centaur of the Bell",
	"Your Crowned Reflection"
]

const CHALLENGE = [
	[
		"The crown has copied Bram and Kit as boys. The blood on Kit's sleeves is still wet.",
		"The twins turn sideways. A single iron bolt runs through both their jaws.",
		"‘Hold still. There's thread enough left on the end for you.’"
	],
	[
		"A wooden Lark hangs from the rafters. Ten shadows from the flood work her fingers from below.",
		"‘There's a little bone in the wrist that lets a hand open of its own accord.’",
		"‘Your Grace will find the grip much stronger once I've had it out.’"
	],
	[
		"Inside the glass flanks a column of reflections climb the stair on their hands and knees.",
		"‘You wanted to go first. You hadn't the wind for it.’",
		"The beast lowers its lance. ‘See how far we got you.’"
	],
	[
		"‘I felt her tap too. I wanted to know what she'd do once she had the thing.’",
		"Your double takes your guard, even to the thumb you never learnt to tuck away.",
		"‘Did you come all this way to see what I'd do with it?’"
	]
]

# Each pair runs mercy, ambition.
const DECISION = [
	[
		"The twins have fallen on opposite sides of the grate. Who gets the bolt?",
		"Wind it out of both jaws",
		"Make them bite your standard"
	],
	[
		"The shadows have sewn your wounds shut. What shall they sew next?",
		"Give them the shears",
		"Have them sew you new hands"
	],
	[
		"The column waits inside the broken horse. How will you climb the last flight?",
		"Go up on foot beside them",
		"Take the king's saddle"
	],
	[
		"Your double taps twice on your wrist. What will you do with the hand round its throat?",
		"Let go",
		"Hold till it swears fealty"
	]
]

const OUTCOMES = [
	[
		[
			"You turn the bolt a quarter turn each time the boys breathe out.",
			"Kit spits three teeth into his palm. ‘I told Father I killed the mare.’",
			"‘I know,’ says his brother, quite distinctly. ‘Give us a look at the back ones.’"
		],
		[
			"You drive the staff through both mouths and peen the end flat against the grate.",
			"The boys get up together. Your colours fly above the pit.",
			"When you halt they have to keep walking in a little circle to hold the thing upright."
		]
	],
	[
		[
			"Nine threads part. The last man keeps the puppet sitting on the edge of his bed.",
			"He puts her wooden palm against his cheek and moves the thumb back and forth.",
			"You leave the shears where he can reach them."
		],
		[
			"They set a second pair just under your ribs. The stitches pull when you laugh.",
			"You try a little trick. You raise both hands in surrender.",
			"Under your cloak the other two have got the surgeon by the strings."
		]
	],
	[
		[
			"At the first turn a spearman sits down hard. Glass works its way out through his knees.",
			"You sit beside him. He offers you a bit of rag to bite on.",
			"Till then you hadn't looked at your own feet."
		],
		[
			"The saddle fits. You feel each man's spine rise in turn against the backs of your thighs.",
			"Halfway up, the column slows out of habit.",
			"It takes very little heel to get them past the landing."
		]
	],
	[
		[
			"Your double rolls onto its side and brings up a clot of gold the size of a fist.",
			"‘I had a buyer for the twelve,’ it says when it can breathe. ‘A penny a memory.’",
			"You keep its hair out of its mouth till the sickness passes."
		],
		[
			"It mouths the oath against your palm. You ease off just enough to hear your title.",
			"‘My liege.’ It sounds so good in the voice it copied that you make it say it twice.",
			"The crown turns on its head till the points are digging into your wrist."
		]
	]
]

# Ambition, divided judgement, mercy.
const FINAL = [
	[
		"By dawn your double has scratched a title on the glass you took. Keeper of the Second Blow.",
		"A king may flinch. A headsman may drop his axe. A lover may have second thoughts.",
		"At such times a little gold wells up between the knuckles.",
		"You slip your hand inside theirs and finish the work for them.",
		"In the hospice a sawyer wakes to find his missing hand curled tight about his wife's neck.",
		"He has the whole afternoon to try to prise it loose."
	],
	[
		"You and your double leave the glass sealed beneath the throne. Two wet tracks lead to the hospice.",
		"Lark is there, bent over a girl with a pike head buried in her hip.",
		"‘Wash up,’ she says. ‘I'll need somebody strong.’",
		"One of you takes the girl's wrists. The other kneels where she can see a friendly face.",
		"The girl taps twice. You let go at once.",
		"‘Thank you,’ she whispers to the one who looks like you."
	],
	[
		"After the last echo slipped out of the glass, before you went home that winter, you made one stop.",
		"In the hospice below the world the sawyer is waiting with his sleeve rolled up.",
		"‘I always meant to ask,’ he says. ‘What did you do all that time between cuts?’",
		"You show him. A length of string round both thumbs. A cradle, a gate, a little fishing net.",
		"He slips his good hand in. Your double lends him the other.",
		"Between the three of you, you get as far as the horse."
	]
]
