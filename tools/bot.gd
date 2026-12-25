extends SceneTree
## Headless autoplayer: plays whole runs with a fallible bot, for balance and as a smoke test.
## godot --headless --path . -s tools/bot.gd -- runs=20 err=0.012

var Run: Node
var Data: Node

func _initialize() -> void:
	await process_frame
	Run = root.get_node("Run")
	Data = root.get_node("Data")
	root.get_node("Save").enabled = false
	var args := {"runs": "10", "err": "0.012", "cue": "house", "stake": "0", "seed": "1000", "boss": "", "endless": "0"}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		args[kv[0]] = kv[1]
	var err := float(args.err)
	var reach := {}
	var tally := {}
	var t0 := Time.get_ticks_msec()
	for r in int(args.runs):
		Run.start(args.cue, int(args.stake), int(args.seed) + r, args.get("strict", "0") == "1")
		if args.boss != "": Run.floor_i = 2 if Data.BOSSES[args.boss].act == 0 else 5; seedy(Run.floor_i)
		var top := 60 if args.endless == "1" else 9
		var log := ""
		while Run.floor_i < top and Run.souls > 0:
			var d: Dictionary = Run.roll_doors()[0]
			if args.boss != "": d.boss = args.boss; d.layout = "classic"; d.mod = "none"
			var tr: Object = load("res://scripts/table_rules.gd").new()
			tr.setup(d)
			var shots := 0
			var pots := 0
			var longest := 0.0
			while tr.phase == 0 and shots < 60:
				_shoot(tr, err)
				while tr.sim.moving:
					tr.sim.advance(1.0 / 60)
				longest = maxf(longest, tr.sim.time)
				tr.sim.events.clear()
				var o: Dictionary = tr.finish_shot()
				pots += o.balls
				shots += 1
				if tr.phase == 0 and tr.their_turn:
					tr.strike_theirs(tr.their_go())
					while tr.sim.moving: tr.sim.advance(1.0 / 60)
					tr.sim.events.clear(); tr.finish_theirs()
			log += "%d%s:%d/%d(%dsh %dp %ds,%.0fs) " % [Run.floor_i, d.boss if d.boss else d.layout.left(4), tr.score, tr.debt, shots, pots, tr.strokes, longest]
			if tr.phase == 2 or tr.phase == 4:
				var p: Dictionary = tr.payout()
				Run.cash += p.base + p.strokes + p.over
				Run.floor_i += 1
				_shop()
			if args.boss != "":
				tally[tr.phase] = tally.get(tr.phase, 0) + 1; break
		reach[Run.floor_i] = reach.get(Run.floor_i, 0) + 1
		if args.get("quiet", "0") == "0": print("run %d floor %d souls %d $%d %s\n   %s" % [r, Run.floor_i, Run.souls, Run.cash, Run.charms.map(func(c): return c.id), log])
	if tally: print("%s  won %d  escaped %d  lost %d" % [args.boss, tally.get(2, 0), tally.get(4, 0), tally.get(3, 0)])
	print("reach: ", reach, "  secs ", (Time.get_ticks_msec() - t0) / 1000.0)
	quit()


## Gives a run the charms and balls it would have by circle n + 1.
func seedy(n: int) -> void:
	for i in n:
		Run.cash += 10
		_shop()


func _shop() -> void:
	Run.add_charm(Run.roll_charm())
	for i in 3:
		var c: String = Run.roll_charm()
		var pr: int = Run.price(Data.CHARM_PRICE[Data.CHARMS[c].r])
		if Run.can_add_charm() and Run.cash >= pr:
			Run.pay(pr)
			Run.add_charm(c)
	for i in 2:
		var k: String = Run.roll_kind()
		if Run.cash >= Data.KINDS[k].price:
			Run.pay(Data.KINDS[k].price)
			Run.rack[Run.random_plain()].kind = k
	if Run.cash >= 14 and Run.souls < 3:
		Run.pay(12)
		Run.gain_soul()


func _shoot(tr: Object, err: float) -> void:
	var a: Array = load("res://tools/bot_aim.gd").think(tr, err)
	tr.shoot(a[0], a[1], Vector2.ZERO)
