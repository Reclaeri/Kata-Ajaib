extends Control
## Kerangka misi: header, karakter, balon cerita, wadah aktivitas, ringkasan hadiah.
## Konten diambil per kelas dari MissionData.story(kelas, level, misi); progres tersimpan per kelas.
const Data := preload("res://scripts/mission/MissionData.gd")
const KINDS := {"c": "ChoiceStep", "d": "DragStep", "s": "SentenceStep", "t": "DialogStep", "f": "FindStep"}
## VO petunjuk per jenis langkah: pilih tindakan, seret benda, puzzle benda (susun kalimat),
## lengkapi percakapan, cari benda. Satu misi = satu jenis aktivitas (lihat MissionData.mission).
const LEGACY_VO := {"M06": "M01", "M12": "M03", "M16": "G03", "M11": "MG02"}
const STEP_VO := {"c": ["G02", "M06"], "d": ["M02"], "s": ["M12"], "t": ["M04"], "f": ["M11"]}

var cls := 1
var lv := 1
var mi := 1
var m: Dictionary   # cerita aktif: t, loc, bg, c, o, h, steps
var steps: Array
var index := 0
var step: Control
var finished := false
var _hero: Control
var _box: Control
var _lock: NarrationLock
var _btn_hint: Button
var _btn_restart: Button
var _bubble: Control
var _text := ""
var _wrong := 0
var _streak := 0
var _mistakes := 0
const THEME_WORDS := ["Tolong", "Terima Kasih", "Maaf", "Permisi"]

func _ready() -> void:
	cls = GameManager.cur_class
	lv = GameManager.cur_level
	mi = GameManager.cur_mission
	m = Data.mission(cls, lv, mi)   # satu misi = satu jenis aktivitas (balon / kereta / chat / senter)
	steps = m["steps"]
	UI.bg_node(self, m["bg"], 0.3)
	UI.ambient(self, 4)
	UI.back_button(self, "level_selection")
	UI.pause_button(self, _reset)
	UI.star_counter(self)
	UI.ribbon(self, "%s • %s" % [m["t"], m["loc"]], Color("ff9f1c"), 640, 14, 760, 72, 32)
	UI.progress_dots(self, lv, mi, 640, 92)
	# Kolom kiri (x 20-375): tiga tombol bantuan di atas, tokoh di bawah. Tidak saling menimpa, bubble cerita, dan panel aktivitas.
	UI.button(self, "Dengar", Color("2f9bff"), 24, 108, 176, 58, 26).pressed.connect(_help)
	_btn_hint = UI.button(self, "Petunjuk", Color("ffc933"), 24, 172, 176, 58, 26, Color("5b3b17"))
	_btn_hint.pressed.connect(_hint)
	_btn_restart = UI.button(self, "Ulang", Color("ff7a45"), 24, 236, 176, 58, 26)
	_btn_restart.pressed.connect(_ask_restart)
	if str(m["o"]) != "":
		UI.bob(UI.character(self, m["o"], 292, 716, 290))
	_hero = UI.character(self, m["c"], 112, 716, 340)
	UI.bob(_hero)
	UI.panel(self, Color(1, 0.99, 0.95, 0.9), 385, 250, 875, 458, 44, Color("ffffff"), 8)
	_box = Control.new()
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(_box, 385, 250, 880, 455)
	add_child(_box)
	_start()

func _start() -> void:
	_wrong = 0
	if step:
		step.queue_free()
	step = load("res://scripts/mission/steps/%s.gd" % KINDS[steps[index][0]]).new()
	step.setup(steps[index])
	step.mouse_filter = Control.MOUSE_FILTER_IGNORE
	step.size = _box.size
	step.say.connect(_say)
	step.good.connect(_good)
	step.bad.connect(_bad)
	step.done.connect(_advance)
	if is_instance_valid(_lock):
		_lock.cancel()
	_box.add_child(step)
	# narator sedang memberi perintah/cerita: aktivitas terkunci sampai narator selesai bicara
	_lock = NarrationLock.guard(self, Rect2(385, 250, 880, 455), [_box], [_btn_hint, _btn_restart])

func _show_bubble(text: String) -> void:
	_text = text
	if _bubble:
		_bubble.queue_free()
	_bubble = UI.speech_bubble(self, text, 385, 125, 875, 105, 31, "left", Color.WHITE, Color("ffb627")).get_parent()
	UI.pop_in(_bubble)

## Petunjuk awal langkah (dari Step): VO petunjuk sesuai jenis aktivitas, lalu teks cerita.
func _say(text: String, id: String = "") -> void:
	_show_bubble(text)
	if id == "-":
		return
	_narrate_instruction(text, id)

## VO petunjuk untuk langkah yang sedang berjalan. Percakapan (t) tidak membacakan teks
## pembukanya agar baris dialog pertama tidak memotong petunjuk.
func _narrate_instruction(text: String, key: String, with_intro: bool = true) -> void:
	var kind: String = steps[index][0]
	var ids: Array = (STEP_VO.get(kind, []) as Array).duplicate()
	if kind == "d" and step != null and "vo_ids" in step:
		ids = (step.vo_ids as Array).duplicate()
	for k in ids.size():   # klip VO baru belum ada -> pakai klip lama sampai rekaman baru dimasukkan
		if not VoiceManager.has_voice(str(ids[k])) and LEGACY_VO.has(ids[k]):
			ids[k] = LEGACY_VO[ids[k]]
	var after := "" if kind == "t" else text
	VoiceManager.narrate(ids, text, after, key)

## Tombol "Dengar": pemain meminta bantuan, petunjuk boleh diulang.
func _help() -> void:
	_narrate_instruction(_text, "", false)

func _word() -> String:
	var s: Array = steps[index]
	if s[0] == "t":
		return str(s[2])
	return THEME_WORDS[lv - 1]

func _good(text: String) -> void:
	AudioManager.sfx_combo(_streak)
	_streak += 1
	UI.jump(_hero)
	UI.sparkle_burst(self, 112, 560, 9)
	_show_bubble(text)
	VoiceManager.narrate(["G05"], text, text, "-")

## Tombol "Petunjuk": teks petunjuk cerita. Kelas 1 juga menyorot jawabannya; kelas 2-3 hanya
## mengajak berpikir (jawaban tidak ditunjukkan kecuali setelah beberapa kali salah di kelas 2).
func _hint() -> void:
	if finished or step == null:
		return
	var prev := _text
	_show_bubble("Petunjuk: %s" % m["h"])
	_text = prev
	AudioManager.speak(str(m["h"]))
	if cls == 1:
		step.reveal()
	get_tree().create_timer(6.0).timeout.connect(func() -> void:
		if not finished and _text == prev:
			_show_bubble(prev))

func _bad(text: String) -> void:
	_streak = 0
	_mistakes += 1
	AudioManager.sfx("wrong")
	UI.sad(_hero)
	_show_bubble(text)
	_wrong += 1
	var after: int = int(Data.AUTO_HINT_AFTER.get(cls, 0))
	if after > 0 and _wrong >= after and step:
		step.reveal()   # bantuan otomatis: sorot jawaban setelah beberapa kali salah
	VoiceManager.narrate(["G06"] if _wrong < 3 else ["G06", "G10"], text, text, "-")

func _advance() -> void:
	# Hanya langkah yang menguji pengingatan kata yang dihitung (seret/cari benda tidak), dan hanya percobaan pertama.
	if steps[index][0] in ["c", "s", "t"]:
		GameManager.record_word(_word(), _wrong == 0)
	index += 1
	if index < steps.size():
		_start()
	else:
		_complete()

func _complete() -> void:
	finished = true
	GameManager.complete_mission(lv, mi, _mistakes == 0)
	var r: Dictionary = GameManager.last_reward
	var got: int = int(r.get("stars", 0))
	var first: bool = bool(r.get("first", false))
	var ends_level: bool = GameManager.pending_reward == lv and first and GameManager.level_done(lv)
	AudioManager.sfx("level_complete" if ends_level else "mission_complete")
	_result_modal(got, first, ends_level)
	# VO hadiah: tunggu narator benar-benar diam, lalu satu per satu (tidak bertumpuk dengan pujian jawaban)
	var ids: Array = ["R01"]
	var tail := ""
	if got == 1:
		ids.append("R02")
	elif got > 1:
		tail = "Yeay! Kamu mendapatkan %d bintang!" % got
	var tw := create_tween()
	tw.tween_interval(0.5)
	tw.tween_callback(VoiceManager.run_when_idle.bind(func() -> void:
		if is_inside_tree():
			VoiceManager.narrate(ids, "Selamat! Kamu berhasil menyelesaikan misi!" + (" " + tail if tail != "" else ""), tail)))

## Kotak "Misi Berhasil!": satu kartu bersih (pita judul, bintang, dua kotak info, satu pesan, tombol).
func _result_modal(got: int, first: bool, ends_level: bool) -> void:
	UI.panel(self, Color(0.15, 0.08, 0.3, 0.6), 0, 0, 1280, 720, 0)
	UI.confetti(self, 22)
	var p := UI.panel(self, Color("fff5df"), 290, 132, 700, 506, 44, Color("ffc933"), 8)
	UI.pop_in(p)
	# pita judul
	var rb := UI.panel(p, Color("7b3fe4"), 110, -46, 480, 92, 32, Color("5b24b8"), 6)
	for k in 2:
		var t := UI.panel(p, Color("5b24b8"), 80.0 if k == 0 else 580.0, -14, 40, 70, 14)
		t.z_index = -1
	var w1 := UI._bold.get_string_size("Misi ", HORIZONTAL_ALIGNMENT_LEFT, -1, int(54 * UI.S)).x / UI.S
	var w2 := UI._bold.get_string_size("Berhasil!", HORIZONTAL_ALIGNMENT_LEFT, -1, int(54 * UI.S)).x / UI.S
	var tx := 240.0 - (w1 + w2) / 2.0
	_outlined(rb, "Misi ", tx, 8, w1 + 10, 78, 54, Color.WHITE, Color("3d1580"))
	_outlined(rb, "Berhasil!", tx + w1, 8, w2 + 10, 78, 54, Color("ffc933"), Color("3d1580"))
	UI.label(p, "%s • %s" % [m["t"], m["loc"]], 40, 52, 620, 36, 24, Color("7a4a12"))
	# bintang yang didapat
	if got > 0:
		RewardFX.rays(p, 350, 140, 230)
		RewardFX.star_row(p, got, 350, 140, 84 if got == 1 else 76, 0.35)
	else:
		UI.icon(p, Assets.icon("star"), 300, 90, 100, 100).modulate = Color(1, 1, 1, 0.5)
	var pill := UI.panel(p, Color("fff0b0"), 110, 192, 480, 50, 25, Color("ffd24d"), 4)
	if got > 0:
		_rich(pill, "[color=#5b2a00]Kamu mendapat [/color][color=#ff6a00][b]%d bintang![/b][/color]" % got, 0, 0, 480, 50, 28)
	else:
		_rich(pill, "[color=#5b2a00]Bintang misi ini sudah kamu dapat.[/color]", 0, 0, 480, 50, 24)
	# dua kotak info sejajar
	var prog := GameManager.level_progress(lv)
	_info_box(p, 40, 256, Color("dcefff"), Color("8cc8ff"), Assets.trophy_tier(cls), "Progres tema %d" % lv, "%d/%d misi" % [prog, GameManager.MISSIONS_PER_LEVEL], "143d73")
	_info_box(p, 360, 256, Color("fff3d6"), Color("ffd24d"), Assets.icon("star"), "Total bintang", str(GameManager.stars), "7a4a12")
	# satu pesan
	var remain := GameManager.MISSIONS_PER_LEVEL - prog
	var msg := ""
	var col := Color("ffdce6")
	var edge := Color("ffb3c8")
	var ink := "d81b4a"
	if ends_level:
		msg = "Semua misi tema selesai! Lencana menantimu!"
		col = Color("d9f7e3"); edge = Color("7bd89b"); ink = "1b7a3a"
	elif not first:
		msg = "Misi ini sudah pernah selesai. Hadiahnya sudah ada di koleksimu."
		col = Color("ececff"); edge = Color("bcb8f5"); ink = "4b3f9a"
	else:
		msg = "Selesaikan %d misi lagi untuk mendapat lencana." % remain
	var pill3 := UI.panel(p, col, 40, 336, 620, 60, 30, edge, 4)
	if ends_level:
		UI.icon(pill3, Assets.badge_tier(GameData.LEVELS[lv - 1]["badge_icon"], cls), 12, -4, 54, 64)
	_rich(pill3, "[color=#%s][b]%s[/b][/color]" % [ink, msg], 70 if ends_level else 10, 0, 540 if ends_level else 600, 60, 22)
	# tombol
	var go := UI.button(p, "Ambil Lencana!" if ends_level else "Lanjut", Color("3ec46d"), 140, 414, 420, 72, 38)
	go.pressed.connect(_next)

## Kotak info kecil: ikon, judul kecil, nilai besar.
func _info_box(parent: Node, x: float, y: float, fill: Color, edge: Color, icon_path: String, title: String, value: String, ink: String) -> void:
	var b := UI.panel(parent, fill, x, y, 300, 66, 24, edge, 4)
	UI.icon(b, icon_path, 12, 8, 50, 50)
	UI.label(b, title, 70, 4, 220, 26, 18, Color(ink), HORIZONTAL_ALIGNMENT_LEFT)
	UI.label(b, value, 70, 28, 220, 36, 28, Color(ink), HORIZONTAL_ALIGNMENT_LEFT, false)

## Teks berwarna (BBCode) di tengah kotak.
func _rich(parent: Node, bb: String, x: float, y: float, w: float, h: float, size: int) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.scroll_active = false
	r.fit_content = false
	r.autowrap_mode = TextServer.AUTOWRAP_OFF
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_theme_font_override("normal_font", UI._bold)
	r.add_theme_font_override("bold_font", UI._bold)
	r.add_theme_font_size_override("normal_font_size", int(size * UI.S))
	r.add_theme_font_size_override("bold_font_size", int(size * UI.S))
	r.text = "[center]%s[/center]" % bb
	UI.place(r, x, y, w, h)
	parent.add_child(r)
	# kecilkan huruf bila teks tidak muat satu baris
	var fs := int(size * UI.S)
	var plain := RegEx.create_from_string("\\[[^\\]]*\\]").sub(bb, "", true)
	while fs > 14 * UI.S and UI._bold.get_string_size(plain, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > (w - 16) * UI.S:
		fs -= 2
	r.add_theme_font_size_override("normal_font_size", fs)
	r.add_theme_font_size_override("bold_font_size", fs)
	r.position.y += maxf(0.0, (h * UI.S - fs * 1.3) / 2.0)
	r.size.y = fs * 1.4
	return r

## Teks berkontur (satu potongan) pada posisi tertentu.
func _outlined(parent: Node, text: String, x: float, y: float, w: float, h: float, size: int, col: Color, outline: Color) -> Label:
	var l := UI.label(parent, text, x, y, w, h, size, col, HORIZONTAL_ALIGNMENT_LEFT, false)
	l.add_theme_constant_override("outline_size", int(size * 0.18 * UI.S))
	l.add_theme_color_override("font_outline_color", outline)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	return l

func _next() -> void:
	if GameManager.pending_reward == lv:
		SceneManager.go("reward")
	else:
		GameManager.keep_level_order = true   # kembali ke daftar misi dengan urutan yang sama
		SceneManager.go("level_selection")

func _ask_restart() -> void:
	UI.confirm(self, "Ulangi misi dari awal?", "Ya, Ulang", "Batal", _reset)

## Mulai ulang misi ini dari awal. Bintang tidak bertambah lagi karena misi yang sudah selesai tercatat.
func _reset() -> void:
	AudioManager.sfx("click")
	SceneManager.go("mission_gameplay")
