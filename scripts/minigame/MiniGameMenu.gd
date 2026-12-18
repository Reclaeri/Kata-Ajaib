extends Control
## Menu Mini Game (gaya desain baru): lima kartu tinggi berwarna, tokoh di atas, medali kelas bila sudah dimainkan.

const CARD_W := 232.0
const CARD_H := 546.0

func _ready() -> void:
	UI.bg_node(self, "taman", 0.2)
	UI.ambient(self, 6)
	UI.back_button(self, "main_menu")
	UI.star_counter(self)
	UI.wood_title(self, "Mini Game", 640, 2, 520, 48)
	# [judul, warna kartu, ikon, id, deskripsi, warna tombol, tokoh/pose]
	var data := [
		["Pasangkan\nKata", Color("ffb3c9"), "icon_puzzle", "match_word", "Tarik tali ke kata yang tepat", Color("e8457f"), "sinta/senang"],
		["Dengarkan\ndan Pilih", Color("8fd3f5"), "icon_headphone", "listen_choose", "Dengar, lalu pilih kata", Color("1f7fe0"), "riko/bicara"],
		["Tonton\ndan Tebak", Color("ffd978"), "icon_detective", "detective_word", "Amati video, temukan kata", Color("ef7d00"), "bimo/bingung"],
		["Tangkap\nKata", Color("b5e88f"), "res://assets/extra/mini/bintang_kata.png", "tangkap_kata", "Tangkap kata sopan", Color("2fa84f"), "dinda/senang"],
		["Memory\nKata", Color("d9c2ff"), "res://assets/extra/mini/kartu_belakang.png", "memory_game", "Cari kartu yang sama", Color("7a4ae0"), "bimo/menang"],
	]
	var gap := 14.0
	var x0 := (1280.0 - (5 * CARD_W + 4 * gap)) / 2.0
	for i in data.size():
		var d: Array = data[i]
		var col: Color = d[1]
		var btn_col: Color = d[5]
		var done := GameManager.minigame_done(d[3])
		var card := UI.button(self, "", col, x0 + i * (CARD_W + gap), 108, CARD_W, CARD_H, 40)
		var sb := StyleBoxFlat.new()
		sb.bg_color = col
		sb.set_corner_radius_all(int(46 * UI.S))
		sb.border_color = col.darkened(0.12)
		sb.set_border_width_all(int(5 * UI.S))
		sb.shadow_color = Color(0, 0, 0, 0.22)
		sb.shadow_size = int(8 * UI.S)
		sb.shadow_offset = Vector2(0, 6 * UI.S)
		for st in ["normal", "hover", "pressed"]:
			card.add_theme_stylebox_override(st, sb)
		UI.panel(card, Color(1, 1, 1, 0.3), 24, 12, CARD_W - 48, 18, 9).mouse_filter = Control.MOUSE_FILTER_IGNORE
		UI.panel(card, Color(1, 1, 1, 0.38), 28, 30, CARD_W - 56, 200, 100).mouse_filter = Control.MOUSE_FILTER_IGNORE
		UI.icon(card, "res://assets/characters/%s.png" % d[6], 22, 22, CARD_W - 44, 214)
		# lencana ikon permainan di kanan bawah tokoh
		UI.panel(card, btn_col, CARD_W - 84, 160, 64, 64, 32, Color.WHITE, 4).mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ip: String = d[2] if str(d[2]).begins_with("res://") else Assets.icon(d[2])
		UI.icon(card, ip, CARD_W - 76, 168, 48, 48)
		# medali kelas (bila pernah selesai) + keterangan bintang
		if done:
			var rt := GameManager.medal_of(d[3])
			UI.icon(card, Assets.medal_game(d[3], GameManager.cur_class), CARD_W - 84, -16, 92, 92)
			var tag := UI.panel(card, Color(1, 0.97, 0.8), CARD_W - 96, 56, 88, 26, 13, Color("ffc933"), 2)
			tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
			UI.label(tag, "%d bintang" % maxi(rt, 1), 0, 0, 88, 26, 17, Color("c77700"))
			UI.effect(card, "kerlip", CARD_W - 70, -6, 36)
		var t := UI.label(card, d[0], 6, 236, CARD_W - 12, 112, 38, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
		t.add_theme_color_override("font_outline_color", btn_col.darkened(0.15))
		var dp := UI.panel(card, Color(1, 1, 1, 0.8), 16, 360, CARD_W - 32, 76, 22)
		dp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UI.label(dp, d[4], 8, 0, CARD_W - 48, 76, 22, btn_col.darkened(0.3))
		var cta := UI.panel(card, btn_col, 18, 452, CARD_W - 36, 66, 33, Color.WHITE, 5)
		cta.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tri := Polygon2D.new()
		tri.polygon = PackedVector2Array([Vector2(0, 0), Vector2(0, 30), Vector2(26, 15)])
		tri.color = Color.WHITE
		tri.position = Vector2(26, 18) * UI.S
		tri.scale = Vector2(UI.S, UI.S)
		cta.add_child(tri)
		var cl := UI.label(cta, "Main lagi" if done else "Main!", 52, 0, CARD_W - 100, 66, 30, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
		cl.add_theme_color_override("font_outline_color", btn_col.darkened(0.35))
		card.pressed.connect(SceneManager.go.bind(d[3]))
		UI.slide_in(card, 0, 70, 0.1 + i * 0.1)
