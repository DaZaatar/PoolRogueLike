extends Node
## One-shot sounds with light pitch variation, and crossfading looped music.

var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _music: Array[AudioStreamPlayer] = []
var _cur := 0
var _track := ""
const VARIANTS := {"clack": 4, "rail": 3, "pocket": 3}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 24:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.volume_db = -80
		add_child(p)
		_music.append(p)


func _stream(n: String) -> AudioStream:
	if not _streams.has(n):
		_streams[n] = load("res://assets/audio/%s.ogg" % n)
	return _streams[n]


func play(n: String, vol_db := 0.0, pitch := 1.0) -> void:
	if Save.s.sfx <= 0.01 or DisplayServer.get_name() == "headless":
		return
	var key := n
	if VARIANTS.has(n):
		key = n + str(randi() % int(VARIANTS[n]))
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _stream(key)
	p.volume_db = vol_db + linear_to_db(Save.s.sfx)
	p.pitch_scale = pitch * randf_range(0.97, 1.03)
	p.play()


func music(n: String) -> void:
	if n == _track or DisplayServer.get_name() == "headless":
		return
	_track = n
	var old := _music[_cur]
	_cur = 1 - _cur
	var p := _music[_cur]
	var st: AudioStreamOggVorbis = _stream("music_" + n)
	st.loop = true
	p.stream = st
	p.volume_db = -40
	p.play()
	var tw := create_tween().set_parallel()
	tw.tween_property(p, "volume_db", _mdb(), 1.2)
	tw.tween_property(old, "volume_db", -60.0, 1.6)
	tw.chain().tween_callback(old.stop)


func _mdb() -> float:
	return linear_to_db(maxf(0.0001, Save.s.music * 0.55))


func refresh_volume() -> void:
	_music[_cur].volume_db = _mdb()
