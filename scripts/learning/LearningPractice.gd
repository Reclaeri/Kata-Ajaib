extends Control
## Fitur COBA (tampilan baru): ilustrasi situasi di kiri, pertanyaan + empat pilihan kata berwarna di kanan.
## Tombol speaker membacakan ulang situasi dan pertanyaan.

## Warna pilihan menurut posisi (kuning, pink, hijau, ungu), sama dengan Dengarkan dan Pilih.
const OPT_COLORS := [Color("ffc21a"), Color("ff5fa2"), Color("45c93f"), Color("9b59f0")]

var wid := ""
var w: Dictionary = {}
var _answered := false
var _hero: Control
var _opts: Array = []
var _fb_pill: Panel
var _fb: Label
var _fb_tw: Tween
var _intro := ""
var _wrong := 0
var _right_btn: Button

func _ready() -> void:
	wid = GameManager.cur_word
	w = GameData.WORDS[wid]
	var cb: Dictionary = w["coba"]
	UI.bg_node(self, cb["bg"], 0.2)
	UI.ambient(self, 5)
	UI.back_button(self, "learning_detail")
	UI.star_counter(self)
	UI.wood_title(self, "Ayo Coba!", 640, 2, 520, 46)
	# kiri: ilustrasi situasi + kalimat singkat dengan tombol speaker
	var nodes := UI.situation_card(self, cb["bg"], [cb["char"]], cb["obj"], 70, 116, 600, 380)
	_hero = nodes[0]
	UI.panel(self, Color(1, 1, 1, 0.96), 70, 512, 600, 112, 36, Color("8eb8ff"), 5)
	var spk := UI.button(self, "", Color("3d8bff"), 86, 540, 80, 80, 20)
	for s in ["normal", "hover", "pressed"]:
		var c := Color("2f8bff") if s == "normal" else (Color("52a2ff") if s == "hover" else Color("2468d8"))
		var sb := StyleBoxFlat.new()
		sb.bg_color = c
		sb.set_corner_radius_all(int(40 * UI.S))
		sb.border_color = Color.WHITE
		sb.set_border_width_all(int(5 * UI.S))
		spk.add_theme_stylebox_override(s, sb)
	UI.icon(spk, Assets.icon("speaker"), 14, 14, 52, 52)
	spk.pressed.connect(_say_again)
	UI.label(self, cb["text"], 178, 516, 480, 104, 30, Color("3b2a6b"))
	# kanan: pertanyaan + pilihan
	UI.panel(self, Color(1, 1, 1, 0.96), 706, 116, 508, 106, 38, Color("c9b6f5"), 5)
	UI.icon(self, Assets.icon("star"), 694, 106, 64, 64)
	UI.label(self, cb["q"], 764, 116, 440, 106, 29, Color("3b2a6b"))
	var opts := GameData.choices()
	for i in opts.size():
		var o: String = opts[i]
		var b := UI.button(self, o, OPT_COLORS[i], 724, 244 + i * 98, 470, 86, 40)
		UI.panel(b, Color(1, 1, 1, 0.92), 14, 13, 58, 58, 29)
		UI.icon(b, Assets.icon("star"), 11, 10, 64, 64)
		b.pressed.connect(_pick.bind(o, b))
		_opts.append(b)
		if o == w["label"]:
			_right_btn = b
	# spanduk umpan balik (penuh warna, huruf putih bergaris)
	_fb_pill = UI.panel(self, Color("2fa84f"), 706, 636, 508, 74, 37, Color.WHITE, 5)
	_fb_pill.z_index = 20
	_fb_pill.visible = false
	_fb = UI.label(_fb_pill, "", 14, 2, 480, 70, 26, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
	_intro = "%s %s" % [cb["text"], cb["q"]]
	VoiceManager.narrate(["L05"], _intro, _intro)   # L05 saat latihan dimulai, lalu situasi & pertanyaan

func _say_again() -> void:
	AudioManager.speak(_intro)

func _show_fb(text: String, good: bool) -> void:
	if _fb_tw != null and _fb_tw.is_valid():
		_fb_tw.kill()
	var col := Color("2fa84f") if good else Color("e0453a")
	var sb := _fb_pill.get_theme_stylebox("panel") as StyleBoxFlat
	sb.bg_color = col
	_fb.add_theme_color_override("font_outline_color", col.darkened(0.55))
	_fb.text = text
	_fb_pill.visible = true
	_fb_pill.modulate.a = 1.0
	_fb_pill.pivot_offset = _fb_pill.size / 2.0
	_fb_pill.scale = Vector2(0.75, 0.75)
	_fb_tw = _fb_pill.create_tween()
	_fb_tw.tween_property(_fb_pill, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if not good:   # umpan balik salah hilang sendiri; yang benar tetap tampil
		_fb_tw.tween_interval(3.2)
		_fb_tw.tween_property(_fb_pill, "modulate:a", 0.0, 0.3)
		_fb_tw.tween_callback(func() -> void: _fb_pill.visible = false)

func _pick(o: String, b: Button) -> void:
	if _answered:
		return
	if o == w["label"]:
		_answered = true
		AudioManager.sfx("correct")
		UI.style_button(b, Color("3ec46d"))
		UI.jump(_hero)
		var starred := GameManager.complete_learning(wid)
		var tw := create_tween()
		tw.tween_interval(0.6)
		tw.tween_callback(VoiceManager.narrate.bind(["G05", "R02"] if starred else ["G05"], "Hebat! Jawabanmu benar!"))
		if starred:
			UI.star_pop(self, 640, 360)
		for x in _opts:
			if x != b:
				x.hide()
		b.position.y = 244 * UI.S
		_fb_pill.position.y = 342 * UI.S
		_show_fb("Hebat! Jawabanmu benar!", true)
		_after_buttons()
	else:
		AudioManager.sfx("wrong")
		_wrong += 1
		b.disabled = true            # pilihan salah dinonaktifkan; anak boleh mencoba yang lain
		b.modulate = Color(1, 1, 1, 0.55)
		UI.shake(b)
		if _wrong == 2 and _right_btn != null:
			UI.pulse(_right_btn)     # setelah dua kali salah, jawaban benar berdenyut pelan sebagai bantuan
		UI.sad(_hero)
		var hint := String(w["coba"]["hint"])
		_show_fb(hint, false)
		VoiceManager.narrate(["G06"], "Belum tepat. " + hint, hint)

## Tombol setelah jawaban benar: langsung ke kata berikutnya (atau mini game bila ini kata terakhir).
func _after_buttons() -> void:
	var order: Array = GameData.WORD_ORDER
	var at := order.find(wid)
	if at >= 0 and at + 1 < order.size():
		var nxt: String = order[at + 1]
		UI.button(self, "Kata Berikutnya", Color("3ec46d"), 724, 430, 470, 78, 34).pressed.connect(_next_word.bind(nxt))
	else:
		UI.button(self, "Main Mini Game", Color("3ec46d"), 724, 430, 470, 78, 34).pressed.connect(SceneManager.go.bind("minigame_menu"))
	UI.button(self, "Belajar Lagi", Color("2f9bff"), 724, 518, 470, 78, 34).pressed.connect(SceneManager.go.bind("learning_detail"))
	UI.button(self, "Pilih Kata Lain", Color("ff9f1c"), 724, 606, 470, 78, 34).pressed.connect(SceneManager.go.bind("learning_menu"))

func _next_word(id: String) -> void:
	GameManager.cur_word = id
	SceneManager.go("learning_detail")
