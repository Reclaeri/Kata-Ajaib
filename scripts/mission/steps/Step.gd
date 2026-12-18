extends Control
## Dasar semua aktivitas. Koordinat desain 880x455 (dikali UI.S oleh UI).
signal say(text: String)
signal good(text: String)
signal bad(text: String)
signal done

var d: Array
var _over := false
var hint_node: Control   # kontrol jawaban benar; disorot oleh reveal()

func setup(data: Array) -> void:
	d = data

func finish(text: String, wait: float = 2.2) -> void:
	if _over:
		return
	_over = true
	good.emit(text)
	var t := create_tween()
	t.tween_interval(wait)
	# Bila narator (VO) masih berbicara, tunggu selesai dulu agar pujian tidak terpotong.
	t.tween_callback(VoiceManager.run_when_idle.bind(func() -> void: done.emit()))

## Gaya tombol seragam: putih/warna dengan alas tebal seperti permen.
func skin(b: Button, color: Color, border: Color = Color(0, 0, 0, 0)) -> Button:
	var edge := border if border.a > 0 else color.darkened(0.25)
	for state in ["normal", "hover", "pressed", "disabled"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = color.lightened(0.08) if state == "hover" else color
		sb.set_corner_radius_all(int(30 * UI.S))
		sb.set_border_width_all(int(4 * UI.S))
		sb.border_width_bottom = int((4 if state == "pressed" else 11) * UI.S)
		sb.border_color = edge
		sb.shadow_color = Color(0.2, 0.1, 0.3, 0.2)
		sb.shadow_size = int(6 * UI.S)
		b.add_theme_stylebox_override(state, sb)
	var ink := Color("3b2a6b") if color.get_luminance() > 0.75 else Color.WHITE
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color"]:
		b.add_theme_color_override(k, ink)
	return b

## Gambar benda, atau tokoh bila diawali "@". "@bimo:bingung" = tokoh dengan ekspresi tertentu.
func art(parent: Node, id: String, x: float, y: float, w: float, h: float) -> TextureRect:
	var path := Assets.obj(id)
	if id.begins_with("@"):
		var parts := id.substr(1).split(":")
		path = Assets.character(parts[0], parts[1] if parts.size() > 1 else "senang")
	return UI.icon(parent, path, x, y, w, h)

## Sorot jawaban benar (dipakai tombol Petunjuk kelas 1 dan bantuan otomatis).
func reveal() -> void:
	if hint_node and is_instance_valid(hint_node) and not _over and not hint_node.has_meta("pulsed"):
		hint_node.set_meta("pulsed", true)
		UI.pulse(hint_node)
		UI.sparkle_burst(self, (hint_node.global_position.x + hint_node.size.x / 2.0 - global_position.x) / UI.S, (hint_node.global_position.y - global_position.y) / UI.S, 6)

func card(obj: String, text: String, x: float, y: float, w: float, h: float, color: Color = Color.WHITE) -> Button:
	var b := skin(UI.button(self, "", color, x, y, w, h), color, Color("ffb627"))
	if text == "":
		art(b, obj, 18, 14, w - 36, h - 40)
	else:
		art(b, obj, 18, 18, w - 36, h - 130)
		UI.panel(b, Color("fff1c4"), 14, h - 108, w - 28, 86, 20).mouse_filter = Control.MOUSE_FILTER_IGNORE
		UI.label(b, text, 24, h - 108, w - 48, 86, 25, Color("3b2a6b"))
	return b
