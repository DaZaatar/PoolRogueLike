extends SceneTree
## Walks every boss through six meetings and checks the memory, the reveals and that all of it fits the page.
## godot --headless --path . -s tools/story_test.gd
var bad := 0
var m: Node

func ck(what: String, ok: bool, info = "") -> void:
	if not ok: bad += 1
	if not ok or info: print("PASS " if ok else "FAIL ", what, "  ", info)

func play(id: String, talk: Dictionary, pick: String) -> Array:
	## Runs a TalkScreen to its last button. Returns every line said.
	var out := []
	var left := [false]
	var t: Control = load("res://scripts/screens/talk.gd").new(m, id, talk, "Go", func(): left[0] = true)
	root.add_child(t)
	for i in 60:
		await process_frame
		if t.typing: t._finish_line()
		await process_frame
		if out.is_empty() or out[-1] != t.lines[t.i]: out.append(t.lines[t.i])
		var h: float = t.said.get_combined_minimum_size().y
		ck("%s fits: %s" % [id, t.lines[t.i].left(30)], h <= 680, "" if h <= 680 else str(h))
		if t.i < t.lines.size() - 1: t.advance(); continue
		if not t.ask.is_empty(): t._answer(pick); continue
		break
	t.row.get_child(0).pressed.emit()
	ck(id + " conversation can be left", left[0])
	t.queue_free()
	return out

func _initialize() -> void:
	await process_frame
	var S := root.get_node("Save"); S.enabled = false
	var R := root.get_node("Run")
	var St = load("res://scripts/story.gd")
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await create_timer(0.3).timeout
	R.start("bone", 0, 4)
	for id: String in St.ORDER:
		for n in 6:
			var pick: String = "a" if n % 2 == 0 else "b"
			R.tries = 0
			var said: Array = await play(id, St.meeting(id), pick)
			var b: Dictionary = St.BOSS[id]
			if n == 0: ck(id + " asks once", b.ask.ra in said)
			if n == 1: ck(id + " recalls the answer", b.again.a in said or id == "scratch", said[1].left(50))
			if n == 1: ck(id + " recalls winning", said[0] == b.lost or id == "scratch", said[0].left(50))
			if n == 2: ck(id + " recalls losing", said[0] == b.won or id == "scratch", said[0].left(50))
			if n == 0:
				St.lost_to(id)
				R.tries = 1
				St.lost_to(id)
				ck(id + " counts one meeting per table", St.rec(id).met == 1)
			else:
				var w: Dictionary = St.beat(id)
				ck("%s gives a memory on win %d" % [id, n], (w.gives != "") == (n <= b.gives.size()))
				await play(id, w, pick)
			if id == "scratch" and n == 1: ck("he asks why", St.WHY.ra in said or St.WHY.rb in said, said[-1].left(60))
		ck(id + " tally", true, St.score_line(id))
	ck("all twenty remembered", St.remembered() == 20 and St.whole_night() and St.phrases() == 4)
	ck("the sixth way out", St.ENDINGS.has("you") and ResourceLoader.exists("res://assets/endings/you.png"))
	var heard := {}
	for i in St.BAR.size(): heard[St.bar_line()] = true
	ck("barkeep says each story line once", heard.size() == St.BAR.size() and not St.bar_line() in St.BAR.map(func(x): return x[2]))
	for c: String in root.get_node("Data").CUES:
		ck("ending for " + c, St.ENDINGS.has(c) and ResourceLoader.exists("res://assets/endings/%s.png" % c))
	# leaving half way must not move anything on
	S.s.bosses.erase("shark"); R.tries = 0
	St.meeting("shark"); ck("walking out doesn't count", St.rec("shark").met == 0)
	print("FAILS ", bad)
	quit(bad)
