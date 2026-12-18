extends Control

const TIPS := [
	"Katakan \"Tolong\" saat kamu butuh bantuan.",
	"Katakan \"Terima kasih\" saat seseorang baik padamu.",
	"Katakan \"Maaf\" saat kamu berbuat salah.",
	"Katakan \"Permisi\" saat ingin lewat.",
]

# Posisi bar (koordinat desain 1280x720)
const BAR_X := 340.0
const BAR_Y := 596.0
const BAR_W := 600.0
const BAR_H := 38.0

func _ready() -> void:
	UI.bg_node(self, "main_menu")
	UI.ambient(self, 8)
	_rainbow()
	UI.logo_image(self, 640, 6, 560)
	var xs := [380, 540, 700, 860]
	var names := ["bimo", "sinta", "riko", "dinda"]
	for i in 4:
		var c := UI.character(self, names[i], xs[i], 526, 300)
		UI.bob(c)
		c.rotation = deg_to_rad(randf_range(-2, 2))
		UI.pop_in(c, 0.1 + i * 0.12)
	# Panel bawah: teks, bar, tips (di atas panel semi-transparan supaya terbaca di latar yang ramai)
	UI.panel(self, Color(1, 1, 1, 0.62), 300, 540, 680, 164, 40, Color(1, 1, 1, 0.95), 4)
	var txt := UI.label(self, "Memuat", 340, 546, 600, 44, 30, Color("4b2e83"))
	var dots := [0]
	var dt := create_tween().set_loops()
	dt.tween_interval(0.35)
	dt.tween_callback(func() -> void:
		dots[0] = (int(dots[0]) + 1) % 4
		txt.text = "Memuat" + ".".repeat(int(dots[0])))
	var bar_bg := UI.panel(self, Color("e6dcff"), BAR_X, BAR_Y, BAR_W, BAR_H, 19, Color("6b4bb8"), 4)
	var fill := _make_fill()
	var star := UI.icon(self, Assets.icon("star"), BAR_X + 4.0, BAR_Y - 12, 62, 62)
	UI.pulse(star)
	var tip := UI.label(self, TIPS[randi() % TIPS.size()], 310, 644, 660, 48, 26, Color("5b3b9a"))
	tip.modulate.a = 0.0
	tip.create_tween().tween_property(tip, "modulate:a", 1.0, 0.6)
	var tw := create_tween()
	tw.tween_method(func(v: float) -> void:
		fill.size.x = lerpf(12.0, 592.0, v) * UI.S
		star.position.x = (BAR_X + 4.0 + lerpf(0.0, 560.0, v)) * UI.S, 0.0, 1.0, 2.2).set_trans(Tween.TRANS_SINE)
	# Setelah bar penuh, tunggu pemain menekan "Mulai". Klik/ketuk ini yang membuat browser
	# mengizinkan audio (autoplay policy), jadi musik baru dimulai setelahnya.
	tw.tween_callback(func() -> void: _show_start_button(dt, txt, bar_bg, fill, star, tip))

## Bar selesai -> ganti dengan tombol "Mulai". Pindah halaman hanya terjadi lewat tombol ini.
func _show_start_button(dots_tween: Tween, txt: Label, bar_bg: Control, fill: Control, star: Control, tip: Control) -> void:
	dots_tween.kill()
	txt.text = "Siap bermain?"
	for n in [bar_bg, fill, star, tip]:
		n.visible = false
	var btn := UI.button(self, "Mulai", Color("3ec46d"), 490, 596, 300, 90, 44)
	UI.pulse(btn)
	btn.pressed.connect(func() -> void:
		btn.disabled = true
		SceneManager.go(_first_scene()))

## Alur awal: belum punya karakter -> buat karakter; sudah pernah memilih kelas -> langsung menu utama
## (kelas bisa diganti lewat tombol "Kelas" di menu); selain itu -> pilih kelas.
func _first_scene() -> String:
	var prof: Dictionary = SaveManager.profile()
	if not bool(prof["created"]):
		return "character_creator"
	return "main_menu" if bool(prof["class_chosen"]) else "class_selection"

## Pelangi di belakang karakter. Ujung bawahnya ditutup awan supaya tidak terlihat terpotong lurus.
func _rainbow() -> void:
	var rb := UI.draw_layer(self)
	rb.draw.connect(func() -> void:
		var cols := [Color("ff6b6b"), Color("ffb347"), Color("ffe66d"), Color("7ed957"), Color("5ac8fa"), Color("b388ff")]
		for i in cols.size():
			rb.draw_arc(Vector2(640, 440), 440.0 - i * 16.0, PI, TAU, 64, cols[i], 16.0, true)
		# awan di kedua ujung pelangi (pusat pita sekitar x = 640 +/- 400)
		var puffs := [Vector2(-50, 16), Vector2(-18, 2), Vector2(18, 4), Vector2(48, 18), Vector2(-30, 30), Vector2(4, 32), Vector2(32, 32)]
		var rad := [28.0, 38.0, 36.0, 28.0, 26.0, 28.0, 26.0]
		for cx in [240.0, 1040.0]:
			for k in puffs.size():   # lapisan bawah kebiruan = kesan volume
				rb.draw_circle(Vector2(cx, 440) + puffs[k] + Vector2(0, 7), rad[k], Color(0.70, 0.83, 1.0, 0.95))
			for k in puffs.size():
				rb.draw_circle(Vector2(cx, 440) + puffs[k], rad[k], Color(1, 1, 1, 0.98))
			for k in [1, 2]:   # kilau lembut di puncak awan
				rb.draw_circle(Vector2(cx, 440) + puffs[k] + Vector2(-6, -8), rad[k] * 0.55, Color(0.93, 0.97, 1.0, 0.9)))

## Isi bar kuning dengan kilau di bagian atas. Lebarnya diubah lewat tween di _ready.
func _make_fill() -> Panel:
	var p := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("ffd43b")
	sb.set_corner_radius_all(int(15 * UI.S))
	sb.border_color = Color("ffb100")
	sb.set_border_width_all(int(2 * UI.S))
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(p, BAR_X + 4.0, BAR_Y + 4.0, 12, BAR_H - 8.0)
	add_child(p)
	var shine := Panel.new()
	var ss := StyleBoxFlat.new()
	ss.bg_color = Color(1, 1, 1, 0.4)
	ss.set_corner_radius_all(int(5 * UI.S))
	shine.add_theme_stylebox_override("panel", ss)
	shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shine.anchor_left = 0.0
	shine.anchor_right = 1.0
	shine.anchor_top = 0.0
	shine.anchor_bottom = 0.0
	shine.offset_left = 10.0 * UI.S
	shine.offset_right = -10.0 * UI.S
	shine.offset_top = 3.0 * UI.S
	shine.offset_bottom = 9.0 * UI.S
	p.add_child(shine)
	return p
