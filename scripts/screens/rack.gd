class_name RackOverlay
extends Control
## Pick which ball in the rack gets a finish.

var main: Node
var t: String
var kind: String
var cb: Callable


func _init(m: Node, title: String, k: String, c: Callable) -> void:
	main = m
	t = title
	kind = k
	cb = c


func _ready() -> void:
	Ui.full(self)
	mouse_filter = MOUSE_FILTER_STOP
	Ui.sheet(self)
	var v := Ui.vbox(26, BoxContainer.ALIGNMENT_CENTER)
	add_child(Ui.center(v))
	v.add_child(Ui.script(t, 96, Data.RED, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(Ui.wrap(Data.KINDS[kind].desc, 36, 1200, Data.INK, true))
	var g := GridContainer.new()
	g.columns = 7
	g.add_theme_constant_override("h_separation", 18)
	g.add_theme_constant_override("v_separation", 18)
	g.size_flags_horizontal = SIZE_SHRINK_CENTER
	v.add_child(g)
	for i in Run.rack.size():
		var r: Dictionary = Run.rack[i]
		var pic := Ui.ball(r.num, r.kind, 150)
		var c := Card.make(pic, Data.KINDS[r.kind].name, "", Data.GREEN, func():
			main.close_overlay()
			cb.call(i), {"w": 210, "h": 250, "block": 188, "ts": 36})
		c.mouse_entered.connect(func(): pic.material.set_shader_parameter("kind", TableView.KIND_IDS[kind]))
		c.mouse_exited.connect(func(): pic.material.set_shader_parameter("kind", TableView.KIND_IDS[r.kind]))
		g.add_child(c)
	var b := Ui.button("Never mind", main.close_overlay, 40)
	b.size_flags_horizontal = SIZE_SHRINK_CENTER
	v.add_child(b)
