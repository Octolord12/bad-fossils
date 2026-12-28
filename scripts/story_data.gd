class_name StoryData
## Every word and every mission of the story. Change the writing here.
## Dino numbers match Tuning.DINOS: 0 raptor, 1 triceratops, 2 T. rex, 3 ankylosaurus.

# The four story characters' names, in species order.
const NAMES := ["Nib", "Marge", "Duke", "Walt"]

## Shown when you pick whose story to play.
const HOOKS := [
	"Small. Fast. Terrified the label will say \"juvenile, unidentified\".",
	"Three horns. Refuses to be posed next to a T. rex one more time.",
	"The star attraction, obviously. Please do not mention the arms.",
	"Has a shell, a club, and a wish that someone noticed he was nice.",
]

## What each dino says when a mission starts, one line per act opening and more.
const ACTS := [
	{title = "Act 1: Word Gets Out", card = "Museum card 1. \"We believe these animals had no idea what was coming.\""},
	{title = "Act 2: Posture Class", card = "Museum card 2. \"This pose was surely natural. Nobody practises a pose.\""},
	{title = "Act 3: Cold Storage", card = "Museum card 3. \"Some went north. Scholars assume they were lost.\""},
	{title = "Act 4: The Ash List", card = "Museum card 4. \"The volcano site shows signs of a great deal of shoving.\""},
	{title = "Act 5: The Last Day", card = "Museum card 5. \"The final layer. We still argue about what it means.\""},
]

## Where each dino has got to, told as the next act opens. ARC[act just finished][dino].
const ARC := [
	["Nib measured itself against a fern. Then against a taller fern. It did not help.", "Marge has started saying \"my exhibit\" out loud. Nobody has argued yet.", "Duke rehearsed a roar for the gift shop. It was, he felt, a very good roar.", "Walt asked three animals if they wanted to practise. Two bit him."],
	["\"I'm not small,\" Nib told the branch. \"I'm detailed.\"", "Marge can now hold the pose for a whole minute. She does not enjoy any of it.", "Duke caught his arms in a reflection, and was quiet for some time.", "Walt remembered everyone's favourite side. Nobody asked about his."],
	["Nib scratched its name in the ice. The ice melted. Nib wrote it smaller, somewhere else.", "Marge thought about the north, and who would stand next to her there. Nobody, was the plan.", "Duke asked the lake if he was still impressive. The lake cracked.", "Walt kept a golden bone for someone. He has not decided who."],
	["Nib stopped checking the list, and checked who was still standing.", "Marge shoved the old champion off the mountain, and then asked if he was all right.", "Duke let a small one hide under him from the ash. He will deny it.", "Walt has been hit by many things this week. He still says \"after you\"."],
]

# Each mission is one entry: act, name, arena (map), rival, computer skill (cpu), goal and its
# number (n), time limit in seconds, bonus stamp, and the talk before the fight.
## rival: which of the other three dinos (0, 1 or 2). goal: see Story.check().
## stamp: the bonus. say: the rival's line by their dino number. back: your answer by your dino number.
const MISSIONS := [
	# ---- Act 1, Tar Pit
	{act = 0, name = "The Announcement", map = 0, rival = 0, cpu = 0, goal = "duel", n = 0, time = 60, stamp = ["bones", 6],
		say = ["Big rock. Tonight-ish. So who's getting dug up?", "You saw the sky? Good. Stay out of my spot.", "News! I'm going to be a museum. All of it.", "Oh, hello. I heard we're all ending. Want to practise?"],
		back = ["Dug up? Like... with a LABEL?", "If there's a museum, I'm not standing by the toilets.", "A museum needs a centrepiece. Hello.", "I'd like that. Gently, if possible."]},
	{act = 0, name = "Bulk Up", map = 0, rival = 1, cpu = 0, goal = "grow", n = 9, time = 60, stamp = ["fast", 40],
		say = ["Little skeletons go in drawers. Did you know?", "Drawers. Thousands of drawers. Think about it.", "Small bones end up in a drawer marked 'misc'.", "I read the small ones get put in drawers. Sorry."],
		back = ["NOT THE DRAWER.", "Then I'd better eat.", "I am not a drawer animal.", "Oh dear. I'll have seconds."]},
	{act = 0, name = "Golden Opportunity", map = 0, rival = 2, cpu = 0, goal = "gold", n = 3, time = 60, stamp = ["dry", 50],
		say = ["Gold bones shine for sixty-six million years. Mine.", "Shiny bones get spotlights. Back off.", "Gold. Obviously for royalty.", "Those gold ones are pretty. Race you?"],
		back = ["Spotlight! Spotlight!", "Three of those and I get my own room.", "Gold matches my eyes.", "All right. No pushing. Some pushing."]},
	{act = 0, name = "Rehearsal Fight", map = 0, rival = 0, cpu = 0, goal = "throws", n = 4, time = 60, stamp = ["bones", 5],
		say = ["Museums love a dramatic mid-throw pose.", "Throw something. Visitors like action.", "Let's see your throwing arm. I'll wait.", "You can throw your own bones. It's strange but true."],
		back = ["I can be dramatic!", "Fine. Duck.", "My arms are... PERFECTLY adequate.", "I've got a few spare, I think."]},
	{act = 0, name = "The Sign-Up Sheet", map = 0, rival = 2, cpu = 0, goal = "keep", n = 5, time = 45, stamp = ["dry", 50],
		say = ["I wrote my name on a rock. That's a reservation.", "There's a queue for immortality. I'm the front.", "I don't sign things. Things are signed about me.", "I made a list so everyone gets a turn."],
		back = ["You spelled it with a backwards N. Still counts?", "Where does the queue start? Behind me.", "Sign here: D, U, K, E. Big letters.", "Put me at the bottom. No, the middle."]},
	{act = 0, name = "Practice Bones", map = 0, rival = 0, cpu = 1, goal = "collect", n = 10, time = 60, stamp = ["fast", 45],
		say = ["A complete skeleton has ALL its bones. Got yours?", "Museums count. Short one bone, you go in storage.", "I've got two hundred bones. All excellent.", "I lost a toe once. I still think about it."],
		back = ["I'll bring extras!", "I count twice. Start the clock.", "Count mine. Take your time.", "We'll find you a new one."]},
	{act = 0, name = "Stage Fright", map = 0, rival = 1, cpu = 1, goal = "survive", n = 40, time = 40, stamp = ["bones", 4],
		say = ["Stay on your feet. Fossils that fall over look silly.", "The mud's lively today. Try not to embarrass us.", "Watch and learn how one stands near tar.", "I'm nervous. Are you nervous?"],
		back = ["Silly is better than a drawer. Barely.", "Worry about your own feet.", "Watch and learn how one is adored.", "A bit. Don't tell anyone."]},
	{act = 0, name = "Claiming the Pit", map = 0, rival = 1, cpu = 1, rounds = 2, goal = "duel", n = 0, time = 60, stamp = ["bones", 8],
		say = ["Best tar for miles. Preserves everything. I'm taking it.", "This pit is reserved. By me. Since just now.", "Premium tar. You couldn't afford it.", "I don't want to fight over mud, but it IS very good mud."],
		back = ["Name one reason it's yours. I was here first-ish.", "Then un-reserve it.", "I invented this tar.", "It really is lovely mud. Sorry in advance."]},
	# ---- Act 2, Jungle
	{act = 1, name = "Balance", map = 3, rival = 2, cpu = 1, goal = "keep", n = 5, time = 45, stamp = ["dry", 50],
		say = ["Lesson one: stay upright on something that moves.", "Posture! On the branch! Now!", "A star never wobbles. Watch me not wobble.", "These branches sway. I feel a bit sick."],
		back = ["I was born wobbly!", "I have four legs. I'm fine.", "I never wobble. I sway, royally.", "I'll stand very still and hope."]},
	{act = 1, name = "The Rude Pose", map = 3, rival = 0, cpu = 1, goal = "duel", n = 0, time = 60, stamp = ["fast", 35],
		say = ["They're going to pose us fighting anyway.", "Museums love a fight. Give them one.", "In the diorama, I'm winning. Just so you know.", "Someone will pose us fighting even if we just hug."],
		back = ["Then I'm posed winning.", "Fine. But I pick the angle.", "In MY diorama you're a rug.", "Then let's make it a good one."]},
	{act = 1, name = "Arm Day", map = 3, rival = 1, cpu = 1, goal = "throws", n = 5, time = 60, stamp = ["bones", 6],
		say = ["Five good throws. Or you're an 'incomplete specimen'.", "Again! Throw like the future is watching.", "Do as I say, not as my arms do.", "Would it help if I stood still? I can't. Sorry."],
		back = ["Incomplete?! I'm ALL here!", "The future can watch this.", "My arms are a sensitive topic, coach.", "No, that's fair."]},
	{act = 1, name = "Snack Recital", map = 3, rival = 2, cpu = 1, goal = "collect", n = 12, time = 60, stamp = ["fast", 45],
		say = ["Twelve bones off the branches. Before I get them.", "Grab what you can. I certainly will.", "A real star eats mid-performance.", "There's plenty for both. Well. There's some."],
		back = ["Mine mine mine.", "Out of my way, then.", "Catering! Finally.", "I'll try to save you one."]},
	{act = 1, name = "Smile for Eternity", map = 3, rival = 1, cpu = 1, goal = "gold", n = 3, time = 60, stamp = ["bones", 6],
		say = ["Gold catches the light. You want light on your face.", "Three golds and you get the pose on the poster.", "The poster is me. It has always been me.", "Would you like to be on the poster together?"],
		back = ["Which side is my good side? Both? Gold.", "A poster. In the lobby. Mine.", "Over my gorgeous bones.", "Yes. You can stand in front."]},
	{act = 1, name = "Heavy Homework", map = 3, rival = 2, cpu = 1, goal = "grow", n = 11, time = 60, stamp = ["fast", 45],
		say = ["Presence, darling. Presence is mostly weight.", "Eleven bones. Fill the frame.", "I fill a frame. Then the next frame.", "I could share my lunch. After we fight for it."],
		back = ["I'm going to be SO present.", "I fill it just fine. Watch me overflow it.", "Make it a mural.", "That's the nicest threat I've heard."]},
	{act = 1, name = "Swaying Recital", map = 3, rival = 0, cpu = 1, goal = "throws", n = 4, time = 60, stamp = ["dry", 50],
		say = ["Throwing from a moving branch. Very advanced.", "Hit me four times. Gravity is not an excuse.", "If you miss, I'll describe it to the scholars.", "The branch keeps moving. I'm not doing it."],
		back = ["Advanced is my middle name! I don't have one.", "It never was.", "Describe THIS.", "It's all right. I'll allow for wind."]},
	{act = 1, name = "Dress Rehearsal", map = 3, rival = 0, cpu = 2, rounds = 2, goal = "duel", n = 0, time = 60, stamp = ["bones", 7],
		say = ["Last class. Beat me and you graduate to 'exhibit'.", "Show me the pose. The real one.", "Understudies must be crushed. Theatre rules.", "I've enjoyed class. I'm going to try hard now."],
		back = ["Exhibit Nib! I like it!", "Head down. Horns forward. Like so.", "I have never been an understudy in my life.", "Me too. That's what friends are for."]},
	# ---- Act 3, Ice Lake
	{act = 2, name = "The Frozen Option", map = 2, rival = 1, cpu = 1, goal = "duel", n = 0, time = 60, stamp = ["dry", 50],
		say = ["Skip the tar. Ice keeps your SKIN.", "Frozen whole. With eyebrows. Think about it.", "Frozen solid. Perfect complexion forever.", "I came to see the ice. It's very pretty and very cold."],
		back = ["Skin AND a label? Out of the way!", "I do have nice eyebrows.", "My public deserves my complexion.", "I brought nothing warm."]},
	{act = 2, name = "Thin Ice", map = 2, rival = 2, cpu = 1, goal = "survive", n = 45, time = 45, stamp = ["bones", 4],
		say = ["Every step cracks it. So stop stepping!", "If it breaks, it's your fault.", "Ice should hold royalty. It's treason if not.", "Don't look down. I looked down."],
		back = ["I weigh nothing! Mostly!", "I weigh a normal amount for me.", "I'll have this lake arrested.", "Small steps. Small steps."]},
	{act = 2, name = "Cold Calories", map = 2, rival = 0, cpu = 1, goal = "grow", n = 10, time = 60, stamp = ["fast", 45],
		say = ["Winter weight. It's not optional.", "Ten bones. You need insulation.", "I'm big-boned. Catch up.", "You look chilly. Eat something."],
		back = ["Chonk mode. Engaged.", "I am already insulated. More.", "Nobody's bigger-boned than me.", "That's kind of you."]},
	{act = 2, name = "Gold Under Ice", map = 2, rival = 1, cpu = 2, goal = "gold", n = 3, time = 60, stamp = ["bones", 7],
		say = ["Golden bones, frozen fresh. Hands off.", "Three golds and the future builds you a wing.", "Those are crown jewels. My crown.", "Oh! Sparkly. I might actually want one."],
		back = ["A whole WING?", "I'll take the east wing.", "You don't even own a crown.", "Want them. Go on then."]},
	{act = 2, name = "The Cold Queue", map = 2, rival = 0, cpu = 1, goal = "keep", n = 6, time = 45, stamp = ["dry", 40],
		say = ["Freeze on an empty stomach and you look sad forever.", "Keep your weight. It's your face for eternity.", "I refuse to be preserved looking peckish.", "Hold on to what you've got. It's chilly."],
		back = ["I'm not being sad forever!", "I've never looked sad. Stern, yes.", "Nor me. Hands off my middle.", "I'm trying. Stop bumping."]},
	{act = 2, name = "Slip Contest", map = 2, rival = 1, cpu = 2, goal = "throws", n = 4, time = 60, stamp = ["bones", 5],
		say = ["Nobody can dodge on ice. Nobody.", "You'll fall before you hit me.", "I glide. It's intentional. Mostly.", "I keep sliding into you. Sorry."],
		back = ["Then you can't dodge THIS.", "I don't fall. I lie down with force.", "Nothing about that was intentional.", "Slide this way. I'm ready."]},
	{act = 2, name = "Larder Raid", map = 2, rival = 2, cpu = 2, goal = "collect", n = 13, time = 60, stamp = ["fast", 50],
		say = ["The ice keeps bones fresh. Finders keepers.", "Stock up. It's a long sixty-six million years.", "The royal pantry. You may look.", "I was saving these for everyone."],
		back = ["Then I'm finding ALL of them.", "A sensible dino packs ahead.", "I may also take.", "Save them faster."]},
	{act = 2, name = "The Thaw Problem", map = 2, rival = 2, cpu = 2, rounds = 2, goal = "duel", n = 0, time = 60, stamp = ["fast", 40],
		say = ["Bad news. Ice melts. Only one of us fits the last glacier.", "It's thawing. One slot left. Mine.", "The last glacier has room for one icon.", "I don't think the ice will last. Fight anyway?"],
		back = ["If it melts, what's it for?!", "Then I'll take it and complain later.", "One icon. Present.", "Anyway. Yes. Anyway."]},
	# ---- Act 4, Volcano
	{act = 3, name = "Ash Auditions", map = 1, rival = 0, cpu = 1, goal = "survive", n = 45, time = 45, stamp = ["bones", 5],
		say = ["Ash makes a perfect mould. Stand still and pose!", "Dodge the rocks, keep your shape.", "Volcanic lighting. My best side.", "It's raining fire. Is this a good idea?"],
		back = ["I can't stand still! There's FIRE!", "A flat exhibit is no exhibit.", "All my sides are best.", "No. Stay close to me."]},
	{act = 3, name = "Hot Heads", map = 1, rival = 1, cpu = 2, rounds = 2, goal = "duel", n = 0, time = 60, stamp = ["bones", 7],
		say = ["Everyone's here. The list is short. You're not on it.", "I've been shoved all week. Your turn.", "I'm the headline. You're the small print.", "Everyone's so cross lately. Are you all right?"],
		back = ["I'm on it now. In biro.", "Shove, then. See what happens.", "Small print?! You're a footnote.", "Not really. Let's get it over with."]},
	{act = 3, name = "Grab and Go", map = 1, rival = 2, cpu = 2, goal = "collect", n = 14, time = 60, stamp = ["fast", 50],
		say = ["The lava's taking all the bones. Grab fast!", "Fourteen. Before the mountain eats them.", "Collect my things. No, YOUR things. Mine.", "If we lose them nobody gets remembered. Quick."],
		back = ["Zoom!", "On it. Move.", "Finders keepers, royally.", "I'll keep yours safe. Some of yours."]},
	{act = 3, name = "The Long Arm", map = 1, rival = 0, cpu = 2, goal = "throws", n = 5, time = 60, stamp = ["bones", 6],
		say = ["Knock me off the list, if you can reach.", "From there? You'll never hit me.", "Ha! Long range is for small arms. Wait.", "You've been practising. I can tell."],
		back = ["Incoming!", "Watch me.", "Say one more word about arms.", "Every day. Well. Twice."]},
	{act = 3, name = "Cinder Catwalk", map = 1, rival = 2, cpu = 2, goal = "keep", n = 6, time = 50, stamp = ["dry", 40],
		say = ["Walk the rocks. Look expensive.", "No whimpering on the runway.", "This is how a headline walks.", "The ground is coming apart. Hold my tail?"],
		back = ["Expensive! I'm a limited edition!", "I have never whimpered in my life.", "Out of my light, small print.", "Always."]},
	{act = 3, name = "Volcano Vault", map = 1, rival = 0, cpu = 2, goal = "gold", n = 3, time = 60, stamp = ["bones", 7],
		say = ["Gold that survives lava is gold that survives anything.", "Three of them. Then we'll talk about your place.", "The mountain is offering me jewellery.", "I wanted to give you one. Then you shoved me."],
		back = ["I'll survive anything too. Watch.", "I know my place. It's in front.", "It has taste. Not yours.", "Sorry. I'll earn it back."]},
	{act = 3, name = "Last Orders", map = 1, rival = 1, cpu = 2, goal = "grow", n = 11, time = 60, stamp = ["fast", 40],
		say = ["The ash is falling. Eat now or be a thin fossil.", "No time for manners. Bulk up.", "A king should be seen from the back row.", "Everyone's eating like it's the end. Oh."],
		back = ["Thin fossils snap! Chomp!", "I never had time for them.", "From the back row of the next city.", "Come on. Eat something with me."]},
	{act = 3, name = "The Old Champion", map = 1, rival = 1, cpu = 1, goal = "boss", n = 4, time = 60, stamp = ["fast", 45],
		say = ["I've survived three extinctions. The spot is MINE.", "I've grown for a hundred years. Move me.", "Meet the previous headline act.", "I'm enormous now. I didn't mean to be. I'm sorry."],
		back = ["You're the size of a WING.", "Bigger means a longer way down.", "Retire, grandpa.", "That's all right. We'll manage."]},
	# ---- Act 5, the last day
	{act = 4, name = "Red Sky", map = 0, rival = 2, cpu = 2, rounds = 2, goal = "duel", n = 0, time = 60, stamp = ["bones", 8],
		say = ["Last day. No more practising.", "Look up. Then look at me.", "Even the sky wants to see me.", "It's very big now, isn't it?"],
		back = ["I'm not scared. I'm a bit scared.", "Looking. Charging.", "It's here for MY finale.", "Very. Stand by me after this."]},
	{act = 4, name = "Everything Shakes", map = 1, rival = 0, cpu = 2, goal = "survive", n = 50, time = 50, stamp = ["bones", 6],
		say = ["If you go early you miss your own ending.", "Hold on till the end. Properly.", "A star never leaves before the curtain.", "Please don't go before it's time."],
		back = ["Still here!", "I'm not going anywhere.", "Curtain, hold for me.", "I won't."]},
	{act = 4, name = "The Last Argument", map = 2, rival = 1, cpu = 2, rounds = 2, goal = "duel", n = 0, time = 60, stamp = ["fast", 40],
		say = ["One more. So we know who was best.", "Settle it. Then we're done.", "Final bow. One of us takes it.", "I don't care who wins. I'd just like one more game."],
		back = ["Best small one in history!", "Settled, coming up.", "I'll take the bow, thanks.", "Me too, honestly."]},
	{act = 4, name = "No Refunds", map = 2, rival = 0, cpu = 2, goal = "keep", n = 7, time = 50, stamp = ["dry", 30],
		say = ["What you weigh now is what they dig up.", "Whatever you lose today, you lose forever.", "I intend to arrive complete.", "I don't want either of us to go in pieces."],
		back = ["Then I'm not losing a THING.", "Forever is a long time to be missing a rib.", "Complete, and insufferable.", "We won't."]},
	{act = 4, name = "Sky Gold", map = 0, rival = 1, cpu = 2, goal = "gold", n = 3, time = 60, stamp = ["fast", 45],
		say = ["The last golden bones anyone will ever grab.", "One more spotlight. Winner takes it.", "My final jewels. Step aside.", "Look, they're falling like little lamps."],
		back = ["The LAST ones? Out of the way!", "I'll take it without saying sorry.", "You've had sixty million spotlights. Nearly.", "Catch one for me. Or I will."]},
	{act = 4, name = "The Long Goodbye", map = 3, rival = 2, cpu = 2, goal = "throws", n = 5, time = 60, stamp = ["bones", 6],
		say = ["Throw me something to remember you by.", "Five good hits. Make them count.", "You may pelt royalty. This once.", "Is this goodbye? Can it be a game instead?"],
		back = ["Remember THIS!", "They all count now.", "I've wanted this all week.", "It's a game. Heads up."]},
	{act = 4, name = "King of Nothing", map = 3, rival = 2, cpu = 1, goal = "boss", n = 4, time = 60, stamp = ["bones", 8],
		say = ["I ate everything. There's nothing left but the title.", "Too big to sink. Too big to stop.", "Behold: more me than ever.", "I kept eating so I wouldn't think about it."],
		back = ["Then you can think about me!", "Nothing's too big to sink.", "That is TOO much me. Even for me.", "Come here. Think about it with me."]},
	{act = 4, name = "Walk In", map = 0, rival = 0, cpu = 0, goal = "sink", n = 9, time = 60, stamp = ["bones", 12],
		say = ["No more fighting. Get your best bones. I'll wait in the tar.", "Gather yourself up. Then we go down properly.", "Even a star needs company for the last scene.", "I'll be here. Get what you want to keep, then come in."],
		back = ["The thing we ran from all week...", "Nine bones. Then in. No fuss.", "...Save me a good spot.", "Coming. Don't start without me."]},
]

## The museum card at the very end, by dino.
const ENDINGS := [
	"Specimen: a small raptor. Not a juvenile. Fully grown, and very brave for its size. It has a name. It is Nib.",
	"Specimen: a Triceratops, shown alone, mid-charge, well away from any T. rex. Visitors say she looks pleased.",
	"Specimen: the largest hall's centrepiece. The arms are tiny. Children love them more than anything else. It is Duke.",
	"Specimen: an Ankylosaurus, found lying close beside a friend. Scholars think he may simply have been kind.",
]
