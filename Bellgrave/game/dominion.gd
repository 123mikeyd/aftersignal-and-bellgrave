extends RefCounted

# Row-major, x then z; both axes run from -400 to 400 in steps of 200.
const SITES = [
	# z = -400
	["The Knacker's Court", "Rimehart grew a tine for every horse left to freeze on this field. The grooms know them by touch."],
	["Fort Bridle", "The garrison nailed the spare bridles up so high that no widow could reach one to claim a horse."],
	["Gate to The Field of Arrears", "Orret left a gap two boys wide in the hedge of pikes behind your company."],
	["Madder Monastery", "The brothers dye their habits red so the wounded will let them come near a second time."],
	["The Wax Orchard", "Every spring the Crow Wyrm returns to brood on the helmets of a vanished regiment."],
	# z = -200
	["Port Gannet", "The tide brings in a boatload of boots each spring, laced together as the men tied them to bathe."],
	["Gate to Drowned Abbey of the Briar", "A line of thorns on the lintel marks the height of the water when Vey finished her sewing."],
	["Rye End Village", "Pell won the mill here at dice and lost it getting his crutch back."],
	["Fort Hasp", "The deserters inside have held the pass three winters longer than the men sent to hang them."],
	["Limekiln Monastery", "Each brother keeps a lock of hair for the day a mother comes to ask which pit."],
	# z = 0
	["Gate to Bell Bridge at World's End", "Under the first arch you hear the cook whistle for his dogs between strokes of Halwen's bell."],
	["Port Sallow", "A ferryman used his last plank to carry the sick ashore and went down standing at the tiller."],
	["Hearth Village", "All five roads meet at the long table where Lark once laid you out and went on eating with her free hand."],
	["Fort Thimble", "The women who sewed the royal banners hold the walls against the men who took the cloth on credit."],
	["Gate to Palace of Teeth", "Istra's old felt cap still hangs on the peg where the doorman made her leave it."],
	# z = 200
	["Rushlight Monastery", "Sister Linn taught the novices their letters from the names inside the company coats."],
	["Port Brinewife", "The salt wives keep a cradle swinging on the quay to fool the press gang into thinking every man a father."],
	["Harebell Village", "A cook here still stretches one hare to feed a company and spends the week pouring it away."],
	["Fort Gall", "The watch cuts a finger off each glove for every winter of back pay, and this year they stand barehanded."],
	["Pear Monastery", "The monks graft a branch for each stranger buried here so the poor may eat their fill at the year's mind."],
	# z = 400
	["The Sounding Pit", "Father Bloat promised to take the parish sickness into himself. He kept his word."],
	["Port Lastpenny", "Every coin that passes over the fish slabs bears the bite of a soldier testing his first day's pay."],
	["Gate to Salt Below", "The scales by the shaft weigh a man twice, once for the lift and once for the Tithe Worm."],
	["Coltsfoot Village", "The village children play at muster until one of the voices answering them is a man's."],
	["The Marrow Lists", "Molt sheds her iron skin here every winter. The royal foundry buys it by the ton."],
]

# Ascending settlement index. The route supplies the other settlement's name.
# Title, speaker, offer, relic errand, homecoming, speaker kind.
const CONTRACTS = [
	# 1
	["The Near Fore", "Jessa Flint", "I shod the grey that fell on you. She went lame on the march and I told the lad to ride her anyway.", "Touch the relic for the grey mare, then return to Jessa.", "There. I felt her take the weight off that foot at last.", 0],
	# 3
	["A Clean Sleeve", "Brother Olt", "A boy bled out while I looked for a clean sleeve to put under his cheek. Would you sit with him a moment?", "Touch the relic in the boy's stead and return to Olt.", "He had his cheek on my knee all the while. I remember now why I couldn't get up.", 2],
	# 5
	["Odd Boots", "Venn in Velvet", "A left boot sells for half a penny. A pair will fetch six. I cut the laces before the wives came down.", "Touch the relic for the parted pairs and return to Venn.", "My wife knew mine by the way I wore the heel. She looked all summer for the other one.", 1],
	# 7
	["The Short Acre", "Osric Chalk", "See that white strip on my map? I left it out of the levy. They buried me there when the count came up short.", "Touch the relic to mark the missing acre, then return to Osric.", "Wheat again. I can feel the plough turn just above my nose.", 5],
	# 8
	["A Good Miss", "Kit Longbow", "They gave me my brother's shirt to pin to the butt. Come the hanging, I could hit a rope at eighty paces.", "Touch the relic for the man on the rope and return to Kit.", "I cut him down clean. He'd joined up again by supper. That's the part I leave out in the alehouse.", 4],
	# 9
	["By the Braid", "Princess Edla", "I knew my nurse by the little brass fish in her braid. The brothers let me feel through a whole chest of hair.", "Touch the relic and return to Edla with the sound it makes.", "That little click against your buckle. She used to lean over me just so, to see if I was asleep.", 3],
	# 11
	["The Dry Crossing", "Noll Reed", "I drew a ford here before the rains. The captain paid for a fair copy and I hadn't the heart to spoil it.", "Touch the relic at the far end of the road and return to Noll.", "I've drawn the river over my grave. Will you hold the corner till it dries? My hand goes through.", 5],
	# 12
	["A Penny a Day", "Mara Bellows", "You brought me a bent penny for two rings. I got one round before your captain called you back. Still want the other?", "Touch the relic with your ring hand, then return to Mara.", "Hold still. You had more meat on you then. I'll take a little out and save the shaving for her.", 0],
	# 13
	["The Wrong Side", "Silk Tom", "I sold the seamstresses mourning cloth by the yard. Turn it over and there's the king's stag in gold.", "Touch the relic for the women under the stag and return to Tom.", "They've turned the flags inside out. See the black? That's my answer about coming home.", 1],
	# 15
	["Linn's Primer", "Brother Avel", "Linn made me unpick a dead man's name before I gave his coat away. I thought it a waste of good thread.", "Touch the relic for the coat's new owner and return to Avel.", "When the bell called, the little fellow slept right through it. I'll do the rest tonight.", 2],
	# 16
	["Rock the Cradle", "Bess Crow", "I put an arrow through the press man's palm. He had the warrant in it. My husband's mark was at the bottom.", "Touch the relic for a willing sailor and return to Bess.", "He'd signed with a cross. I taught him his letters myself. Fetch my bow down, love.", 4],
	# 17
	["The Queen's Portion", "Princess Yseld", "At table I knew Father was dead when they set the salt by my hand. I let them serve the next course.", "Touch the relic for the length of a grace and return to Yseld.", "I was twelve. It was the first time I'd ever had the breast of the bird.", 3],
	# 18
	["Thumb Money", "Greta Vice", "I made iron thumbs for the watch. A man can hold a spear with one. Try doing up your breeches.", "Touch the relic with an open hand and return to Greta.", "Feel that little hook I've put on the end. This morning my father dressed himself and went courting.", 0],
	# 19
	["Winter Pears", "Brother Sim", "My son lies under the barren tree. I told him there was no room here for a man who ran from battle.", "Touch the relic for a fugitive and return to Sim.", "One pear. Hard as a stone. He'd have eaten it green just to hear me scold.", 2],
	# 21
	["The King's Profile", "Dace of the Veil", "I bit the king's nose off a penny to make my girl laugh. Yesterday a fishwife gave it back in change.", "Touch the relic for the girl who spent it and return to Dace.", "She'd scratched a little mouth beneath the bite. All this way and I never thought to turn him over.", 1],
	# 23
	["Out of Bounds", "Hobb Fenn", "The children keep calling me in from the ditch. I drew the parish line myself. They can't bury me on that side.", "Touch the relic to witness the boundary and return to Hobb.", "Look where they've moved the stone. Six little bastards with a fence rail. I'm in the churchyard now.", 5]
]
