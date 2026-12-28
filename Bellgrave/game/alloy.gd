extends RefCounted

const INTRO = [
	"Ysabel. Mind the stool. I keep it short so I can sit to file and still get my shoulder over the work.",
	"Give me the weapon you want tempered. Easy, now. Let go with your little finger first.",
	"See that swallow under the grip? My mother punched those wings. I put in the tail when I finished a piece.",
	"Eight jobs in her book still want a tail. I know what became of the customers. You might want to sit."
]

# main.gd BLADES order; rank one starts at index zero.
const TEMPER = [
	[ # Gravedigger
		"Pell paid for Gravedigger with a promise to dig us both a nice dry hole. Mother made him put it in writing.",
		"That broad spine came off a prison cart. Pell rode in it for asking where the company pay had gone.",
		"Granddad taught me to scarf a joint. Feel along the flat. A fingernail ought to slide clean over the weld.",
		"Pell found it by touch. Said I could file it flush or leave him a place to start counting days owed.",
		"I left it. Look how far he got before he had to start on his crutch. I still owe him the hole."
	],
	[ # Tithe axe
		"Hett's father brought me the Tithe axe in a sack of meal. First time I ever got paid in advance.",
		"The millers passed it down with the mill. Each cut a little cross inside the eye before fitting a new haft.",
		"Rusk's men took the old man for short weight. I carried the axe to his cell to prove how much iron he'd given.",
		"He made me choose. Hand it over for his release or take it home to Hett. I went home with a heavy sack.",
		"When the mill burned I went sifting for his cross. Hett had cut hers right through it. Two more strokes. A star."
	],
	[ # Istra’s flamberge
		"Istra wanted those waves even. I had to forge a little fork to check the distance from crest to crest.",
		"Her mother left her a gold comb. We drew the teeth into wire and hammered it into the grooves.",
		"A prisoner did the fine chasing. My brother Luc. They let him come home to work with a guard at his elbow.",
		"Istra offered him a place in the company or another year in irons. He was out the door before I could untie his apron.",
		"After she sold you all, she came back for the last of that gold. Wanted it round a tooth. I charged her for the year."
	],
	[ # Oathsteel
		"Oathsteel was the quick little sword Orret wore to court. He could peel an apple with it in one long curl.",
		"His father had sworn on it to keep the pass. The boys used to swear on it too. Mostly about missing apples.",
		"A prisoner from Fort Hasp set the guard crooked. I was for docking his pay till Orret held out his bad wrist.",
		"Fits like a glove, see? That man gave Orret back the use of his hand. He could lift a pike again.",
		"He lifted it for his sons. Ask Kit how many other fathers stood behind them, waiting for a turn. I can't."
	],
	[ # Gallows halberd
		"The hangman at Low Tide wanted a hook he could work from the steps. Hated getting his stockings wet.",
		"Mother left me her bending horn. I used it to turn that beak. Took three heats to get the reach he wanted.",
		"His last prisoner was a sailmaker. She asked him to turn his back while she pinned up her skirts.",
		"He did. She slipped the noose. He could have hooked her out, stockings dry and all. He held the shaft out instead.",
		"She sent me his stockings to darn this winter. They buried him barefoot. There's hardly a hole in either heel."
	],
	[ # Iron penance
		"Sister Linn could barely lift Iron penance. She'd drag it across the abbey flags and set my teeth on edge.",
		"Her order took a link from every prisoner it ransomed. Three abbesses saved up the iron for that weight.",
		"I offered to bore it out. Linn said she'd have to pick whose link to lose. We sat up half the night trying.",
		"We settled on mine. I did six months for hiding Luc. She paid for my freedom out of the burial fund.",
		"When the abbey flooded there was nothing to bury her with. I took the plug of iron and sank it where the dogs sat."
	],
	[ # Widow’s hook
		"My wife Bess worked the drydock. I made her this hook for hauling wet rope. She made me promise never to board a ship.",
		"The grip's her father's whalebone. Warm it in your palm and you can still smell his pipe tobacco.",
		"Dorr put a streetful of prisoners on the pumps. Bess went down the brass stair to take her father's shift.",
		"When the silk drew tight she had time to catch one rope. She chose the air line. I was holding the other one.",
		"They brought the hook up through the whale's mouth. I broke my promise that winter. I went aboard to fetch it."
	],
	[ # The Last Word
		"The Last Word belonged to Mother. She'd lay it across the account book when a customer disputed a bill.",
		"She taught Luc his letters on the tang. He ran out of room at Y. Said that would do for Ysabel.",
		"After they took him I found a list of prisoners under the scales. Beside each name, the price of a pair of irons.",
		"Mother could have bought him out with what she'd earned. She took another order instead. I struck for her.",
		"That's my Y beside his name. I knew whose ankles we were measuring. Give me the punch. I'll sign it in full."
	]
]

const CODA = [
	"Eight tails. There. Mother would hold the work up to the light and tell me which bird was going to fly crooked.",
	"I thought when I got to the end of her book I'd put it in the fire. Had the page turned down for kindling.",
	"But there's a woman at the door with a prison number and no idea where her boy went. I can look him up.",
	"Will you stay and turn the pages? My thumb's gone stiff. Start at the Y. I'll tell her what it means.",
	"Here, give her my stool. I can do this standing."
]

const TRAINING = [
	"Iron: bring 3 for the first temper, then 2 more each rank.",
	"Bone: start with 2. Add 1 per rank and bring ash for my fee.",
	"Glass: I need 3 to set an inlay in your equipped weapon.",
	"Salt: bring 2 with the Glass, even to replace an inlay."
]
