extends Node
## State of the current run: rack, charms, hexes, money, souls, progress.

signal changed

var rng := RandomNumberGenerator.new()
var active := false
var cue := "house"
var stake := 0
var strict := false     # after a scratch, shoot from behind the line; call the pocket for the 8
var endless := false    # no way out: the circles go on until your souls run out
var floor_i := 0
var souls := 3
var cash := 4
var charms: Array[Dictionary] = []   # {id, n}
var hexes: Array[String] = []
var rack: Array[Dictionary] = []     # {num, kind}
var door := {}
var tries := 0          # goes at the current table so far
var bonus_strokes := 0
var debt_mult := 1.0
var seen_events: Array = []
var stats := {}
var new_unlocks: Array[String] = []

const MAX_CHARMS := 6
const MAX_HEXES := 3
const MAX_SOULS := 5
const ENDLESS_STEP := 1.16
const ENDLESS_PULL := 0.012
const TAB := 10         # how far The Tab lets you owe


func start(cue_id: String, stake_level := 0, seed_v := 0, strict_rules := false, no_exit := false) -> void:
	if seed_v:
		rng.seed = seed_v
	else:
		rng.randomize()
	active = true
	cue = cue_id
	stake = stake_level
	strict = strict_rules
	endless = no_exit
	floor_i = 0
	souls = Data.CUES[cue].souls
	cash = 4
	charms = []
	hexes = []
	rack = []
	for n in range(1, 16):
		if n != 8:
			rack.append({"num": n, "kind": "plain"})
	bonus_strokes = 0
	debt_mult = 1.0
	seen_events = []
	new_unlocks = []
	stats = {"pots": 0, "shots": 0, "best_shot": 0, "best_mult": 0, "scratches": 0, "tables": 0, "spent": 0, "streak": 0}
	if cue == "long":
		hexes.append("foresight")
	elif cue == "sledge":
		for k: String in ["iron", "iron"]:
			rack[random_plain()].kind = k
	tries = 0
	Save.s.runs += 1
	Save.s.last_cue = cue
	Save.write()


## Which of the three rooms you're in. Past circle nine they come round again.
func act() -> int:
	@warning_ignore("integer_division")
	return (floor_i % 9) / 3


func is_boss() -> bool:
	return floor_i % 3 == 2


func base_debt() -> int:
	var d := float(Data.DEBTS[mini(floor_i, 8)])
	var past := floor_i - 8
	if past > 0:      # below circle nine every debt grows on the last one, a little faster each time
		d = roundf(d * pow(ENDLESS_STEP, past) * (1.0 + ENDLESS_PULL * past * past) / 10.0) * 10.0
	return int(d * (1.0 + 0.2 * stake))


func circle_name() -> String:
	return Data.CIRCLES[floor_i % 9]


func circle_title() -> String:
	return "Circle %d: %s" % [floor_i + 1, circle_name()]


# --- Charms ---

func charm_ids() -> Array[String]:
	## Effective charms in order, with Cracked Mirror resolved.
	var out: Array[String] = []
	for i in charms.size():
		var id: String = charms[i].id
		var j := i
		while id == "mirror" and j > 0:
			j -= 1
			id = charms[j].id
		if id != "mirror":
			out.append(id)
	return out


func count(id: String) -> int:
	return charm_ids().count(id)


func has(id: String) -> bool:
	return count(id) > 0


func charm(id: String) -> Dictionary:
	for c in charms:
		if c.id == id:
			return c
	return {}


func can_add_charm() -> bool:
	return charms.size() < MAX_CHARMS


func add_charm(id: String) -> bool:
	if not can_add_charm():
		return false
	charms.append({"id": id, "n": Data.CHARMS[id].get("start", 0)})
	if id == "contract":
		souls = maxi(1, souls - 1)
	changed.emit()
	return true


func sell_price(id: String) -> int:
	@warning_ignore("integer_division")
	return Data.CHARM_PRICE[Data.CHARMS[id].r] / 2


func sell_charm(i: int) -> void:
	cash += sell_price(charms[i].id)
	charms.remove_at(i)
	changed.emit()


## Devil's Tail: capped, or a fat purse outweighs every other charm.
func tail_mult() -> int:
	@warning_ignore("integer_division")
	return clampi(cash / 4, 0, 8)


func coat_mult() -> int:
	return 3 * (MAX_CHARMS - charms.size())


func goods_mult() -> int:
	@warning_ignore("integer_division")
	return rack.filter(func(b): return b.kind != "plain").size() / 2


func skeleton_mult() -> int:
	return clampi(2 * (14 - rack.size()), 0, 8)


func clean_x() -> float:
	return 1.0 + 0.2 * int(charm("clean").get("n", 0))


## Order matters: Cracked Mirror copies whatever is on its left.
func move_charm(from: int, to: int) -> void:
	charms.insert(to, charms.pop_at(from))
	changed.emit()


func roll_charm(rarity := 0, exclude: Array = []) -> String:
	var owned := charms.map(func(c): return c.id)
	for attempt in 40:
		var r := rarity
		if r == 0:
			var x := rng.randi_range(1, 100) - mini(floor_i, 12) * 2
			r = 3 if x <= 7 else (2 if x <= 38 else 1)
		var pool := Data.CHARMS.keys().filter(func(k):
			return Data.CHARMS[k].r == r and not k in owned and not k in exclude \
				and not (k == "contract" and souls < 2))
		if not pool.is_empty():
			return pool[rng.randi_range(0, pool.size() - 1)]
		rarity = 0
	return "wind"


func roll_kind(exclude: Array = []) -> String:
	var pool: Array[String] = []
	for k: String in Data.KINDS:
		if k == "plain" or k in exclude:
			continue
		for i in [0, 6, 4, 2][Data.KINDS[k].rarity]:
			pool.append(k)
	return pool[rng.randi_range(0, pool.size() - 1)]


func roll_hex(exclude: Array = []) -> String:
	var pool := Data.HEXES.keys().filter(func(k): return not k in exclude)
	return pool[rng.randi_range(0, pool.size() - 1)]


func add_hex(id: String) -> bool:
	if hexes.size() >= MAX_HEXES:
		return false
	hexes.append(id)
	changed.emit()
	return true


func random_plain() -> int:
	var idx := []
	for i in rack.size():
		if rack[i].kind == "plain":
			idx.append(i)
	if idx.is_empty():
		return rng.randi_range(0, rack.size() - 1)
	return idx[rng.randi_range(0, idx.size() - 1)]


func price(base: int) -> int:
	var p := float(base)
	for i in count("silver"):
		p *= 0.75
	return maxi(1, roundi(p))


func money() -> String:
	return "$%d" % cash if cash >= 0 else "-$%d" % -cash


func can_pay(amount: int) -> bool:
	return cash + TAB * count("tab") >= amount


func pay(amount: int) -> bool:
	if not can_pay(amount):
		return false
	cash -= amount
	stats.spent += amount
	changed.emit()
	return true


## False if something took the loss for you.
func lose_soul() -> bool:
	if souls == 1:
		for i in charms.size():
			if charms[i].id == "burnt":
				charms.remove_at(i)
				changed.emit()
				return false
	souls -= 1
	changed.emit()
	return true


func gain_soul() -> void:
	souls = mini(MAX_SOULS, souls + 1)
	changed.emit()


# --- Saving a run between tables ---

const RUN_PATH := "user://run.save"
const KEEP := ["cue", "stake", "floor_i", "souls", "cash", "charms", "hexes", "rack", "bonus_strokes", "debt_mult", "seen_events", "stats"]


func save_run(doors: Array) -> void:
	if not Save.enabled:
		return
	var d := {"v": 1, "doors": doors, "strict": strict, "endless": endless, "seed": rng.seed, "state": rng.state}
	for k: String in KEEP:
		d[k] = get(k)
	var f := FileAccess.open(RUN_PATH, FileAccess.WRITE)
	if f:
		f.store_var(d)


func load_run() -> Array:
	## Restores the saved run and returns its doors, or [] if there is nothing usable.
	if not FileAccess.file_exists(RUN_PATH):
		return []
	var d: Variant = FileAccess.open(RUN_PATH, FileAccess.READ).get_var()
	if not d is Dictionary or d.get("v") != 1 or not d.has_all(KEEP):
		return []
	for k: String in KEEP:
		if get(k) is Array:
			get(k).assign(d[k])
		else:
			set(k, d[k])
	strict = d.get("strict", false)      # runs saved before 1.5 have no such rule
	endless = d.get("endless", false)
	rng.seed = d.seed
	rng.state = d.state
	new_unlocks = []
	active = true
	return d.doors


func has_save() -> bool:
	return FileAccess.file_exists(RUN_PATH)


func clear_save() -> void:
	if has_save() and Save.enabled:
		DirAccess.remove_absolute(RUN_PATH)


# --- Progress ---

func roll_doors() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if is_boss():
		# whoever you've met least, so their stories move on together
		var pool := Data.BOSSES.keys().filter(func(k): return Data.BOSSES[k].act == act())
		if floor_i > 8 and act() < 2:      # further down, anyone might be waiting
			pool = Data.BOSSES.keys().filter(func(k): return Data.BOSSES[k].act < 2)
		var least: int = pool.map(func(k): return Story.rec(k).met).min()
		pool = pool.filter(func(k): return Story.rec(k).met == least)
		out.append({"boss": pool[rng.randi_range(0, pool.size() - 1)], "layout": "classic", "mod": "none", "reward": "charm"})
		return out
	var layouts := Data.LAYOUTS.keys().filter(func(k): return Data.LAYOUTS[k].min <= floor_i)
	var rewards := ["charm", "ball", "hex"]
	var mods := ["rich", "tight", "short", "cursed"]
	for i in 3:
		var l: String = layouts.pop_at(rng.randi_range(0, layouts.size() - 1))
		var m := "none"
		if floor_i > 0 and rng.randf() < 0.42:
			m = mods.pop_at(rng.randi_range(0, mods.size() - 1))
		var rw: String = rewards.pop_at(rng.randi_range(0, rewards.size() - 1))
		if m == "cursed":
			rw = "charm"
		out.append({"boss": "", "layout": l, "mod": m, "reward": rw})
	return out


func door_debt(d: Dictionary) -> int:
	var x := base_debt() * debt_mult * float(Data.LAYOUTS[d.layout].debt) * pow(0.9, count("fingers"))
	if d.mod == "rich":
		x *= 1.3
	elif d.mod == "cursed":
		x *= 1.35
	return int(roundf(x / 5.0) * 5.0)


func door_cash(d: Dictionary) -> int:
	if d.boss != "":
		return 9
	return 4 + int(Data.LAYOUTS[d.layout].cash) + {"rich": 5, "tight": 4, "short": 4}.get(d.mod, 0)


func roll_event() -> String:
	var pool := Data.EVENTS.keys().filter(func(k): return not k in seen_events)
	if pool.is_empty() and floor_i > 8:      # strangers get back in the queue
		seen_events.clear()
		pool = Data.EVENTS.keys()
	if pool.is_empty():
		return ""
	var e: String = pool[rng.randi_range(0, pool.size() - 1)]
	seen_events.append(e)
	return e


func event_ok(need: String) -> bool:
	match need:
		"souls2": return souls >= 2
		"charm": return not charms.is_empty()
		"rack8": return rack.size() > 7
	if need.begins_with("cash"):
		return cash >= int(need.substr(4))
	return true


func apply_event(fx: String) -> String:
	## Applies an event outcome and returns the text describing it.
	var out := "You go back to the bar."
	match fx:
		"soul_cash":
			lose_soul()
			cash += 18
			out = "It doesn't hurt. That's what worries you. +$18."
		"trade_charm":
			var i := rng.randi_range(0, charms.size() - 1)
			var old: String = charms[i].id
			charms.remove_at(i)
			var c := roll_charm(3, [old])
			add_charm(c)
			out = "%s is gone. In your pocket: %s." % [Data.CHARMS[old].name, Data.CHARMS[c].name]
		"hexes":
			pay(4)
			var got := []
			for k in 2:
				var h := roll_hex(got)
				if add_hex(h):
					got.append(h)
			if got.is_empty():
				cash += 4
				out = "Your pockets are full. It spits the coin back."
			else:
				out = "The record skips. You're holding: %s." % ", ".join(got.map(func(h): return Data.HEXES[h].name))
		"gamble":
			if rng.randf() < 0.5:
				cash += 12
				out = "Your fingers close on a roll of notes. +$12."
			else:
				cash = maxi(0, cash - 6)
				out = "Something in there shakes your hand and goes through your sleeve. -$6."
		"stroke":
			bonus_strokes += 1
			out = "It ends better than you remember writing it. +1 stroke on your next table."
		"dig":
			var b := random_plain()
			rack[b].kind = "blood"
			if can_add_charm():
				var c := roll_charm()
				add_charm(c)
				out = "Under the lid: %s. The %d ball comes up red and stays that way." % [Data.CHARMS[c].name, rack[b].num]
			else:
				cash += 5
				out = "You can't carry another charm, so you take the coins off its eyes. +$5. The %d ball is Blood now." % rack[b].num
		"bury":
			var low := 0
			for i in rack.size():
				if rack[i].num < rack[low].num:
					low = i
			out = "You bury the %d. The rest of the rack feels lighter. +$6." % rack[low].num
			rack.remove_at(low)
			cash += 6
		"ember2":
			var ns := []
			for k in 2:
				var b := random_plain()
				rack[b].kind = "ember"
				ns.append(str(rack[b].num))
			out = "The %s come back glowing." % " and the ".join(ns)
		"echo":
			pay(6)
			var b := random_plain()
			rack[b].kind = "echo"
			out = "The %d goes in once and comes out twice." % rack[b].num
		"mirror3":
			for k: String in ["twin", "ghost", "glass"]:
				rack[random_plain()].kind = k
			out = "The hand is cold and slightly late. Three of your balls aren't quite yours any more."
		"break":
			cash += 7
			debt_mult *= 1.15
			out = "Seven years, seven dollars. Your next table will cost more."
		"confess":
			cash = 0
			gain_soul()
			out = "\"There,\" says the voice. \"Was that so hard?\" You leave lighter in every way. +1 soul."
		"lie":
			pay(5)
			if can_add_charm():
				var c := roll_charm(2)
				add_charm(c)
				out = "\"Magnificent,\" breathes the voice, and slides something under the screen: %s." % Data.CHARMS[c].name
			else:
				cash += 5
				out = "\"Your pockets are full of lies already.\" Your money comes back."
	changed.emit()
	return out


func check_unlocks(kind: String, v := 0) -> void:
	var u := ""
	if kind == "boss":
		u = "long"
	elif kind == "pots" and Save.s.pots >= 60:
		u = "viper"
	elif kind == "multi" and v >= 3:
		u = "sledge"
	elif kind == "win":
		u = "bone"
	if u != "" and Save.unlock(u):
		new_unlocks.append(u)
