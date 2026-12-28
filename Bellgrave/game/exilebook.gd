extends RefCounted

const INTRO = [
	"You crawl out from under the horses alone.",
	"Across the ditch, men in Istra's colors sack the capital.",
	"You put two fingers in your mouth to whistle the company up.",
	"The cut in your lip opens. You remember holding her still.",
	"For a little while you let the blood run."
]

const NAMES = [
	"Blood Ditch", "The Burnt Barns", "The Tanner's Yard", "The Slum",
	"Plague Lockup", "The Drowned Governor's Palace", "The Mills", "The Gold Weavers",
	"The Stonecarvers", "The Chainworks", "Coal Depot", "The Gilded Counting Court",
	"The Funeral Procession", "The Flooded Ossuary", "The Physicians", "The Inquisition",
	"Skull Market", "Basilica of the Ash Pope", "Lovers' Square", "The Opera",
	"The Rose Arbor", "The Burnt Library", "The Armored Palace", "The Empty Masks"
]

const BOSSES = ["The Drowned Governor", "The Gold Master", "The Ash Pope", "The Faceless Steward"]

const STORIES = [
	[
		"Girl: When you've finished spitting, get this horse off my foot.",
		"You: On three. One, two...",
		"Girl: You said three! Oh, you bloody liar. Look at my shoe.",
		"You: Give me your belt. I'll get the bleeding stopped."
	],
	[
		"Girl: I'm Kit. I drive the bread cart. What's your name?",
		"You: I knew it when I went to bed.",
		"Kit: Well, you've got till we get to the ovens. Can you pull?",
		"You: If I tip the flour out. Get in."
	],
	[
		"Tanner: That's good flour back there in the road. We could use it.",
		"You: I know. Have you got a strap long enough to go round my chest?",
		"Tanner: Take the traces off the wall. My lads used to pull me in those.",
		"Kit: Can we get him in here if I sit up?"
	],
	[
		"Kit: That's our oven. Mind the step where the house came down.",
		"You: There's a woman in there on her knees. Is that your mother?",
		"Kit: Mam, I'm here! Come out! What's she digging for?",
		"Baker: Your foot. They brought me your shoe."
	],
	[
		"Prisoner: Ask through the little door. The big one's for taking us out.",
		"You: How many of you can walk as far as the bakehouse?",
		"Prisoner: Depends how high the water gets. It's up to the bottom bunk.",
		"You: Get on the top one. I'll go see who works the sluice."
	],
	[
		"Drowned Governor: We wet the poor quarter down to stop the fire.",
		"You: There's a man in the lockup holding his wife up by the hair.",
		"Drowned Governor: Lift that gate and the river comes through here instead.",
		"You: Then you'd best get down off that chair and help me swim."
	],
	[
		"Miller: Didn't think I'd ever hear that wheel again. Give us a kiss!",
		"You: I'm a bit sore there. Have you got flour to spare?",
		"Miller: For Kit? She'll have to come and sign for it as usual.",
		"You: I'll take the book to her. Give me a pen as well."
	],
	[
		"Weaver: Hold the book up close. I've had sparks in my eyes.",
		"You: That's the flour account. What do you want put down?",
		"Weaver: Doss, at the looms. Both eyes hurt. Tell my son I'm here.",
		"You: How do you spell Doss? I've got a whole page on the back."
	],
	[
		"Carver: Doss? I cut that name this morning. Her son's down at the pit.",
		"You: She's alive. Can you get it off the stone?",
		"Carver: Aye. Put my brother in your book, will you? Under the west arch.",
		"You: Alive or dead? I'll need to know which end to start from."
	],
	[
		"Smith: Alive. You can hear him singing when the hammers stop.",
		"You: I'll need your hoist and everybody you've got on the floor.",
		"Smith: We're making a chain to hang across the road against the horsemen.",
		"You: I know what comes down that road. I still want the hoist."
	],
	[
		"Collier: We got him out. Had to leave his hand under there.",
		"You: Did you find a lad called Doss? His mother's looking for him.",
		"Collier: That's me. Give me a look at that book a minute.",
		"Doss: Oh, that's her cross all right. She always does a little tail."
	],
	[
		"Gold Master: A penny a day for four winters. Shall we settle up?",
		"You: You know my name, then?",
		"Gold Master: I have your captain's mark for the whole sum. Sign beneath it.",
		"You: She was always telling us she'd been down here and you'd turned her away."
	],
	[
		"Bearer: Stop looking under the cloths. You'll get us all caught.",
		"You: That one just asked me for a drink.",
		"Bearer: Wounded go straight to the priests. The dead get a decent burial.",
		"You: Give me this end. Where do we bury them?"
	],
	[
		"Bearer: Up on the bone shelves till the water goes down. Easy with her.",
		"Woman: Have you got a pencil? I want to write to my little girl.",
		"You: Here. There's room beside your name.",
		"Woman: You tell her I wrote it lying down. She'll laugh at my big letters."
	],
	[
		"Physician: Your book says twelve down there. I've only got eight beds.",
		"You: Put two in each, feet to the pillow. Lark used to do that.",
		"Physician: The army surgeon? She went out to the field with a bag of thread.",
		"You: She got out? Say that again, please. Just the bit about Lark."
	],
	[
		"Clerk: We only need the addresses. You can keep the rest of the book.",
		"You: What happens when you find them?",
		"Clerk: His Holiness wants to know why they lived through the ringing.",
		"You: I've been wondering that myself. Give him my address."
	],
	[
		"Hawker: You can have the jaw on its own if that's all you're after.",
		"You: That little bell between the teeth. Does it still ring?",
		"Hawker: When you say the right name. That's how the priests sort them.",
		"You: Shut the box. I've got a book full of names and I'm scared to breathe."
	],
	[
		"Ash Pope: Your hands came apart once. Every bell in the city stopped.",
		"You: She put them back round her. I thought they were hurting her.",
		"Ash Pope: And who laced your fingers together the second time?",
		"You: I did. You can stop making her voice now."
	],
	[
		"Bride: Would you mind taking his ring off for me? His fingers have swollen.",
		"You: A bit of soap ought to do it. Where shall I put it?",
		"Bride: In my pocket. He'll want it when he wakes up.",
		"You: I'll sit here with you a bit. I've got some soap somewhere."
	],
	[
		"Prompter: I can read your list from the box. They'll hear me up in the gods.",
		"You: No names aloud. Read the places. Tell them what to look for.",
		"Prompter: At the ovens, a girl with one shoe and a very red face...",
		"Kit: I can hear you perfectly well from here, Uncle."
	],
	[
		"Kit: We came up the garden path. Mam pushed. What's wrong with you?",
		"You: I saw a little shoe sticking out of the cart. Thought you'd died.",
		"Kit: I nearly did. I heard her ask if it was worth heating the knife.",
		"You: I'm glad she did, Kit. I'm so glad she did."
	],
	[
		"Kit: The shelves are gone but there's a press down in the cellar.",
		"You: Can you print the places without the names? A sheet for every door?",
		"Kit: We'll need paper. That's the royal history you've got your boot on.",
		"You: Start with the coronation. I'll help you tear it out."
	],
	[
		"Guard: The queen left orders for the one with the split lip. A horse, fresh mail.",
		"You: Did she say where I was to go?",
		"Guard: Anywhere you liked. She said you'd done enough.",
		"You: Hitch the horse to the bread cart. Leave the mail where it is."
	],
	[
		"Faceless Steward: Try this one. She had it cast the winter you met.",
		"You: Was that my face? I look so pleased with myself.",
		"Faceless Steward: Put it on. You'll remember what she used to call you.",
		"You: I'd like that more than anything. Kit, take the book. I need both hands."
	]
]

const OUTRO = [
	"The mask breaks between your hands. Kit flinches.",
	"‘Sorry,’ you say. ‘I thought it would bend.’",
	"Kit draws two faces in the flour book. One spits blood.",
	"‘There. That's us the day we met.’",
	"You leave her the book and walk out to the Field of Arrears."
]
