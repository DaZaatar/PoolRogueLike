class_name NoticeScreen
extends Control
## One-message interstitial.

var a: Array


func _init(m: Node, title: String, text: String, btn: String, cb: Callable, fig := "scratch") -> void:
	a = [m, title, text, btn, cb, fig]


func _ready() -> void:
	Ui.full(self)
	Ui.sheet(self)
	var f := Ui.figure(a[5], 1000)
	add_child(f)
	f.position = Vector2(60, 90)
	var v := Ui.vbox(34)
	add_child(v)
	v.position = Vector2(740, 230)
	v.add_child(Ui.script(a[1], 118))
	v.add_child(Ui.wrap(a[2], 46, 1080))
	var b := Ui.button(a[3], a[4], 64, true)
	b.size_flags_horizontal = SIZE_SHRINK_BEGIN
	v.add_child(b)
