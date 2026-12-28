extends RefCounted

# All tables share the order index in NAMES.
const NAMES = [
	"Iron Juggernaut", "Blood Duelist", "Frost Ranger",
	"Plague Surgeon", "Storm Knight", "Grave Monk"
]

const LORE = [
	"You held a gap in Orret's pikes for two boys. When you turned to wave Pell through, the boys were helping their father close it.",
	"You taught Istra to bite down on leather when Lark dug out a blade. When they hammered on the crown, she reached for you instead.",
	"You marked a safe road over the ice for the company. At dawn only one set of tracks led out. You knew the captain's crooked heel.",
	"You and Lark took turns sleeping beside the fever cots. The night Istra sold you, every patient sat up and answered the same bell.",
	"You carried Istra's copper standard through three winters of lightning. The night she bought her crown, you sounded the charge. The horses came the other way.",
	"Linn taught you to write small enough to fit a whole prayer on a hem. At the drowned abbey you found her last lesson sewn into Halwen's tongue."
]

# Survival, damage, stamina, gold, cooldown, capstone.
const TALENTS = [
	[
		["Pell's Breastplate", "His plate fits over yours if you leave the dent in."],
		["Wedge Driver", "Strike the rivet. Let the plate do the cutting."],
		["Bearer's Gait", "Shift the weight each time the litter creaks."],
		["Scrap Rights", "The smith pays gold for iron with a maker's stamp."],
		["Shorter Chain", "Take out two links. The hammer comes back sooner."],
		["The Gap Stays Open", "Plant both heels. This time Pell gets through."]
	],
	[
		["Thumb on the Wound", "Keep the red inside until the bout is done."],
		["Under the Gorget", "A finger's breadth of throat will do."],
		["Fencer's Economy", "Let the other fool spend six steps to your one."],
		["Seconds' Purse", "Collect both stakes. Neither second stayed to watch."],
		["Quick Blood", "Begin the next rite before the first drop lands."],
		["The Captain's Equal", "She taught you to bow. You taught her to bleed."]
	],
	[
		["Double Hide", "Wear the winter pelt with the fur against your ribs."],
		["Ice Splitter", "Find the little white fault and drive the point home."],
		["Single Trail", "Step in old prints. Save your wind for the climb."],
		["Thaw Pick", "Chip the gold from the ice under abandoned tents."],
		["Warm Bowstring", "Keep a spare against your neck, ready for the next cast."],
		["Fourth Winter", "You can follow that crooked heel through falling snow."]
	],
	[
		["Lark's Ladder", "A row of tight stitches holds a belly shut."],
		["Sawbones' Angle", "A joint parts easily if you know which way to twist."],
		["Night Orderly", "Learn to rest standing up between the cots."],
		["Officer's Fee", "Charge the silk shirts enough to cover the whole ward."],
		["Threaded Needles", "Lay out a dozen before the wounded arrive."],
		["Chief of the Ward", "When the bell calls your patients, you answer for them."]
	],
	[
		["Grounding Spurs", "Give the lightning a shorter road past your heart."],
		["Forked Lance", "Drive both tines deep. Thunder follows the copper."],
		["Rider's Wind", "Breathe to the canter even when you march on foot."],
		["Prize Tack", "Cut the gold bosses off the officers' saddles."],
		["Near Thunder", "Once you counted to ten after the flash. Now, two."],
		["Reverse the Charge", "Turn the standard. Even the storm wheels with you."]
	],
	[
		["Burial Linen", "Bind your ribs as tightly as you bound the dead."],
		["Stonecutter's Palm", "Strike as if the name must show on both sides."],
		["Long Procession", "One breath carries a verse and seven uphill steps."],
		["Ferryman's Change", "The drowned paid for two crossings. Claim the return fare."],
		["Prayer in the Hem", "Linn could fit a whole litany between two tolls."],
		["Last to Bear Witness", "Even the cook's dogs lift their heads at your voice."]
	]
]

# Ranged bolt, defensive buff, ultimate nova.
const SPELLS = [
	[
		["Hot Rivet", "Shoot a white rivet straight from the forge."],
		["Lock Shields", "The missing rank closes its shields around you."],
		["Break the Square", "Stamp once. Iron pikes erupt in a widening ring."]
	],
	[
		["Lip Needle", "Spit a crimson dart through your old scar."],
		["Clot of Mail", "Blood knits into rings over your skin."],
		["Circle of Seconds", "A red blade lunges at every throat around you."]
	],
	[
		["Rimeflight", "Loose a shaft of river ice at distant prey."],
		["Snow Blind", "A veil of driven snow hides your outline."],
		["Lakebreak", "The lake cracks outward beneath every nearby boot."]
	],
	[
		["Fever Quill", "Fire a hollow quill full of the ward's worst fever."],
		["Waxed Apron", "Seal yourself in the yellow wax of the sickhouse."],
		["Open the Ward", "Burst every fever vial in a spreading green cloud."]
	],
	[
		["Copper Javelin", "Hurl a sliver of the standard trailing blue fire."],
		["Storm Harness", "Wind coils about your mail to turn aside blows."],
		["Riderless Host", "Thunder gallops out from you in every direction."]
	],
	[
		["Knucklebone", "Flick a single bone bead at a distant brow."],
		["Pallbearers", "Six quiet hands draw the pall over your shoulders."],
		["Empty Belfry", "Clap your palms. A ring of sound tears through the ranks."]
	]
]

# Question, mercy, ambition.
const VOW = [
	[
		"Orret's sons offer you the gate if you leave their father to the pikes. Who passes?",
		"All three. I'll carry the old man myself.",
		"Give me the keys. Your father holds the gap alone."
	],
	[
		"Istra offers you her sword if you swear to call her death an honest duel. What do you swear?",
		"Keep it. Live long enough to tell the company the truth.",
		"An honest duel. And the victor wears the crown."
	],
	[
		"The thaw leaves one safe path. Do you lead the stragglers home or follow Istra before the tracks melt?",
		"Tie yourselves to my belt. We'll cross together.",
		"Take my map. The captain has a day's lead already."
	],
	[
		"The last dose will ease Pell's pain or keep him awake to name the buyers. What do you ask of Lark?",
		"Let him sleep. Sit with him. I'll take your rounds.",
		"Keep him talking. I want every name he heard."
	],
	[
		"The riders who trampled us kneel for pardon. Who takes their reins?",
		"Give the horses to the wounded. Let the riders walk home.",
		"Mount up. You'll ride under my standard now."
	],
	[
		"Pell begs to hear Lark once more. Will you keep the company at muster for one more night?",
		"I'll carry her words to you, Pell. Company, dismissed.",
		"Stand to till dawn. I'll decide when the bell falls silent."
	]
]
