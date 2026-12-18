extends Node
## Autoload: helper UI kartun pastel. Koordinat yang ditulis di script memakai kanvas desain 1280x720,
## otomatis diskalakan (S = 1.5) ke 1920x1080. Aset gambar selalu lewat kelas Assets.

const S := 1.5
const W := 1280.0
const H := 720.0

var _bold: Font
var _tap_layer: CanvasLayer

func _ready() -> void:
	_tap_layer = CanvasLayer.new()
	_tap_layer.layer = 90
	add_child(_tap_layer)
	var f: Font = null
	if ResourceLoader.exists(Assets.FONT):
		f = load(Assets.FONT) as Font
	if f != null:
		var fv := FontVariation.new()
		fv.base_font = f
		var ts := TextServerManager.get_primary_interface()
		if ts != null:
			fv.variation_opentype = {ts.name_to_tag("wght"): 700}
		_bold = fv
	else:
		var fb := FontVariation.new()
		fb.base_font = ThemeDB.fallback_font
		fb.variation_embolden = 0.9
		_bold = fb

## Setiap sentuhan memunculkan bintang kecil (umpan balik untuk anak). Input tidak ditahan.
func _input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		var at: Vector2 = ev.position
		for i in 5:
			var d := randf_range(20, 36) * S
			var t := TextureRect.new()
			t.texture = Assets.load_tex("res://assets/effects/%s.png" % ["bintang_kecil", "hati", "kilau"][i % 3])
			t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			t.mouse_filter = Control.MOUSE_FILTER_IGNORE
			t.size = Vector2(d, d)
			t.pivot_offset = t.size / 2.0
			t.position = at - t.size / 2.0
			_tap_layer.add_child(t)
			var to := at + Vector2.from_angle(TAU * i / 5.0 + randf() * 0.6) * randf_range(45, 80) * S - t.size / 2.0
			var tw := t.create_tween()
			tw.tween_property(t, "position", to, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(t, "rotation", randf_range(-2.0, 2.0), 0.4)
			tw.parallel().tween_property(t, "modulate:a", 0.0, 0.4).set_ease(Tween.EASE_IN)
			tw.tween_callback(t.queue_free)

const PARTY := [Color("ff6f91"), Color("ffc933"), Color("3ec46d"), Color("2f9bff"), Color("8e6bff"), Color("ff8a4c")]

## Untaian bendera warna-warni di tepi atas layar.
func bunting(parent: Node) -> void:
	var c := draw_layer(parent)
	c.draw.connect(func() -> void:
		var rope := PackedVector2Array()
		for i in 65:
			rope.append(Vector2(i * 20.0, 2.0 + 16.0 * absf(sin(i * PI / 16.0))))
		for i in range(1, 64, 3):
			var a := rope[i - 1]
			var b := rope[i + 1]
			var tip := (a + b) / 2.0 + Vector2(0, 30)
			c.draw_colored_polygon(PackedVector2Array([a, b, tip]), PARTY[(i / 3) % PARTY.size()])
			c.draw_polyline(PackedVector2Array([a, tip, b]), Color.WHITE, 2.5, true)
		c.draw_polyline(rope, Color.WHITE, 4.0, true))

## Balon yang naik pelan sambil bergoyang.
func balloons(parent: Node, count: int = 4) -> void:
	for i in count:
		var c := Control.new()
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.scale = Vector2(S, S) * randf_range(0.8, 1.1)
		var col: Color = PARTY[i % PARTY.size()]
		c.draw.connect(func() -> void:
			c.draw_polyline(PackedVector2Array([Vector2(0, 34), Vector2(-7, 54), Vector2(5, 74), Vector2(-2, 94)]), Color(1, 1, 1, 0.9), 2.0, true)
			c.draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 1.25))
			c.draw_circle(Vector2.ZERO, 27.0, Color(col, 0.9))
			c.draw_circle(Vector2(-9, -9), 7.0, Color(1, 1, 1, 0.55))
			c.draw_set_transform(Vector2.ZERO)
			c.draw_colored_polygon(PackedVector2Array([Vector2(0, 30), Vector2(-6, 40), Vector2(6, 40)]), col))
		# balon berada di tepi kiri/kanan supaya tidak mengganggu teks
		var x := (randf_range(25, 110) if i % 2 == 0 else randf_range(W - 110, W - 25)) * S
		c.position = Vector2(x, randf_range(200, H) * S)
		parent.add_child(c)
		var dur := randf_range(14.0, 22.0)
		var first := c.create_tween()
		first.tween_property(c, "position:y", -140.0 * S, dur * c.position.y / (H * S))
		first.tween_callback(func() -> void:
			var lp := c.create_tween().set_loops()
			lp.tween_property(c, "position:y", -140.0 * S, dur).from((H + 60) * S))
		var sway := c.create_tween().set_loops()
		sway.tween_property(c, "rotation", 0.12, 1.8).set_trans(Tween.TRANS_SINE)
		sway.tween_property(c, "rotation", -0.12, 1.8).set_trans(Tween.TRANS_SINE)

## Tombol kotak besar: ikon di atas, tulisan di bawah (mudah dikenali anak yang belum lancar membaca).
func tile_button(parent: Node, text: String, key: String, color: Color, x: float, y: float, w: float, h: float) -> Button:
	var b := button(parent, "", color, x, y, w, h, 23)
	for state in ["normal", "hover", "pressed", "disabled"]:
		var sb := _sb(color.lightened(0.08) if state == "hover" else (color.darkened(0.1) if state == "pressed" else color))
		sb.border_color = Color.WHITE
		sb.set_border_width_all(int(5 * S))
		sb.content_margin_top = h * 0.60 * S
		sb.content_margin_left = 4 * S
		sb.content_margin_right = 4 * S
		b.add_theme_stylebox_override(state, sb)
	b.text = text
	b.add_theme_color_override("font_outline_color", color.darkened(0.55))
	b.add_theme_constant_override("outline_size", int(7 * S))
	var fs := int(23 * S)
	while fs > 22 and _bold.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > (w - 18) * S:
		fs -= 1
	b.add_theme_font_size_override("font_size", fs)
	icon(b, MENU_DIR + "ikon_%s.png" % key, (w - 64) / 2.0, 12, 64, 58)
	return b

## Gembok sederhana untuk level yang masih terkunci.
func padlock(parent: Node, cx: float, cy: float) -> void:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.position = Vector2(cx, cy) * S
	c.scale = Vector2(S, S)
	c.draw.connect(func() -> void:
		c.draw_circle(Vector2.ZERO, 48.0, Color.WHITE)
		c.draw_arc(Vector2(0, -7), 16.0, PI, TAU, 24, Color("5b3b9a"), 8.0, true)
		c.draw_rect(Rect2(-24, -8, 48, 36), Color("ffc933"))
		c.draw_circle(Vector2(0, 6), 6.0, Color("5b3b9a"))
		c.draw_rect(Rect2(-3, 8, 6, 12), Color("5b3b9a")))
	parent.add_child(c)

func place(n: Control, x: float, y: float, w: float, h: float) -> Control:
	n.position = Vector2(x, y) * S
	n.size = Vector2(w, h) * S
	return n

func panel(parent: Node, color: Color, x: float, y: float, w: float, h: float, radius: int = 24, border: Color = Color(1, 1, 1, 0), bw: int = 0) -> Panel:
	var p := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(int(radius * S))
	if bw > 0:
		sb.border_color = border
		sb.set_border_width_all(int(bw * S))
	sb.shadow_color = Color(0.25, 0.12, 0.45, 0.16)
	sb.shadow_size = int(14 * S)
	sb.shadow_offset = Vector2(0, 6 * S)
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(p, x, y, w, h)
	parent.add_child(p)
	return p

func label(parent: Node, text: String, x: float, y: float, w: float, h: float, size: int = 32, color: Color = Color("4b2e83"), align: int = HORIZONTAL_ALIGNMENT_CENTER, outline: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", _bold)
	l.add_theme_font_size_override("font_size", int(size * S))
	l.add_theme_color_override("font_color", color)
	if outline:
		l.add_theme_constant_override("outline_size", int(max(6, size * 0.28) * S))
		l.add_theme_color_override("font_outline_color", Color("5b2a86"))
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# kecilkan huruf bila teks tidak muat di kotaknya
	var fs := int(size * S)
	while fs > 20 and _bold.get_multiline_string_size(text, align, w * S, fs).y > h * S:
		fs -= 2
	l.add_theme_font_size_override("font_size", fs)
	place(l, x, y, w, h)
	parent.add_child(l)
	return l

func _sb(color: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(int(28 * S))
	sb.border_color = color.darkened(0.25)
	sb.set_border_width_all(int(4 * S))
	sb.border_width_bottom = int(9 * S)
	sb.shadow_color = Color(0, 0, 0, 0.16)
	sb.shadow_size = int(6 * S)
	sb.shadow_offset = Vector2(0, 4 * S)
	return sb

func style_button(b: Button, color: Color, text_color: Color = Color.WHITE) -> void:
	b.add_theme_stylebox_override("normal", _sb(color))
	b.add_theme_stylebox_override("hover", _sb(color.lightened(0.1)))
	b.add_theme_stylebox_override("pressed", _sb(color.darkened(0.12)))
	b.add_theme_stylebox_override("disabled", _sb(color.darkened(0.25)))
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, text_color)

func button(parent: Node, text: String, color: Color, x: float, y: float, w: float, h: float, size: int = 34, text_color: Color = Color.WHITE) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", _bold)
	b.add_theme_font_size_override("font_size", int(size * S))
	style_button(b, color, text_color)
	place(b, x, y, w, h)
	b.pivot_offset = b.size / 2.0
	b.button_down.connect(func() -> void:
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector2(0.94, 0.94), 0.06))
	b.button_up.connect(func() -> void:
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector2(1, 1), 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))
	b.pressed.connect(func() -> void: AudioManager.sfx(str(b.get_meta("sfx", "click"))))
	b.mouse_entered.connect(func() -> void:
		if not b.disabled:
			b.create_tween().tween_property(b, "scale", Vector2(1.04, 1.04), 0.1)
			if not DisplayServer.is_touchscreen_available():
				AudioManager.sfx("hover"))
	b.mouse_exited.connect(func() -> void: b.create_tween().tween_property(b, "scale", Vector2.ONE, 0.1))
	var candy_name: String = {"ff9f1c": "kuning", "3ec46d": "hijau", "2f9bff": "biru", "8e6bff": "pink"}.get(color.to_html(false), "")
	if text != "" and candy_name != "" and w >= 200 and h >= 70 and h <= 100:
		_candy(b, candy_name)
	elif text != "" and w >= h * 1.3 and h >= 50 and h <= 110:
		_gloss(b, w, h)
	parent.add_child(b)
	if w >= 260 and h >= 74:
		b.scale = Vector2(0.85, 0.85)
		b.create_tween().tween_property(b, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return b

## Kilau putih tipis di bagian atas tombol supaya terlihat mengkilap dan "empuk".
func _gloss(b: Button, w: float, h: float) -> void:
	var g := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 1, 1, 0.20)
	sb.set_corner_radius_all(int(h * 0.14 * S))
	g.add_theme_stylebox_override("panel", sb)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(g, w * 0.09, h * 0.09, w * 0.82, h * 0.2)
	b.add_child(g)

var _candy_cache := {}

## Tombol permen: tekstur diperkecil setinggi tombol agar ujung bulatnya tidak gepeng.
func _candy(b: Button, color_name: String) -> void:
	var key := "%s_%d" % [color_name, int(b.size.y)]
	if not _candy_cache.has(key):
		var tex := Assets.load_tex("res://assets/ui/buttons/panjang_%s.png" % color_name)
		if tex == null:
			return
		var img := tex.get_image()
		if img.is_compressed():
			img.decompress()
		var th := int(b.size.y)
		img.resize(maxi(th, int(img.get_width() * float(th) / img.get_height())), th, Image.INTERPOLATE_LANCZOS)
		_candy_cache[key] = ImageTexture.create_from_image(img)
	for state in ["normal", "hover", "pressed", "disabled"]:
		var sb := StyleBoxTexture.new()
		sb.texture = _candy_cache[key]
		sb.texture_margin_left = sb.texture.get_height() * 0.5 - 1
		sb.texture_margin_right = sb.texture.get_height() * 0.5 - 1
		# margin tekstur jangan dihitung sebagai margin isi: tombol tidak boleh melebar melewati kotaknya
		sb.content_margin_left = 12.0 * S
		sb.content_margin_right = 12.0 * S
		if state == "pressed":
			sb.modulate_color = Color(0.85, 0.85, 0.85)
		b.add_theme_stylebox_override(state, sb)
	b.add_theme_color_override("font_outline_color", Color("4b2e83"))
	b.add_theme_constant_override("outline_size", int(6 * S))

## Tombol bulat bergambar (kembali, pengaturan).
func round_button(parent: Node, img: String, x: float, y: float, d: float) -> Button:
	var b := button(parent, "", Color("ffc933"), x, y, d, d, 20)
	for state in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	icon(b, "res://assets/ui/buttons/%s.png" % img, 0, 0, d, d)
	return b

func icon(parent: Node, path: String, x: float, y: float, w: float, h: float) -> TextureRect:
	var t := TextureRect.new()
	t.texture = Assets.load_tex(path)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(t, x, y, w, h)
	t.pivot_offset = t.size / 2.0
	parent.add_child(t)
	return t

func bg_node(parent: Node, name: String, veil: float = 0.0) -> void:
	var t := TextureRect.new()
	t.texture = Assets.load_tex(Assets.background(name))
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(t, 0, 0, W, H)
	parent.add_child(t)
	if veil > 0.0:
		var v := ColorRect.new()
		v.color = Color(1, 1, 1, veil)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		place(v, 0, 0, W, H)
		parent.add_child(v)
	vignette(parent, 0.12)
	bunting(parent)

## Pinggiran layar sedikit lebih gelap (ungu lembut) supaya fokus ke tengah dan terasa hangat.
func vignette(parent: Node, strength: float = 0.2) -> void:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.58, 1.0])
	g.colors = PackedColorArray([Color(0.3, 0.15, 0.5, 0.0), Color(0.3, 0.15, 0.5, 0.0), Color(0.3, 0.15, 0.5, strength)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 256
	gt.height = 144
	var t := TextureRect.new()
	t.texture = gt
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(t, 0, 0, W, H)
	parent.add_child(t)

## Control kosong berukuran 1280x720 (diskalakan) untuk menggambar manual dengan koordinat desain.
func draw_layer(parent: Node) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.size = Vector2(W, H)
	c.scale = Vector2(S, S)
	parent.add_child(c)
	return c

func character(parent: Node, cname: String, cx: float, bottom: float, h: float) -> TextureRect:
	var t := TextureRect.new()
	var tx := Assets.load_tex(Assets.character(cname))
	t.set_meta("cname", cname)
	t.texture = tx
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	var w := h * 0.45
	if tx != null:
		w = h * float(tx.get_width()) / float(tx.get_height())
	var sh := TextureRect.new()   # bayangan lonjong lembut di bawah kaki (bukan kotak pil)
	sh.texture = _shadow_texture()
	sh.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sh.stretch_mode = TextureRect.STRETCH_SCALE
	sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(sh, cx - w * 0.5, bottom - 22, w * 1.0, 40)
	parent.add_child(sh)
	place(t, cx - w / 2.0, bottom - h, w, h)
	t.pivot_offset = Vector2(t.size.x / 2.0, t.size.y)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(t)
	return t

var _shadow_tex: GradientTexture2D

## Tekstur bayangan lonjong: gelap lembut di tengah, memudar ke tepi. Dibuat sekali lalu dipakai ulang.
func _shadow_texture() -> Texture2D:
	if _shadow_tex == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
		g.colors = PackedColorArray([Color(0.25, 0.15, 0.4, 0.34), Color(0.25, 0.15, 0.4, 0.16), Color(0.25, 0.15, 0.4, 0.0)])
		_shadow_tex = GradientTexture2D.new()
		_shadow_tex.gradient = g
		_shadow_tex.fill = GradientTexture2D.FILL_RADIAL
		_shadow_tex.fill_from = Vector2(0.5, 0.5)
		_shadow_tex.fill_to = Vector2(1.0, 0.5)
		_shadow_tex.width = 128
		_shadow_tex.height = 128
	return _shadow_tex

func ribbon(parent: Node, text: String, color: Color, cx: float, y: float, w: float, h: float, size: int = 36) -> Panel:
	var p := panel(parent, color, cx - w / 2.0, y, w, h, int(h / 2.0), color.darkened(0.3), 5)
	var shine := ColorRect.new()
	shine.color = Color(1, 1, 1, 0.28)
	shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(shine, h * 0.45, h * 0.12, w - h * 0.9, maxf(5.0, h * 0.09))
	p.add_child(shine)
	label(p, text, 0, 0, w, h, size, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
	var sd := h * 0.95
	for k in 2:
		var st := icon(p, Assets.icon("star"), -sd * 0.55 if k == 0 else w - sd * 0.45, (h - sd) / 2.0, sd, sd)
		var tw := st.create_tween().set_loops()
		tw.tween_property(st, "rotation", 0.22, 1.1).set_trans(Tween.TRANS_SINE)
		tw.tween_property(st, "rotation", -0.22, 1.1).set_trans(Tween.TRANS_SINE)
	return p

## Judul papan kayu bergantung dengan bintang di kedua sisi (gaya Belajar Kata / Mini Game / Koleksi).
func wood_title(parent: Node, text: String, cx: float = 640.0, y: float = 4.0, w: float = 620.0, size: int = 50) -> Control:
	var h := w * 0.2
	var box := Control.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(box, cx - w / 2.0, y, w, h)
	parent.add_child(box)
	icon(box, "res://assets/extra/ui/papan_judul.png", 0, 0, w, h)
	var l := label(box, text, 0, h * 0.18, w, h * 0.58, size, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	l.add_theme_constant_override("outline_size", int(size * 0.2 * S))
	l.add_theme_color_override("font_outline_color", Color("5b2a9e"))
	for k in 2:
		var st := icon(box, Assets.icon("star"), -h * 0.42 if k == 0 else w - h * 0.58, h * 0.1, h * 0.95, h * 0.95)
		var tw := st.create_tween().set_loops()
		tw.tween_property(st, "rotation", 0.2, 1.1).set_trans(Tween.TRANS_SINE)
		tw.tween_property(st, "rotation", -0.2, 1.1).set_trans(Tween.TRANS_SINE)
	return box

# ---------- Tombol & judul bergaya desain menu baru (aset: assets/ui/menu) ----------
const MENU_DIR := "res://assets/ui/menu/"
## Warna garis huruf tiap tombol menu (versi gelap dari warna tombolnya).
const MENU_OUTLINE := {
	"petualangan": "1d6b12", "belajar": "9a4a00", "minigame": "8a1040", "koleksi": "0b4a9c",
	"pengaturan": "4f1d8f", "kelas": "0b6b6b", "karakter": "4f1d8f"
}
var _menu_cache := {}

## Tombol permen berikon: badan tombol (btn_<key>.png) dipotong 9-bagian agar ujung bulat tidak gepeng,
## ikon (ikon_<key>.png) di kiri, teks dinamis di kanan (ukuran huruf mengecil otomatis bila tidak muat).
func menu_button(parent: Node, text: String, key: String, x: float, y: float, w: float, h: float, size: int = 28) -> Button:
	var b := button(parent, "", Color.WHITE, x, y, w, h, size)
	var th := int(h * S)
	var ck := "%s_%d" % [key, th]
	if not _menu_cache.has(ck):
		var tex := Assets.load_tex(MENU_DIR + "btn_%s.png" % key)
		if tex == null:
			b.text = text
			return b
		var img := tex.get_image()
		if img.is_compressed():
			img.decompress()
		img.resize(maxi(th, int(img.get_width() * float(th) / img.get_height())), th, Image.INTERPOLATE_LANCZOS)
		_menu_cache[ck] = ImageTexture.create_from_image(img)
	var ic_tex := Assets.load_tex(MENU_DIR + "ikon_%s.png" % key)
	var ic_h := h * 0.62
	var ic_w := 0.0
	if ic_tex != null:
		ic_w = minf(ic_h * float(ic_tex.get_width()) / float(ic_tex.get_height()), h * 0.95)
	var left := (h * 0.30 + ic_w + h * 0.12) * S
	var right := h * 0.34 * S
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var sb := StyleBoxTexture.new()
		sb.texture = _menu_cache[ck]
		sb.texture_margin_left = th * 0.5 - 1.0
		sb.texture_margin_right = th * 0.5 - 1.0
		sb.content_margin_left = left
		sb.content_margin_right = right
		sb.content_margin_top = 0
		sb.content_margin_bottom = 0
		if state == "hover":
			sb.modulate_color = Color(1.08, 1.08, 1.08)
		elif state == "pressed":
			sb.modulate_color = Color(0.82, 0.82, 0.82)
		b.add_theme_stylebox_override(state, sb)
	for cname in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color"]:
		b.add_theme_color_override(cname, Color.WHITE)
	b.add_theme_color_override("font_outline_color", Color(str(MENU_OUTLINE.get(key, "4b2e83"))))
	b.add_theme_constant_override("outline_size", int(7 * S))
	var fs := int(size * S)
	var avail := w * S - left - right - 14.0 * S
	while fs > int(16 * S) and _bold.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > avail:
		fs -= 1
	b.add_theme_font_size_override("font_size", fs)
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.text = text
	if ic_tex != null:
		var tr := TextureRect.new()
		tr.texture = ic_tex
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tr.size = Vector2(ic_w, ic_h) * S
		tr.position = Vector2(h * 0.30 * S, (h - ic_h) / 2.0 * S)
		b.add_child(tr)
	return b

## Judul bergambar "Investakidz - Kata Ajaib": muncul membesar, mengambang pelan, dan berkilau.
func logo_image(parent: Node, cx: float, y: float, w: float) -> TextureRect:
	var path := MENU_DIR + "logo_kata_ajaib.png"
	var tex := Assets.load_tex(path)
	if tex == null:
		return null
	var h := w * float(tex.get_height()) / float(tex.get_width())
	var l := icon(parent, path, cx - w / 2.0, y, w, h)
	pop_in(l, 0.05)
	l.pivot_offset = l.size / 2.0
	var y0 := l.position.y
	var fl := l.create_tween().set_loops()
	fl.tween_interval(0.9)
	fl.tween_property(l, "position:y", y0 - 6 * S, 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	fl.tween_property(l, "position:y", y0, 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var spots := [Vector2(0.14, 0.40), Vector2(0.52, 0.06), Vector2(0.90, 0.30)]
	for k in 3:
		var sp := icon(parent, "res://assets/effects/kilau.png", cx - w / 2.0 + w * spots[k].x - 27.0, y + h * spots[k].y - 27.0, 54, 54)
		sp.modulate.a = 0.0
		var st := sp.create_tween().set_loops()
		st.tween_interval(1.0 + k * 0.7)
		st.tween_property(sp, "modulate:a", 1.0, 0.35)
		st.parallel().tween_property(sp, "scale", Vector2(1.25, 1.25), 0.35)
		st.tween_property(sp, "modulate:a", 0.0, 0.5)
		st.parallel().tween_property(sp, "scale", Vector2(0.6, 0.6), 0.5)
	return l

func logo(parent: Node, cx: float, y: float, size: int) -> void:
	var l := label(parent, "Kata Ajaib", cx - 450, y, 900, size * 1.4, size, Color("ffd43b"), HORIZONTAL_ALIGNMENT_CENTER, true)
	l.add_theme_color_override("font_outline_color", Color("2b59c3"))
	l.add_theme_constant_override("outline_size", int(size / 4.0 * S))
	var rb := ribbon(parent, "Petualangan Mengenal Kata Sopan", Color("ff8a4c"), cx, y + size * 1.4, size * 5.4, size * 0.62, int(size * 0.3))
	pop_in(l, 0.05)
	slide_in(rb, 0, 40, 0.3)
	l.pivot_offset = l.size / 2.0
	var y0 := l.position.y
	var fl := l.create_tween().set_loops()
	fl.tween_interval(0.9)
	fl.tween_property(l, "position:y", y0 - 7 * S, 1.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	fl.tween_property(l, "position:y", y0, 1.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var sw := l.create_tween().set_loops()
	sw.tween_interval(0.9)
	sw.tween_property(l, "rotation", deg_to_rad(1.4), 1.6).set_trans(Tween.TRANS_SINE)
	sw.tween_property(l, "rotation", deg_to_rad(-1.4), 1.6).set_trans(Tween.TRANS_SINE)
	for k in 3:
		var sp := icon(parent, "res://assets/effects/kilau.png", cx - 330 + k * 330 + randf_range(-30, 30), y - 6 + (k % 2) * 40, 54, 54)
		sp.modulate.a = 0.0
		var st := sp.create_tween().set_loops()
		st.tween_interval(1.0 + k * 0.7)
		st.tween_property(sp, "modulate:a", 1.0, 0.35)
		st.parallel().tween_property(sp, "scale", Vector2(1.25, 1.25), 0.35)
		st.tween_property(sp, "modulate:a", 0.0, 0.5)
		st.parallel().tween_property(sp, "scale", Vector2(0.6, 0.6), 0.5)

func back_button(parent: Node, target: String) -> Button:
	var b := round_button(parent, "kembali", 18, 14, 82)
	b.set_meta("sfx", "back")
	b.pressed.connect(func() -> void: SceneManager.go(target))
	return b

func star_counter(parent: Node) -> void:
	var p := panel(parent, Color(1, 1, 1, 0.92), 1090, 18, 170, 64, 32, Color("ffc933"), 4)
	icon(p, Assets.icon("star"), 12, 8, 48, 48)
	var l := label(p, str(GameManager.stars), 62, 4, 96, 56, 34, Color("c77700"))
	p.pivot_offset = p.size / 2.0
	var cb := func() -> void:
		l.text = str(GameManager.stars)
		var tw := p.create_tween()
		tw.tween_property(p, "scale", Vector2(1.18, 1.18), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(p, "scale", Vector2.ONE, 0.18)
	GameManager.stars_changed.connect(cb)
	l.tree_exiting.connect(func() -> void:
		if GameManager.stars_changed.is_connected(cb):
			GameManager.stars_changed.disconnect(cb))

## Kartu ilustrasi situasi: latar + benda + karakter (placeholder dari aset yang ada).
func situation_card(parent: Node, bg: String, chars: Array, obj: String, x: float, y: float, w: float, h: float) -> Array:
	var frame := panel(parent, Color(1, 1, 1, 0.96), x, y, w, h, 34, Color("8eb8ff"), 6)
	var pic := TextureRect.new()
	pic.texture = Assets.load_tex(Assets.background(bg))
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	place(pic, x + 12, y + 12, w - 24, h - 24)
	parent.add_child(pic)
	var nodes: Array = []
	var n := chars.size()
	for i in n:
		var cx := x + w * (i + 1.0) / (n + 1.0)
		var c := character(parent, chars[i], cx, y + h - 14, h * 0.82)
		bob(c)
		nodes.append(c)
	if obj != "":
		var o := icon(parent, Assets.obj(obj), x + w * 0.5 - 55, y + h * 0.5, 110, 110)
		nodes.append(o)
	return nodes

# ---------- Animasi ----------
## Ganti ekspresi: idle, senang, bingung, minta_maaf, bicara, menang.
func pose(n: Control, p: String) -> void:
	if n is TextureRect and n.has_meta("cname"):
		n.texture = Assets.load_tex(Assets.character(n.get_meta("cname"), p))

func pose_for(n: Control, p: String, seconds: float) -> void:
	pose(n, p)
	_stop_meta_tween(n, "pose_tw")   # waktu kembali ke pose biasa dihitung dari ketukan terakhir
	var tw := n.create_tween()
	tw.tween_interval(seconds)
	tw.tween_callback(pose.bind(n, "idle"))
	n.set_meta("pose_tw", tw)

func _stop_meta_tween(n: Object, key: String) -> void:
	if n.has_meta(key):
		(n.get_meta(key) as Tween).kill()

func _busy(n: Control, key: String) -> bool:
	return n.has_meta(key) and (n.get_meta(key) as Tween).is_running()

## Lompat dua kali. Ketukan saat masih melompat diabaikan, supaya posisi awal tidak bergeser ke atas.
func hop(n: Control) -> void:
	if _busy(n, "hop_tw"):
		return
	var y := n.position.y
	var tw := n.create_tween()
	for i in 2:
		tw.tween_property(n, "position:y", y - 50 * S, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(n, "position:y", y, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	n.set_meta("hop_tw", tw)

func bob(n: Control) -> void:
	var tw := n.create_tween().set_loops()
	tw.tween_property(n, "scale", Vector2(1.0, 1.025), 0.9 + randf() * 0.3).set_trans(Tween.TRANS_SINE)
	tw.tween_property(n, "scale", Vector2(1.0, 1.0), 0.9 + randf() * 0.3).set_trans(Tween.TRANS_SINE)

## Karakter senang: melompat dua kali.
func jump(n: Control) -> void:
	pose_for(n, "senang", 1.4)
	hop(n)

func jump_after(n: Control, delay: float) -> void:
	var tw := n.create_tween()
	tw.tween_interval(delay)
	tw.tween_callback(jump.bind(n))

## Karakter sedih ringan: sedikit menunduk dan miring.
func sad(n: Control) -> void:
	pose_for(n, "bingung", 1.6)
	var tw := n.create_tween()
	tw.tween_property(n, "rotation", deg_to_rad(-4), 0.2)
	tw.tween_property(n, "rotation", deg_to_rad(3), 0.25)
	tw.tween_property(n, "rotation", 0.0, 0.25)

func shake(n: Control) -> void:
	if _busy(n, "shake_tw"):
		return
	var x := n.position.x
	var tw := n.create_tween()
	n.set_meta("shake_tw", tw)
	for d in [14, -14, 10, -10, 0]:
		tw.tween_property(n, "position:x", x + d * S, 0.05)

## Denyut halus pada kotak penanda (mis. kelas aktif); pivot dipasang di tengah.
func pulse_soft(n: Control) -> Control:
	n.pivot_offset = n.size / 2.0
	var tw := n.create_tween().set_loops()
	tw.tween_property(n, "modulate:a", 0.55, 0.9).set_trans(Tween.TRANS_SINE)
	tw.tween_property(n, "modulate:a", 1.0, 0.9).set_trans(Tween.TRANS_SINE)
	return n

func pulse(n: Control) -> void:
	var tw := n.create_tween().set_loops()
	tw.tween_property(n, "scale", Vector2(1.06, 1.06), 0.7).set_trans(Tween.TRANS_SINE)
	tw.tween_property(n, "scale", Vector2(1.0, 1.0), 0.7).set_trans(Tween.TRANS_SINE)

func star_pop(parent: Node, cx: float, cy: float) -> void:
	AudioManager.sfx("star")
	var fx := icon(parent, "res://assets/effects/bintang_meledak.png", cx - 150, cy - 150, 300, 300)
	fx.scale = Vector2(0.3, 0.3)
	var ft := fx.create_tween()
	ft.tween_property(fx, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	ft.tween_property(fx, "modulate:a", 0.0, 0.5)
	ft.tween_callback(fx.queue_free)
	var s := icon(parent, Assets.icon("star"), cx - 60, cy - 60, 120, 120)
	s.scale = Vector2(0.2, 0.2)
	var tw := s.create_tween()
	tw.tween_property(s, "scale", Vector2(1.2, 1.2), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.5)
	tw.tween_property(s, "position", Vector2(1150 - 60, 40 - 60) * S, 0.5)
	tw.parallel().tween_property(s, "scale", Vector2(0.3, 0.3), 0.5)
	tw.tween_callback(s.queue_free)

func confetti(parent: Node, count: int = 40) -> void:
	for x in [140, 940]:
		effect(parent, "konfeti", x, 90, 200)
	var cols := [Color("ff6b6b"), Color("ffd43b"), Color("69db7c"), Color("4dabf7"), Color("f783ac"), Color("b197fc")]
	for i in count:
		var r := ColorRect.new()
		r.color = cols[i % cols.size()]
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sz := randf_range(10, 20) * S
		r.size = Vector2(sz, sz * 0.6)
		r.position = Vector2(randf_range(0, W) * S, -40)
		r.pivot_offset = r.size / 2.0
		parent.add_child(r)
		var tw := r.create_tween().set_loops()
		tw.tween_interval(randf_range(0.0, 2.5))
		tw.tween_property(r, "position:y", (H + 60) * S, randf_range(2.5, 4.5)).from(-40.0)
		var rot := r.create_tween().set_loops()
		rot.tween_property(r, "rotation", TAU, randf_range(1.0, 2.0)).from(0.0)

## Stiker efek yang berdenyut pelan.
func effect(parent: Node, fx: String, x: float, y: float, d: float) -> TextureRect:
	var t := icon(parent, "res://assets/effects/%s.png" % fx, x, y, d, d)
	pulse(t)
	return t

func clear(n: Node) -> void:
	for c in n.get_children():
		c.queue_free()

## Dialog konfirmasi (modal). Mengembalikan node overlay.
func confirm(parent: Node, text: String, yes_text: String, no_text: String, on_yes: Callable) -> Control:
	var ov := ColorRect.new()
	ov.color = Color(0.2, 0.1, 0.35, 0.55)
	place(ov, 0, 0, W, H)
	parent.add_child(ov)
	panel(ov, Color("fff6e0"), 360, 200, 560, 300, 40, Color("ffc933"), 6)
	label(ov, text, 390, 220, 500, 140, 32, Color("4b2e83"))
	button(ov, yes_text, Color("ef4b4b"), 395, 380, 230, 76, 32).pressed.connect(func() -> void:
		ov.queue_free()
		on_yes.call())
	button(ov, no_text, Color("2f9bff"), 655, 380, 230, 76, 32).pressed.connect(func() -> void: ov.queue_free())
	return ov


# ---------- Komponen v2 (tahap 1) ----------
## Kilau & bintang kecil yang melayang pelan di latar (dekorasi, tidak menerima klik).
func ambient(parent: Node, count: int = 7) -> Control:
	var layer := Control.new()
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.size = Vector2(W, H) * S
	parent.add_child(layer)
	bubbles(layer, 3)
	balloons(layer, 4)
	var fx := ["kilau", "bintang_kecil", "kerlip"]
	for i in count:
		var d := randf_range(30, 64)
		var t := icon(layer, "res://assets/effects/%s.png" % fx[i % fx.size()], randf_range(30, W - 90), randf_range(110, H - 140), d, d)
		t.modulate.a = 0.25
		var tw := t.create_tween().set_loops()
		tw.tween_interval(randf_range(0.0, 2.0))
		tw.tween_property(t, "modulate:a", 0.95, randf_range(0.9, 1.5)).set_trans(Tween.TRANS_SINE)
		tw.tween_property(t, "modulate:a", 0.2, randf_range(0.9, 1.5)).set_trans(Tween.TRANS_SINE)
		var y0 := t.position.y
		var fl := t.create_tween().set_loops()
		fl.tween_property(t, "position:y", y0 - 16 * S, randf_range(1.6, 2.6)).set_trans(Tween.TRANS_SINE)
		fl.tween_property(t, "position:y", y0, randf_range(1.6, 2.6)).set_trans(Tween.TRANS_SINE)
		var rt := t.create_tween().set_loops()
		rt.tween_property(t, "rotation", deg_to_rad(18), 2.4).set_trans(Tween.TRANS_SINE)
		rt.tween_property(t, "rotation", deg_to_rad(-18), 2.4).set_trans(Tween.TRANS_SINE)
	return layer

## Muncul membesar dengan efek memantul.
func pop_in(n: Control, delay: float = 0.0) -> void:
	n.pivot_offset = n.size / 2.0
	n.scale = Vector2(0.6, 0.6)
	n.modulate.a = 0.0
	var tw := n.create_tween()
	tw.tween_interval(delay)
	tw.tween_property(n, "modulate:a", 1.0, 0.12)
	tw.parallel().tween_property(n, "scale", Vector2.ONE, 0.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## Meluncur masuk dari sisi (dx, dy dalam koordinat desain).
func slide_in(n: Control, dx: float, dy: float, delay: float = 0.0) -> void:
	var target := n.position
	n.position = target + Vector2(dx, dy) * S
	n.modulate.a = 0.0
	var tw := n.create_tween()
	tw.tween_interval(delay)
	tw.tween_property(n, "modulate:a", 1.0, 0.15)
	tw.parallel().tween_property(n, "position", target, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## Gelembung bicara dengan ekor ("left" atau "down"). Mengembalikan label teksnya.
func speech_bubble(parent: Node, text: String, x: float, y: float, w: float, h: float, size: int = 25, tail: String = "left", fill: Color = Color(1, 1, 1, 0.97), border: Color = Color("8eb8ff"), text_color: Color = Color("3b2a6b")) -> Label:
	var p := panel(parent, fill, x, y, w, h, 34, border, 6)
	var pts_b := PackedVector2Array()
	var pts_f := PackedVector2Array()
	if tail == "down":
		var cx := w * 0.5
		pts_b = PackedVector2Array([Vector2(cx - 26, h - 6), Vector2(cx + 26, h - 6), Vector2(cx, h + 30)]) 
		pts_f = PackedVector2Array([Vector2(cx - 20, h - 12), Vector2(cx + 20, h - 12), Vector2(cx, h + 20)])
	else:
		var cy := h * 0.5
		pts_b = PackedVector2Array([Vector2(6, cy - 26), Vector2(6, cy + 26), Vector2(-30, cy)])
		pts_f = PackedVector2Array([Vector2(12, cy - 20), Vector2(12, cy + 20), Vector2(-20, cy)])
	for pair in [[pts_b, border], [pts_f, fill]]:
		var poly := Polygon2D.new()
		var arr: PackedVector2Array = pair[0]
		for i in arr.size():
			arr[i] = arr[i] * S
		poly.polygon = arr
		poly.color = pair[1]
		p.add_child(poly)
	return label(p, text, 16, 6, w - 32, h - 12, size, text_color)

## Titik progres 5 misi dalam satu level (selesai = bintang, sekarang = berdenyut).
func progress_dots(parent: Node, level: int, current: int, cx: float, y: float) -> void:
	var d := 30.0
	var gap := 12.0
	var n := GameManager.MISSIONS_PER_LEVEL
	var total := n * d + (n - 1) * gap
	var x0 := cx - total / 2.0
	# Urut dari kiri ke kanan menurut jumlah misi yang selesai, apa pun urutan kartu misi yang diacak.
	var finished := GameManager.level_progress(level)
	var playing := not GameManager.is_done(level, current)
	for i in n:
		var done := i < finished
		var now := playing and i == finished
		var col := Color("ffc933") if done else (Color.WHITE if now else Color(1, 1, 1, 0.55))
		var bc := Color("ff9f1c") if now else Color(1, 1, 1, 0.9)
		var p := panel(parent, col, x0 + i * (d + gap), y, d, d, int(d / 2.0), bc, 3)
		p.pivot_offset = p.size / 2.0
		if done:
			icon(p, Assets.icon("star"), 3, 3, d - 6, d - 6)
		elif now:
			pulse(p)

## Kartu pilihan jawaban: gambar ikon kata di atas + teks di bawah (cocok untuk anak yang belum lancar membaca).
func option_card(parent: Node, text: String, color: Color, x: float, y: float, w: float, h: float, size: int = 28) -> Button:
	var b := button(parent, "", color, x, y, w, h, size)
	var id := GameData.word_id(text)
	var icon_h := h - 54.0
	if id != "":
		icon(b, Assets.word_icon(id), (w - icon_h) / 2.0, 8, icon_h, icon_h)
	label(b, text, 6, h - 50, w - 12, 44, size, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
	return b

## Bayangan kecil: sapaan singkat di atas karakter yang diketuk.
func say(parent: Node, text: String, cx: float, y: float, w: float = 330.0) -> void:
	if parent.has_meta("say"):   # hanya satu balon ucapan pada satu waktu
		var old: Variant = parent.get_meta("say")
		if is_instance_valid(old):
			old.queue_free()
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(holder)
	parent.set_meta("say", holder)
	speech_bubble(holder, text, cx - w / 2.0, y, w, 84, 24, "down", Color("fff6c9"), Color("ffc933"), Color("7a4a12"))
	holder.pivot_offset = Vector2(cx, y + 114) * S
	holder.scale = Vector2(0.3, 0.3)
	var tw := holder.create_tween()
	tw.tween_property(holder, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(2.4)
	tw.tween_property(holder, "modulate:a", 0.0, 0.3)
	tw.tween_callback(holder.queue_free)


# ---------- Komponen v3 (poles tampilan) ----------
## Gelembung bening yang naik pelan dari bawah layar (dekorasi).
func bubbles(parent: Node, count: int = 5) -> void:
	for i in count:
		var d := randf_range(26, 80) * S
		var b := Panel.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1, 1, 1, 0.14)
		sb.set_corner_radius_all(int(d / 2.0))
		sb.border_color = Color(1, 1, 1, 0.55)
		sb.set_border_width_all(int(max(2.0, d * 0.04)))
		b.add_theme_stylebox_override("panel", sb)
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.size = Vector2(d, d)
		var x := randf_range(40, W - 120) * S
		b.position = Vector2(x, (H + 90) * S)
		parent.add_child(b)
		var dur := randf_range(9.0, 16.0)
		var rise := b.create_tween().set_loops()
		rise.tween_interval(randf_range(0.0, 6.0))
		rise.tween_property(b, "position:y", -120.0 * S, dur).from((H + 90) * S)
		var sway := b.create_tween().set_loops()
		sway.tween_property(b, "position:x", x + randf_range(20, 50) * S, randf_range(2.0, 3.5)).set_trans(Tween.TRANS_SINE)
		sway.tween_property(b, "position:x", x - randf_range(20, 50) * S, randf_range(2.0, 3.5)).set_trans(Tween.TRANS_SINE)

## Awan yang melayang pelan ke kanan.
func clouds(parent: Node, count: int = 4) -> void:
	for i in count:
		var c := Control.new()
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var w := randf_range(150, 240)
		var sz := Vector2(w, w * 0.4)
		for part in [[0.0, 0.3, 0.5, 0.7], [0.25, 0.0, 0.5, 0.8], [0.5, 0.25, 0.5, 0.75]]:
			var p := Panel.new()
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(1, 1, 1, 0.78)
			sb.set_corner_radius_all(int(sz.y * 0.5 * S))
			p.add_theme_stylebox_override("panel", sb)
			p.mouse_filter = Control.MOUSE_FILTER_IGNORE
			p.position = Vector2(sz.x * part[0], sz.y * part[1]) * S
			p.size = Vector2(sz.x * part[2], sz.y * part[3]) * S
			c.add_child(p)
		c.position = Vector2(randf_range(-100, W) * S, randf_range(40, 330) * S)
		parent.add_child(c)
		_drift(c, randf_range(14.0, 28.0))

func _drift(c: Control, speed: float) -> void:
	var end_x := (W + 120.0) * S
	var dur := maxf(1.0, (end_x - c.position.x) / (speed * S))
	var tw := c.create_tween()
	tw.tween_property(c, "position:x", end_x, dur)
	tw.tween_callback(func() -> void:
		c.position.x = -320.0 * S
		_drift(c, speed))

## Letupan bintang kecil dari satu titik (koordinat desain). Dipakai saat jawaban benar.
func sparkle_burst(parent: Node, cx: float, cy: float, count: int = 10) -> void:
	var fx := ["kilau", "bintang_kecil", "kerlip"]
	for i in count:
		var d := randf_range(26, 54)
		var t := icon(parent, "res://assets/effects/%s.png" % fx[i % fx.size()], cx - d / 2.0, cy - d / 2.0, d, d)
		var ang := TAU * float(i) / float(count) + randf_range(-0.25, 0.25)
		var dist := randf_range(90, 190) * S
		t.scale = Vector2(0.3, 0.3)
		var tw := t.create_tween()
		tw.tween_property(t, "position", t.position + Vector2(cos(ang), sin(ang)) * dist, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(t, "scale", Vector2(1.1, 1.1), 0.35)
		tw.parallel().tween_property(t, "rotation", randf_range(-2.0, 2.0), 0.7)
		tw.parallel().tween_property(t, "modulate:a", 0.0, 0.7).set_delay(0.25)
		tw.tween_callback(t.queue_free)

## Cincin berdenyut di belakang sebuah tombol, menandai "ini yang berikutnya".
func halo(parent: Node, x: float, y: float, w: float, h: float, radius: int = 55) -> Panel:
	var p := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 1, 1, 0.0)
	sb.set_corner_radius_all(int(radius * S))
	sb.border_color = Color(1, 1, 1, 0.95)
	sb.set_border_width_all(int(7 * S))
	sb.shadow_color = Color(1, 0.85, 0.3, 0.7)
	sb.shadow_size = int(16 * S)
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(p, x - 12, y - 12, w + 24, h + 24)
	parent.add_child(p)
	p.pivot_offset = p.size / 2.0
	var tw := p.create_tween().set_loops()
	tw.tween_property(p, "scale", Vector2(1.1, 1.1), 0.6).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(p, "modulate:a", 0.35, 0.6)
	tw.tween_property(p, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(p, "modulate:a", 1.0, 0.6)
	return p

## Sorotan lembut berdenyut (lingkaran cahaya) di belakang karakter. Tambahkan SEBELUM karakter agar berada di belakang.
func spotlight(parent: Node, cx: float, cy: float, d: float, color: Color = Color.WHITE) -> TextureRect:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 1.0])
	g.colors = PackedColorArray([Color(color.r, color.g, color.b, 0.95), Color(color.r, color.g, color.b, 0.0)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 256
	gt.height = 256
	var t := TextureRect.new()
	t.texture = gt
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(t, cx - d / 2.0, cy - d / 2.0, d, d)
	t.pivot_offset = t.size / 2.0
	parent.add_child(t)
	var tw := t.create_tween().set_loops()
	tw.tween_property(t, "scale", Vector2(1.12, 1.12), 1.6).set_trans(Tween.TRANS_SINE)
	tw.tween_property(t, "scale", Vector2.ONE, 1.6).set_trans(Tween.TRANS_SINE)
	return t

## Melayang naik-turun pelan (untuk tombol menu). Panggil SEBELUM slide_in.
func float_idle(n: Control, amp: float = 5.0, delay: float = 1.2) -> void:
	var y0 := n.position.y
	var tw := n.create_tween().set_loops()
	tw.tween_interval(delay + randf() * 0.8)
	tw.tween_property(n, "position:y", y0 - amp * S, randf_range(1.1, 1.6)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(n, "position:y", y0, randf_range(1.1, 1.6)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


# ---------- Menu jeda ----------
## Tombol jeda kecil (dua garis) + menu: Lanjut, Ulang, Menu Utama. restart dipanggil bila "Ulang" ditekan.
func pause_button(parent: Node, restart: Callable, x: float = 112.0, y: float = 14.0) -> Button:
	var b := button(parent, "II", Color("8e6bff"), x, y, 82, 82, 36)
	b.set_meta("sfx", "pop")
	b.pressed.connect(_open_pause.bind(parent, restart))
	return b

func _open_pause(parent: Node, restart: Callable) -> void:
	if get_tree().paused:
		return
	get_tree().paused = true
	AudioManager.stop_voice()
	var ov := ColorRect.new()
	ov.process_mode = Node.PROCESS_MODE_ALWAYS
	ov.color = Color(0.16, 0.08, 0.32, 0.68)
	ov.mouse_filter = Control.MOUSE_FILTER_STOP
	ov.z_index = 200   # selalu di atas spanduk/objek permainan yang ber-z_index
	place(ov, 0, 0, W, H)
	parent.add_child(ov)
	# kartu krem berbingkai kuning dengan tokoh di kiri, tombol di kanan
	var card := Control.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(card, 0, 0, W, H)
	ov.add_child(card)
	panel(card, Color("fff6e0"), 290, 100, 700, 520, 52, Color("ffc933"), 8)
	panel(card, Color("ffe9b0"), 312, 124, 220, 470, 40)   # kolom tokoh
	spotlight(card, 422, 380, 250, Color("fff3b0"))
	var hero := character(card, "bimo", 422, 560, 330)
	pose(hero, "senang")
	bob(hero)
	for k in 3:
		var sp := icon(card, "res://assets/effects/%s.png" % ["kilau", "bintang_kecil", "kilau"][k], [318, 480, 330][k], [140, 170, 470][k], 46, 46)
		sp.modulate.a = 0.9
		pulse(sp)
	var rb := ribbon(card, "Istirahat Dulu", Color("8e6bff"), 640, 66, 460, 80, 40)
	label(card, "Mau lanjut main?", 560, 152, 400, 44, 30, Color("4b2e83"))
	var close := func(then: Callable) -> void:
		get_tree().paused = false
		ov.queue_free()
		then.call()
	var go := button(card, "Lanjut", Color("3ec46d"), 560, 204, 400, 88, 40)
	go.pressed.connect(close.bind(func() -> void: pass))
	var tri := Polygon2D.new()
	tri.polygon = PackedVector2Array([Vector2(0, 0), Vector2(0, 34), Vector2(30, 17)])
	tri.color = Color.WHITE
	tri.position = Vector2(34, 27) * S
	tri.scale = Vector2(S, S)
	go.add_child(tri)
	button(card, "Ulang", Color("ff9f1c"), 560, 306, 400, 88, 40).pressed.connect(close.bind(restart))
	button(card, "Menu Utama", Color("2f9bff"), 560, 408, 400, 88, 38).pressed.connect(close.bind(SceneManager.go.bind("main_menu")))
	# saklar cepat: musik dan efek suara
	var mus := button(card, "", Color("8e6bff"), 560, 520, 194, 60, 24)
	var sfx_b := button(card, "", Color("8e6bff"), 766, 520, 194, 60, 24)
	var refresh := func() -> void:
		var m_on := bool(SaveManager.data["music_on"])
		var s_on := bool(SaveManager.data["sfx_on"])
		mus.text = "Musik: %s" % ("Nyala" if m_on else "Mati")
		sfx_b.text = "Suara: %s" % ("Nyala" if s_on else "Mati")
		style_button(mus, Color("8e6bff") if m_on else Color("a9a3b8"))
		style_button(sfx_b, Color("8e6bff") if s_on else Color("a9a3b8"))
	refresh.call()
	mus.pressed.connect(func() -> void:
		AudioManager.set_music_enabled(not bool(SaveManager.data["music_on"]))
		refresh.call())
	sfx_b.pressed.connect(func() -> void:
		AudioManager.set_sfx_enabled(not bool(SaveManager.data["sfx_on"]))
		refresh.call())
	pop_in(card)
	rb.z_index = 1
