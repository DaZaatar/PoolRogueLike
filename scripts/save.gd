extends Node
## Persistent settings, unlocks and lifetime stats (user://save.cfg).

const PATH := "user://save.cfg"
var enabled := true

var s := {
	"music": 0.7, "sfx": 0.9, "fullscreen": false, "shake": true, "fast": false, "press": true,
	"seen_help": false,
	"unlocked": ["house"], "best_floor": 0, "wins": 0, "runs": 0, "pots": 0, "best_shot": 0,
	"stake": 0, "last_cue": "house", "strict": false, "endless": false, "best_endless": 0, "slow_clock": false,
	# the story so far: what each boss remembers, endings seen, bar lines heard, how the last run went
	"bosses": {}, "endings": [], "heard": [], "last_run": "none",
}


func _ready() -> void:
	var c := ConfigFile.new()
	if c.load(PATH) == OK:
		for k in s:
			var v: Variant = c.get_value("save", k, s[k])
			if typeof(v) == typeof(s[k]):
				s[k] = v
	apply()


func apply() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var want := DisplayServer.WINDOW_MODE_FULLSCREEN if s.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != want and (s.fullscreen or DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN):
		DisplayServer.window_set_mode(want)


func write() -> void:
	if not enabled:
		return
	var c := ConfigFile.new()
	for k in s:
		c.set_value("save", k, s[k])
	c.save(PATH)


func unlock(cue: String) -> bool:
	if cue in s.unlocked:
		return false
	s.unlocked.append(cue)
	write()
	return true
