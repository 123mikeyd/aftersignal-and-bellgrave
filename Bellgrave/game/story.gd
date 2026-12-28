extends RefCounted

const INTRO = [
	"You sold your sword for a penny a day. For love of your captain, you stayed three winters without pay.",
	"In the fourth winter, Istra had the gold. For the power to rule, she sold the company to the Bell God.",
	"You woke beneath the horses. You had forgotten your name. You could still taste her tooth in your lip."
]

const END_A = [
	"You split the Bell God from lip to waist. Inside, the company waits for you to call the roll.",
	"You withhold the next name and reach for the crown. ‘Please,’ the man says. ‘Start again.’",
	"By dawn you are the new Bell God. Each night you try the roll. Each night the dead stand to."
]

const END_B = [
	"Six memories come back. You call the roll down to the cook's dogs. ‘Mercy. Lent. You can go, too.’",
	"The company goes free. The empty bell falls through the bridge. Halwen still holds the right to muster another company.",
	"Lark asks what she should call you. For the first time in years, you have the leisure to think."
]

const NAMES = ["The Field of Arrears", "Drowned Abbey of the Briar", "Bell Bridge at World's End", "Palace of Teeth", "Salt Below"]
const BOSSES = ["Sir Orret, the Bull Knight", "Vey, Abbess of Thorns", "Halwen, God of the Bell", "Istra, the Bought Crown", "The Tithe Worm"]

# Lark, surviving camp surgeon
const NPC = [
	[
		"Easy. It's Lark. I sewed that lip up once already.",
		"Your captain came to my tent for the tooth.",
		"I thought she'd want it set back in. She had it mounted in gold."
	],
	[
		"Hold the lamp low. See those mouths in the water?",
		"I stitched every one shut for burial. They're trying to answer muster.",
		"Give me your little knife. I'll be here a while."
	],
	[
		"Six things to remember. Two at each halt, same as the sentries.",
		"You'll need all six to send the company home. Take the crown and you'll call them up every night.",
		"Come back to me with a hurt I know how to mend."
	]
]

const LORE = [
	["Split Pay Stick", "Pell cut a notch for every day owed. When the stick ran out he started on his crutch. You took turns carving while he slept."],
	["Bull's Nose Ring", "Orret barred the retreat with his own pikes. Behind his visor you heard him counting, making sure his two sons had got out first."],
	["Sodden Coif", "Sister Linn taught the cook's dogs to shake hands for scraps. When the water rose, she had Mercy's paw in one hand and Lent's in the other."],
	["Thorn Needle", "Vey pricked the muster roll into six strips of skin. Lark knew the freckles on the first. She'd shared a bed with Pell for nine years."],
	["Gilt Tooth", "Your captain bit you rather than cry out when the crown was hammered on. You held her still. You thought it was a punishment."],
	# Salt Pell alone explains the inner fold: only Istra, the signer, can turn it
	# to show the buyer's counter-signature. Only the last witness can dismiss Halwen.
	["Clapper's Tongue", "Before the flood, Linn sewed Vey's six strips together. On the outside of her double hem, in tiny stitches: Let the last witness call every name on this roll and send this company home."]
]