extends MiniGameBase
## Mini game "Detektif Kata Ajaib": tonton video situasi, lalu pilih kata sopan yang tepat.
## Pengganti "Lengkapi Percakapan". Kerangka soal/bintang/hasil memakai MiniGameBase;
## isi soal ada di DetectiveData.gd. Alur: pengantar > instruksi > [video > jawab] x soal > hasil.

const FRAME := Rect2(272, 104, 736, 414)   # bingkai video, koordinat desain 1280x720
const INSET := 10.0                       # jarak bingkai ke area video (area video 688x387 = 16:9)
const WATCH_SCALE := 1.04                 # bingkai sedikit lebih besar saat menonton
const WATCH_SHIFT_Y := 8.0
const START_DELAY := 0.5                  # jeda setelah bingkai muncul sebelum video diputar
const START_TIMEOUT := 2.5                # detik menunggu video benar-benar mulai
const END_GRACE := 0.6                    # cadangan bila sinyal finished tidak datang
const INSTRUCTION_MIN := 2.8              # lama minimum halaman instruksi

var _started := false          # pengantar dan instruksi sudah dilewati
var _phase := "intro"          # intro | instruction | watch | choose | done | error | result
var _token := 0                # naik tiap tahap baru; callback dengan token lama diabaikan
var _stage: Control
var _vp: VideoStreamPlayer
var _hint: Label
var _hint_box: Panel
var _question: Label
var _q_pill: Panel
var _replay_btn: Button
var _opt_buttons: Array = []
var _vp_active := false
var _was_playing := false
var _idle_time := 0.0
var _aspect_done := false
var _replaying := false


func _init() -> void:
	game_id = "detective_word"
	game_title = "Tonton dan Tebak"
	wood_header = true
	bg_veil = 0.0


func _ready() -> void:
	super._ready()
	# Tombol kembali milik MiniGameBase: hentikan video seketika saat ditekan.
	for c in get_children():
		if c is Button and String(c.get_meta("sfx", "")) == "back":
			(c as Button).pressed.connect(_stop_video)


func _exit_tree() -> void:
	_stop_video()


# ---------- Data soal ----------
func make_items() -> Array:
	for p in DetectiveData.missing_videos():
		push_error("[DetectiveWord] Video tidak ditemukan: %s" % p)
	# kesulitan: kelas 1 = 3 soal & 3 pilihan, kelas 2 = 4 soal & 4 pilihan, kelas 3 = 5 soal & 4 pilihan
	return DetectiveData.pick_session(DetectiveData.playable_items(), null, DetectiveData.SESSION_BY_CLASS[cls() - 1])


func _cur() -> Dictionary:
	return items[idx]


func _ok(tok: int) -> bool:
	return is_inside_tree() and tok == _token


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout   # false: ikut berhenti saat game dijeda


func _wait_voice_idle() -> void:
	if VoiceManager.is_busy():
		VoiceManager.run_when_idle(func() -> void: _idle_gate.emit())
		await _idle_gate


# ---------- Alur halaman ----------
func start_round() -> void:
	_stop_video()
	if not _started:
		_show_intro()
		return
	super.start_round()


func _show_intro() -> void:
	_phase = "intro"
	_token += 1
	locked = true
	UI.clear(layer)
	if items.is_empty():
		_show_fatal()
		return
	var cname := "bimo"
	for p in ["res://assets/characters/detektif.png", "res://assets/characters/detektif/idle.png"]:
		if ResourceLoader.exists(p):
			cname = "detektif"
	var hero := UI.character(layer, cname, 250, 650, 360)
	UI.bob(hero)
	if cname == "bimo":
		_magnifier(layer, 295, 380)
	var card := UI.panel(layer, Color(1, 1, 1, 0.95), 470, 130, 720, 440, 40, Color("ffc933"), 8)
	UI.label(layer, "Tonton dan Tebak", 490, 150, 680, 90, 50, Color("e8590c"))
	UI.label(layer, DetectiveData.TEXT_INTRO, 520, 250, 620, 130, 34, Color("3b2a6b"))
	var start := UI.button(layer, "Mulai", Color("3ec46d"), 690, 420, 280, 96, 42)
	start.pressed.connect(_on_start)
	UI.pop_in(card)
	if OS.is_debug_build():
		var missing := DetectiveData.missing_videos()
		if not missing.is_empty():
			UI.panel(layer, Color("c0392b"), 40, 600, 1200, 90, 20)
			UI.label(layer, "DEV: video tidak ditemukan (soal dilewati): " + ", ".join(PackedStringArray(missing)), 60, 604, 1160, 82, 22, Color.WHITE)


func _on_start() -> void:
	if _phase != "intro":
		return
	_phase = "instruction"
	_token += 1
	var my := _token
	UI.clear(layer)
	UI.panel(layer, Color(1, 1, 1, 0.96), 240, 150, 800, 380, 40, Color("8eb8ff"), 8)
	UI.label(layer, "Cara bermain", 260, 168, 760, 70, 44, Color("8e6bff"))
	_step_row(1, "Tonton videonya sampai selesai.", 265)
	_step_row(2, "Pilih kata sopan yang tepat!", 392)
	VoiceManager.narrate(DetectiveData.INTRO_VO, "Perhatikan situasinya baik-baik, ya!")
	await _wait(INSTRUCTION_MIN)
	if not _ok(my):
		return
	await _wait_voice_idle()
	if not _ok(my):
		return
	_started = true
	start_round()


func _step_row(n: int, text: String, y: float) -> void:
	var badge := UI.panel(layer, Color("ff9f1c"), 290, y, 100, 100, 50, Color("c77700"), 6)
	UI.label(badge, str(n), 0, 0, 100, 100, 54, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
	UI.label(layer, text, 420, y, 580, 100, 36, Color("3b2a6b"), HORIZONTAL_ALIGNMENT_LEFT)
	UI.slide_in(badge, -40, 0, 0.1 * n)


func _magnifier(parent: Node, x: float, y: float) -> void:
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(root)
	root.position = Vector2(x, y) * UI.S
	var handle := UI.panel(root, Color("8d5524"), 100, 91, 80, 18, 9, Color("5c3512"), 3)
	handle.pivot_offset = Vector2(0, handle.size.y / 2.0)
	handle.rotation = PI / 4.0
	UI.panel(root, Color(0.75, 0.92, 1.0, 0.45), 0, 0, 120, 120, 60, Color("f2a900"), 10)
	UI.label(root, "?", 0, 0, 120, 120, 64, Color("f2a900"), HORIZONTAL_ALIGNMENT_CENTER, true)
	var tw := root.create_tween().set_loops()
	tw.tween_property(root, "rotation", deg_to_rad(6.0), 0.9).set_trans(Tween.TRANS_SINE)
	tw.tween_property(root, "rotation", deg_to_rad(-6.0), 0.9).set_trans(Tween.TRANS_SINE)


# ---------- Satu soal: tonton, lalu jawab ----------
func build_round(it) -> void:
	_token += 1
	var my := _token
	_phase = "watch"
	locked = true
	_replaying = false
	_opt_buttons.clear()
	_build_stage(it)
	_build_bottom(it)
	_stage.modulate.a = 0.0
	_stage.create_tween().tween_property(_stage, "modulate:a", 1.0, 0.35)
	await _wait(START_DELAY)
	if not _ok(my):
		return
	_play_video(my)


func _build_stage(it: Dictionary) -> void:
	_stage = Control.new()
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_stage)
	UI.place(_stage, FRAME.position.x, FRAME.position.y, FRAME.size.x, FRAME.size.y)
	_stage.pivot_offset = _stage.size / 2.0
	_stage.scale = Vector2(WATCH_SCALE, WATCH_SCALE)
	_stage.position.y += WATCH_SHIFT_Y * UI.S
	UI.panel(_stage, Color.WHITE, 0, 0, FRAME.size.x, FRAME.size.y, 24, Color("8eb8ff"), 8)
	var matte := ColorRect.new()   # latar gelap di belakang video bila rasio video berbeda
	matte.color = Color("1f1b3a")
	matte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(matte, INSET, INSET, FRAME.size.x - INSET * 2.0, FRAME.size.y - INSET * 2.0)
	_stage.add_child(matte)
	_vp = VideoStreamPlayer.new()
	_vp.expand = true
	_vp.bus = "Voice"            # volume video ikut pengaturan Volume Narator
	_vp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(_vp)
	_aspect_done = false
	_fit_video(float(it.get("aspect", 16.0 / 9.0)))
	_vp.finished.connect(_on_video_finished)


## Menempatkan video di tengah area dengan rasio asli: tidak terpotong dan tidak melar.
func _fit_video(aspect: float) -> void:
	var vw := FRAME.size.x - INSET * 2.0
	var vh := FRAME.size.y - INSET * 2.0
	var w := vw
	var h := w / maxf(aspect, 0.1)
	if h > vh:
		h = vh
		w = h * aspect
	UI.place(_vp, INSET + (vw - w) / 2.0, INSET + (vh - h) / 2.0, w, h)


func _build_bottom(it: Dictionary) -> void:
	_hint_box = UI.panel(layer, Color(1, 1, 1, 0.94), 240, 536, 800, 60, 30, Color("c9b6f5"), 4)
	_hint = UI.label(layer, "Ayo amati kejadiannya baik-baik!", 250, 536, 780, 60, 32, Color("5b2a86"))
	# pil pertanyaan krem berhuruf ungu: terbaca jelas di atas latar taman
	_q_pill = UI.panel(layer, Color("fff3c9"), 290, 521, 700, 50, 25, Color("c9b6f5"), 4)
	_q_pill.z_index = 5
	_question = UI.label(_q_pill, String(it["question"]), 10, 0, 680, 50, 30, Color("4b2e83"))
	_q_pill.visible = false
	var opts: Array = _options_for(it)
	if DetectiveData.SHUFFLE_OPTIONS:
		opts.shuffle()
	var gap := 14.0
	var bw := minf(296.0, (1240.0 - gap * (opts.size() - 1)) / opts.size())
	var x0 := (UI.W - (bw * opts.size() + gap * (opts.size() - 1))) / 2.0
	for i in opts.size():
		var o := String(opts[i])
		var b := UI.button(layer, o, _option_color(o), x0 + i * (bw + gap), 578, bw, 86, 34)
		b.visible = false
		b.pressed.connect(_on_option.bind(o, b))
		_opt_buttons.append(b)
	_replay_btn = UI.button(layer, "Tonton Lagi", Color("2f9bff"), 1030, 416, 226, 72, 26)
	_replay_btn.visible = false
	_replay_btn.pressed.connect(_replay)
	var tri := Polygon2D.new()
	tri.polygon = PackedVector2Array([Vector2(0, 0), Vector2(0, 28), Vector2(24, 14)])
	tri.color = Color.WHITE
	tri.position = Vector2(18, 22) * UI.S
	tri.scale = Vector2(UI.S, UI.S)
	_replay_btn.add_child(tri)


## Kelas 1 hanya 3 pilihan (jawaban benar + 2 lainnya); urutan asli dipertahankan.
func _options_for(it: Dictionary) -> Array:
	var opts: Array = it["options"].duplicate()
	if cls() == 1 and opts.size() > 3:
		var correct := String(it["correct_answer"])
		var others: Array = opts.filter(func(x) -> bool: return String(x) != correct)
		others.shuffle()
		var keep: Array = [correct, others[0], others[1]]
		opts = opts.filter(func(x) -> bool: return keep.has(x))
	return opts


func _option_color(option: String) -> Color:
	var hex := String(DetectiveData.FALLBACK_COLORS.get(option, "8e6bff"))
	var wid := String(DetectiveData.OPTION_IDS.get(option, ""))
	var words: Dictionary = GameData.WORDS
	if words.has(wid):
		var c := String(Dictionary(words[wid]).get("color", ""))
		if Color.html_is_valid(c):
			hex = c
	return Color(hex)


# ---------- Video ----------
func _play_video(my: int) -> void:
	var path := String(_cur()["video"])
	var stream: VideoStream = null
	if ResourceLoader.exists(path):
		stream = load(path) as VideoStream
	if stream == null:
		_video_error("Video tidak bisa dibuka: %s" % path)
		return
	AudioManager.stop_voice()      # jangan ada VO yang menutupi kejadian di video
	AudioManager.pause_music(true)
	_phase = "watch"
	_idle_time = 0.0
	_was_playing = false
	_vp.stop()
	_vp.stream = stream
	_vp.paused = false
	_vp.play()
	_vp_active = true


func _process(delta: float) -> void:
	if not _vp_active or _vp == null or not is_instance_valid(_vp):
		return
	if _vp.is_playing():
		_was_playing = true
		_idle_time = 0.0
		if not _aspect_done:
			var tex := _vp.get_video_texture()
			if tex != null and tex.get_height() > 0:
				_aspect_done = true
				_fit_video(float(tex.get_width()) / float(tex.get_height()))
		return
	if _vp.paused:
		return
	_idle_time += delta
	if _was_playing and _idle_time >= END_GRACE:
		_on_video_finished()             # cadangan bila sinyal finished tidak sampai
	elif not _was_playing and _idle_time >= START_TIMEOUT:
		_video_error("Video tidak mulai diputar: %s" % String(_cur()["video"]))


func _on_video_finished() -> void:
	if _phase != "watch":
		return
	_vp_active = false
	AudioManager.pause_music(false)
	_phase = "choose"
	locked = false
	AudioManager.sfx("pop")
	var tw := _stage.create_tween().set_parallel(true)     # bingkai mengecil halus ke posisi akhir
	tw.tween_property(_stage, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_stage, "position:y", _stage.position.y - WATCH_SHIFT_Y * UI.S, 0.45)
	_hint.visible = false
	_hint_box.visible = false
	_reset_question()
	UI.pop_in(_q_pill)
	for i in _opt_buttons.size():
		var b: Button = _opt_buttons[i]
		b.visible = true
		UI.pop_in(b, 0.1 + 0.08 * i)
	_replay_btn.visible = true
	UI.pop_in(_replay_btn, 0.5)
	if not _replaying:
		VoiceManager.narrate(_cur().get("vo_question", []), String(_cur()["question"]))
	_replaying = false


func _replay() -> void:
	if _phase != "choose":
		return
	_token += 1
	var my := _token
	_phase = "watch"
	locked = true
	_replaying = true
	_q_pill.visible = false
	_hint.visible = true
	_hint_box.visible = true
	for b in _opt_buttons:
		b.visible = false
	_replay_btn.visible = false
	var tw := _stage.create_tween().set_parallel(true)
	tw.tween_property(_stage, "scale", Vector2(WATCH_SCALE, WATCH_SCALE), 0.3)
	tw.tween_property(_stage, "position:y", _stage.position.y + WATCH_SHIFT_Y * UI.S, 0.3)
	await _wait(0.35)
	if not _ok(my):
		return
	_play_video(my)


func _stop_video() -> void:
	_vp_active = false
	if _vp != null and is_instance_valid(_vp):
		_vp.stop()
	_vp = null
	AudioManager.pause_music(false)


func _video_error(msg: String) -> void:
	push_error("[DetectiveWord] " + msg)
	_vp_active = false
	AudioManager.pause_music(false)
	if _phase == "error":
		return
	_phase = "error"
	if OS.is_debug_build():   # mode pengembangan: tampilkan pesan jelas, jangan pura-pura berhasil
		UI.panel(layer, Color("c0392b"), 240, 150, 800, 250, 30, Color.WHITE, 6)
		UI.label(layer, "ERROR VIDEO\n" + msg, 260, 160, 760, 160, 28, Color.WHITE)
		UI.button(layer, "Lewati soal", Color("ff9f1c"), 490, 320, 300, 70, 30).pressed.connect(_skip_item)
	else:
		_skip_item()


func _skip_item() -> void:
	_token += 1
	if idx < items.size():
		items.remove_at(idx)
	if items.is_empty():
		_show_fatal()
	elif idx >= items.size():
		finish()
	else:
		start_round()


func _show_fatal() -> void:
	_phase = "error"
	UI.clear(layer)
	UI.panel(layer, Color(1, 1, 1, 0.95), 290, 170, 700, 340, 40, Color("ffc933"), 8)
	UI.label(layer, "Ups, videonya belum siap. Ayo main yang lain dulu!", 320, 190, 640, 140, 36, Color("3b2a6b"))
	if OS.is_debug_build():
		UI.label(layer, "DEV: " + ", ".join(PackedStringArray(DetectiveData.missing_videos())), 320, 330, 640, 80, 20, Color("c0392b"))
	UI.button(layer, "Kembali", Color("2f9bff"), 500, 410, 280, 80, 34).pressed.connect(SceneManager.go.bind("minigame_menu"))


# ---------- Jawaban ----------
func _on_option(o: String, b: Button) -> void:
	if locked or _phase != "choose":
		return
	var tw := b.create_tween()   # pop saat dipilih
	tw.tween_property(b, "scale", Vector2(1.12, 1.12), 0.08)
	tw.tween_property(b, "scale", Vector2.ONE, 0.12)
	var it := _cur()
	if o == String(it["correct_answer"]):
		_answer_correct(it, b)
	else:
		_answer_wrong(it, b)


func _answer_correct(it: Dictionary, b: Button) -> void:
	locked = true
	_phase = "done"
	_token += 1
	var my := _token
	if _tries == 0:
		first_try += 1
	_streak += 1
	UI.style_button(b, Color("3ec46d"))
	for ob in _opt_buttons:
		if ob != b:
			ob.disabled = true
	_replay_btn.disabled = true
	AudioManager.sfx(String(it.get("sfx_correct", "correct")))
	UI.sparkle_burst(layer, 640, 300, 12)
	_star_burst()
	feedback(DetectiveData.TEXT_CORRECT, true)
	VoiceManager.narrate(it.get("vo_correct", []), DetectiveData.TEXT_CORRECT)
	await _wait(1.8)
	if not _ok(my):
		return
	await _wait_voice_idle()
	if not _ok(my):
		return
	var tw := layer.create_tween()     # transisi halus ke soal berikutnya
	tw.tween_property(layer, "modulate:a", 0.0, 0.25)
	await tw.finished
	if not _ok(my):
		return
	layer.modulate.a = 1.0
	idx += 1
	if idx >= items.size():
		finish()
	else:
		start_round()


func _answer_wrong(it: Dictionary, b: Button) -> void:
	_tries += 1
	_streak = 0
	b.disabled = true            # pilihan yang salah dinonaktifkan, anak boleh mencoba yang lain
	UI.shake(b)
	AudioManager.sfx(String(it.get("sfx_wrong", "wrong")))
	feedback(DetectiveData.TEXT_WRONG, false)
	VoiceManager.narrate(it.get("vo_wrong", []), DetectiveData.TEXT_WRONG)
	UI.shake(_replay_btn)
	var my := _token
	await _wait(2.8)
	if _ok(my) and _phase == "choose":
		_reset_question()


## Menimpa feedback MiniGameBase: pesan tampil di pil pertanyaan (hijau = benar, oranye = coba lagi).
func feedback(text: String, good: bool) -> void:
	if _question == null or not is_instance_valid(_question) or _q_pill == null or not is_instance_valid(_q_pill):
		return
	_q_pill.visible = true
	_question.text = text
	_set_pill(Color("d6f7dc") if good else Color("ffe6bf"), Color("2fa84f") if good else Color("ff9f1c"), Color("1e7a34") if good else Color("a85400"))
	_q_pill.pivot_offset = _q_pill.size / 2.0
	_q_pill.scale = Vector2(0.85, 0.85)
	_q_pill.create_tween().tween_property(_q_pill, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _reset_question() -> void:
	_q_pill.visible = true
	_question.text = String(_cur()["question"])
	_set_pill(Color("fff3c9"), Color("c9b6f5"), Color("4b2e83"))


func _set_pill(fill: Color, border: Color, text: Color) -> void:
	var sb := _q_pill.get_theme_stylebox("panel") as StyleBoxFlat
	sb.bg_color = fill
	sb.border_color = border
	_question.add_theme_color_override("font_color", text)


func _star_burst() -> void:
	AudioManager.sfx("star")
	var fx := UI.icon(layer, "res://assets/effects/bintang_meledak.png", 490, 150, 300, 300)
	fx.scale = Vector2(0.3, 0.3)
	var ft := fx.create_tween()
	ft.tween_property(fx, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	ft.tween_property(fx, "modulate:a", 0.0, 0.5)
	ft.tween_callback(fx.queue_free)
	var s := UI.icon(layer, Assets.icon("star"), 570, 230, 140, 140)
	s.scale = Vector2(0.2, 0.2)
	var st := s.create_tween()
	st.tween_property(s, "scale", Vector2(1.2, 1.2), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	st.tween_property(s, "scale", Vector2.ONE, 0.15)
	st.tween_interval(0.7)
	st.tween_property(s, "modulate:a", 0.0, 0.3)
	st.tween_callback(s.queue_free)


# ---------- Hasil akhir ----------
## Layar hasil memakai MiniGameBase (medali mini game, bintang rating, bintang bonus).
func finish() -> void:
	_stop_video()
	_phase = "result"
	_token += 1
	super.finish()
