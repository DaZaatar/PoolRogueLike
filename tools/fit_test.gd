extends SceneTree
## Every card on every screen: does its text stay inside the card?
## godot --path . -s tools/fit_test.gd [-- <out dir for a picture of the cue screen>]
var bad := 0
var seen := 0

func cards(n: Node, where: String) -> void:
	if n.get_script() and n.get_script().get_global_name() == "Card":
		seen += 1
		for v in n.get_children():
			if v is VBoxContainer and v.position.y + v.get_combined_minimum_size().y > n.custom_minimum_size.y - 8:
				bad += 1
				print("FAIL %s: %s runs over by %d" % [where, v.get_child(0).text, v.position.y + v.get_combined_minimum_size().y - n.custom_minimum_size.y + 8])
	for c in n.get_children(): cards(c, where)

func _initialize() -> void:
	await process_frame
	var S := root.get_node("Save"); var R := root.get_node("Run"); var D := root.get_node("Data")
	S.enabled = false; S.s.seen_help = true
	S.s.unlocked = D.CUES.keys(); S.s.endings = D.CUES.keys(); S.s.stake = 4
	var m: Node = load("res://main.tscn").instantiate()
	root.add_child(m)
	await create_timer(1.0).timeout
	m.choose_cue(); await create_timer(1.6).timeout
	cards(m.current, "cues")
	var a := OS.get_cmdline_user_args()
	if a: root.get_texture().get_image().save_png(a[0] + "/cues.png")
	R.start("house", 0, 1)
	for s in 40:       # enough stock and prizes to see nearly everything
		R.floor_i = s % 9; R.cash = 99
		for q in [["bar", [m]], ["reward", [m, {"base": 9, "strokes": 4, "over": 3}, null, true, {"boss": "", "reward": ["charm", "ball", "hex"][s % 3]}]]]:
			var scr: Control = load("res://scripts/screens/%s.gd" % q[0]).new.callv(q[1])
			root.add_child(scr); await process_frame; await process_frame
			cards(scr, q[0]); scr.queue_free()
	for l in D.LAYOUTS: for mod in D.DOOR_MODS:
		R.floor_i = 8
		var d := {"boss": "", "layout": l, "mod": mod, "reward": "ball"}
		var scr: Control = load("res://scripts/screens/doors.gd").new(m, [d])
		root.add_child(scr); await process_frame; await process_frame
		cards(scr, "doors"); scr.queue_free()
	print("cards ", seen, "\nFAILS ", bad)
	quit(bad)
