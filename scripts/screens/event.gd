class_name EventScreen
extends Control

var main: Node
var id: String
var body: RichTextLabel
var opts: VBoxContainer


func _init(m: Node, e: String) -> void:
	main = m
	id = e


func _ready() -> void:
	Ui.full(self)
	add_child(Ui.backdrop(Color("3a2a7a"), 0.88))
	add_child(RunBar.new(main))
	var d: Dictionary = Data.EVENTS[id]
	var h := Ui.hbox(70, BoxContainer.ALIGNMENT_CENTER)
	add_child(Ui.center(h))
	var ic := Ui.icon(d.icon, 380, Color("cfc0ff"))
	h.add_child(ic)
	Ui.pop(ic, 0.1)
	var v := Ui.vbox(20, BoxContainer.ALIGNMENT_CENTER)
	h.add_child(v)
	v.add_child(Ui.label(d.name, 56, Data.CREAM, "limelight"))
	body = Ui.wrap(d.text, 30, 760)
	v.add_child(body)
	opts = Ui.vbox(12)
	v.add_child(opts)
	for o: Dictionary in d.options:
		var b := Ui.button("%s\n%s" % [o.label, o.hint], _pick.bind(o.fx), 25)
		b.custom_minimum_size.x = 760
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.disabled = not Run.event_ok(o.get("need", ""))
		opts.add_child(b)


func _pick(fx: String) -> void:
	if fx == "none":
		main.bar()
		return
	Sfx.play("heat")
	body.text = Run.apply_event(fx)
	for c in opts.get_children():
		c.queue_free()
	opts.add_child(Ui.button("On to the bar", main.bar))
