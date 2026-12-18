extends Control
## Koleksi Hadiah: bintang, lencana, piala, dan progres per kelas.

var view_class := 1                 # kelas yang progresnya ditampilkan (tidak mengganti kelas aktif)
var content: Control
var _slot_i := 0
var mode := "badges"              # "badges" (lencana & piala) atau "medals" (medali mini game)
var _new_keys: Array = []

const GAMES := [["match_word", "Pasangkan\nKata"], ["listen_choose", "Dengarkan\ndan Pilih"], ["detective_word", "Tonton\ndan Tebak"], ["tangkap_kata", "Tangkap\nKata"], ["memory_game", "Memory\nKata"]]

func _ready() -> void:
	view_class = GameManager.cur_class
	UI.bg_node(self, "taman", 0.45)
	UI.ambient(self, 6)
	UI.back_button(self, "main_menu")
	UI.star_counter(self)
	UI.wood_title(self, "Koleksi Hadiah", 640, 2, 600, 50)
	content = Control.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(content)
	_show()

func _show() -> void:
	UI.clear(content)
	_new_keys = GameManager.unseen_rewards(view_class)
	_build_header()
	if mode == "badges":
		_build_badges()
	else:
		_build_medals()
	# tanda "BARU!" hanya muncul sekali: tandai sudah dilihat setelah ditampilkan
	for k in _new_keys:
		GameManager.mark_seen(k, view_class)

# ---------- Tab kelas + pilihan tampilan ----------
func _build_header() -> void:
	for c in range(1, 4):
		var sel := c == view_class
		var b := UI.button(content, "Kelas %d" % c, Color("8e4dff") if sel else Color("7d8bb8"), 380 + (c - 1) * 190, 172, 170, 52, 26)
		if sel:   # sorot kuning di sekeliling tab terpilih
			var glow := UI.panel(content, Color(1, 1, 1, 0.0), 374 + (c - 1) * 190, 166, 182, 64, 30, Color("ffd24d"), 5)
			glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
			UI.pulse_soft(glow)
		b.pressed.connect(_pick_class.bind(c))
	var pill := UI.panel(content, Color("fff3d6"), 560, 228, 340, 40, 20, Color("ffd24d"), 3)
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.icon(pill, Assets.medal_tier(view_class), 8, -4, 46, 46)
	UI.label(pill, "Tingkat %s  •  Kelas %d" % [Assets.tier_name(view_class), view_class], 54, 0, 280, 40, 23, Assets.tier_color(view_class).darkened(0.45))
	var tog := UI.button(content, "Lencana & Piala" if mode == "medals" else "Medali Mini Game", Color("8e4dff"), 930, 172, 300, 52, 21)
	UI.icon(tog, Assets.trophy_tier(view_class), 8, 3, 46, 46)
	tog.pressed.connect(_toggle_mode)
	tog.alignment = HORIZONTAL_ALIGNMENT_CENTER
	tog.add_theme_constant_override("h_separation", 0)

func _toggle_mode() -> void:
	mode = "medals" if mode == "badges" else "badges"
	AudioManager.sfx("pop")
	_show()

func _panel() -> void:
	UI.pop_in(UI.panel(content, Color("e9e3ff"), 70, 274, 1140, 428, 40, Color("c9b6f5"), 8))

# ---------- Lencana & bintang ----------
func _build_badges() -> void:
	var prog: Dictionary = SaveManager.class_prog(view_class)
	_slot_i = 0
	_panel()
	var xs := []
	for i in 5:
		xs.append(94 + i * 224)
	var names := ["Bintang Penolong", "Hati Persahabatan", "Matahari Kebaikan", "Pahlawan Kesopanan"]
	for i in 4:
		var earned: bool = prog["badges"].has(i + 1)
		var done := _theme_done(prog, i + 1)
		var sub := "Terbuka!" if earned else "Misi %d/4" % done
		_slot(xs[i], Assets.badge_tier(GameData.LEVELS[i]["badge_icon"], view_class), "Lencana\n" + names[i], sub, earned, "%d bintang" % GameManager.mission_stars(i + 1, view_class), float(done) / 4.0, _new_keys.has("b%d" % (i + 1)))
	var trophy: bool = bool(prog["trophy"])
	var tdone: int = (prog["badges"] as Array).size()
	_slot(xs[4], Assets.trophy_tier(view_class), "Piala\nKata Ajaib", "Terbuka!" if trophy else "Tema %d/4" % tdone, trophy, "", float(tdone) / 4.0, _new_keys.has("trophy"))
	# Ringkasan progres kelas.
	var mini_n: int = prog["minigames"].size()
	var learn_n: int = prog["learned"].size()
	var done_n: int = prog["done"].size()
	var line := "Kelas %d: %d bintang  •  %d/16 misi  •  %d/5 mini game  •  %d/4 kata dipelajari" % [view_class, int(prog["stars"]), done_n, mini_n, learn_n]
	var bar := UI.panel(content, Color("fff5df"), 110, 646, 1060, 52, 26, Color("c9b6f5"), 4)
	UI.icon(bar, Assets.icon("star"), 14, 2, 48, 48)
	UI.label(bar, line, 70, 0, 980, 52, 24, Color("3b2a6b"))

# ---------- Medali mini game ----------
func _build_medals() -> void:
	_slot_i = 0
	_panel()
	var total := 0
	for i in GAMES.size():
		var rt := GameManager.medal_of(GAMES[i][0], view_class)
		total += 1 if rt > 0 else 0
		var sub := "Terbuka!" if rt > 0 else "Belum dimainkan"
		_slot(94 + i * 224, Assets.medal_game(GAMES[i][0], view_class), "Medali\n" + str(GAMES[i][1]).replace("\n", " "), sub, rt > 0, ("Terbaik: %d bintang" % rt) if rt > 0 else "", float(rt) / 3.0, false)
	var bar := UI.panel(content, Color("fff5df"), 110, 646, 1060, 52, 26, Color("c9b6f5"), 4)
	UI.icon(bar, Assets.medal_tier(view_class), 14, 2, 48, 48)
	UI.label(bar, "Kelas %d: %d/5 medali %s  •  Main lagi untuk mendapat 3 bintang!" % [view_class, total, Assets.tier_name(view_class)], 70, 0, 980, 52, 24, Color("3b2a6b"))

func _theme_done(prog: Dictionary, level: int) -> int:
	var n := 0
	for m in range(1, GameManager.MISSIONS_PER_LEVEL + 1):
		if prog["done"].has("%d_%d" % [level, m]):
			n += 1
	return n

func _pick_class(c: int) -> void:
	view_class = c
	_show()

func _slot(x: float, path: String, text: String, sub: String, unlocked: bool, extra: String, frac: float = -1.0, is_new: bool = false) -> void:
	# Satu kartu = satu kelompok: meluncur masuk berurutan; disentuh -> lencana bergoyang / ada petunjuk.
	var box := Control.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(box)
	var tc := Assets.tier_color(view_class)
	UI.panel(box, Color(1, 1, 1, 0.96), x, 290, 204, 342, 28, tc if unlocked else Color("c9b6f5"), 5 if unlocked else 4)
	var ic := UI.icon(box, path, x + 14, 296, 176, 150)
	if not unlocked:
		ic.modulate = Color(0.16, 0.13, 0.28, 0.6)   # siluet gelap: terlihat bentuknya, belum terbuka
		UI.padlock(box, x + 160, 410)
		box.get_child(box.get_child_count() - 1).scale = Vector2(0.6, 0.6) * UI.S
	else:
		UI.pulse(ic)
		RewardFX.twinkle(box, x + 168, 290, 56)
		RewardFX.twinkle(box, x + 36, 420, 36)
	if is_new:
		var tag := UI.panel(box, Color("e53935"), x + 8, 298, 86, 32, 16, Color.WHITE, 3)
		UI.label(tag, "BARU!", 0, 0, 86, 32, 20, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
		UI.pulse_soft(tag)
	var rb := UI.panel(box, Color("2f6fe0") if unlocked else Color("4a7fd6"), x + 6, 440, 192, 72, 22, Color("1f4fb0"), 3)
	rb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tl := UI.label(box, text, x + 8, 442, 188, 68, 23, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
	tl.add_theme_color_override("font_outline_color", Color("1f4fb0"))
	UI.label(box, sub, x + 4, 514, 196, 34, 23, Color("2f9b4f") if unlocked else Color("8a80a8"))
	if extra != "":
		var ep := UI.panel(box, Color("fff0b0"), x + 22, 556, 160, 34, 17, Color("ffd24d"), 3)
		ep.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UI.icon(ep, Assets.icon("star"), 6, 3, 28, 28)
		UI.label(ep, extra, 30, 0, 126, 34, 19, Color("8a5a00"))
	if frac >= 0.0:
		UI.panel(box, Color("e6e0f5"), x + 22, 604, 160, 14, 7)
		if frac > 0.0:
			UI.panel(box, tc if unlocked else Color("b69cff"), x + 22, 604, maxf(14.0, 160.0 * clampf(frac, 0.0, 1.0)), 14, 7)
	UI.slide_in(box, 0, 60, 0.15 + _slot_i * 0.09)
	_slot_i += 1
	var hit := UI.button(content, "", Color.WHITE, x, 290, 204, 342)
	for st in ["normal", "hover", "pressed", "disabled", "focus"]:
		hit.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	hit.pressed.connect(_tap_slot.bind(ic, x, unlocked))
	hit.mouse_entered.connect(func() -> void:
		var tw := box.create_tween()
		tw.tween_property(box, "position:y", -8.0 * UI.S, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))
	hit.mouse_exited.connect(func() -> void:
		var tw := box.create_tween()
		tw.tween_property(box, "position:y", 0.0, 0.12))

func _tap_slot(ic: Control, x: float, unlocked: bool) -> void:
	if unlocked:
		var tw := ic.create_tween()
		tw.tween_property(ic, "rotation", deg_to_rad(-12), 0.08)
		tw.tween_property(ic, "rotation", deg_to_rad(12), 0.12)
		tw.tween_property(ic, "rotation", 0.0, 0.1)
		UI.sparkle_burst(self, (x + 102.0) * UI.S, 350.0 * UI.S, 8)
		AudioManager.sfx("pop")
	else:
		AudioManager.sfx("wrong")
		var msg := "Selesaikan semua misinya dulu, ya!" if mode == "badges" else "Mainkan mini game ini sampai selesai, ya!"
		UI.say(self, msg, clampf(x + 102.0, 220.0, 1060.0), 150, 380)
