class_name Story
## Everything people say, and what they remember about you between runs.
##
## The spine: nobody tells you how you died. Everyone you play was in the room that night, and winning
## gives back a piece of it. Old Scratch sat you down opposite a child, loser stays. You had the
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
	"undertaker": {
		"meet": [
			["Don't get up. I've only come to see how long you are.", "Ezra Loam. Everybody meets me the once. You're ahead of schedule.", "I'd shake your hand, but I'd only be measuring it."],
			["I dug yours myself. Nice spot. Bit of a slope.", "It's the only one I've ever had to dig twice."],
			["Somebody's been leaving chalk on your stone. Blue. One cube a year, same night.", "I don't clear it away. I've stopped mowing that corner altogether."],
			["Back again. I've given up filling yours in.", "Mind the stones. I know you know."]],
		"ask": {"do": "He unrolls a tape measure.", "a": "Hold still for it", "b": "Say you're not staying",
			"ra": "Lovely. Most people fidget. Then they stop.", "rb": "Ha. It's a good line. I've put it on four headstones."},
		"again": {"a": "My best customer. You held so still.", "b": "\"Not staying.\" And yet."},
		"won": "You got up and walked away last time. Do you know what that does to my books?",
		"lost": "I kept the hole open for you. It's no trouble. It's what I do.",
		"win": [
			["Up you get, then.", "He told me to dig a small one that night. Four foot six. Before the game had even started.", "Then he came back up, all quiet, and he said, make it longer."],
			["Go on. I'll put the kettle on somebody else's stone.", "Between us? I was glad of the extra digging."]],
		"beat": "There we are. One soul, planted. They never come up, but I do like to water them.",
		"retry": "Back on your feet! It won't last, but I admire it.",
		"death": "Ezra takes off his hat and stands there a while. \"Four foot six,\" he says to the hole. \"You daft thing.\" He leaves the shovel where it is.",
		"gives": ["Ezra was told to dig a small grave, before the game began. Afterwards he had to go back and make it longer."]},
	"tailor": {
		"meet": [
			["A moth in tailoring, yes. We've all heard it. Hold still.", "Thirty-eight regular, one shoulder lower than the other. That's from the cue.", "I never forget a shoulder. I've seen that one before."],
			["It came to me at the ironing board. The brown one. Horn buttons, deep pockets.", "You asked for deep pockets. You said you were always losing the chalk."],
			["I had a parcel this morning. Same as every year.", "I shan't say what's in it. It wants another inch on the sleeve."],
			["Arms up. I'm only looking.", "One gets attached to a customer. It's the pins."]],
		"ask": {"do": "He offers you the end of a loose thread.", "a": "Pull it", "b": "Leave it alone",
			"ra": "Oh, you're one of THOSE. That was my left cuff.", "rb": "Restraint! I could weep. I have, on better cloth."},
		"again": {"a": "Keep your hands where I can see them. That cuff took me a week.", "b": "The one who leaves threads alone. Sit anywhere."},
		"won": "You've come apart very little since last time. It's good work, whoever made you.",
		"lost": "I took you in last time. Professionally speaking.",
		"win": [
			["There. All your own stitching. I'm impressed.", "I made your coat, you know. Brown wool. You paid in quarters.", "Somebody posts it to me every autumn, to be let out a size. No name. Just a note: \"Still growing, sorry.\""],
			["It doesn't need letting out any more. It came last week with a different note.", "\"It fits.\" That's all it says. I've framed it."]],
		"beat": "A soul! Moth-eaten, too. No, that was me. Sorry. It's delicious.",
		"retry": "Back for another fitting? You've lost a little round the soul.",
		"death": "Ansel turns up your collar and hides the worst of it with one good seam. \"Send for the coat,\" he says, and then, \"No. Let them keep it.\"",
		"gives": ["Ansel made your coat. The kid still posts it to him to be let out, one size every year."]},
	"auctioneer": {
		"meet": [
			["What am I bid for this poor devil? Do I hear a soul? I hear a soul!", "Gideon Crow, sales and clearances. I've sold bones, I've sold thrones, I've sold a man his own hat.", "And I once sold tickets to a game of pool. Best night of my life. I haven't slept since."],
			["Lot nine hundred and four! Slightly used! One careful owner!", "I ran the book that night. The whole room, and every penny of it on you."],
			["You want to hear a sound? Listen.", "That's a room full of people who've just worked out what you did. I still hear it. It isn't clapping. It ought to have been."],
			["Any advance on you? No? Then you're mine for the evening.", "I start the bidding low, these days. I like to hear it climb."]],
		"ask": {"do": "He points the gavel at you and waits for a bid.", "a": "Scratch your nose", "b": "Bid one dollar",
			"ra": "SOLD! To the itchy party! One mystery box. It's empty. That's the mystery.", "rb": "One dollar! For what? You didn't ask! Oh, I LIKE you."},
		"again": {"a": "Nobody let that one scratch anything!", "b": "One-dollar! My one-dollar friend!"},
		"won": "You robbed me blind last time! I had to auction the chair. I'm standing up for a reason!",
		"lost": "I got a very fair price for you last time. Four people bid. Two of them were crying.",
		"win": [
			["Going! Going! ...Well, go on, then.", "The whole room had you down to win. Forty-one bets. And then one more came in, late, on the kid.", "Everything you had in your pockets, in your handwriting. I thought it was a joke. I put it on the wall."],
			["You never collected, you know. A hundred to one, and you'd won it.", "I sent it up to the kid. In quarters. It took nine trips."]],
		"beat": "SOLD! One soul, no returns, buyer to collect!",
		"retry": "Unsold! Back on the block! Who'll start me off?",
		"death": "Gideon raises the gavel, and looks round the room, and nobody bids. He puts it down very gently. \"Withdrawn from sale,\" he says.",
		"gives": ["The whole room bet on you. One bet went on the kid. It was yours, and it was everything you had."]},
	"twins": {
		"meet": [
			["\"You go first.\" \"No, YOU go first.\" \"They go first.\" \"They ALWAYS go first.\"", "\"I'm Dot.\" \"I'm Dash.\" \"He's lying.\" \"I am, actually.\"", "\"We rack the balls.\" \"We've always racked the balls.\" \"Nobody ever asks us anything.\""],
			["\"We've been arguing about you.\" \"I said you'd be back.\" \"I said that.\"", "\"We did a joke once.\" \"It wasn't a very good joke.\" \"It was all right at the TIME.\""],
			["\"Do you think they're cross?\" \"They don't look cross.\" \"They look dead.\" \"That's not the same as cross.\""],
			["\"It's you!\" \"I saw them first!\"", "\"We don't do jokes any more.\" \"We do small ones.\" \"We do small ones.\""]],
		"ask": {"do": "They hold out two closed fists.", "a": "Pick Dot's", "b": "Pick Dash's",
			"ra": "\"It's empty!\" \"Mine's empty too!\" \"You weren't meant to SAY!\"", "rb": "\"It's a button!\" \"Where did you get a button?\" \"Found it. That night. Big brown one.\""},
		"again": {"a": "\"They picked me last time.\" \"And look what they got.\" \"Nothing.\" \"Exactly.\"", "b": "\"They picked me last time.\" \"You cheated.\" \"I had a BUTTON.\""},
		"won": "\"You beat us.\" \"You beat HER.\" \"We're the same team!\" \"Since when?\"",
		"lost": "\"We won last time!\" \"I won last time.\" \"I helped.\"",
		"win": [
			["\"They did it!\" \"With both of them!\" \"Tell them.\" \"You tell them.\"", "\"That kid had never held a cue.\" \"So we showed them how.\" \"We showed them backwards.\" \"For a joke.\"", "\"Everyone laughed.\" \"You didn't.\" \"You went over and said, hold it however you like.\""],
			["\"The kid wins things now, you know.\" \"Cups and that.\"", "\"Still holds it backwards.\" \"Nobody's ever been able to beat it.\""]],
		"beat": "\"We get a soul!\" \"Halves!\" \"You can't HALVE it!\" \"Watch me.\"",
		"retry": "\"Again?\" \"Again!\" \"I'm racking.\" \"You racked LAST time.\"",
		"death": "For once neither of them says anything. Then Dot says, \"You go first,\" and Dash says, \"No.\" They rack the balls one more time, properly.",
		"gives": ["The twins showed the kid how to hold a cue. They showed it the wrong way round, for a joke, and you didn't laugh."]},
	"hustler": {
		"meet": [
			["I'll go easy on you, sugar. That's the first lie. There'll be others.", "Ruby Vance. I've played this room for sixty years and I've never once paid for a drink.", "Most of them down here only watch you miss. I'm the one who does something about it."],
			["You've got a good stroke. I don't say that. I say it to marks, but I don't say it.", "I know another player with a stroke like that. I only ever saw them play the once."],
			["You want to know why I never sit in the big chair?", "I was asked. Properly, with a card and everything. Buy me a win and I'll tell you."],
			["There's my favourite loss.", "Straight game tonight. No, I mean it. That's how you know to worry."]],
		"ask": {"do": "She offers to play you left-handed.", "a": "Take the offer", "b": "Tell her you know she's left-handed",
			"ra": "Oh, honey. I AM left-handed. Bless you.", "rb": "...Well, now. Sixty years, and you're the second one to spot it."},
		"again": {"a": "Left-handed again tonight? I'm teasing. Sort of.", "b": "The one with eyes. I've had to learn my right."},
		"won": "You cleaned me out last time. I haven't been cleaned out since the war. Don't ask which war.",
		"lost": "I felt bad after last time. I bought myself something nice and it passed.",
		"win": [
			["Fair and square. Ugh. It's like chewing foil.", "He asked me first, that night. Best odds in the house, he said. Easiest money you'll ever see.", "I got as far as the table. Then I saw who was in the other chair, with their feet not reaching the floor. I said no. That's all I did. I said no, and I went home."],
			["I've thought about it a lot. I said no, and the kid was still sitting there.", "You said yes. I used to think that made you the fool."]],
		"beat": "Nothing personal, sugar. It's never personal. That's what's wrong with me.",
		"retry": "Double or nothing? I'd say you can't afford it, but I'd be talking myself out of a soul.",
		"death": "Ruby counts out what she won from you and leaves it under your glass, all of it. \"Tell anyone,\" she says to the barkeep, \"and I'll say you're lying.\"",
		"gives": ["Ruby was offered the chair before you were. She saw who was sitting opposite, and she said no."]},
	"clockmaker": {
		"meet": [
			["Take your time, dear. I've already taken most of it.", "Adelaide Tock. I wind the clocks. Somebody has to, or it would simply go on being now.", "I shall give you twenty seconds a shot. It's more than I give most."],
			["You're four minutes later than last time. I do keep count.", "The clock on that wall is slow. It's the only one of mine that is, and I don't discuss it."],
			["Eleven minutes. There, I've said it. It's eleven minutes slow.", "Beat me and I'll tell you where they went."],
			["Punctual as ever. Sit, sit.", "I've been thinking of putting that clock right. I expect I'll be thinking of it for a good while."]],
		"ask": {"do": "She asks if you have the time.", "a": "Say yes", "b": "Say you've run out",
			"ra": "Then do hold on to it, dear. You'll find they don't make any more.", "rb": "Everybody has, down here. Very few of them admit it. Have a peppermint."},
		"again": {"a": "And do you still have the time? Good. Good.", "b": "My honest one. I've saved you a peppermint."},
		"won": "You beat me with six seconds to spare last time. I've had them mounted.",
		"lost": "You ran down last time, dear. It happens. I've wound you up again.",
		"win": [
			["Time, gentlemen, please. Oh, very well. You as well.", "There was a last bus that night. Ten past eleven, from the stop outside. The game finished at sixteen minutes past.", "So I held the clock.", "Eleven minutes. I put my thumb on the hand and I leaned. The driver never knew why he was early. The kid only just caught it."],
			["He's never asked me about the clock, you know. I think he's afraid of the answer.", "Off you go. You've all the time in the world. I checked."]],
		"beat": "And that's time. I'll pop your soul in with the spare springs.",
		"retry": "Wound up again already? Mind you don't overdo it. That's how one loses a spring.",
		"death": "Adelaide stops the clock on the wall, the slow one, and writes the hour on a small card. Then she thinks better of it, and winds it back eleven minutes.",
		"gives": ["Adelaide held the clock back eleven minutes, so the kid could still catch the last bus."]},
	"lamplighter": {
		"meet": [
			["I can see perfectly well. Oh, you use the LIGHT. How awkward for you.", "Cornelius Wick. I do the lamps. On, off. Mostly off. It's a calling.", "I'll leave you a little round the cue ball. I'm not a monster. Well."],
			["You breathe differently before a hard shot. Did you know that? You held your breath before an easy one, once.", "I remember because it was so very quiet."],
			["Everyone will tell you what they saw that night. Pay them no mind. They'd all been looking at the table.", "I hang upside down, you understand. I get a different view of a face."],
			["Mind the step. There isn't one. I just enjoy it.", "I've trimmed the wick for you. It's as bright as I go."]],
		"ask": {"do": "He holds the lantern up to your face.", "a": "Look into it", "b": "Shut your eyes",
			"ra": "Hm. Brown. No, I'm guessing. I've never known what that word is for.", "rb": "...Yes. That's it. That's exactly how you looked."},
		"again": {"a": "There's that face again. Louder than I remembered.", "b": "You may keep your eyes open tonight. It won't help."},
		"won": "You beat me in the dark last time. I've been bumping into things out of respect.",
		"lost": "I heard you miss last time. Everyone did. It has a sort of a clunk.",
		"win": [
			["Lights up. There, look at the state of the place. That's why I keep it off.", "I had the lamp over your table that night. You bent down for the last shot, and I heard your eyes close.", "You can, you know. It's a tiny sound.", "So I turned the lamp down, quick, before he could look. Barnaby saw anyway. He was standing too close."],
			["The Devil thinks the bulb went.", "It's the best thing I ever did, and I can't tell a soul. Well. One."]],
		"beat": "Out goes another one. Pff. I do like the smell of a wick.",
		"retry": "Is that you? It is you. You've got that walk of somebody who's just lost.",
		"death": "Cornelius turns down every lamp in the room, one at a time, and leaves yours till last. He stands under it a while. He says it's for the warmth.",
		"gives": ["Cornelius dimmed the lamp as you bent for the last shot, so nobody would see your eyes were shut. Barnaby saw anyway."]},
	"pickpocket": {
		"meet": [
			["Lovely watch. Was that yours? It's lovely.", "Jack Pilch. Nimble Jack. I'd give you my card, but I think you've already got it. Check. No, other pocket.", "House rule: you miss, I browse."],
			["I went through your pockets once before, you know. Before all this.", "Chalk. Receipt from a tailor. Bus fare, exact change. I thought, who carries exact change?"],
			["I've been robbing people for a hundred and ten years, and I've got one regret, and it's that I haven't got two.", "Actually, no. That's not what I mean. Play."],
			["Evening. I've not taken anything yet. I want you to notice that.", "You'll get it all back after. You always do. I'm getting a reputation."]],
		"ask": {"do": "He hands you back your own wallet.", "a": "Count it", "b": "Thank him",
			"ra": "It's all there! I put two dollars IN! Now I feel sick.", "rb": "Don't. Don't thank me. I don't know what to do with my face."},
		"again": {"a": "The one who counts. Sensible. It hurt, but it's sensible.", "b": "You thanked me last time. I had to go and lie down."},
		"won": "You beat me last time and I never took a thing off you. I want that on my record. I want a record.",
		"lost": "I did very well out of you last time. I gave some of it to a cat.",
		"win": [
			["All right, that's everything. That's the watch. That's... whose teeth are these?", "I dipped your coat that night. While you were chalking up. Bus fare, exact change, gone. Easy as breathing.", "Then I looked round and the coat's on the kid. Buttoned to the chin. And I've got their bus fare in my hand.", "So I put it back. I've never put anything back. I didn't know the way."],
			["I tried it again, after. Putting things back. I did a whole street once.", "People were furious."]],
		"beat": "And I'll have that soul as well. It was hanging out of your pocket.",
		"retry": "Again? You've hardly got anything left! I love you!",
		"death": "Jack goes through your pockets, out of habit, and then goes through his own, and puts something in yours. It's bus fare. Exact change.",
		"gives": ["Jack stole the bus fare out of your coat. Then he saw who was wearing it, and he put it back."]},
	"you": {
		"meet": [
			["(There's one more table at the foot of the stairs. Somebody's sitting at it, with their eyes shut.)", "(They have your shoulders. They're whistling, not quite loud enough to hear.)", "(They've been playing the same shot since the night you left them here.)"],
			["(They're where you left them.)", "(They tilt their head at the sound of you, the way you do.)"]],
		"ask": {"do": "They slide the chalk across to you.", "a": "Take it", "b": "Say you're sorry",
			"ra": "(It's worn down on one side. You always did that.)", "rb": "(They shake their head. It was never that.)"},
		"again": {"a": "(The chalk is waiting on your side of the table.)", "b": "(They've moved over, to make room.)"},
		"won": "(There's a mark on the cloth, a foot from the pocket. Nobody has brushed it out.)",
		"lost": "(They look sorry about last time. You know exactly how sorry.)",
		"win": [
			["(The 8 goes down. It hardly makes a sound.)", "(They open their eyes.)", "(They look at the empty table for a long time. Then they look at you, and hold out your cue, the right way round.)"]],
		"beat": "(They reach out to steady your arm, and there's nothing there to steady.)",
		"retry": "(They set the balls up again. They have all night. You both do.)",
		"death": "You sit down in the chair and shut your eyes. It's easier with them shut. Somewhere above you, on the hour, a telephone starts to ring.",
		"gives": []},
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
	"you": {"name": "Straight In", "text": [
		"It was only ever a foot. You could have made it any night of your life, and you've made it now.",
		"The two of you go up together. Neither of you says much. On the third stair, the one to mind, you put out a hand for them, and it's your own hand on the rail.",
		"At the top, the telephone's ringing. The barkeep holds it out to you. \"It's for you,\" he says. \"It's always been for you.\""]},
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
	"undertaker": "Ezra was in. Mud all over my floor. He said you were 'coming along nicely', and I didn't care for his tone.",
	"tailor": "Ansel says you're down a button. He's got it. He wouldn't say how long he's had it.",
	"auctioneer": "Crow sold your bar tab. I bought it. Don't tell him it was mine to begin with.",
	"twins": "Those two were in, fighting over which of them beat you. I gave them one straw each and one glass.",
	"hustler": "Ruby paid for a drink. PAID. Whatever you did to her, stop it, it's frightening the regulars.",
	"clockmaker": "Adelaide says your time was up. She also left a peppermint. I don't understand that woman.",
	"lamplighter": "Wick got you, did he? He's hanging off my coat rack, humming. It's rather nice. Don't tell him.",
	"pickpocket": "Jack was in. I'm missing a clock, two spoons and the bell. He left you your change.",
	"you": "You got past HIM, and then you lost to... Sit down. No, sit down. This one's on the house.",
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
	["undertaker", 1, "Ezra asked me what your favourite flowers were. I said, ask them yourself. He said, there's no rush."],
	["tailor", 1, "Ansel's hung a little frame in his shop window. Won't let anyone read it."],
	["auctioneer", 1, "Crow keeps a betting slip behind the clock. Forty-one names crossed out. One circled."],
	["twins", 1, "The twins racked my glasses in a triangle. It took me an hour to find the front one."],
	["hustler", 1, "Ruby asked me if saying no counts for anything. I told her it's a start."],
	["clockmaker", 1, "That clock's been eleven minutes slow as long as I've had it. I open late and I've never minded."],
	["lamplighter", 1, "Wick turned the lamp up for me the other night. Nearly dropped the glass. I didn't know this place had a ceiling."],
	["pickpocket", 1, "I found my spoons back in the drawer. Polished. I've counted them four times."],
	["you", 1, "The phone's stopped. First time in years. I keep looking at it."],
]

const ORDER := ["shark", "widow", "banker", "drunk", "butcher", "scratch", "undertaker", "tailor", "auctioneer", "twins",
	"hustler", "clockmaker", "lamplighter", "pickpocket", "you"]

## The night in the order it happened: whose memory, and which of theirs.
const NIGHT := [["shark", 0], ["shark", 1], ["hustler", 0], ["tailor", 0], ["twins", 0], ["widow", 0], ["widow", 1], ["pickpocket", 0],
	["banker", 0], ["banker", 1], ["auctioneer", 0], ["undertaker", 0], ["drunk", 0], ["lamplighter", 0], ["drunk", 1],
	["butcher", 0], ["clockmaker", 0], ["butcher", 1], ["scratch", 0], ["scratch", 1]]

const SHORT := {"shark": "Lefty", "widow": "the Widow", "drunk": "Barnaby", "banker": "Mr. Crane", "butcher": "Olga", "scratch": "Old Scratch",
	"undertaker": "Ezra", "tailor": "Ansel", "auctioneer": "Gideon", "twins": "the twins", "hustler": "Ruby", "clockmaker": "Adelaide",
	"lamplighter": "Cornelius", "pickpocket": "Jack", "you": "you"}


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
	return "You %d, %s %d" % [r.beat, SHORT[id], r.lost]


## The night you died, in the order it happened. "" where you don't remember yet.
static func memories() -> Array:
	var out := []
	for m: Array in NIGHT:
		out.append(BOSS[m[0]].gives[m[1]] if beaten(m[0]) > m[1] else "")
	return out


static func remembered() -> int:
	return memories().filter(func(m): return m != "").size()


static func whole_night() -> bool:
	return remembered() == NIGHT.size()


## How much of the whistled tune has come back: 0 to 4 phrases.
static func phrases() -> int:
	return ceili(remembered() * 4.0 / NIGHT.size())


static func bar_line() -> String:
	for i in BAR.size():
		if beaten(BAR[i][0]) >= BAR[i][1] and not i in Save.s.heard:
			Save.s.heard.append(i)
			Save.write()
			return BAR[i][2]
	return Data.BARKEEP[randi() % Data.BARKEEP.size()]


static func end_run(won: bool, by: String) -> void:
	Save.s.last_run = "won" if won else by
	var way := by if by == "you" else Run.cue
	if won and not way in Save.s.endings:
		Save.s.endings.append(way)
	Save.write()
