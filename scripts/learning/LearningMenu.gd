extends Control

const CARD_W := 430.0
const CARD_H := 244.0

func _ready() -> void:
	UI.bg_node(self, "taman", 0.2)
	UI.ambient(self, 6)
	UI.back_button(self, "main_menu")
	UI.star_counter(self)
	UI.wood_title(self, "Belajar Kata", 640, 2, 560, 50)
	UI.bob(UI.character(self, "sinta", 92, 716, 330))
	UI.bob(UI.character(self, "riko", 1190, 716, 330))
	var guided := false   # kartu pertama yang belum dipelajari diberi cincin cahaya sebagai petunjuk
	var i := 0
	for id in GameData.WORD_ORDER:
		var w: Dictionary = GameData.WORDS[id]
		var x := 205.0 + (i % 2) * 450.0
		var y := 118.0 + (i / 2) * 262.0
		var card := UI.button(self, "", Color(w["color"]), x, y, CARD_W, CARD_H, 30)
		_decorate(card, id, w)
		if GameManager.learned(id):
			_star_badge(card)
		elif not guided:
			guided = true
			_guide_ring(card)
		card.pressed.connect(_open.bind(id))
		UI.slide_in(card, 0, 60, 0.1 + i * 0.1)
		i += 1

## Isi kartu (gaya desain baru): bingkai putih tipis di dalam, ikon dalam bingkai bulat di atas,
## pita nama di bawah dengan ujung bergelombang.
func _decorate(card: Button, id: String, w: Dictionary) -> void:
	var col := Color(w["color"])
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(int(34 * UI.S))
	sb.border_color = col.darkened(0.2)
	sb.set_border_width_all(int(6 * UI.S))
	sb.shadow_color = Color(0, 0, 0, 0.22)
	sb.shadow_size = int(8 * UI.S)
	sb.shadow_offset = Vector2(0, 6 * UI.S)
	for st in ["normal", "hover", "pressed"]:
		card.add_theme_stylebox_override(st, sb)
	var inner := UI.panel(card, Color(1, 1, 1, 0.0), 10, 10, CARD_W - 20, CARD_H - 20, 26, Color(1, 1, 1, 0.55), 3)
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gloss := UI.panel(card, Color(1, 1, 1, 0.22), 30, 14, CARD_W - 60, 18, 9)
	gloss.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for k in 2:   # bintang kecil menghias
		UI.icon(card, Assets.icon("star"), 34 if k == 0 else CARD_W - 84.0, 56 + k * 22, 46 - k * 8, 46 - k * 8).modulate = Color(1, 1, 1, 0.95)
	UI.icon(card, Assets.word_icon(id), CARD_W / 2.0 - 86.0, 8, 172, 160)
	var rb := UI.panel(card, col.darkened(0.12), 40, CARD_H - 84, CARD_W - 80, 64, 20, col.darkened(0.35), 4)
	rb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for k in 2:
		var tl := UI.panel(card, col.darkened(0.28), 22 if k == 0 else CARD_W - 56.0, CARD_H - 70, 34, 48, 10)
		tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.move_child(tl, card.get_child_count() - 2)
	var lb := UI.label(card, w["label"], 40, CARD_H - 86, CARD_W - 80, 68, 46, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
	lb.add_theme_color_override("font_outline_color", col.darkened(0.45))

## Bintang di dalam lencana putih bulat: tanda kata ini sudah dipelajari.
func _star_badge(card: Button) -> void:
	var badge := UI.panel(card, Color(1, 1, 1, 0.96), CARD_W - 84.0, 10, 70, 70, 35, Color("ffc933"), 4)
	var s := UI.icon(badge, Assets.icon("star"), 7, 7, 56, 56)
	UI.pulse(s)

## Cincin putih berdenyut di tepi kartu (tanpa bayangan supaya warna kartu tidak pudar).
func _guide_ring(card: Button) -> void:
	var ring := Panel.new()
	var rs := StyleBoxFlat.new()
	rs.bg_color = Color(1, 1, 1, 0.0)
	rs.set_corner_radius_all(int(36 * UI.S))
	rs.border_color = Color(1, 1, 1, 0.95)
	rs.set_border_width_all(int(6 * UI.S))
	ring.add_theme_stylebox_override("panel", rs)
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(ring, -8, -8, CARD_W + 16.0, CARD_H + 16.0)
	ring.pivot_offset = ring.size / 2.0
	card.add_child(ring)
	var tw := ring.create_tween().set_loops()
	tw.tween_property(ring, "scale", Vector2(1.035, 1.035), 0.7).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(ring, "modulate:a", 0.35, 0.7)
	tw.tween_property(ring, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(ring, "modulate:a", 1.0, 0.7)

func _open(id: String) -> void:
	GameManager.cur_word = id
	SceneManager.go("learning_detail")
