extends SceneTree
## Needs a display (xvfb will do) and --audio-driver Dummy. Checks every sound the code asks for exists, and that
## the layers, the whistled tune, the ducking and the rolling loop start and stop when they should.
var bad := 0
func ck(what: String, ok: bool, info = "") -> void:
	if not ok: bad += 1
	print("PASS " if ok else "FAIL ", what, "  ", info)
func _initialize() -> void:
	await process_frame
	var X := root.get_node("Sfx"); root.get_node("Save").enabled = false
	var re := RegEx.create_from_string("Sfx\\.play\\(\"(\\w+)\"( if [^\"]*else \"(\\w+)\")?"); var names := {}
	for d in ["res://scripts/", "res://scripts/screens/"]:
		for f in DirAccess.get_files_at(d):
			if f.ends_with(".gd"):
				for m in re.search_all(FileAccess.get_file_as_string(d + f)):
					for g in [1, 3]:
						if m.get_string(g) != "": names[m.get_string(g)] = true
	names.erase("voice_")
	for b in root.get_node("Data").BOSSES: names["voice_" + b] = true
	for n: String in names:
		if X.VARIANTS.has(n):
			for i in X.VARIANTS[n]: ck_file(n + str(i))
		else: ck_file(n)
	print(names.size(), " sounds asked for")
	for t in ["bar", "table0", "table1", "table2", "out"] + root.get_node("Data").BOSSES.keys():
		X.music(t); await create_timer(0.05).timeout
		ck("track " + t, X._music[X._cur].playing)
	X.music("shark"); await create_timer(1.4).timeout
	var p: AudioStreamPlayer = X._music[X._cur]
	ck("layered, second layer silent", p.stream is AudioStreamSynchronized and p.stream.get_sync_stream_volume(1) < -60)
	X.heat(true); await create_timer(2.0).timeout
	ck("the 8 wakes: second layer up", p.stream.get_sync_stream_volume(1) > -1, p.stream.get_sync_stream_volume(1))
	ck("old track stopped", not X._music[1 - X._cur].playing)
	var v := p.volume_db; X.tune(1); await create_timer(1.0).timeout
	ck("whistle plays, band drops back", X._tune.playing and p.volume_db < v - 12, p.volume_db - v)
	await create_timer(6.6).timeout
	ck("one phrase only, band back", not X._tune.playing and absf(p.volume_db - v) < 0.5)
	X.tune(4); await create_timer(0.8).timeout; X.hush(); await create_timer(1.6).timeout
	ck("leaving stops the whistle", not X._tune.playing and absf(p.volume_db - v) < 0.5)
	for i in 20: X.roll(0.6); await process_frame
	ck("balls rolling", X._roll.playing); await create_timer(0.8).timeout; ck("and stopping", not X._roll.playing)
	X.music("bar"); await create_timer(0.3).timeout; X.music("widow"); await create_timer(0.3).timeout; X.music("bar"); await create_timer(2.0).timeout
	ck("quick track changes settle on one", X._music[X._cur].playing and not X._music[1 - X._cur].playing and absf(X._music[X._cur].volume_db - X._mdb()) < 0.5)
	print("FAILS ", bad); quit(bad)
func ck_file(n: String) -> void:
	if not ResourceLoader.exists("res://assets/audio/%s.ogg" % n): ck("file " + n, false)
