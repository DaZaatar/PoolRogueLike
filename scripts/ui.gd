class_name Ui
## Shared look and small widget factory. Everything is built in code against one theme.

static var _f := {}
static var _theme: Theme
static var tip_layer: Control


static func font(n: String) -> Font:
	if not _f.has(n):
		_f[n] = load("res://assets/fonts/%s.woff2" % n)
	return _f[n]


static func box(bg: Color, border := Color.TRANSPARENT, w := 0, radius := 6, pad := 14) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(w)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(pad)
	s.anti_aliasing_size = 0.8
	return s


static func theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font = font("barlow500")
	t.default_font_size = 24
	t.set_color("font_color", "Label", Data.CREAM)
	t.set_color("default_color", "RichTextLabel", Data.CREAM)
	t.set_font("bold_font", "RichTextLabel", font("barlow700"))
	t.set_font("font", "Button", font("barlow700"))
	t.set_font_size("font_size", "Button", 28)
	t.set_color("font_color", "Button", Data.CREAM)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_focus_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", Data.BRASS)
	t.set_color("font_disabled_color", "Button", Color(Data.DIM, 0.5))
	var pad := 12
	var bn := box(Color("2a171c"), Color("7a5530"), 2, 5, pad)
	var bh := box(Color("a8301f"), Data.BRASS, 2, 5, pad)
	var bd := box(Color("1a1014"), Color("3a2a26"), 2, 5, pad)
	for s: StyleBoxFlat in [bn, bh, bd]:
		s.content_margin_left = 26
		s.content_margin_right = 26
	t.set_stylebox("normal", "Button", bn)
	t.set_stylebox("hover", "Button", bh)
	t.set_stylebox("pressed", "Button", box(Color("6e1d14"), Data.BRASS, 2, 5, pad))
	t.set_stylebox("disabled", "Button", bd)
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_stylebox("panel", "PanelContainer", box(Color("180d12f2"), Color("5a3d28"), 2, 8, 22))
	_theme = t
	return t


static func label(text: String, size := 24, color := Data.CREAM, f := "barlow500", align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font(f))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = align
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func wrap(text: String, size: int, width: float, color := Data.CREAM, center := false) -> RichTextLabel:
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


static func button(text: String, cb: Callable, size := 28) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_entered.connect(func(): if not b.disabled: Sfx.play("hover", -10))
	b.pressed.connect(func():
		Sfx.play("click", -5)
		if cb.is_valid():
			cb.call())
	return b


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


static func image(path: String, size: float, tint := Color.WHITE) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load(path)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(size, size)
	t.modulate = tint
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.pivot_offset = Vector2(size, size) / 2
	return t


static func icon(name: String, size: float, tint := Data.CREAM) -> TextureRect:
	return image("res://assets/icons/%s.png" % name, size, tint)


static func ball(num: int, kind: String, size: float) -> ColorRect:
	var c := ColorRect.new()
	c.custom_minimum_size = Vector2(size, size)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/ball_icon.gdshader")
	m.set_shader_parameter("tex", load("res://assets/textures/ball_%d.png" % num))
	m.set_shader_parameter("kind", TableView.KIND_IDS[kind])
	c.material = m
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func full(c: Control) -> Control:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return c


static func center(child: Control) -> CenterContainer:
	var c := CenterContainer.new()
	full(c)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(child)
	return c


static func backdrop(tint := Color(0.55, 0.12, 0.08), strength := 0.86) -> ColorRect:
	var r := ColorRect.new()
	full(r)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/backdrop.gdshader")
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("strength", strength)
	r.material = m
	return r


static func pop(c: Control, delay := 0.0) -> void:
	c.modulate.a = 0.0
	c.pivot_offset = c.size / 2 if c.size.x > 0 else c.custom_minimum_size / 2
	c.scale = Vector2(0.86, 0.86)
	var tw := c.create_tween().set_parallel()
	tw.tween_property(c, "modulate:a", 1.0, 0.18).set_delay(delay)
	tw.tween_property(c, "scale", Vector2.ONE, 0.32).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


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
	p.add_theme_stylebox_override("panel", box(Color("120a0ef8"), t[2], 2, 6, 16))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := vbox(6)
	v.add_child(label(t[0], 26, t[2], "barlow700"))
	v.add_child(wrap(t[1], 21, 300))
	if t.size() > 3 and t[3] != "":
		v.add_child(label(t[3], 18, Data.DIM))
	p.add_child(v)
	p.modulate.a = 0
	tip_layer.add_child(p)
	await c.get_tree().process_frame
	if not is_instance_valid(p) or not is_instance_valid(c):
		return
	p.reset_size()
	var r := c.get_global_rect()
	var vs := tip_layer.size
	var x := r.end.x + 12
	if x + p.size.x > vs.x - 8:
		x = r.position.x - p.size.x - 12
	p.position = Vector2(maxf(8, x), clampf(r.get_center().y - p.size.y / 2, 8, vs.y - p.size.y - 8))
	p.modulate.a = 1


static func charm_tip(id: String, entry := {}, footer := "") -> Array:
	var d: Dictionary = Data.CHARMS[id]
	var body: String = d.desc
	if not entry.is_empty():
		match id:
			"cat": body += "\nNow: [b]+%d[/b] mult." % entry.n
			"bones": body += "\nNow: [b]+%d[/b] points." % (int(entry.n) / 4)
			"tips": body += "\n[b]%d[/b] to go." % (4 - int(entry.n) % 4)
			"tail": body += "\nNow: [b]+%d[/b] mult." % (Run.cash / 4)
			"mirror":
				var i := Run.charms.find(entry)
				body += "\nReflecting: [b]%s[/b]." % (Data.CHARMS[Run.charms[i - 1].id].name if i > 0 else "nothing")
	return [d.name, body, Data.charm_color(id), footer]
