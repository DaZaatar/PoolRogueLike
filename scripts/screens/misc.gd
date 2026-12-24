class_name NoticeScreen
extends Control
## One-message interstitial.

var a: Array


func _init(m: Node, title: String, text: String, btn: String, cb: Callable) -> void:
	a = [m, title, text, btn, cb]


func _ready() -> void:
	Ui.full(self)
	add_child(Ui.backdrop(Color("8a1408"), 0.88))
	var v := Ui.vbox(24, BoxContainer.ALIGNMENT_CENTER)
	add_child(Ui.center(v))
	var i := Ui.image("res://assets/portraits/scratch.png", 420)
	v.add_child(i)
	v.add_child(Ui.label(a[1], 64, Data.RED, "limelight", HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(Ui.wrap(a[2], 30, 900, Data.CREAM, true))
	var b := Ui.button(a[3], a[4], 32)
	b.size_flags_horizontal = SIZE_SHRINK_CENTER
	v.add_child(b)
