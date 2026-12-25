class_name Ui
## Shared look and small widget factory. Everything is built in code: flat ink on paper, square corners.

static var _f := {}
static var _theme: Theme
static var tip_layer: Control


static func font(n: String) -> Font:
	if not _f.has(n):
		_f[n] = load("res://assets/fonts/%s.woff2" % n)
	return _f[n]


static func box(bg: Color, border := Color.TRANSPARENT, w := 0, pad := 14) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(w)
	s.set_content_margin_all(pad)
	s.anti_aliasing = false
	return s


static func theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font = font("barlow500")
	t.default_font_size = 24
	t.set_color("font_color", "Label", Data.INK)
	t.set_color("default_color", "RichTextLabel", Data.INK)
	t.set_font("bold_font", "RichTextLabel", font("barlow700"))
	t.set_font("font", "Button", font("league"))
	t.set_font_size("font_size", "Button", 36)
	t.set_color("font_color", "Button", Data.INK)
	for k in ["font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		t.set_color(k, "Button", Data.PAPER)
	t.set_color("font_disabled_color", "Button", Color(Data.DIM, 0.6))
	var st := {"normal": box(Data.CARD, Data.INK, 4, 8), "hover": box(Data.RED, Data.INK, 4, 8),
		"pressed": box(Data.INK, Data.INK, 4, 8), "disabled": box(Data.PAPER, Color(Data.DIM, 0.5), 3, 8)}
	for k: String in st:
		st[k].content_margin_left = 24
		st[k].content_margin_right = 24
		t.set_stylebox(k, "Button", st[k])
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_stylebox("panel", "PanelContainer", box(Data.CARD, Data.INK, 4, 24))
	var track := box(Data.INK, Data.INK, 0, 0)
	track.content_margin_top = 4
	track.content_margin_bottom = 4
	t.set_stylebox("slider", "HSlider", track)
	t.set_stylebox("grabber_area", "HSlider", box(Data.RED, Data.RED, 0, 0))
	t.set_stylebox("grabber_area_highlight", "HSlider", box(Data.RED, Data.RED, 0, 0))
	var knob := GradientTexture2D.new()
	knob.width = 18
	knob.height = 34
	knob.gradient = Gradient.new()
	knob.gradient.colors = PackedColorArray([Data.INK, Data.INK])
	for k in ["grabber", "grabber_highlight", "grabber_disabled"]:
		t.set_icon(k, "HSlider", knob)
	_theme = t
	return t


static func label(text: String, size := 24, color := Data.INK, f := "barlow500", align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font(f))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = align
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Brush script, for names and titles.
static func script(text: String, size: int, color := Data.RED, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	return label(text, size, color, "yellowtail", align)


## Tall poster capitals.
static func poster(text: String, size: int, color := Data.INK, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	return label(text.to_upper(), size, color, "league", align)


static func wrap(text: String, size: int, width: float, color := Data.INK, center := false) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r.custom_minimum_size.x = width
	r.add_theme_font_size_override("normal_font_size", size)
	r.add_theme_font_size_override("bold_font_size", size)
	r.add_theme_color_override("default_color", color)
	r.text = ("[center]%s[/center]" if center else "%s") % Data.bb(text)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func button(text: String, cb: Callable, size := 36, primary := false) -> Button:
	var b := Button.new()
	b.text = text.to_upper()
	b.add_theme_font_size_override("font_size", size)
	b.focus_mode = Control.FOCUS_NONE
	if primary:
		var n := box(Data.RED, Data.INK, 4, 8)
		n.content_margin_left = 30
		n.content_margin_right = 30
		var h := n.duplicate()
		h.bg_color = Data.INK
		b.add_theme_stylebox_override("normal", n)
		b.add_theme_stylebox_override("hover", h)
		b.add_theme_color_override("font_color", Data.PAPER)
	b.mouse_entered.connect(func(): if not b.disabled: Sfx.play("hover", -10))
	b.pressed.connect(func():
		Sfx.play("click", -5)
		if cb.is_valid():
			cb.call())
	return b


## Same button, different margins (left/right, top/bottom).
static func tighten(b: Button, x: float, y: float, bottom := -1.0) -> void:
	for k: String in ["normal", "hover", "pressed", "disabled"]:
		var s: StyleBoxFlat = theme().get_stylebox(k, "Button").duplicate()
		s.content_margin_left = x
		s.content_margin_right = x
		s.content_margin_top = y
		s.content_margin_bottom = bottom if bottom >= 0 else y
		b.add_theme_stylebox_override(k, s)


static func vbox(sep := 12, align := BoxContainer.ALIGNMENT_BEGIN) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	v.alignment = align
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return v


static func hbox(sep := 12, align := BoxContainer.ALIGNMENT_BEGIN) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	h.alignment = align
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return h


static func rule(w := 5, color := Data.INK) -> ColorRect:
	var c := ColorRect.new()
	c.color = color
	c.custom_minimum_size.y = w
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func image(path: String, size: Vector2, tint := Color.WHITE) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load(path)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = size
	t.size = size
	t.modulate = tint
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.pivot_offset = size / 2
	return t


static func icon(name: String, size: float, tint := Data.INK) -> TextureRect:
	return image("res://assets/icons/%s.png" % name, Vector2(size, size), tint)


## One of the carved characters, `h` pixels tall.
static func figure(name: String, h: float) -> TextureRect:
	return image("res://assets/figures/%s.png" % name, Vector2(h * 0.6, h))


static func ball(num: int, kind: String, size: float) -> ColorRect:
	var c := ColorRect.new()
	c.custom_minimum_size = Vector2(size, size)
	c.size = Vector2(size, size)
	c.material = ball_material(num, kind)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func ball_material(num: int, kind: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/ball.gdshader")
	m.set_shader_parameter("digits", load("res://assets/print/digits.png"))
	m.set_shader_parameter("num", num)
	m.set_shader_parameter("kind", TableView.KIND_IDS[kind])
	m.set_shader_parameter("rot", Basis())
	return m


static func full(c: Control) -> Control:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return c


static func center(child: Control) -> CenterContainer:
	var c := CenterContainer.new()
	full(c)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(child)
	return c


## A plain block of ink at a fixed place on the sheet.
static func block(parent: Control, r: Rect2, color := Data.PAPER) -> ColorRect:
	var c := ColorRect.new()
	c.color = color
	c.position = r.position
	c.size = r.size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	return c


static func sheet(parent: Control) -> void:
	var c := ColorRect.new()
	c.color = Data.PAPER
	full(c)
	parent.add_child(c)


static func pop(c: Control, delay := 0.0) -> void:
	c.modulate.a = 0.0
	c.pivot_offset = c.size / 2 if c.size.x > 0 else c.custom_minimum_size / 2
	c.scale = Vector2(1.12, 1.12)
	var tw := c.create_tween().set_parallel()
	tw.tween_property(c, "modulate:a", 1.0, 0.06).set_delay(delay)
	tw.tween_property(c, "scale", Vector2.ONE, 0.16).set_delay(delay).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


static func punch(c: Control, amt := 1.25) -> void:
	c.pivot_offset = c.size / 2
	c.scale = Vector2.ONE * amt
	c.create_tween().tween_property(c, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Attach a rich tooltip. `get_text` returns [title, body, color, footer].
static func tip(c: Control, get_text: Callable) -> void:
	c.mouse_entered.connect(func(): _show_tip(c, get_text.call()))
	c.mouse_exited.connect(hide_tip)
	c.tree_exiting.connect(hide_tip)


static func hide_tip() -> void:
	if is_instance_valid(tip_layer):
		for x in tip_layer.get_children():
			x.queue_free()


static func _show_tip(c: Control, t: Array) -> void:
	hide_tip()
	if t.is_empty() or not is_instance_valid(tip_layer):
		return
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(Data.CARD, Data.INK, 4, 16))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := vbox(4)
	v.add_child(poster(t[0], 34, t[2]))
	v.add_child(Ui.wrap(t[1], 23, 300))
	if t.size() > 3 and t[3] != "":
		v.add_child(label(t[3], 20, Data.DIM, "barlow700"))
	p.add_child(v)
	p.modulate.a = 0
	tip_layer.add_child(p)
	await c.get_tree().process_frame
	if not is_instance_valid(p) or not is_instance_valid(c):
		return
	p.reset_size()
	var r := c.get_global_rect()
	r.position -= tip_layer.global_position
	var vs := tip_layer.size
	var x := r.end.x + 12
	if x + p.size.x > vs.x - 8:
		x = r.position.x - p.size.x - 12
	p.position = Vector2(maxf(8, x), clampf(r.get_center().y - p.size.y / 2, 8, vs.y - p.size.y - 8))
	if r.position.y > vs.y * 0.8:     # bottom strip: sit above it, not over the neighbours
		p.position = Vector2(clampf(r.get_center().x - p.size.x / 2, 8, vs.x - p.size.x - 8), 878 - p.size.y)
	elif r.end.y < 100:               # top strip: hang below it
		p.position = Vector2(clampf(r.get_center().x - p.size.x / 2, 8, vs.x - p.size.x - 8), 100)
	p.modulate.a = 1


static func charm_tip(id: String, entry := {}, footer := "") -> Array:
	var d: Dictionary = Data.CHARMS[id]
	var body: String = d.desc
	if not entry.is_empty():
		match id:
			"cat": body += "\nNow: [b]+%d[/b] mult." % entry.n
			"bones": body += "\nNow: [b]+%d[/b] points." % (int(entry.n) / 4)
			"tips": body += "\n[b]%d[/b] to go." % (4 - int(entry.n) % 4)
			"tail": body += "\nNow: [b]+%d[/b] mult." % Run.tail_mult()
			"coat": body += "\nNow: [b]+%d[/b] mult." % Run.coat_mult()
			"goods": body += "\nNow: [b]+%d[/b] mult." % Run.goods_mult()
			"skeleton": body += "\nNow: [b]+%d[/b] mult." % Run.skeleton_mult()
			"clean": body += "\nNow: [b]x%s[/b]." % String.num(Run.clean_x(), 1)
			"mirror":
				var i := Run.charms.find(entry)
				body += "\nReflecting: [b]%s[/b]." % (Data.CHARMS[Run.charms[i - 1].id].name if i > 0 else "nothing")
	return [d.name, body, Data.charm_color(id), footer]
