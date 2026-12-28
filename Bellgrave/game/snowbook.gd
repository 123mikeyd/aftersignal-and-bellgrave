extends RefCounted

const NAMES = [
	"Lighthouse at Herring Mouth",
	"Widow's Drydock",
	"The Whale Market",
	"The King's Salt Warehouse",
	"Shipyard of the Forty",
	"Customs House of Breath",
	"Gallows of the Low Tide",
	"Sea Gate of the Whale Diver",
	"Parade Ground of the North Fort",
	"Prison of the Short Measure",
	"The Heel Mint",
	"Kennels of Good Service",
	"Horn Tower of the Recall",
	"Siege Yard of the Walking Guns",
	"Chapel of the Spikes",
	"King's Court in the Saddle",
	"Abbey of the Blood Rose",
	"Clock of the Last Visit",
	"Foundry of Little Bells",
	"Organ Tower of the Borrowed Lung",
	"Scriptorium of the Second Hand",
	"Ossuary of the Blue Jar",
	"Nave of the Hundred Hours",
	"The Organ Angel's Balcony",
	"Garden of the Buried Crown",
	"The Winged Throne",
	"Banquet of the Supper Masks",
	"Fountain of Blood Royal",
	"The Mirrored Graves",
	"Eye of the Winter Void",
	"The Eightfold Chain Array",
	"Crossing of the Twin Swords"
]

const KINGS = [
	"Dorr, the Whale Diver",
	"King Venn, the Iron Rider",
	"Sera, Angel of the Organ",
	"Ossia, the Spider Monarch"
]

const INTRO = [
	"The rising is over. Someone has sewn the sea to the shore.",
	"White silk binds the road to Bell Bridge.",
	"Caught in it, a letter in your captain's hand.",
	"‘I sold the company. Ask the spider what she did with the change.’",
	"Lark smells the paper. ‘Whale oil. Come on.’"
]

const CHRONICLE = [
	[
		"The lamp sweeps inland. At every third pass a house goes dark.",
		"Lark: ‘That's the signal for a surgeon. Three flashes and a long wait.’",
		"You climb the wet steps two at a time. You know how long a wait can get."
	],
	[
		"A whale lies in the cradle of a warship. A brass stair goes down its throat.",
		"Inside, a diver works a pump with both feet. A whole street breathes in time with him.",
		"‘Relief at last,’ he says. ‘My knees went in October.’"
	],
	[
		"At the stalls they sell a minute of air in a bladder tied with silk.",
		"An old woman buys two. She says her husband likes to talk after supper.",
		"You ask the price of a winter. The fishwife points up at the palace."
	],
	[
		"Under the salt you find a door with a little brass slot for letters.",
		"Lark pushes a strip of lint through. It comes back wet, with writing on it.",
		"‘Still here. Still forty of us. How did the rising go?’"
	],
	[
		"Forty shipwrights built the chamber under the tide wall. Istra shut them in to mend it from below.",
		"Her orders promise relief when the ice goes out. The silk runs down through six feet of ice.",
		"You: ‘Give me that lint. They ought to hear we won from somebody who was there.’"
	],
	[
		"The duty book opens at a thumbprint you left in tar. You brought the forty down here under guard.",
		"You: ‘I told them it was dry work. Double pay. I remember being jealous.’",
		"Lark: ‘Write that bit too.’"
	],
	[
		"The forty have spliced a lifting line out of old nooses. It needs a counterweight.",
		"The winter grain hangs in a sling above the sea. Your company mark is on the sacks.",
		"Through the pipe a woman says, ‘We'll take the risk.’ She thinks you're down there too."
	],
	[
		"Dorr climbs out of the whale in a suit of riveted pans. His left knee squeaks like a gull.",
		"Dorr: ‘You drop that grain, the lanes go hungry. I've got six mouths up there.’",
		"You: ‘I've got forty down here. Move your bad leg back. I'm coming through.’"
	],
	[
		"Snow fills the ranks of empty boots. At the drum's first stroke they step out smartly.",
		"One pair shuffles sideways to give you room. Pell always did that on inspection days.",
		"Lark: ‘He'd be trying to hide the state of your cuffs.’"
	],
	[
		"In the cells the missing soldiers sit barefoot, rubbing their heels raw against the stone.",
		"‘Put a penny in the heel and the king can march you anywhere,’ says a boy with a grey beard.",
		"You turn out your boots. Two little green circles stain your palms."
	],
	[
		"Every penny bears Istra's head. On the reverse a spider sits with one foot on each letter of her title.",
		"Lark lays one on the anvil. From the cells comes a sharp intake of breath.",
		"‘Easy,’ you tell the boy through the grate. ‘We're only looking.’"
	],
	[
		"The hounds take your scent and lead you to a bunk. Someone kept your place all winter.",
		"Under the blanket lies a wax order in Istra's hand. ‘Excuse this one from the march.’",
		"You: ‘She could do that? She could just write it down?’"
	],
	[
		"You blow the recall so hard the scar in your lip opens. The boots keep going.",
		"A rider on the wall tips his horn to you. ‘Try it with a crown on.’",
		"Lark threads her needle. ‘Next time you take a notion to be musical, tell me first.’"
	],
	[
		"Bare feet drag the guns uphill. The barrels point down at the road from the mill.",
		"At dusk the rider will sound the charge. You could turn the guns on his quarters first.",
		"Lark: ‘I'd like to know how you mean to get those people out of the traces.’"
	],
	[
		"To quit the service, nail your penny to the altar. The iron takes the use of both feet.",
		"A veteran shows you how he gets about on two little stools. He made them himself.",
		"‘That's the cheap way,’ he says. ‘The king can sign us off. If you can get him to sit still.’"
	],
	[
		"King Venn rides in circles round the table. A pardon trails from his stirrup, one signature short.",
		"Venn: ‘Grant me the mill road under truce and I'll sign. You know what my word is worth.’",
		"You: ‘I do. Lark, hold the horse. I'll get him down to where we can talk.’"
	],
	[
		"Red roses grow out of the choir stalls. Lark turns a flower over to see the stitches underneath.",
		"‘My work. I used to sew a little cross at the end so Pell knew which way to pull.’",
		"A thorn catches her sleeve. A man's voice says, ‘Other way, love.’"
	],
	[
		"At a quarter to six the clock gives a cough. At six it asks for water.",
		"Lark: ‘Pell died at six. I was away boiling up a saw.’",
		"You offer to stop the pendulum. She catches your wrist. ‘It's nearly a quarter to.’"
	],
	[
		"Here the sisters cast the last hour of a life in bronze. The moulds are ordinary drinking cups.",
		"You find the dent where Pell knocked his against your teeth trying to get you to swallow broth.",
		"Inside the rim, a line of tiny print: PROPERTY OF THE ORGANIST."
	],
	[
		"A hundred little bells hang inside the pipes. Each time a key goes down a death begins again.",
		"Above the keys an angel stretches six white hands. With two more she covers her ears.",
		"Lark: ‘Take your hands away, miss. If they have to hear it, so do you.’"
	],
	[
		"In the score beside Pell's name someone has inked out ten bars. You hold the leaf against the snow.",
		"‘Tell Lark there's money in the blue jar. Tell her I knew she was coming back.’",
		"Lark turns the leaf over. ‘He never could get to the point on one side of a page.’"
	],
	[
		"Pell's jar holds three bent pins and a penny wrapped in a scrap of your pay stick.",
		"Lark: ‘We were saving for a window. A nice high one so I could work standing up.’",
		"You: ‘He got as far as measuring it. I stood on his shoulders with the string.’"
	],
	[
		"The pipes run under the nave to a treadle. A single heel could empty every cup.",
		"One little stop would keep Pell's hour intact. The other voices must supply its wind.",
		"Lark puts her foot on the treadle. ‘I need you to do this. I keep thinking of things to ask.’"
	],
	[
		"Sera: ‘I can put her in the room this time. She can be there when he turns his head.’",
		"You: ‘And when the hour's up?’",
		"Sera folds her wings about the keys. ‘My dear, why would I ever let the hour be up?’"
	],
	[
		"In the palace garden the gardeners have buried a crown under every tree. Only one has taken root.",
		"A gold tooth hangs from a twig. At your touch it speaks in Istra's voice.",
		"‘There you are. I had the most awful job keeping you out of the ground.’"
	],
	[
		"Two great wings beat against the throne bolts. Down drifts over the steps like kitchen flour.",
		"Istra's voice: ‘I thought it would fly. I sat here all night with my bag packed.’",
		"You: ‘I waited at the south gate with both horses. I had to sell one to feed the other.’"
	],
	[
		"The guests wear your face. Each gives a different answer to a question Istra asked you once.",
		"‘Would you still love me if I sent a good man to his death?’",
		"You lift the mask off the only guest who says nothing. There's a spider's egg in its mouth."
	],
	[
		"Blood climbs the jet in little steps. You can feel each one in your lip.",
		"Istra's voice: ‘You said yes. You had your mouth full of apple. You didn't even look up.’",
		"You: ‘I thought you meant me.’"
	],
	[
		"Every stone shows the same patch of field from a different pair of dying eyes.",
		"In one you see yourself on your knees, holding Istra steady for the hammer.",
		"Lark: ‘That's where I was. You looked right at me. I thought you were going to stop it.’"
	],
	[
		"A black eye opens in the snow. Inside it the forty are walking down to the docks again.",
		"A voice as fine as sewing silk asks, ‘At what point would you like to have been a better soldier?’",
		"You: ‘Now will do. What's your name?’"
	],
	[
		"‘Ossia. I keep the bit of the bargain that comes after the crown.’ Eight chains draw tight.",
		"From each hangs a witness to the sale. Their feet kick in the air. Lark is the last.",
		"Ossia: ‘I can cut the sight out of them. Nobody need ever see you on your knees again.’"
	],
	[
		"The spider monarch whets one sword against the other. Lark twists a finger through a link.",
		"Ossia: ‘One blade cuts iron. The other cuts memory. How fond are you of being known?’",
		"You: ‘Fond enough to want the first blade. Scared enough to take them both.’"
	]
]

# First option and first verdict in each pair are mercy.
const VOW = [
	[
		"The pump has stopped. What goes into the sea?",
		"Drop the grain. Lift the forty.",
		"Keep the grain. Seal the shaft."
	],
	[
		"Venn wants safe passage past the mill. How will you free his soldiers?",
		"Take his signature. Let him ride free.",
		"Hang Venn. Nail down every penny."
	],
	[
		"Will you buy Lark an hour with Pell at the cost of ninety-nine deaths repeated?",
		"Empty every cup. Let the dying rest.",
		"Pull the stop. Give Lark the hour."
	],
	[
		"Eight witnesses can go free. What will they carry home?",
		"Cut the chains. Face their testimony.",
		"Cut away the memory of the sale."
	]
]

const VERDICT = [
	[
		[
			"The grain goes down. Forty heads come up. The woman with the lint knows you at once.",
			"‘Double pay,’ she says. ‘We'll settle for a share of what's in your pack.’",
			"You give her the knife and the loaf. She cuts the first six slices for Dorr."
		],
		[
			"You dog the hatch yourself. For a while the wheel turns a little under your hands.",
			"That night the lanes smell of bread. Dorr brings you a heel still hot from the oven.",
			"On the back of your strip of lint the woman has begun a list of people to tell."
		]
	],
	[
		[
			"Venn signs on your back. You feel the nib go through the paper on the last stroke.",
			"At the mill Hett stands aside. ‘That's the last time you give my word for me.’",
			"The grey old boy walks all the way down to the river just to put his feet in."
		],
		[
			"Venn's horse comes back to nuzzle his boots. You turn it loose before you start on the coins.",
			"Lark takes the hammer halfway through. ‘You've missed twice. Give it here.’",
			"By morning the veteran has an apprentice and an order for two hundred little stools."
		]
	],
	[
		[
			"You put your boot beside Lark's and bear down. A hundred cups tip out on the flags.",
			"At a quarter past six she asks you how wide the window ought to be.",
			"You stretch your arms out. She takes you by the thumbs and eases them a little farther apart."
		],
		[
			"Pell turns his head. Lark is there with the water. He drinks it all down in one go.",
			"‘Lovely,’ he says. Behind the wall ninety-nine people begin to die again.",
			"Lark comes out with a wet cup. ‘I stayed the whole hour. Don't you dare say I didn't hear them.’"
		]
	],
	[
		[
			"Seven chains fall. You catch Lark under the arms as the eighth gives way.",
			"‘I'll have to tell them you held her,’ she says into your coat. ‘I saw both your hands.’",
			"You: ‘Show them where I put them. I'll stand in for her.’"
		],
		[
			"The eight slip through the links like water. Lark rubs the pale ring round her neck.",
			"‘Did you get there in time?’ she asks. ‘Did you try to stop her?’",
			"You say yes. For the length of a breath you know what it was like to be Istra."
		]
	]
]

# Low, middle, high mercy. Halwen and the company still wait on Bell Bridge.
const WINTER_END = [
	[
		"The silk lets go. Ice breaks against the piers of Bell Bridge.",
		"At the first sound of your boots the people on the road get down into the ditch.",
		"You: ‘I used to wonder how she got us all to follow her.’",
		"Lark: ‘She went first. Same as you. Up you get, folks. It's safe behind me.’",
		"You reach the bell well ahead of the others. You have time to be afraid."
	],
	[
		"The silk unravels from the bridge. Lark winds some round a card for sutures.",
		"‘If we get back,’ you ask, ‘will you speak for me at the mill?’",
		"‘I'll speak for the ones who can't make the walk. You'll have to do your own talking.’",
		"She gives you one end of the thread to hold while she cuts it with her teeth.",
		"On the far bank Halwen lifts the bell. You let go at the same time."
	],
	[
		"The sea takes the silk away in long white skeins. Someone starts shovelling the bridge clear.",
		"By the time you reach the middle there's a path wide enough for two abreast.",
		"Lark: ‘When you get to Pell, give him a moment. He had to get up on that crutch.’",
		"You: ‘I'll give him till you tell me. Stand where I can see you.’",
		"She steps into the space at your left. For once nobody has to shuffle over."
	]
]
