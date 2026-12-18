extends MiniGameBase
## Dengarkan dan Pilih (tampilan baru): tombol speaker besar di kiri, empat pilihan kata berwarna di kanan.
## Suara otomatis HANYA pengantar "Dengarkan baik-baik" (soal pertama). Kalimat soal dibunyikan
## hanya ketika anak menekan tombol speaker atau "Ulangi".
## Kesulitan: kelas 1 = 4 soal, 3 pilihan, pilihan salah dinonaktifkan; kelas 2 = 5 soal, 4 pilihan;
## kelas 3 = 6 soal, 4 pilihan.

const SOAL := [4, 5, 6]
const PILIHAN := [3, 4, 4]
## Warna pilihan menurut posisi (kuning, pink, hijau, ungu) seperti desain baru.
const OPT_COLORS := [Color("ffc21a"), Color("ff5fa2"), Color("45c93f"), Color("9b59f0")]

var _replays: Array = []   # tombol speaker + Ulangi; dikunci begitu jawaban benar dipilih

func _init() -> void:
	game_id = "listen_choose"
	game_title = "Dengarkan dan Pilih"
	wood_header = true
	bg_veil = 0.0
	fb_rect = Rect2(700, 116, 520, 58)

func make_items() -> Array:
	var pool: Array = GameData.MINI.duplicate()
	pool.shuffle()
	return pool.slice(0, SOAL[cls() - 1])

func build_round(it) -> void:
	lock_window = 1.6 if idx == 0 else 0.0
	_replays.clear()
	# kalimat perintah
	UI.panel(layer, Color(1, 1, 1, 0.96), 75, 170, 600, 70, 35, Color("c9b6f5"), 4)
	UI.icon(layer, Assets.icon("speaker"), 90, 176, 58, 58)
	UI.label(layer, "Dengarkan, lalu pilih kata yang tepat!", 152, 170, 512, 70, 26, Color("3b2a6b"))
	UI.effect(layer, "kilau", 664, 160, 52)
	# tombol speaker besar + cahaya
	var glow := UI.panel(layer, Color(1, 1, 1, 0.34), 247, 245, 306, 306, 153)
	UI.pulse(glow)
	var sp := UI.button(layer, "", Color("3d8bff"), 275, 273, 250, 250, 20)
	for s in ["normal", "hover", "pressed"]:
		var c := Color("2f8bff") if s == "normal" else (Color("52a2ff") if s == "hover" else Color("2468d8"))
		var sb := StyleBoxFlat.new()
		sb.bg_color = c
		sb.set_corner_radius_all(int(125 * UI.S))
		sb.border_color = Color.WHITE
		sb.set_border_width_all(int(9 * UI.S))
		sb.shadow_color = Color(0.1, 0.2, 0.6, 0.35)
		sb.shadow_size = int(10 * UI.S)
		sb.shadow_offset = Vector2(0, 8 * UI.S)
		sp.add_theme_stylebox_override(s, sb)
	UI.icon(sp, Assets.icon("speaker"), 52, 52, 146, 146)
	UI.pulse(sp)
	sp.pressed.connect(_replay)
	_replays.append(sp)
	UI.effect(layer, "kilau", 500, 262, 54)
	UI.effect(layer, "bintang_kecil", 246, 470, 46)
	# tombol Ulangi
	var again := UI.button(layer, "Ulangi", Color("2f9bff"), 253, 560, 294, 76, 34)
	again.pressed.connect(_replay)
	_replays.append(again)
	_refresh_icon(again, 34, 14, 48)
	# empat (atau tiga) pilihan kata
	var opts := pick_options(it["a"], PILIHAN[cls() - 1])
	var y0 := 198.0 + (4 - opts.size()) * 53.0
	for i in opts.size():
		var o: String = opts[i]
		var b := UI.button(layer, o, OPT_COLORS[i], 758, y0 + i * 106, 456, 92, 42)
		UI.panel(b, Color(1, 1, 1, 0.92), 16, 16, 60, 60, 30)
		UI.icon(b, Assets.icon("star"), 14, 14, 64, 64)
		b.pressed.connect(_pick.bind(o, b, it))
	if idx == 0:
		var tw := create_tween()
		tw.tween_interval(0.5)
		tw.tween_callback(_intro)

func _pick(o: String, b: Button, it: Dictionary) -> void:
	if locked:
		return
	if o == it["a"]:
		UI.style_button(b, Color("3ec46d"))
		for r in _replays:   # jawaban sudah benar: putar ulang suara tidak boleh ditekan lagi
			(r as Button).disabled = true
			(r as Button).modulate.a = 0.55
		round_correct()
	else:
		UI.shake(b)
		if cls() == 1:   # kelas 1: pilihan yang salah dinonaktifkan supaya pilihan tinggal sedikit
			b.disabled = true
			b.modulate.a = 0.6
		round_wrong()

## Hanya pengantar "Dengarkan baik-baik" (MG01). Kalimat soal TIDAK diputar otomatis.
func _intro() -> void:
	VoiceManager.narrate(["MG01"], "Dengarkan baik-baik, ya!")

## Kalimat soal: hanya dibunyikan lewat tombol speaker / Ulangi.
func _replay() -> void:
	if locked:
		return
	if idx < items.size():
		AudioManager.speak("%s Kata apa yang tepat?" % items[idx]["s"])

## Ikon panah memutar (putih) untuk tombol Ulangi.
func _refresh_icon(parent: Node, x: float, y: float, d: float) -> void:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(c, x, y, d, d)
	parent.add_child(c)
	c.draw.connect(func() -> void:
		var ctr := c.size / 2.0
		var r := c.size.x * 0.32
		var a_end := deg_to_rad(250.0)
		c.draw_arc(ctr, r, deg_to_rad(-30.0), a_end, 24, Color.WHITE, c.size.x * 0.13, true)
		var p := ctr + Vector2(cos(a_end), sin(a_end)) * r
		var t := Vector2(-sin(a_end), cos(a_end))
		var n := Vector2(cos(a_end), sin(a_end))
		var k := c.size.x * 0.2
		c.draw_colored_polygon(PackedVector2Array([p + t * k * 1.1, p + n * k, p - n * k]), Color.WHITE))
