class_name Story
## Everything people say, and what they remember about you between runs.
##
## The spine: nobody tells you how you died. Everyone you play was in the room that night, and each
## win gives back a piece of it. Old Scratch sat you down opposite a child, loser stays. You had the
## 8 straight in, and you missed it on purpose.
##
## meet[n]: the nth meeting (the last entry repeats). ask: a question on the first meeting; the
## answer comes back as again[answer]. won/lost: how they open next time, after you beat them or
## they beat you. win[n]: the nth time you beat them. gives[n]: what you remember afterwards.

const BOSS := {
	"shark": {
		"meet": [
			["Name's Lefty. On account of what's left of the last fella.", "No, that's a joke. It's on account of the hand.", "You're new. I'd remember you. I remember everybody I ever robbed."],
			["I been thinking about that break of yours. I've seen that break.", "Must've watched it a hundred times, and I can't place it. Isn't that funny?", "It isn't funny. Rack 'em."],
			["All right. I know where I know you from. I knew the first night.", "I used to drive you. Town to town. You'd play, I'd hold the money.", "Half of it, anyway. You never counted. That always bothered me."],
			["Sit down. I saved you the good chalk.", "I still cover two pockets. House rules. But I'll tell you something, I don't enjoy it like I did."]],
		"ask": {"do": "He holds out the hook for you to shake.", "a": "Shake it", "b": "Look at it",
			"ra": "Huh. Firm. Most folks pat it like a strange dog.", "rb": "Smart. Never shake anything you can't count the fingers on."},
		"again": {"a": "Well, well. The one who shook the hook.", "b": "Still counting my fingers? Still short."},
		"won": "I told everybody you got lucky. Nobody bought it. Neither did I.",
		"lost": "You look better than last time. Last time you looked robbed.",
		"win": [
			["Take your winnings. I'll be circling.", "You know you whistle when you're ahead? Same tune every time.", "You used to do it in the car."],
			["The night you died. I was meant to be in that chair.", "I owed him a game, so I told him I knew somebody better. He said he'd give me my hand back.", "Look at it. That's what his word's worth. Mine too, I guess.", "I cover the pockets so I don't have to watch anything go in."],
			["Go on down. Tell him Lefty says...", "No. Don't tell him anything. Tell him I'm on my break."]],
		"beat": "I'd say no hard feelings, but I got a few left over. Here, have one.",
		"retry": "Again? You always did stay one game too long.",
		"death": "Lefty puts your cue back on the rack himself. \"Same time tomorrow,\" he says, to the floor. He can't look at you. He never says why.",
		"gives": ["There was a car, and Lefty drove it. You played and he held the money. You whistled one tune the whole way.",
			"Lefty gave you up. He owed Old Scratch a game, and he sent you instead."]},
	"widow": {
		"meet": [
			["Eight husbands, darling. Eight balls. Do you see a pattern?", "They all played him for me, one after another. I never asked them to.", "I never asked them not to."],
			["One was vain. Two was drunk. Three was both. Four to seven I can't tell apart, and I was there.", "Eight wasn't taken. Eight left.", "You can bury the ones who are taken. What do you do with one who leaves?"],
			["You've been drinking upstairs. I can smell the bar on you.", "Does he still polish that one glass? It was a wedding present. There were two."],
			["There you are. I've kept your chair out of the webs.", "I used to spin to catch things. Now I think I only like the company to stay put."]],
		"ask": {"do": "She holds out a cigarette and waits.", "a": "Light it", "b": "Ask about the eighth",
			"ra": "Thank you. So few people see what a woman's waiting for.", "rb": "Everybody asks about the first. Nobody asks about the eighth. Sit down, before I start liking you."},
		"again": {"a": "Ah. My light has come back.", "b": "The one who asks about the eighth."},
		"won": "You left last time without saying goodbye. I kept your place anyway.",
		"lost": "I had you wrapped up so nicely last time, and here you are, all undone.",
		"win": [
			["Go, then. They always go.", "You don't look back when you leave a room. You didn't that night, either.", "The little one did."],
			["It was your coat, you know. The little one's. It came down past the knees.", "You took it off before the game and put it round them, and you did up every button.", "I've had eight husbands, and I never saw anyone do that as if it were nothing.", "That's when I knew you weren't planning to need it."],
			["Leave the door open, would you?", "Somebody might come through it. He might even bring the glass."]],
		"beat": "Don't thrash. It only makes the next one stick. Leave a soul on your way out, there's a dear.",
		"retry": "Back in the web? People will say you like it.",
		"death": "Madame Recluse folds your sleeves across your chest, neatly. She has had practice. \"This one looked back,\" she tells nobody, pleased.",
		"gives": ["There was a kid in the room that night. They kept looking back at you.",
			"The kid was wearing your coat. You did up the buttons yourself, before the game."]},
	"drunk": {
		"meet": [
			["Is it me or is the room... no. It's the room.", "I was a referee, you know. Straightest eye in the business. I could see a ball think.", "Then I saw one I didn't like."],
			["You want to know why I lean? If I stand up straight, I can see it.", "One ball. One pocket. Clear as you like, every time I shut my eyes.", "So I lean, and it rolls off somewhere else."],
			["I've not had one today. Look at that. Steady as a rock.", "Don't look at the other hand.", "Ask me what I saw. No, beat me first. I'm more honest when I've lost."],
			["Ah! It's you, and only one of you!", "I've been trying out standing up. It's very tall up here. The table still slopes, mind. Can't fix everything."]],
		"ask": {"do": "He slides the bottle across to you.", "a": "Take a drink", "b": "Pour it out",
			"ra": "There you go! Notes of pear. Notes of regret.", "rb": "That's... that's what my wife used to do. Good for her. Good for you. Damn."},
		"again": {"a": "My drinking friend! And your friend! Who's your friend?", "b": "I brought a spare bottle this time, so don't go getting ideas."},
		"won": "You beat me last time. I think. Somebody did, and I was very proud of them.",
		"lost": "Did I beat you last time? I am sorry. I've been told I was insufferable.",
		"win": [
			["You win. You all win. Goodnight, everybody.", "It was straight in. That's what I can't drink off the table.", "Your last shot. A foot from the pocket, and straight in."],
			["I was the referee. That night. I was three feet away and stone sober, and I was watching your hands.", "You shut your eyes. You moved the tip a quarter of an inch. You missed it perfectly.", "He asked me, was that a fair loss? And I said it was.", "I've made ten thousand calls. That's the only lie."],
			["Fair win!", "I'd swear to it. I'd swear to that one anywhere."]],
		"beat": "I won? Oh, no. Don't let me win, I've nowhere to put it. Sorry about the soul.",
		"retry": "Didn't we just... no? Yes? Lovely to see you either way.",
		"death": "Barnaby takes his hat off, both times he reaches for it. \"Fair loss,\" he says. Then he sits down on the floor and says it again, until it sounds wrong.",
		"gives": ["Your last shot was the 8, a foot from the pocket, straight in. You didn't make it.",
			"You missed on purpose. Barnaby was the referee. He saw it, and he called it fair."]},
	"banker": {
		"meet": [
			["Compound interest is the only honest thing in Hell.", "I keep the book. Every name, every sum. It has never once been wrong.", "You are on page nine hundred and four. Please don't touch the page."],
			["I have been looking at page nine hundred and four.", "There is a correction on it. In ink. I do not make corrections.", "Kindly lose, so that I can stop thinking about it."],
			["I have kept this book for three hundred years, and I have something to confess. It doesn't balance.", "You paid a debt that you did not owe. It is pure profit.", "I can't sleep."],
			["Good evening. I've had them bring the comfortable chair. I have entered it under sundries.", "The interest stands, naturally. One must have something to hold on to."]],
		"ask": {"do": "He rests one hand flat on the ledger.", "a": "Ask to see your page", "b": "Say you'll pay",
			"ra": "Certainly not. There is a smudge on it. I am having the smudge looked into.", "rb": "They all say that. You said it once before, in exactly that voice."},
		"again": {"a": "You asked to see the page. I looked at it myself. I rather wish I hadn't.", "b": "You said that you would pay. I made a note of it. I have reread the note."},
		"won": "You cleared your account last time. I had to buy a new pen for the occasion.",
		"lost": "Your previous visit was most profitable. I took no pleasure in it. I checked.",
		"win": [
			["Paid in full? I shall need to lie down.", "One moment. Page nine hundred and four. The smudge.", "It isn't a smudge. There is another name underneath yours."],
			["Here. Look, then. Quickly.", "The first name is in a child's hand. They signed up for a game. Nobody had told them it was real.", "He sat the two of you down across from each other. One debt, one chair. Whoever lost would stay.", "And this is yours on top. Same night, same pen. You signed before the last shot."],
			["Balanced, to the penny.", "I find I don't care for it as much as I expected. Do come again."]],
		"beat": "One soul, received with thanks. I've written you a receipt. You won't be needing it.",
		"retry": "Welcome back. You'll find that your position has not improved.",
		"death": "Mr. Crane rules a line under your name with great care. Then he sits for a long time without turning the page.",
		"gives": ["The debt was never yours. There's another name under yours in the ledger.",
			"Old Scratch made you play the kid, and the loser had to stay. You signed your name over theirs before the last shot."]},
	"butcher": {
		"meet": [
			["You miss, I chop. Simple shop.", "I collect for him. Hands, mostly. I did the shark's. He cried, I cried, we had soup.", "Don't be sloppy, and you keep everything you came with."],
			["Nine hundred years I collect. Never late. Never sorry. Never once came back with an empty bag.", "Once.", "Once I came back with an empty bag."],
			["He still docks my pay for that bag.", "I would do it again. I would do it with a brass band.", "You didn't hear this. Chop chop."],
			["You're thin. You're dead, I know. Still thin.", "We play, then you eat. If you miss, I still chop. It's not personal, it's a shop."]],
		"ask": {"do": "She pushes a sausage across the counter.", "a": "Eat it", "b": "Ask what's in it",
			"ra": "Ha! Nobody ever eats it! It's turnip. I'm a pig. What did you think it was?", "rb": "Turnip. I'm a pig. What did you think was in it?"},
		"again": {"a": "My good eater! I made more.", "b": "It's still turnip. I wrote down the recipe, since you worry."},
		"won": "Last time you played clean. I told everybody. They said, Olga, you're smiling. I said, no.",
		"lost": "Last time was a mess. I had to mop. Better today, yes?",
		"win": [
			["Fine. No meat today.", "I went to a house once, after a game. He sent me for a small one. The small one had won, fair, but he sends me anyway. He's like this.", "I stood outside that door a long time."],
			["The small one opened it. Big coat, buttoned up to the chin.", "I said, I'm here about the game. And the small one says, \"I won. But my friend's still in there. When are they coming home?\"", "What do you say to that? I'm a butcher.", "So I came back with an empty bag, and I walked slow."],
			["Go. Shoo.", "Somebody's waiting up for you."]],
		"beat": "Chop. There. One soul, clean cut. You want it wrapped?",
		"retry": "Again! Good. Pick up your feet, I just mopped.",
		"death": "Olga wipes the cleaver and hangs up her apron early. \"Not that one,\" she says to the next in line, who hadn't asked. \"That one we do properly.\"",
		"gives": ["The kid won. Old Scratch sent Olga after them anyway, and she stood outside the door a long time.",
			"The kid got home. They told Olga they'd won, and asked when you were coming back."]},
	"scratch": {
		"meet": [
			["Nine circles for one little soul. I'm touched. I'm also cheating.", "They'll have told you that you lost a game up there. Has anyone told you which one?"],
			["Again! People don't come back, you know. They get one go, and then they get comfortable.", "Shall I tell you why I keep letting you in? There's something in your game I don't understand. And I understand everybody's."],
			["Nine hundred years I've sat here. I've seen people cheat to win. Beg to win. Kill to win.", "I've only ever seen one person work that hard to lose."],
			["Back in your chair. It is your chair by now, I've stopped letting anyone else use it.", "Break. Take your time. I do."]],
		"ask": {"do": "He waits, rolling the 8 under one finger.", "a": "Ask which game", "b": "Say nothing and chalk up",
			"ra": "Oh, no. That you find out by winning. Ask the others. They were all there.", "rb": "Straight to business. You weren't like that the last time you sat there. You were talking to someone."},
		"again": {"a": "Still asking which game?", "b": "Still not talking? You'll be the quiet type, then. I've plenty of those."},
		"won": "You beat me. I've had the table checked. I've had the FLOOR checked.",
		"lost": "Last time you nearly had me. I tell everyone that. It keeps them coming.",
		"win": [
			["...Fine. Take it. It was a small one anyway.", "So that's what it looks like when you're trying. I did wonder."],
			["You could have done that the first night. You could have beaten anyone in that room.", "All you had to do was let a child lose.", "One foot from the pocket. Straight in. And you're the only person I've ever met who couldn't make that shot."],
			["Go on, then. Up the stairs, mind the third one.", "You'll be back. I don't even say it to be cruel any more. I say it so I've something to look forward to."]],
		"beat": "And there it is. I'll take one of those off your hands. You weren't using it well.",
		"retry": "Persistent! I like that in a stain.",
		"death": "Old Scratch chalks his cue and doesn't look up. \"Same time tomorrow?\" There's no tomorrow here. There's always another rack.",
		"gives": ["He has seen you try to lose. Until tonight he had never seen you try to win.",
			"It's the only shot you ever missed on purpose, and it's the only thing down there he has never understood."]},
}

## Once Barnaby has told you what he saw, Old Scratch finally asks.
const WHY := {
	"lines": ["You know, then. I can see it on you. Barnaby never could hold anything but his drink.", "So tell me. I've asked the others and they go quiet. You had it straight in.", "Why did you miss?"],
	"do": "For once, he isn't smiling.",
	"a": "The kid was nine", "b": "It was my shot to miss",
	"ra": "Nine. Yes. I remember. Holding the cue the wrong way round. And that's a REASON, is it? That's the whole of it? How revolting. Break.",
	"rb": "Yours to miss. Hm. I believe I wrote that rule myself. I never thought anyone would USE it. Break.",
}
const WHY_AGAIN := {"a": "Nine years old. I've been turning it over. I still say it isn't a reason.", "b": "\"My shot to miss.\" I had that carved over the door. Then I had it taken down."}

## What Old Scratch makes of the cue you brought.
const CUE_LINE := {
	"long": "Is that a pew? I know that pew. I was asked to leave it.",
	"viper": "Your cue is looking at me. Tell it to stop.",
	"sledge": "Mind the floor with that thing. It's load-bearing.",
	"bone": "Where did you get that bone? ...No. Put it on the table. Gently.",
}

const ENDINGS := {
	"house": {"name": "The Coat", "text": [
		"The barkeep slides your soul across the counter in a paper bag. It's lighter than you remember. \"Door's that way,\" he says.",
		"Outside it's raining, and it's a Tuesday. Someone's waiting under the lamp, grown up now, in a coat that finally fits them. It's your coat.",
		"\"You took ages,\" they say."]},
	"long": {"name": "Third Row, Left Side", "text": [
		"Long Tom was a pew once. You carry it back to where it came from. There's a gap the shape of it, and it goes in without nails.",
		"You sit down. Nobody asks where you've been. Then the singing starts, and you know the words, because you wrote them.",
		"Somebody taught them that tune. Somebody who heard you whistle it once, in a car, wearing your coat."]},
	"viper": {"name": "A Loose Skin", "text": [
		"On the stairs the cue lets go of your hand. It looks back once and pours itself under the door. You leave by the same trick.",
		"Somewhere below, a skin with your name on it is still playing, and still losing.",
		"He hasn't noticed. He thinks you're doing it on purpose."]},
	"sledge": {"name": "The Long Break", "text": [
		"He asks for one last break, for fun. You oblige. The rack goes, then the table, then all nine floors above it.",
		"Daylight comes down the hole, and everybody climbs. Olga carries Barnaby. Mr. Crane lets go of the book. Madame Recluse has spun the rope herself, and it holds.",
		"Lefty hangs on to the bottom with his good hand, and he lets you go first. \"You never counted the money,\" he says. \"Count heads.\""]},
	"bone": {"name": "The Empty Chair", "text": [
		"The bone was his. He takes it from you gently, puts it back where it goes, and stands up straight for the first time in nine hundred years.",
		"\"I had a game like yours once,\" he says. \"Nobody missed for me.\" He hangs the horns on the hook by the door, and he goes.",
		"They're your size. Upstairs, a child is asking how the game works. You go up, and you turn the sign round to CLOSED."]},
}

const DEATH := "The table keeps your chalk. Somewhere below, Old Scratch turns over a card with your name on it. \"Same time tomorrow?\" There's no tomorrow here. There's always another rack."

## What the barkeep has heard about your last run.
const GOSSIP := {
	"won": "You got out, and you came back in. I never know whether to pour you one or hit you.",
	"": "You're back. Not even a boss that got you, I heard. It was the felt.",
	"shark": "Lefty was in. Bought a round for the house and drank none of it. You two all right?",
	"widow": "Heard the Widow had you. She'd never say so, but she kept your chalk.",
	"drunk": "You lost to BARNABY? He's been in here apologising to the coat stand.",
	"banker": "Crane got you, then. He came in and ordered a sherry, to celebrate. Didn't touch it.",
	"butcher": "Olga says you're to keep your elbow in. She also says you're too thin.",
	"scratch": "All the way to the bottom, and he sent you back up to me. Hardly anyone sees his chair, you know. Sit down.",
}

## Said once each, across all runs, when you've beaten that boss that many times.
const BAR := [
	["widow", 1, "The Widow ask after anyone? No? ...No reason."],
	["shark", 1, "Lefty tips better since you turned up. Guilt's good for business."],
	["drunk", 1, "Barnaby asked me what year it was. Then he asked me how old a nine-year-old would be by now."],
	["banker", 1, "Mr. Crane wanted to know how you get ink out of a page. I said you don't."],
	["butcher", 1, "A kid rings here, every year, same night. Asks for you. I tell them you're on your break."],
	["shark", 2, "So he told you. He told me too, years back. I still serve him. Somebody has to."],
	["widow", 2, "I'm the eighth. You'd worked that out. I left because I could count. I've still got the glass, though. Don't you dare."],
	["drunk", 2, "Barnaby ordered a water. I had to look up how."],
	["banker", 2, "Crane paid for a stranger's drink. Then he had to sit down."],
	["butcher", 2, "Olga left you a sausage. It's turnip. She stood there till I promised you'd get it."],
	["scratch", 1, "He's in a mood. Keeps setting up the same shot, a foot from the pocket, and staring at it."],
	["scratch", 2, "That kid rang again. I didn't say you were on your break. I said, soon."],
]

const ORDER := ["shark", "widow", "banker", "drunk", "butcher", "scratch"]


static func rec(id: String) -> Dictionary:
	if not Save.s.bosses.has(id):
		Save.s.bosses[id] = {"met": 0, "beat": 0, "lost": 0, "last": "", "said": ""}
	return Save.s.bosses[id]


static func beaten(id: String) -> int:
	return Save.s.bosses.get(id, {}).get("beat", 0)


## The conversation before a boss table: {lines, ask?}. It only counts once the table is settled,
## so leaving half way and coming back doesn't skip a chapter.
static func meeting(id: String) -> Dictionary:
	var b: Dictionary = BOSS[id]
	var r := rec(id)
	var n: int = r.met
	var out: Array = []
	if n > 0:
		if r.last != "":
			out.append(b[r.last])
		if n == 1 and r.said != "":
			out.append(b.again[r.said])
	var ask: Dictionary = b.ask if n == 0 else {}
	if id == "scratch" and n > 0 and beaten("drunk") >= 2 and not r.has("why"):
		out = WHY.lines.duplicate()
		ask = WHY
	elif id == "scratch" and n > 0 and r.has("why") and not r.get("why_back", false):
		r.why_back = true
		out.append(WHY_AGAIN[r.why])
		out.append_array(b.meet[3])
	else:
		out.append_array(b.meet[mini(n, b.meet.size() - 1)])
	if id == "scratch" and CUE_LINE.has(Run.cue):
		out.insert(out.size() if ask.is_empty() else maxi(0, out.size() - 1), CUE_LINE[Run.cue])
	return {"lines": out, "ask": ask}


static func answer(id: String, ask: Dictionary, which: String) -> String:
	rec(id)["why" if ask == WHY else "said"] = which
	Save.write()
	return ask["r" + which]


## You beat them: what they say, and what it gives back to you ("" if nothing new).
static func beat(id: String) -> Dictionary:
	var b: Dictionary = BOSS[id]
	var r := rec(id)
	var n: int = r.beat
	r.beat = n + 1
	_met(r)
	r.last = "won"
	Save.write()
	return {"lines": b.win[mini(n, b.win.size() - 1)], "gives": b.gives[n] if n < b.gives.size() else ""}


static func lost_to(id: String) -> void:
	var r := rec(id)
	r.lost += 1
	_met(r)
	r.last = "lost"
	Save.write()


static func _met(r: Dictionary) -> void:
	if Run.tries == 0:
		r.met += 1


static func score_line(id: String) -> String:
	var r := rec(id)
	if r.beat + r.lost == 0:
		return ""
	return "You %d, %s %d" % [r.beat, {"shark": "Lefty", "widow": "the Widow", "drunk": "Barnaby", "banker": "Mr. Crane", "butcher": "Olga", "scratch": "Old Scratch"}[id], r.lost]


## The night you died, in the order it happened. "" where you don't remember yet.
static func memories() -> Array:
	var out := []
	for id: String in ORDER:
		for k in 2:
			out.append(BOSS[id].gives[k] if beaten(id) > k else "")
	return out


static func remembered() -> int:
	return memories().filter(func(m): return m != "").size()


static func bar_line() -> String:
	for i in BAR.size():
		if beaten(BAR[i][0]) >= BAR[i][1] and not i in Save.s.heard:
			Save.s.heard.append(i)
			Save.write()
			return BAR[i][2]
	return Data.BARKEEP[randi() % Data.BARKEEP.size()]


static func end_run(won: bool, by: String) -> void:
	Save.s.last_run = "won" if won else by
	if won and not Run.cue in Save.s.endings:
		Save.s.endings.append(Run.cue)
	Save.write()
