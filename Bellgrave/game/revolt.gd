extends RefCounted

const TITLES = [
	"The Mill That Fed Us",
	"An Inch of Air",
	"Lark's Last Bed",
	"The Narrow Way",
	"The Black Citadel",
	"A Farthing for the Smell",
	"Three Bells for a Hearing",
	"The Price of Two Sons"
]

const BEFORE = [
	[
		"Orret lies where you left him. His sons have come to the mill.",
		"Hett the miller has the little one by the hair.",
		"‘Ask him who set the fire. Go on, Kit. Tell the soldier.’",
		"‘Commander Rusk. He's coming back for anyone who got out.’"
	],
	[
		"At the prison grate Hett puts her mouth to the water.",
		"‘Nan! It's Mam. Knock on the pipe, love.’",
		"A dozen fists beat on the iron. Then two little taps.",
		"Bram, Orret's eldest, takes off his boots. ‘I'll go under.’"
	],
	[
		"Rusk has archers on three sides of the field hospital.",
		"Lark lays Nan on the last bed. Water runs out of her nose.",
		"‘Bram, keep her on her side. Hett, give me your apron.’",
		"She looks at you. ‘I need the length of a good long song.’"
	],
	[
		"Three of Rusk's captains hold the mountain pass.",
		"You know them by the way they set their pikes.",
		"Kit takes your hand. ‘Father lifted his for us.’",
		"‘I know.’ You have to prise your fingers off his."
	],
	[
		"From the black citadel Rusk slings stones into the market.",
		"With every shot a knot of men runs out to fetch the hurt.",
		"Bram counts under his breath. At ten the next stone falls.",
		"‘I taught the crews to do that. Give me an axe.’"
	],
	[
		"A woman sells a sniff of her soup for a farthing.",
		"Kit pays twice. The second time he lets Nan smell it.",
		"Hett turns the pot over. Four chalk marks on the bottom.",
		"‘My flour. She'll show us where the garrison hid the rest.’"
	],
	[
		"The chapel roof is in the aisle. All three bells still hang.",
		"Hett says if all three sound, any soul can demand a hearing.",
		"‘Even a deserter?’ asks Bram. ‘Even a miller,’ says Hett.",
		"Rusk's men come up the broken steps with mauls."
	],
	[
		"In the square Rusk wears the executioner's hood himself.",
		"‘Your captain sold you. Orret asked me to save his sons.’",
		"‘You'd have done as much for someone. Who was it?’",
		"Your hands remember the small of Istra's back."
	]
]

const AFTER = [
	[
		"The last cart clears the fire. Hett counts the village twice.",
		"‘Where's my Nan?’ A man in Orret's colours looks up.",
		"‘We took her to the river cells. Rusk's opened the sluice.’"
	],
	[
		"Bram comes up with Nan. Her plait is wound round his wrist.",
		"Behind him come the men who threw their pikes down and ran.",
		"One still has the key to his own irons between his teeth."
	],
	[
		"Nan coughs all over Lark. Hett sits down in the mud.",
		"‘I know you,’ Lark tells Bram. ‘Pell was just behind you.’",
		"‘Yes,’ he says. ‘I could hear his crutch on the stones.’"
	],
	[
		"You pull the last captain's pike out of the snow.",
		"Bram says, ‘Father waited for my signal to close the gap.’",
		"‘Pell was looking right at me when I gave it.’"
	],
	[
		"The third sling snaps. Men climb out of the rubble to cheer.",
		"A stonecutter brings Bram his wife's hand in a cap.",
		"‘You can tell the court what you told the soldier.’"
	],
	[
		"Hett bakes on the hot stones where the cookshops stood.",
		"Nan breaks her loaf in two and gives the bigger half to Kit.",
		"‘I want my mam to try your brother. Will you still sit by me?’"
	],
	[
		"At the third peal the whole market walks down to the square.",
		"Bram asks Lark to stand beside him when he gives his account.",
		"‘I'll stand where Pell stood. Just behind you.’"
	],
	[
		"Rusk dies with the hood in his mouth. Kit takes it off him.",
		"Bram climbs the scaffold. Kit goes up one step behind.",
		"Hett holds out her hand for your sword. ‘Who sits in judgment?’"
	]
]

const ORDERS = [
	"Escort the refugees out of the burned mill.",
	"Rescue the prisoners from the flooded cells.",
	"Defend Lark while she tends the wounded.",
	"Slay the 3 captains holding the mountain pass.",
	"Break the citadel's 3 siege engines.",
	"Gather 4 food caches in the starving market.",
	"Protect all 3 bells in the shattered chapel.",
	"Defeat Commander Rusk, the executioner."
]

const DECISIONS = [
	["The guard offers to guide you. Hett wants his hands.", "Let him lead you unbound", "Bind him to the lead cart"],
	["The deserters beg for a place by the fire.", "Share the dry cloaks", "Send them ahead as shields"],
	["A wounded archer begs Lark to take the arrow out.", "Give him your turn", "Leave him for the crows"],
	["Bram kneels in the snow. What will he carry down?", "Give him the wounded to carry", "Hang the heads round his neck"],
	["The siege crews offer to dig for survivors.", "Give them picks and shovels", "Wall them in with the dead"],
	["The bread will barely feed one street. Who eats?", "Share it house by house", "Feed only those who enlist"],
	["Kit wants to speak for his brother. He's shaking.", "Walk him down to testify", "Parade him in his father's helm"],
	["What do you owe the two who got through?", "Let the village hear each son", "Hang both in Pell's name"]
]

const FALLOUT = [
	["The guard dives for the sluice wheel. The water drops a hand's breadth.", "The cart breaks his ankle. At the grate he begs you to cut him loose."],
	["Dry and warm, the deserters carry the sick to Lark in their cloaks.", "The first volley finds the deserters. Lark runs out of beds."],
	["The archer draws the safe way up the pass on your bandage.", "His mother waits at the pass. You know her by the same split chin."],
	["At the citadel a wounded mason shows Bram the postern he built.", "The sentry sees the heads and bars the postern against you."],
	["The crews dig six bakers out alive. By dusk the ovens are hot.", "Under the market oven a man keeps knocking till the fire takes."],
	["The old folk come to chapel with flour on their sleeves and a case to plead.", "At the chapel Nan sees a boy she knows dragging a pike for a crust."],
	["Kit tells the square who gave the signal. Bram nods at every word.", "The square cries ‘Bull!’ Kit can't get the helm off by himself."],
	["Hett sends Kit down to sit by Nan. Bram stays to answer the stonecutter.", "Lark makes you cut them down. ‘You never heard Pell ask for that.’"]
]

# Low, middling, high compassion. The last choice settles the sons' fate.
const EPILOGUES = [
	[
		"By dawn your men are selling places on the safe side of the pikes.",
		"Hett pays for Nan. You watch her count the pennies out.",
		"‘How much did you get for us?’ she asks on her way through.",
		"All the way to the Abbey you practise asking Istra that."
	],
	[
		"Half the village goes home. Half stays to guard the flour.",
		"Hett lends each side a scale. Neither trusts the other's weights.",
		"On the Abbey road Lark asks what you'd have done in Bram's place.",
		"You walk until it's dark. ‘I'd have looked back for you.’"
	],
	[
		"The stonecutter calls the next witness. You step up before he can ask twice.",
		"You tell them how you held Istra still. How you let go. How you held on.",
		"‘You'll come back after the Abbey?’ asks Nan. ‘There's more to hear.’",
		"You leave your pay with her against your return. One penny."
	]
]
