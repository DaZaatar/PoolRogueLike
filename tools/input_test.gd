extends SceneTree
## Drives a shot with synthetic mouse events and checks that it fires in the aimed direction.
func ev(pos: Vector2, btn := 0, pressed := false) -> void:
	Input.warp_mouse(pos)
	await create_timer(0.15).timeout
	if btn:
		var e := InputEventMouseButton.new()
		e.button_index = btn; e.pressed = pressed; e.position = pos; e.global_position = pos
		Input.parse_input_event(e)
		await create_timer(0.15).timeout

func _initialize() -> void:
	await process_frame
	var S := root.get_node("Save"); S.enabled = false; S.s.seen_help = true
	root.get_node("Run").start("house", 0, 3)
	var m: Node = load("res://main.tscn").instantiate()
	root.add_child(m)
	await create_timer(1.5).timeout
	root.get_node("Run").start("house", 0, 3)
	m.play_table({"boss": "", "layout": "classic", "mod": "none", "reward": "charm"})
	await create_timer(5.0).timeout
	var t: Control = m.current
	print("state (2=aim): ", t.state)
	var tgt: Vector2 = t.view.to_screen(Vector2(5.4, 0), 0.36)
	await ev(tgt)
	print("aim ", t.aim, " (want ~(1,0))")
	await ev(tgt, 1, true)
	await ev(tgt - Vector2(150, 0)); print("state (3=charge): ", t.state, " power ", t.power)
	await ev(tgt - Vector2(150, 0), 2, true); print("after right-click cancel: ", t.state)
	await ev(tgt - Vector2(150, 0), 1, false); print("still aiming: ", t.state)
	await ev(tgt, 2, true); print("place (1): ", t.state)
	await ev(t.view.to_screen(Vector2(-8, 2), 0.36)); await ev(t.view.to_screen(Vector2(-8, 2), 0.36), 1, true); await ev(t.view.to_screen(Vector2(-8, 2), 0.36), 1, false)
	print("placed ", t.rules.sim.cue().pos, " state ", t.state)
	await ev(tgt); await ev(tgt, 1, true); await ev(tgt - Vector2(300, -45)); await ev(tgt - Vector2(300, -45), 1, false)
	print("fired: ", t.state, " power ", t.power, " hit something: ", t.rules.sim.first_contact)
	quit()
