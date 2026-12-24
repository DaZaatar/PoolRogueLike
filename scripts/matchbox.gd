class_name Matchbox
extends Control
## A charm, printed as a matchbox label. Black, green or red ink by rarity.

var id := ""
var named := true
var _tex: Texture2D


func _init(charm: String, box := Vector2(96, 176), with_name := true) -> void:
	id = charm
	named = with_name
	custom_minimum_size = box
	size = box
	_tex = load("res://assets/icons/%s.png" % Data.CHARMS[id].icon)
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	pivot_offset = box / 2


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var tab := size.y * 0.17 if named else 0.0
	draw_rect(r, Data.charm_color(id))
	var pic := minf(size.x, size.y - tab) * 0.76
	draw_texture_rect(_tex, Rect2(Vector2(size.x - pic, size.y - tab - pic) / 2, Vector2(pic, pic)), false, Data.PAPER)
	if named:
		draw_rect(Rect2(0, size.y - tab, size.x, tab), Data.CARD)
		draw_line(Vector2(0, size.y - tab), Vector2(size.x, size.y - tab), Data.INK, 4)
		var f := Ui.font("league")
		var t: String = Data.CHARMS[id].name.to_upper()
		var fs := 21
		while fs > 12 and f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > size.x - 12:
			fs -= 1
		draw_string(f, Vector2(0, size.y - tab / 2 + fs * 0.38), t, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, Data.INK)
	draw_rect(r.grow(-2), Data.INK, false, 4)
