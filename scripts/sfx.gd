extends Node
## One-shot sounds, and looped music that crossfades and lifts when the 8 wakes.
## All the music is in C, so anything played on it (chimes, voices) steps through SCALE to stay in tune.

var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _music: Array[AudioStreamPlayer] = []
var _cur := 0
var _track := ""
var _hot := false
var _fade: Tween
var _roll: AudioStreamPlayer
var _roll_v := 0.0
var _tune: AudioStreamPlayer
var _tune_tw: Tween
var _duck := 0.0
const VARIANTS := {"clack": 6, "rail": 3, "pocket": 3, "crack": 2}
const SCALE := [0, 3, 5, 7, 10]
const PHRASE := 4.615      # seconds in each of the tune's four phrases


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
	_roll = AudioStreamPlayer.new()
	add_child(_roll)
	_tune = AudioStreamPlayer.new()
	add_child(_tune)


func _process(delta: float) -> void:
	# music: ease the hot layer and any ducking towards where they should be
	var p := _music[_cur]
	if p.stream is AudioStreamSynchronized:
		var v := db_to_linear(p.stream.get_sync_stream_volume(1))
		p.stream.set_sync_stream_volume(1, linear_to_db(maxf(0.0001, move_toward(v, 1.0 if _hot else 0.0, delta / 1.5))))
	if _roll.playing:
		_roll.volume_db = linear_to_db(maxf(0.0001, _roll_v * Save.s.sfx * 0.5))
		if _roll_v < 0.005:
			_roll.stop()
	_roll_v = move_toward(_roll_v, 0.0, delta * 3.0)


func _stream(n: String) -> AudioStream:
	if not _streams.has(n):
		_streams[n] = load("res://assets/audio/%s.ogg" % n)
	return _streams[n]


## Step k of the scale the music is in, as a pitch.
func step(k: int) -> float:
	return pow(2.0, (SCALE[posmod(k, 5)] + 12 * floori(k / 5.0)) / 12.0)


## Balls running over the cloth. Call every frame while they do; it dies away by itself.
func roll(v: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	_roll_v = maxf(_roll_v, clampf(v, 0.0, 1.0))
	_roll.pitch_scale = 0.75 + 0.5 * _roll_v
	if not _roll.playing and _roll_v > 0.02:
		var st: AudioStreamOggVorbis = _stream("roll")
		st.loop = true
		_roll.stream = st
		_roll.volume_db = -60
		_roll.play(randf() * 3.0)


## The tune you whistle, as far as you remember it: 1 to 4 phrases. The band drops back to let you hear it.
func tune(phrases: int) -> void:
	if Save.s.sfx <= 0.01 or phrases <= 0 or DisplayServer.get_name() == "headless":
		return
	hush(0.0)
	_tune.stream = _stream("whistle")
	_tune.volume_db = linear_to_db(Save.s.sfx) - 3
	_tune.play()
	_tune_tw = create_tween()
	_tune_tw.tween_method(_set_duck, _duck, -16.0, 0.5)
	_tune_tw.tween_interval(PHRASE * mini(phrases, 4) - 0.55)
	if phrases < 4:
		_tune_tw.tween_property(_tune, "volume_db", -50.0, 0.3)
		_tune_tw.tween_callback(_tune.stop)
	_tune_tw.tween_method(_set_duck, -16.0, 0.0, 2.0)


## Stop whistling.
func hush(fade := 0.4) -> void:
	if _tune_tw and _tune_tw.is_valid():
		_tune_tw.kill()
		_tune_tw = create_tween().set_parallel()
		_tune_tw.tween_property(_tune, "volume_db", -50.0, fade)
		_tune_tw.tween_method(_set_duck, _duck, 0.0, fade + 0.6)
		_tune_tw.chain().tween_callback(_tune.stop)
	if fade <= 0.0:
		if _tune_tw:
			_tune_tw.kill()
		_tune.stop()


func _set_duck(v: float) -> void:
	_duck = v
	_music[_cur].volume_db = _mdb()


## exact: no pitch wobble, for anything that has to be in tune.
func play(n: String, vol_db := 0.0, pitch := 1.0, exact := false) -> void:
	if Save.s.sfx <= 0.01 or DisplayServer.get_name() == "headless":
		return
	var key := n
	if VARIANTS.has(n):
		key = n + str(randi() % int(VARIANTS[n]))
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _stream(key)
	p.volume_db = vol_db + linear_to_db(Save.s.sfx)
	p.pitch_scale = pitch if exact else pitch * randf_range(0.97, 1.03)
	p.play()


## Whether the band is giving it everything (the 8 is awake).
func heat(on: bool) -> void:
	_hot = on


func music(n: String) -> void:
	if n == _track or DisplayServer.get_name() == "headless":
		return
	_track = n
	_hot = false
	var old := _music[_cur]
	_cur = 1 - _cur
	var p := _music[_cur]
	var st: AudioStreamOggVorbis = _stream("music_" + n)
	st.loop = true
	p.stream = st
	if ResourceLoader.exists("res://assets/audio/music_%s_hot.ogg" % n):
		var hot: AudioStreamOggVorbis = _stream("music_%s_hot" % n)
		hot.loop = true
		var both := AudioStreamSynchronized.new()
		both.stream_count = 2
		both.set_sync_stream(0, st)
		both.set_sync_stream(1, hot)
		both.set_sync_stream_volume(1, -80.0)
		p.stream = both
	p.volume_db = -40
	p.play()
	if _fade:
		_fade.kill()
	_fade = create_tween().set_parallel()
	var tw := _fade
	tw.tween_property(p, "volume_db", _mdb(), 1.2)
	tw.tween_property(old, "volume_db", -60.0, 1.6)
	tw.chain().tween_callback(old.stop)


func _mdb() -> float:
	return linear_to_db(maxf(0.0001, Save.s.music * 0.8)) + _duck


func refresh_volume() -> void:
	if _fade:
		_fade.kill()
		_music[1 - _cur].stop()
	_music[_cur].volume_db = _mdb()
