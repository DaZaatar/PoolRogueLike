extends Node
## All game content lives here as plain data. Behaviour is in table_rules.gd / pool_sim.gd.

# Four inks on two papers. Nothing in the game uses another colour.
const PAPER := Color("ead9b8")
const CARD := Color("f6ebd2")
const INK := Color("1c1916")
const RED := Color("c4341f")
const GREEN := Color("2e6b52")
const DIM := Color("6f5f49")

const RARITY := {
	1: {"name": "Common", "color": INK, "weight": 60},
	2: {"name": "Uncommon", "color": GREEN, "weight": 30},
	3: {"name": "Rare", "color": RED, "weight": 10},
}

## Set so the 8 wakes after about 5 balls: one lucky shot should not clear an early table.
const DEBTS := [180, 280, 410, 570, 780, 1050, 1350, 1800, 2600]
const CIRCLES := ["Limbo", "Lust", "Gluttony", "Greed", "Wrath", "Heresy", "Violence", "Fraud", "Treachery"]
const ACTS := ["The Upstairs Room", "The Velvet Basement", "The Bottom"]

# --- Ball finishes -------------------------------------------------------------

const KINDS := {
	"plain": {"name": "Plain", "desc": "An honest ball. Rare, down here.", "icon": "", "rarity": 0, "price": 0},
	"gold": {"name": "Gold", "desc": "Pays [b]$2[/b] when potted.", "icon": "crown-coin", "rarity": 1, "price": 4},
	"iron": {"name": "Iron", "desc": "Heavy: ploughs through traffic. [b]+20[/b] points.", "icon": "anvil", "rarity": 1, "price": 4},
	"frost": {"name": "Frost", "desc": "Barely slows down. [b]+12[/b] points.", "icon": "snowflake-2", "rarity": 1, "price": 3},
	"rubber": {"name": "Rubber", "desc": "[b]+2[/b] mult for every cushion it touched on the way in.", "icon": "bouncing-spring", "rarity": 1, "price": 4},
	"lode": {"name": "Lodestone", "desc": "Rolling near a pocket, it bends toward it.", "icon": "magnet", "rarity": 2, "price": 6},
	"ember": {"name": "Ember", "desc": "Balls it touches catch fire: [b]+15[/b] points each when potted.", "icon": "fire", "rarity": 2, "price": 5},
	"bomb": {"name": "Powder", "desc": "Explodes the first time it is struck each table. [b]+10[/b] points.", "icon": "rolling-bomb", "rarity": 2, "price": 6},
	"twin": {"name": "Twin", "desc": "Splits in two the first time it is struck. Both score.", "icon": "two-shadows", "rarity": 2, "price": 7},
	"ghost": {"name": "Ghost", "desc": "Passes through every ball but the cue ball. [b]+2[/b] mult.", "icon": "ghost", "rarity": 2, "price": 5},
	"glass": {"name": "Glass", "desc": "[b]x2[/b] the shot. Struck too hard, it shatters after the shot, gone for good.", "icon": "cracked-glass", "rarity": 2, "price": 6},
	"echo": {"name": "Echo", "desc": "Scores [b]twice[/b].", "icon": "echo-ripples", "rarity": 3, "price": 8},
	"blood": {"name": "Blood", "desc": "[b]x3[/b] the shot. Potting it costs 1 extra stroke.", "icon": "blood", "rarity": 3, "price": 7},
}

# --- Charms --------------------------------------------------------------------

const CHARMS := {
	# Common
	"rabbit": {"name": "Rabbit's Foot", "desc": "Side pocket pots give [b]+3[/b] mult.", "icon": "rabbit", "r": 1},
	"corner": {"name": "Corner Office", "desc": "Corner pocket pots give [b]+10[/b] points.", "icon": "suitcase", "r": 1},
	"solids": {"name": "Solid Citizen", "desc": "Solids (1-7) give [b]+2[/b] mult.", "icon": "top-hat", "r": 1},
	"stripes": {"name": "Prison Stripes", "desc": "Stripes (9-15) give [b]+12[/b] points.", "icon": "prisoner", "r": 1},
	"seven": {"name": "Lucky Seven", "desc": "The 7 ball is worth [b]77[/b] points.", "icon": "clover", "r": 1},
	"moonshine": {"name": "Moonshine", "desc": "[b]+4[/b] mult. Your aim sways.", "icon": "brandy-bottle", "r": 1},
	"wind": {"name": "Second Wind", "desc": "[b]+2[/b] strokes per table.", "icon": "lungs", "r": 1},
	"tips": {"name": "Tip Jar", "desc": "Every 4th ball potted pays [b]$2[/b].", "icon": "porcelain-vase", "r": 1, "counter": true},
	"gloves": {"name": "Asbestos Gloves", "desc": "A miss halves your Heat instead of dousing it.", "icon": "gloves", "r": 1},
	"lens": {"name": "Jeweller's Eye", "desc": "Aim line is much longer. Long shots give [b]+2[/b] more mult.", "icon": "spyglass", "r": 1},
	"rail": {"name": "Rail Rider", "desc": "Bank shots give [b]+3[/b] more mult.", "icon": "bouncing-sword", "r": 1},
	"pardon": {"name": "Pardon Slip", "desc": "The first scratch on each table is forgiven.", "icon": "tied-scroll", "r": 1},
	"breaker": {"name": "Sledgehammer", "desc": "Balls potted on the break score [b]x4[/b].", "icon": "thor-hammer", "r": 1},
	"snakeoil": {"name": "Snake Oil", "desc": "Spin is stronger. Shots with spin give [b]+2[/b] mult.", "icon": "snake-bite", "r": 1},
	"bouncer": {"name": "The Bouncer", "desc": "Livelier cushions. Every cushion hit in a scoring shot gives [b]+2[/b] points.", "icon": "bouncing-spring", "r": 1},
	"tooth": {"name": "Loose Tooth", "desc": "The lowest ball on the table scores [b]+25[/b] points.", "icon": "tooth", "r": 1},
	"steady": {"name": "Steady Hand", "desc": "Shots under half power give [b]+2[/b] mult.", "icon": "hand-ok", "r": 1},
	"doorstop": {"name": "Doorstop", "desc": "Your first miss on each table costs no stroke.", "icon": "door", "r": 1},
	"hymn": {"name": "Hymn Sheet", "desc": "Potting a stripe after a solid, or a solid after a stripe, gives [b]+3[/b] mult.", "icon": "musical-notes", "r": 1},
	"rope": {"name": "Velvet Rope", "desc": "If the cue ball stops against a cushion, your next shot gets [b]+4[/b] mult.", "icon": "rope-coil", "r": 1},
	"fingers": {"name": "Crossed Fingers", "desc": "Debts are [b]10%[/b] lower.", "icon": "fingers-crossed", "r": 1},
	"exit": {"name": "Grand Exit", "desc": "Sink the 8 with a bank, kick, curve or jump and get [b]$6[/b].", "icon": "theater-curtains", "r": 1},
	"key": {"name": "Spare Key", "desc": "Start every boss table with a free random hex, if you have room for it.", "icon": "skeleton-key", "r": 1},
	# Uncommon
	"hothand": {"name": "Hot Hand", "desc": "Heat builds [b]twice[/b] as fast.", "icon": "burning-embers", "r": 2},
	"tail": {"name": "Devil's Tail", "desc": "[b]+1[/b] mult for every $4 you are holding, up to [b]+8[/b].", "icon": "devil-mask", "r": 2, "dyn": "tail"},
	"silver": {"name": "Silver Tongue", "desc": "Everything at the bar is [b]25%[/b] off.", "icon": "tongue", "r": 2},
	"watch": {"name": "Pocket Watch", "desc": "Your last 3 strokes score [b]x2[/b].", "icon": "pocket-watch", "r": 2},
	"digger": {"name": "Gravedigger", "desc": "Pockets are [b]18%[/b] wider.", "icon": "spade", "r": 2},
	"cat": {"name": "Black Cat", "desc": "Gains [b]+1[/b] mult for good every time you scratch.", "icon": "cat", "r": 2, "counter": true, "start": 1},
	"bones": {"name": "Bone Collector", "desc": "Gains [b]+1[/b] point per pot for every 4 balls potted.", "icon": "crossed-bones", "r": 2, "counter": true},
	"barrel": {"name": "Double Barrel", "desc": "Potting 2+ balls refunds [b]1 more[/b] stroke and gives [b]+3[/b] mult.", "icon": "reload-gun-barrel", "r": 2},
	"wire": {"name": "Live Wire", "desc": "Potting a ball jolts the nearest one toward a pocket, twice per shot. Not on the break.", "icon": "chain-lightning", "r": 2},
	"kick": {"name": "Mule Kick", "desc": "Kick shots (cushion first) score [b]x2[/b].", "icon": "horseshoe", "r": 2},
	"hearse": {"name": "The Hearse", "desc": "[b]+1[/b] mult for every 3 balls already gone from the table.", "icon": "coffin", "r": 2},
	"tour": {"name": "Grand Tour", "desc": "The first pot in each different pocket gives [b]+4[/b] mult.", "icon": "compass", "r": 2},
	"dice": {"name": "Loaded Dice", "desc": "[b]1 in 3[/b] scoring shots score [b]x2[/b].", "icon": "dice-six-faces-six", "r": 2},
	"purist": {"name": "The Purist", "desc": "Potting exactly one ball, with no tricks, scores [b]x1.75[/b].", "icon": "bullseye", "r": 2},
	"coat": {"name": "Moth-Eaten Coat", "desc": "[b]+3[/b] mult for each empty charm slot.", "icon": "pirate-coat", "r": 2, "dyn": "coat"},
	"tab": {"name": "The Tab", "desc": "You can go [b]$10[/b] into debt at the bar. While you owe, tables pay $1 less.", "icon": "beer-stein", "r": 2},
	"flower": {"name": "Wallflower", "desc": "A ball that hasn't moved since the break scores [b]x1.5[/b] when potted.", "icon": "rose", "r": 2},
	"domino": {"name": "Domino", "desc": "Combo shots score [b]x2[/b].", "icon": "domino-tiles", "r": 2},
	"stilts": {"name": "Stilts", "desc": "A raised cue hits at full power. Jumps give [b]+4[/b] more mult.", "icon": "frog", "r": 2},
	"corkscrew": {"name": "Corkscrew", "desc": "Curves bend further and score [b]x2[/b].", "icon": "corkscrew", "r": 2},
	"cinders": {"name": "Cinders", "desc": "When you lose Heat, your next scoring shot gets [b]+15[/b] points for each Heat lost.", "icon": "campfire", "r": 2},
	"goods": {"name": "Grave Goods", "desc": "[b]+1[/b] mult for every 2 balls in your rack with a finish.", "icon": "egyptian-urns", "r": 2, "dyn": "goods"},
	"skeleton": {"name": "Skeleton Crew", "desc": "[b]+2[/b] mult for every ball missing from your rack, up to [b]+8[/b].", "icon": "skeleton", "r": 2, "dyn": "skeleton"},
	"feet": {"name": "Cold Feet", "desc": "After a miss, your next scoring shot scores [b]x2[/b].", "icon": "morgue-feet", "r": 2},
	"leftovers": {"name": "Leftovers", "desc": "Carry up to [b]3[/b] unused strokes to the next table.", "icon": "meal", "r": 2},
	# Rare
	"flirt": {"name": "Flirt with Death", "desc": "Touch the 8 during a scoring shot: [b]x2.5[/b].", "icon": "lips", "r": 3},
	"mirror": {"name": "Cracked Mirror", "desc": "Copies the charm to its left.", "icon": "mirror-mirror", "r": 3},
	"contract": {"name": "Blood Contract", "desc": "Everything scores [b]x2[/b]. Costs a soul to sign.", "icon": "contract", "r": 3},
	"vampire": {"name": "Sommelier", "desc": "Beating a boss restores a soul. [b]+1[/b] mult per soul you have.", "icon": "vampire-dracula", "r": 3},
	"crown": {"name": "Paper Crown", "desc": "Heat never drops below [b]3[/b].", "icon": "crown", "r": 3},
	"organ": {"name": "Pipe Organ", "desc": "Every scoring shot in a row scores [b]x0.25[/b] more. Resets on a miss.", "icon": "pipe-organ", "r": 3, "dyn": "organ"},
	"leash": {"name": "The Leash", "desc": "Once per shot, [b]right-click[/b] while the balls roll to stop the cue ball dead.", "icon": "sitting-dog", "r": 3},
	"early": {"name": "Early Grave", "desc": "The 8 wakes at [b]70%[/b] of the debt. Leave before you've paid it all and the table pays no money.", "icon": "hasty-grave", "r": 3},
	"burnt": {"name": "Burnt Offering", "desc": "When you would lose your last soul, this burns up instead.", "icon": "candle-flame", "r": 3},
	"clean": {"name": "Clean Sheet", "desc": "[b]x0.2[/b] more for each table in a row with no scratch.", "icon": "broom", "r": 3, "counter": true},
	"edge": {"name": "House Edge", "desc": "Everything scores [b]x2.5[/b]. Every shot costs [b]$1[/b]. Does nothing when you're broke.", "icon": "house", "r": 3},
}
const CHARM_PRICE := {1: 5, 2: 7, 3: 10}

# --- Hexes: one-use, played while aiming ----------------------------------------

const HEXES := {
	"foresight": {"name": "Foresight", "desc": "See exactly where every ball will end up on this shot.", "icon": "all-seeing-eye", "price": 3},
	"hand": {"name": "Dead Man's Hand", "desc": "Pick up the cue ball and place it anywhere.", "icon": "skeletal-hand", "price": 3},
	"kick": {"name": "Kick the Table", "desc": "Jolts every ball at random. Pots still score.", "icon": "boot-kick", "price": 2},
	"graves": {"name": "Open Graves", "desc": "Pockets are half again as wide for this shot.", "icon": "tombstone", "price": 3},
	"dynamite": {"name": "Dynamite", "desc": "The next hard contact explodes.", "icon": "dynamite", "price": 2},
	"double": {"name": "Double or Nothing", "desc": "This shot scores x3. Miss, and lose 2 extra strokes.", "icon": "card-joker", "price": 3},
	"rewind": {"name": "Second Chance", "desc": "Undo your last shot completely.", "icon": "anticlockwise-rotation", "price": 4},
	"midas": {"name": "Midas Touch", "desc": "Two plain balls on the table turn to Gold, for good.", "icon": "hand-of-god", "price": 4},
	"siren": {"name": "Siren Song", "desc": "Balls rolling near pockets are drawn in this shot.", "icon": "mermaid", "price": 4},
	"flask": {"name": "Hip Flask", "desc": "+3 strokes.", "icon": "square-bottle", "price": 4},
}

# --- Cues (starting loadouts) -----------------------------------------------------

const CUES := {
	"house": {"name": "The House Cue", "desc": "Straight enough. Nobody will miss it.", "perk": "No surprises.",
		"color": INK, "wrap": RED, "power": 1.0, "spin": 1.0, "aim": 1.0, "souls": 3, "strokes": 0,
		"unlock": ""},
	"long": {"name": "Long Tom", "desc": "Carved from a church pew. Sees further than you do.", "perk": "Aim line twice as long. Starts with Foresight. -1 stroke.",
		"color": CARD, "wrap": INK, "power": 1.0, "spin": 1.0, "aim": 2.0, "souls": 3, "strokes": -1,
		"unlock": "Beat your first boss."},
	"viper": {"name": "The Viper", "desc": "It bites. Mostly the cloth.", "perk": "50% more spin. Bank and kick shots give +2 mult. Shorter aim line.",
		"color": GREEN, "wrap": INK, "power": 1.0, "spin": 1.5, "aim": 0.7, "souls": 3, "strokes": 0,
		"unlock": "Pot 60 balls in total."},
	"sledge": {"name": "Big Bertha", "desc": "Subtlety is for the living.", "perk": "15% more power. Starts with 2 Iron balls. Break pots score x1.5. -1 stroke.",
		"color": RED, "wrap": INK, "power": 1.15, "spin": 0.8, "aim": 0.8, "souls": 3, "strokes": -1,
		"unlock": "Pot 3 balls in one shot."},
	"bone": {"name": "The Femur", "desc": "Don't ask whose.", "perk": "Everything scores x1.5. You have only 1 soul.",
		"color": CARD, "wrap": RED, "power": 1.0, "spin": 1.0, "aim": 1.0, "souls": 1, "strokes": 0,
		"unlock": "Win your soul back once."},
}

# --- Tables --------------------------------------------------------------------------

const LAYOUTS := {
	"classic": {"name": "The Back Room", "desc": "A straight table. Enjoy it.", "icon": "pool-table-corner", "min": 0, "debt": 1.0, "cash": 0},
	"coffin": {"name": "The Coffin", "desc": "Short table, close walls.", "icon": "coffin", "min": 0, "debt": 1.12, "cash": 0},
	"ice": {"name": "The Icehouse", "desc": "Patches of ice. Balls glide straight over them.", "icon": "snowflake-1", "min": 0, "debt": 1.0, "cash": 1},
	"pinball": {"name": "The Arcade", "desc": "Live bumpers: +1 mult per bump on a potted ball.", "icon": "pinball-flipper", "min": 0, "debt": 1.15, "cash": 1},
	"pillars": {"name": "The Crypt", "desc": "Stone pillars stand in the way.", "icon": "ionic-column", "min": 0, "debt": 0.92, "cash": 2},
	"tar": {"name": "The Tar Pit", "desc": "Tar swallows speed.", "icon": "quicksand", "min": 1, "debt": 0.92, "cash": 2},
	"portals": {"name": "The Crossroads", "desc": "Two doors that lead to each other. +3 mult for potting through one.", "icon": "magic-portal", "min": 1, "debt": 1.1, "cash": 1},
	"mill": {"name": "The Mill", "desc": "An iron arm turns while the balls are rolling.", "icon": "windmill", "min": 3, "debt": 1.0, "cash": 2},
	"well": {"name": "The Drain", "desc": "Something under the table is pulling.", "icon": "whirlpool-shuriken", "min": 3, "debt": 1.0, "cash": 2},
	"crooked": {"name": "The Crooked House", "desc": "The floor slopes. Everything drifts.", "icon": "broken-wall", "min": 3, "debt": 0.95, "cash": 3},
}

const DOOR_MODS := {
	"none": {"name": "", "desc": ""},
	"rich": {"name": "High Roller", "desc": "Debt +30%. Pays $5 more."},
	"tight": {"name": "Tight Pockets", "desc": "Pockets 12% narrower. Pays $4 more."},
	"short": {"name": "Last Orders", "desc": "2 fewer strokes. Pays $4 more."},
	"cursed": {"name": "Charmed", "desc": "Debt +35%. The reward is always a charm."},
}

# What bosses say between tables is in story.gd; these are the remarks they make during play.
# --- Bosses ---------------------------------------------------------------------------

const BOSSES := {
	"shark": {"name": "Lefty Marlowe", "title": "The Shark", "act": 0, "portrait": "shark",
		"rule": "Before every shot he covers two pockets.",
		"good": ["Beginner's luck. Smells like chum.", "Hm. You've got teeth."],
		"bad": ["Blood in the water.", "Oh, that's embarrassing. I'm embarrassed."]},
	"widow": {"name": "Madame Recluse", "title": "The Widow", "act": 0, "portrait": "widow",
		"rule": "She spins three webs before every shot. They stop balls dead.",
		"good": ["How vigorous.", "Careful. I get attached."],
		"bad": ["Stuck already?", "Struggle a little more. It's flattering."]},
	"drunk": {"name": "Barnaby Tilt", "title": "The Drunk", "act": 1, "portrait": "drunk",
		"rule": "He leans on the table. The slope changes every shot.",
		"good": ["Which one of you did that?", "Good shot, both of you."],
		"bad": ["Ha! Hic. Ha!", "The floor did that. I saw it."]},
	"banker": {"name": "Mr. Percival Crane", "title": "The Banker", "act": 1, "portrait": "banker",
		"rule": "Interest: your debt grows 5% after every stroke.",
		"good": ["A partial payment. How quaint.", "Noted. In pencil."],
		"bad": ["That will accrue.", "Tick, tick, tick."]},
	"butcher": {"name": "Olga Cleave", "title": "The Butcher", "act": 1, "portrait": "butcher",
		"rule": "Miss, and she takes your highest ball off the table.",
		"good": ["Clean cut. I respect.", "Hmph. Lean."],
		"bad": ["CHOP.", "That one goes in the sausage."]},
	"undertaker": {"name": "Ezra Loam", "title": "The Undertaker", "act": 0, "portrait": "undertaker",
		"rule": "Every ball you pot leaves a headstone where it stood.",
		"good": ["A lovely service. Short.", "That one had a good innings."],
		"bad": ["I'll keep the shovel handy.", "No rush. I'm paid either way."]},
	"tailor": {"name": "Ansel Thimble", "title": "The Tailor", "act": 0, "portrait": "tailor",
		"rule": "He stitches a pocket tighter every time you use it.",
		"good": ["Mind the seam!", "Oh, that hung beautifully."],
		"bad": ["I'll let that one out for you. Once.", "Pins and needles, is it?"]},
	"auctioneer": {"name": "Gideon Crow", "title": "The Auctioneer", "act": 0, "portrait": "auctioneer",
		"rule": "The ball up for auction scores x2. Every other ball scores half.",
		"good": ["SOLD! To the corpse in the shirt!", "Do I hear more? I do hear more!"],
		"bad": ["Going... going... oh dear.", "No bids. Not one. Listen to that."]},
	"twins": {"name": "Dot and Dash Merriweather", "title": "The Twins", "act": 0, "portrait": "twins",
		"rule": "Two cue balls. You have to take turns with them.",
		"good": ["\"Mine did that.\" \"Mine did that!\"", "\"Do it again!\" \"With the other one!\""],
		"bad": ["\"That was your one.\" \"It was not.\"", "\"Missed!\" \"I said missed first!\""]},
	"hustler": {"name": "Ruby Vance", "title": "The Hustler", "act": 1, "portrait": "hustler",
		"rule": "Miss, and she takes a shot. What she pots goes on your debt.",
		"good": ["Well, look at you, sugar.", "I'll just stand here, then."],
		"bad": ["My turn, is it? If you insist.", "You shouldn't have. You really shouldn't have."]},
	"clockmaker": {"name": "Adelaide Tock", "title": "The Clockmaker", "act": 1, "portrait": "clockmaker",
		"rule": "You have 20 seconds for each shot. After that you lose a stroke.",
		"good": ["Prompt. How refreshing.", "And with time to spare."],
		"bad": ["That took you a while to get wrong.", "Tick, dear."]},
	"lamplighter": {"name": "Cornelius Wick", "title": "The Lamplighter", "act": 1, "portrait": "lamplighter",
		"rule": "He shutters the lamp. You see only what's near the cue ball.",
		"good": ["You heard that one, didn't you?", "Bravo. I assume it was a red one."],
		"bad": ["It was over there. No, there.", "I'd point, but you wouldn't see."]},
	"pickpocket": {"name": "Nimble Jack Pilch", "title": "The Pickpocket", "act": 1, "portrait": "pickpocket",
		"rule": "Every miss, he lifts the charm on your far right.",
		"good": ["Here, you dropped this. Sort of.", "All right, all right. Eyes everywhere."],
		"bad": ["Finders.", "You weren't using it."]},
	"you": {"name": "The One Who Missed", "title": "You", "act": 3, "portrait": "you",
		"rule": "It plays your shots back at you. What it pots goes on your debt.",
		"good": ["(It nods, before you do.)", "(It was already chalking up.)"],
		"bad": ["(It doesn't look.)", "(It knows that one.)"]},
	"scratch": {"name": "Old Scratch", "title": "The Devil Himself", "act": 2, "portrait": "scratch",
		"rule": "He cheats. The more you pay, the more he cheats.",
		"good": ["Oh, I like you. That's bad news for you.", "Enjoy it. I'm counting."],
		"bad": ["And there it is. The sound of forever.", "I could watch you miss for eternity. I've cleared my schedule."],
		"phase": ["", "My turn to help. The 8 looked bored over there.", "ENOUGH. Let's see you play it on a sinking ship."]},
}

const BARKEEP := [
	"What'll it be? We have everything except a way out.",
	"The cue ball always comes back up. You might not.",
	"Pay the debt first, THEN sink the eight. You'd be amazed who forgets.",
	"Banks, kicks, combos. He hates a show-off. So show off.",
	"Two balls in one shot buys you the stroke back. House rule.",
	"Break's free. Always has been. Hit it like it owes you.",
	"See that fella in the corner? Seventh year of 'one more game'.",
	"Glass balls want a gentle touch. Don't we all.",
	"I polished these myself. With what? Don't ask with what.",
	"Heat's only good till you miss. Same as anything.",
	"Never trust a table that's smiling.",
	"Ball in the way? Lift the cue and go over it. Or round it. Physics is a suggestion here.",
]

# --- Events: {text, options:[{label, effect, result}]} ------------------------------------

const EVENTS := {
	"stranger": {"name": "A Man With No Shadow", "icon": "cloak-dagger",
		"text": "He's at the end of the bar, and he already knows your name. \"I collect small things,\" he says. \"Luck. Years. Teeth.\"",
		"options": [
			{"label": "Sell him a year", "hint": "Lose 1 soul. Gain $18.", "fx": "soul_cash", "need": "souls2"},
			{"label": "Sell him some luck", "hint": "Lose a random charm. Gain a rare one.", "fx": "trade_charm", "need": "charm"},
			{"label": "Keep your teeth", "hint": "Leave.", "fx": "none"}]},
	"jukebox": {"name": "The Jukebox", "icon": "musical-notes",
		"text": "It's playing a song you wrote and never recorded. There's a coin slot, and a crack in the glass big enough for a hand.",
		"options": [
			{"label": "Put in a coin", "hint": "Pay $4. Gain 2 random hexes.", "fx": "hexes", "need": "cash4"},
			{"label": "Reach in", "hint": "Even odds: $12, or lose $6.", "fx": "gamble"},
			{"label": "Listen to the end", "hint": "+1 stroke on your next table.", "fx": "stroke"}]},
	"grave": {"name": "A Fresh Grave", "icon": "tombstone",
		"text": "The headstone has your handwriting on it. The shovel is still warm.",
		"options": [
			{"label": "Dig", "hint": "Gain a random charm. A random ball becomes Blood.", "fx": "dig"},
			{"label": "Bury a ball", "hint": "Remove your lowest ball from the rack for good. +$6.", "fx": "bury", "need": "rack8"},
			{"label": "Leave flowers", "hint": "Leave.", "fx": "none"}]},
	"furnace": {"name": "The Furnace", "icon": "furnace",
		"text": "A stoker with no face works the bellows. He holds out his tongs, politely.",
		"options": [
			{"label": "Offer two balls", "hint": "Two random balls become Ember.", "fx": "ember2"},
			{"label": "Offer some money", "hint": "Pay $6. A random ball becomes Echo.", "fx": "echo", "need": "cash6"},
			{"label": "Warm your hands", "hint": "Leave.", "fx": "none"}]},
	"mirror": {"name": "The Good Mirror", "icon": "mirror-mirror",
		"text": "In it, you're better at pool. You're also smiling, and you're not smiling.",
		"options": [
			{"label": "Shake hands", "hint": "Three random balls become Twin, Ghost and Glass.", "fx": "mirror3"},
			{"label": "Break it", "hint": "Gain $7. Your next table's debt is 15% higher.", "fx": "break"},
			{"label": "Look away", "hint": "Leave.", "fx": "none"}]},
	"confession": {"name": "The Confessional", "icon": "church",
		"text": "The screen slides open. \"Go on,\" says a voice very like your mother's. \"What did you do?\"",
		"options": [
			{"label": "Tell the truth", "hint": "Lose all your money. Gain 1 soul.", "fx": "confess", "need": "cash8"},
			{"label": "Lie beautifully", "hint": "Gain a random uncommon charm. Lose $5.", "fx": "lie", "need": "cash5"},
			{"label": "Say nothing", "hint": "Leave.", "fx": "none"}]},
}


func bb(s: String) -> String:
	return s.replace("[b]", "[color=#c4341f][b]").replace("[/b]", "[/b][/color]")


func charm_color(id: String) -> Color:
	return RARITY[CHARMS[id].r].color
