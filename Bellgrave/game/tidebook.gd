extends RefCounted

const INTRO = [
	"Below the abbey stair the road to Bell Bridge ends in a wall of standing water.",
	"Lark puts her ear to it. Something on the other side is knocking with a spoon.",
	"Three quick taps. A pause. Two more. You know the knock from your captain's tent.",
	"Lark prises a black pearl out of the mortar. A voice comes through her bloody thumb.",
	"Istra: If you're taking my testimony, start the day my little sister drowned."
]

const NAMES = [
	"The Cut Reed Delta", "Eelwife's Smokehouse", "The Whaling Dock", "Rag Wing Windmill", "East Sluice Tower", "Graveyard of Whales",
	"The Salt Baths", "Coffin Canal", "The Quarantine Fleet", "Ash Furnace", "Hospital of the Low Ward", "The Bone Theatre",
	"The Shore Batteries", "The Tidal Wheel", "Blue Powder Arsenal", "The Blind Lighthouse", "The Harbour Anchor", "Admiral's Bastion",
	"The Coral Cloister", "The Shell Font", "Vault of Salt Roses", "The Anchor Cross", "The Sunken Nave", "The Breathing Organ",
	"Garden of Black Pearls", "The Angler Lanterns", "Court of Mouths", "Theatre of Teeth", "The Empty Throne", "Pearl of the Abyss"
]

const LORDS = [
	"Halric, the Whale Giant", "Vaska, the Leech Surgeon", "Admiral Ulen", "The Organ Leviathan", "Salith, Goddess of the Abyssal Pearl"
]

# The black pearl plays back the hearing. Lark and the soldier listen in the present.
const TALES = [
	[
		"Clerk: Give me her name and trade.",
		"Istra: Neri. She cut reeds for chair bottoms.",
		"Clerk: How old shall I put?",
		"Istra: Nine. If you put ten they'll take the work tax."
	],
	[
		"Neri: Which end of the eel do you want?",
		"Istra: You can have the fat bit. I've eaten.",
		"Neri: Show me your tongue, then.",
		"Istra: Oh, give it here. We'll split it down the back."
	],
	[
		"Halric: I paid you girls to pick oakum off the dock.",
		"Istra: You paid us in whale skin.",
		"Halric: Your little one wore it home for shoes.",
		"Istra: She kept sliding apart at the legs. We had to walk arm in arm."
	],
	[
		"Neri: The sails have stopped. Can we go up now?",
		"Istra: I've got a turn at the sluice. Six pennies for an hour.",
		"Neri: I'll wait under the mill. Knock when you're done.",
		"Istra: Three for me and two for you. Listen on the pipe."
	],
	[
		"Clerk: Did you see the red flag from the tower?",
		"Istra: Yes. It meant the lower cut was clear.",
		"Clerk: And when you drew the gate?",
		"Istra: I heard her spoon on the pipe. I was still pulling."
	],
	[
		"Halric: I found her in a whale's ribs. Took a saw to get her out.",
		"Istra: You told me she went straight out to sea.",
		"Halric: The surgeon paid by the inch. I had six men to feed.",
		"Lark: Look under his jaw. Those men are still in the diving cage."
	],
	[
		"Bath girl: Mind the step. You can leave your boots on.",
		"Istra: I came to see a girl they brought in from the cut.",
		"Bath girl: You'll have to feel for her under the salt.",
		"Istra: Would you mind holding my coat? My hands won't come out of the sleeves."
	],
	[
		"Boatman: That's an empty box you're following.",
		"Istra: I can hear her in there.",
		"Boatman: That's the pearl in the lid. Here, I'll turn it over.",
		"Neri: Which end do you want, which end do you want, which end do you want?"
	],
	[
		"Lark: I served on that hulk. We had one clean sheet.",
		"You: Did you know her then?",
		"Lark: I knew a girl who swam out every night with a dry dress in a jar.",
		"Lark: I never saw her face till they made her our captain."
	],
	[
		"Stoker: Leave the dress. I'll put it in with her.",
		"Istra: There's a penny sewn into the cuff for the ferry.",
		"Stoker: Best take it out. They rake the ash for copper.",
		"Istra: Could you let me stand here till the buttons go?"
	],
	[
		"Nurse: Doctor says you can buy her voice on credit.",
		"Istra: How long will it last?",
		"Nurse: My husband's been asking for his spectacles for eleven years.",
		"Istra: How much for the whole day before she died?"
	],
	[
		"Vaska: The navy bought that day. Ask the man who ran up the flag.",
		"Istra: What's a dead girl's morning worth to an admiral?",
		"Vaska: A hanging, if the bench hears it.",
		"Lark: Hold his lamp up. Those leeches run all the way to the ward."
	],
	[
		"Gunner: Keep your mouth open when the guns go off.",
		"Istra: I'm here about the flood. Who had the signal watch?",
		"Gunner: See that lad with the cotton in his ears?",
		"Gunner: Write it down for him. He didn't keep his mouth open."
	],
	[
		"Signal boy: I waved them off. I could see the mill steps from the wheel.",
		"Istra: What colour did you show?",
		"Signal boy: White. I tore the tail off my shirt for it.",
		"Istra: Then who put up the red?"
	],
	[
		"Armourer: We had water coming up through the powder floor.",
		"Istra: So you sent it down our cut instead?",
		"Armourer: Ulen came himself. Borrowed my wife's red shawl.",
		"Armourer: She still thinks I gave it to some woman."
	],
	[
		"Keeper: Look in the glass. You can count the nails in the mill door.",
		"Istra: He watched her from here?",
		"Keeper: He asked if the little one could swim.",
		"Istra: She could. There was a grate across the run."
	],
	[
		"You: Lark, why did you keep the hook from my lip?",
		"Lark: I kept the whole kit. It was good steel.",
		"You: Can you get the pearl out of that anchor with it?",
		"Lark: Give me your belt. If the chain slips, pull me up by the waist."
	],
	[
		"Ulen: I saved the powder. We held the harbour another winter.",
		"Istra: Give me the pearl and I'll take it to the bench.",
		"Ulen: You took my sixpence. They'll hang us on the same rope.",
		"Istra: Move over, then."
	],
	[
		"Clerk: The bench sat here before the coral grew in.",
		"Istra: Where are the judges?",
		"Clerk: One under each arch. Speak close. They hear through the roots.",
		"Istra: I'd like to change something I said about the gate."
	],
	[
		"Clerk: Put your mouth to the shell and say it again.",
		"Istra: I could have let go of the handle.",
		"Clerk: You understood the brake would catch?",
		"Istra: I used to stop it with one finger to make her laugh."
	],
	[
		"Clerk: Pick the rose with your house number on it.",
		"Istra: Why are there two stems?",
		"Clerk: Your sister put in a claim of her own that morning.",
		"Neri: Please make the miller pay my sister for the other eleven Sundays."
	],
	[
		"Istra: I thought if I stopped they'd dock me again.",
		"Clerk: Take your hand off the cross. You've sworn enough.",
		"Istra: I spent four pennies on bread and two on lamp oil.",
		"Istra: We had light in the house for a week after she died."
	],
	[
		"Halwen: With a crown you could hear every petition in this nave.",
		"Istra: Could I answer the one about the miller?",
		"Halwen: You could send for the girl and pay her yourself.",
		"Istra: What would you want for a crown?"
	],
	[
		"Leviathan: Give me the names of the men and women under your command.",
		"Istra: Leave one space blank for me. I'll write it in at dawn.",
		"You: She came to bed that night with ink on her teeth.",
		"Lark: Get back from the keys. There are people breathing for those pipes."
	],
	[
		"You: I used to think she wanted to be called Your Grace.",
		"Lark: She did. I heard her trying it out on the horses.",
		"You: Which pearl do we pick?",
		"Lark: The one with the spoon going round inside."
	],
	[
		"Neri: Is that you with the light?",
		"You: I'm a friend of your sister's.",
		"Lark: Don't follow it. Look where the wick joins the jaw.",
		"Neri: Will you ask her why she didn't knock back?"
	],
	[
		"You: Can you hear me, Neri?",
		"First mouth: Can you hear me, Neri?",
		"Second mouth: I'm a friend of your sister's.",
		"Lark: Say something you've never had the nerve to tell her."
	],
	[
		"You: I was glad when you bit me, Istra.",
		"You: For a moment I thought you'd changed your mind.",
		"Lark: There. Between the big teeth. One mouth stayed shut.",
		"Istra: I heard you ask me to run."
	],
	[
		"Salith: Sit down, Your Grace. Shall I fetch your sister?",
		"Istra: That's a grown woman.",
		"Salith: You asked for all the years she missed. I had to take them off somebody.",
		"Istra: Those are Lark's hands."
	],
	[
		"Istra: Give the years back. Take mine for the ones you've used.",
		"Salith: You'll go grey before you get up from that chair.",
		"Istra: Start with my good eye. She sews by lamplight.",
		"Lark: I woke up that spring able to thread a needle again."
	]
]

# Options and corresponding effects are ordered mercy, expedience.
const JUDGMENT = [
	["The cage is sinking. Your ferry line will reach it.", "Cut the ferry loose and haul them up", "Keep the ferry and cross"],
	["The ward needs blood until the leeches come away.", "Give blood beside Lark", "Clamp the ward line now"],
	["The battery crew are locked below. The key is in the burning bastion.", "Go back through the fire", "Flood the guns before they fire"],
	["The singers' lungs have grown into the pipes.", "Help Lark cut them free one by one", "Tear out the wind chest"],
	["The last pearl holds Neri's voice. The tide will take another voice each night to keep it.", "Crush the only copy", "Keep it for Istra"]
]

const EFFECT = [
	[
		["Six men crawl out.", "The ferry spins away.", "You swim the cut in your boots."],
		["The ferry makes good time.", "A hand comes through the bars.", "Halric folds his own around it."]
	],
	[
		["Lark ties you off with her garter.", "A boy sits up and asks for eggs.", "You faint halfway down the stairs."],
		["The theatre door slides open.", "The beds go still in order.", "Lark turns the lamp down low."]
	],
	[
		["The key brands your palm.", "The crew come out in pairs.", "One carries the other man's boots."],
		["The powder turns to paste.", "No shot reaches the harbour.", "A white shirt floats up the stair."]
	],
	[
		["It takes the rest of the night.", "Lark wears her scissors blunt.", "The first free breath is a snore."],
		["The great pipes empty at once.", "The road below lies bare.", "Blood runs out of the little pipes."]
	],
	[
		["You hear half a question.", "The shell gives under your heel.", "A spoon drops onto the stone."],
		["You wrap the pearl in felt.", "At dusk a boatman opens his mouth.", "His dog waits for the whistle."]
	]
]

const OUTRO = [
	"The standing water comes down hard enough to put you both on your backs.",
	"Lark holds up the clerk's receipt. Istra paid seventeen years of her life that afternoon.",
	"You remember the white streak under her cap. She said a horse had kicked her.",
	"Lark: She bought back what she could of me. She still owes you an answer.",
	"Across the wet stones of Bell Bridge, the last bell begins to move."
]

const EPILOGUE = [
	[
		"At the first bridge post a woman asks how many came through.",
		"You tell her the road is clear.",
		"She follows you to the second post and asks again.",
		"This time you give her the count."
	],
	[
		"Lark splits the list of households down the fold.",
		"You take the bank with the mill on it.",
		"At some doors you have good news. At others they make you sit and tell it twice.",
		"By the time you meet again the tea in her flask is cold."
	],
	[
		"The people you brought through take the old mill apart for bridge planks.",
		"Under the steps you find a little chair with half a seat.",
		"An eelwife shows you how to wet the reeds and turn a corner.",
		"You get the last row wrong. She makes you pull it out and do it over."
	]
]
