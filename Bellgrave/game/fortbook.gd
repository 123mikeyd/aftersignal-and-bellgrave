extends RefCounted

const INTRO = [
	"Lark folds Orret's pay slip and puts it back in the bag she took from under his breastplate.",
	"Something rattles. ‘Milk teeth,’ she says. ‘Bram and Kit. He kept them all.’",
	"‘When these came out neither one could reach the latch.’",
	"Lord Caldrin bought your company's wages for a penny in the pound.",
	"Somewhere inside an empty helm, Pell asks for his change."
]

static func arrival(w) -> Array:
	var lines := INTRO.duplicate()
	if w.decisions.size() >= 8:
		if w.decisions[7] == 0:
			lines[2] = "‘Hett let them speak. I could tell Kit from Bram with my eyes shut by the end.’"
		else:
			lines[2] = "‘When you hanged them, I made you cut them down.’ She picks a knot out of the string."
	return lines

const NAMES = [
	"The Armory", "Muster Yard", "The Portcullis", "The Rookery", "The Sawdust Pit", "The Centurion's Hundred",
	"Hanging Cages", "The Manacle Wall", "The Oubliette", "The Wax Workshop", "Prison Chapel", "The Jailer’s Pendulum",
	"The Map Hall", "The Copyists' Desks", "The Burned Books", "Royal Observatory", "The Hall of Laws", "The Walking Index",
	"The Petition Stair", "The King's Wardrobe", "The Nursery", "The Queen's Supper", "The Royal Bedchamber", "The Scales of Caldrin"
]

const LORDS = ["Centurion Sennett", "Hobbett, the Pendulum Jailer", "The Librarian of Hides", "Caldrin, Master of Debts"]

const TALES = [
	[
		"Pell: Half a penny back, if you please.",
		"Lark: In here! Pell, can you get that helm off?",
		"You: There's nothing in it. Look through the eyes.",
		"Pell: Half a penny back, if you please."
	],
	[
		"Lark: He bought me a pear the day they took his leg.",
		"Lark: He was still out cold. I had to go and buy it myself.",
		"You: Then how did he buy it for you?",
		"Lark: He'd put the penny in my apron before I started."
	],
	[
		"Guard: Lift the teeth a little. I've got my coat caught.",
		"You: Who's calling out up there?",
		"Guard: Pay parade. They run through it every hour.",
		"Guard: If you hear a man ask for his mother, that's me."
	],
	[
		"You: Somebody's put a penny under every tongue.",
		"Lark: Hold his beak open. I'll ease it out.",
		"Rook: Half a penny back, if you please.",
		"Lark: Oh, love. You can stop practicing now."
	],
	[
		"Boy: Down here we teach the birds what to say.",
		"You: Who taught you Pell's bit?",
		"Boy: The man with the red plume. I got it wrong once.",
		"Boy: Would you see if my tooth's come through my cheek?"
	],
	[
		"Sennett: A hundred mouths. You try getting them to agree.",
		"You: Agree to what?",
		"Sennett: That they got their pay. The judge sits up by the birds.",
		"Sennett: He likes a little haggling. Sounds more like life."
	],
	[
		"Woman: Has the judge gone home? My arms are going to sleep.",
		"You: Let go of the bars. The bottom looks sound.",
		"Woman: It's my husband's cage underneath. Look at the hook.",
		"You: Give me some of his weight."
	],
	[
		"Husband: See the soft bit in the iron? Put your thumb there.",
		"You: Wax. They've got a print of you clear down to the scar.",
		"Husband: I've signed for three loads of barley this week.",
		"Husband: If you find any, she'd like a little boiled in milk."
	],
	[
		"You: Anybody down there? Give the rope a pull.",
		"Voice: Can you tie a loop in it? I've got no thumbs.",
		"Lark: I'll go down. You know how to lower me?",
		"You: Same as the well at winter camp. Feet against the wall."
	],
	[
		"Lark: Here's the fellow from the hole. Both thumbs in a cup.",
		"You: They're wax, Lark. Look how they run near the lamp.",
		"Lark: I know. I'm looking for yours.",
		"You: Mine's got a crescent where you dug the arrow out."
	],
	[
		"You: There it is. Stuck to the foot of the saint.",
		"Lark: Hold yours up beside it. The cut goes the wrong way.",
		"You: Istra caught the other end. It went through us both.",
		"Lark: Oh. You told me you'd been holding a shield."
	],
	[
		"Hobbett: Keep your hands in till the blade swings back.",
		"You: Was our captain ever down here in irons?",
		"Hobbett: She came to see how it worked. Put her own hand in.",
		"Hobbett: I had to ask her twice to let me have the key."
	],
	[
		"Lark: Here's our winter camp. Even the well's marked in.",
		"You: What's the red line round the tents?",
		"Lark: That's how far the water came on the night of the feast.",
		"You: Look at the date. We were still picking apples."
	],
	[
		"Copyist: I drew the line. His lordship had me move it twice.",
		"You: Why the little bend here, round the surgeon's tent?",
		"Copyist: Captain's orders. She wanted one bed kept dry.",
		"Lark: I used to keep one made up for you."
	],
	[
		"You: The edges come off if I breathe on them.",
		"Lark: Here. Read down the middle while I hold it open.",
		"You: ‘Received of Lord Caldrin, for all wages due...’",
		"Lark: Turn it over. She always did her sums on the back."
	],
	[
		"Lark: Put the sheet across the glass. Let the moon through.",
		"You: One little stroke for every soul in camp.",
		"Lark: She's rubbed one out. You can see the knife marks.",
		"You: I used to sharpen that knife on the heel of my boot."
	],
	[
		"You: ‘A soldier paid in full may quit the field.’",
		"Lark: Go on. There's more below the bench.",
		"You: ‘Until that hour his lord may muster him in death.’",
		"Lark: Then why go to all that trouble with the birds?"
	],
	[
		"Six wet hides stand up together. A spine unfolds between them.",
		"Librarian: The birds give evidence for the ears of the court.",
		"You: And what do you give the dead?",
		"Librarian: Come closer. I can show you where you fit."
	],
	[
		"Lark: There's a woman on every step with a purse in her lap.",
		"You: How long have you been waiting here?",
		"Widow: Since the king had teeth. Are you going up?",
		"Widow: Take my purse. It shuts a bit stiff."
	],
	[
		"You: Help me get this coat off the peg. It's heavy as mail.",
		"Lark: They've sewn the pay into the lining.",
		"You: Here's a bit of paper round each penny. Read one.",
		"Lark: ‘Pell. First day.’ Oh, I remember what he wore."
	],
	[
		"Two little beds take shape in the dust as Lark tips the milk teeth into her palm.",
		"Lark: Look at Bram. That's how small he was when he lost this one.",
		"Kit: Move over, Bram. I can see Father's boots on the stair.",
		"Lark closes her hand. The beds go flat. She opens it and Kit crawls under again."
	],
	[
		"The teeth remember supper too. Neither boy's feet reach the floor.",
		"Bram: Lord Caldrin said to sit still, Kit. You'll start the spoons up.",
		"Kit: Just once. Listen.",
		"A hundred little bowls of silver ask to be sent home."
	],
	[
		"Istra's voice comes from the hollow in the pillow.",
		"Istra: Leave this one out. I'll give you my share as well.",
		"Caldrin: And if your darling comes to claim the others?",
		"Istra: Without a name? How far do you think they'll get?"
	],
	[
		"Caldrin: All this way. Well, come and see what I bought.",
		"He hangs the king's coat from one arm of his scales.",
		"Caldrin: Your captain got a crown. I got the use of your dead.",
		"You: Take your thumb off the beam. Give them a chance."
	]
]

const CHOICE = [
	["The boys who trained the rooks know the way through the traps.", "Walk ahead of the boys", "Send them through first"],
	["The cage chain will lift the prisoners or drop the gate on pursuit.", "Haul the cages up", "Cut the chain"],
	["The copyist offers her own name in place of the one rubbed out.", "Leave the stroke blank", "Write her in"],
	["The coat holds just enough to pay the living or bury the company.", "Fill the widows' purses", "Buy graves for your own"]
]

const RESULT = [
	[
		["A nail comes up through your boot.", "The boy with the torn cheek sits on your foot to keep it still.", "‘Bite on my sleeve,’ he says. ‘It's clean up near the shoulder.’"],
		["You cross on the stones the boys leave dry.", "One of them calls for his mother.", "Up in the roof a hundred birds learn it by heart."]
	],
	[
		["The last cage clears the lip as the guard comes in.", "You brace for a spear in the back.", "A woman reaches past your ear and catches it in both hands."],
		["The gate comes down hard enough to crack the flags.", "For a little while you hear the cages striking one another.", "Then just the one, against the wall."]
	],
	[
		["She trims her pen and waits for you to change your mind.", "‘Could you draw me the way home instead?’ you ask.", "‘Where from?’ she says. You get no further than that."],
		["She spells it for you twice. Your hand has begun to shake.", "At the last letter her chair slides back under the desk.", "The ink is still wet when you hear her answer muster."]
	],
	[
		["You go down the steps paying out the silver by the day.", "It takes both hands to shut the last purse.", "Lark puts the empty coat round you for the walk back up."],
		["The royal sexton sells you the whole south slope.", "You can see the abbey from every grave.", "A widow holds her purse open for you to put the dirt in."]
	]
]

const OUTRO = [
	"On the abbey road Lark stops at a pear tree gone wild.",
	"You climb up and shake a little hard fruit into her apron.",
	"‘He got his change,’ she says. ‘I found it when I washed him.’",
	"She breaks the pear against a stone and gives you half.",
	"Below you, in the drowned garth, a mouth opens to take it."
]
