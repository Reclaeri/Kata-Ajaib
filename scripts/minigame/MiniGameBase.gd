class_name MiniGameBase
extends Control
## Kerangka bersama mini game: soal berurutan, penilaian, bintang bonus, layar hasil.
## Tingkat kesulitan mengikuti kelas aktif (kelas 1 paling mudah, kelas 3 paling sulit): pakai cls().

var game_id := ""
var game_title := ""
var layer: Control
var items: Array = []
var idx := 0
var locked := false
var first_try := 0
var _tries := 0
var _streak := 0
var _fb: Label
var _fb_pill: Panel
var _fb_tw: Tween
var _nlock: NarrationLock
var fb_rect := Rect2(700, 100, 520, 56)   # posisi spanduk umpan balik; subclass boleh menggeser agar tidak menumpuk
var round_label := "Soal"
var lock_window := 1.6   # berapa lama menunggu narator mulai bicara di awal soal
var wood_header := false # true: judul papan kayu + lencana "Soal" berbintang (gaya baru)
var fb_hold := 2.2      # lama spanduk umpan balik tampil (detik)
var bg_veil := 0.3       # kerudung putih di atas latar (0 = latar cerah penuh)
signal _idle_gate

## Kelas aktif 1..3.
func cls() -> int:
	return clampi(GameManager.cur_class, 1, 3)

func _ready() -> void:
	UI.bg_node(self, "taman", bg_veil)
	UI.ambient(self, 5)
	AudioManager.sfx("minigame_start")
	UI.back_button(self, "minigame_menu")
	UI.pause_button(self, SceneManager.go.bind(game_id))
	UI.star_counter(self)
	if wood_header:
		UI.wood_title(self, game_title, 640, 2, 560, 44)
	else:
		UI.ribbon(self, game_title, Color("8e6bff"), 640, 14, 560, 72, 36)
	layer = Control.new()
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(layer)
	items = make_items()
	start_round()

## Default: 5 soal acak dari bank soal.
func make_items() -> Array:
	var pool: Array = GameData.MINI.duplicate()
	pool.shuffle()
	return pool.slice(0, 5)

func build_round(_it) -> void:
	pass

func start_round() -> void:
	UI.clear(layer)
	locked = false
	_tries = 0
	if wood_header:
		UI.panel(layer, Color(1, 1, 1, 0.95), 46, 110, 200, 52, 26, Color("c9b6f5"), 4)
		UI.icon(layer, Assets.icon("star"), 34, 104, 64, 64)
		UI.label(layer, "%s %d/%d" % [round_label, idx + 1, items.size()], 94, 110, 150, 52, 27, Color("4b2e83"))
	else:
		UI.panel(layer, Color(1, 1, 1, 0.92), 100, 98, 170, 46, 23, Color("c9b6f5"), 3)
		UI.label(layer, "%s %d/%d" % [round_label, idx + 1, items.size()], 100, 98, 170, 46, 26, Color("4b2e83"))
	for i in items.size():
		var cur := i == idx
		UI.panel(layer, Color("ffd43b") if cur else Color.WHITE, 640 - items.size() * 18 + i * 36, 676, 22, 22, 11, Color("8e6bff") if not wood_header else Color("e0a96d") if cur else Color("c9b6f5"), 3)
	# spanduk umpan balik: latar penuh berwarna + huruf putih bergaris, selalu di atas objek lain
	_fb_pill = UI.panel(layer, Color("2fa84f"), fb_rect.position.x, fb_rect.position.y, fb_rect.size.x, fb_rect.size.y, int(fb_rect.size.y / 2.0), Color.WHITE, 5)
	_fb_pill.z_index = 20
	_fb_pill.visible = false
	_fb = UI.label(_fb_pill, "", 14, 2, fb_rect.size.x - 28, fb_rect.size.y - 4, 28, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
	build_round(items[idx])
	# narator memberi perintah di awal soal: area bermain terkunci sampai narator selesai
	if is_instance_valid(_nlock):
		_nlock.cancel()
	_nlock = NarrationLock.guard(self, Rect2(0, 100, 1280, 620), [layer], [], lock_window)

## Menampilkan spanduk umpan balik. Teks kosong = sembunyikan. Hilang sendiri setelah fb_hold detik.
func feedback(text: String, good: bool) -> void:
	if _fb == null or not is_instance_valid(_fb) or _fb_pill == null or not is_instance_valid(_fb_pill):
		return
	if _fb_tw != null and _fb_tw.is_valid():
		_fb_tw.kill()
	if text == "":
		_fb_pill.visible = false
		return
	var col := Color("2fa84f") if good else Color("e0453a")
	var sb := _fb_pill.get_theme_stylebox("panel") as StyleBoxFlat
	sb.bg_color = col
	sb.border_color = Color.WHITE
	_fb.add_theme_color_override("font_color", Color.WHITE)
	_fb.add_theme_color_override("font_outline_color", col.darkened(0.55))
	_fb.text = text
	_fb_pill.visible = true
	_fb_pill.modulate.a = 1.0
	_fb_pill.pivot_offset = _fb_pill.size / 2.0
	_fb_pill.scale = Vector2(0.7, 0.7)
	_fb_tw = _fb_pill.create_tween()
	_fb_tw.tween_property(_fb_pill, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_fb_tw.tween_interval(fb_hold)
	_fb_tw.tween_property(_fb_pill, "modulate:a", 0.0, 0.3)
	_fb_tw.tween_callback(func() -> void: _fb_pill.visible = false)

## Dipanggil subclass saat jawaban/soal benar. Mengembalikan setelah jeda singkat.
func round_correct(praise: String = "Hebat!", after_voice: String = "", voice_ids: Array = ["G05"]) -> void:
	locked = true
	if _tries == 0:
		first_try += 1
	AudioManager.sfx_combo(_streak)
	_streak += 1
	UI.sparkle_burst(layer, 640, 330, 10)
	feedback(praise, true)
	VoiceManager.narrate(voice_ids, praise, after_voice)   # G05; teks pujian lama dipakai bila VO belum ada
	await get_tree().create_timer(1.5).timeout
	if not is_inside_tree():
		return
	if VoiceManager.is_busy():   # tunggu narator selesai agar soal berikutnya tidak memotong
		VoiceManager.run_when_idle(func() -> void: _idle_gate.emit())
		await _idle_gate
	idx += 1
	if idx >= items.size():
		finish()
	else:
		start_round()

func round_wrong(msg: String = "Belum tepat, coba lagi ya!") -> void:
	_tries += 1
	_streak = 0
	AudioManager.sfx("wrong")
	feedback(msg, false)
	VoiceManager.narrate(["G06"], msg, "")

func finish() -> void:
	UI.clear(layer)
	var total := items.size()
	var rating := 3 if first_try >= total else (2 if first_try >= int(ceil(total * 0.6)) else 1)
	var bonus := GameManager.complete_minigame(game_id)
	GameManager.record_medal(game_id, rating)
	var c := cls()
	UI.confetti(layer, 30)
	AudioManager.sfx("minigame_complete")
	UI.panel(layer, Color(1, 1, 1, 0.96), 300, 120, 680, 520, 44, Assets.tier_color(c), 8)
	UI.label(layer, "Hebat sekali!", 320, 132, 640, 80, 52, Color("e8590c"))
	# Medali mini game (perunggu/perak/emas sesuai kelas) + bintang rating
	RewardFX.rays(layer, 640, 262, 300)
	var md := UI.icon(layer, Assets.medal_game(game_id, c), 560, 180, 160, 160)
	md.scale = Vector2(0.1, 0.1)
	md.create_tween().tween_property(md, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	UI.label(layer, "Medali %s Kelas %d" % [Assets.tier_name(c), c], 320, 338, 640, 36, 28, Assets.tier_color(c).darkened(0.25))
	for i in 3:
		var s := UI.icon(layer, Assets.icon("star"), 500 + i * 96, 376, 88, 88)
		if not (i < rating):
			s.modulate = Color(0.45, 0.45, 0.55, 0.45)
		if i < rating:
			UI.pulse(s)
	UI.label(layer, "Benar pada percobaan pertama: %d dari %d" % [first_try, total], 320, 468, 640, 44, 26, Color("3b2a6b"))
	var msg := "Kamu mendapat 1 bintang bonus!" if bonus else "Bintang bonus game ini sudah kamu ambil."
	UI.label(layer, msg, 320, 510, 640, 44, 28, Color("c77700"))
	UI.button(layer, "Main Lagi", Color("3ec46d"), 340, 560, 280, 70, 32).pressed.connect(SceneManager.go.bind(game_id))
	UI.button(layer, "Menu", Color("2f9bff"), 660, 560, 280, 70, 32).pressed.connect(SceneManager.go.bind("minigame_menu"))
	VoiceManager.narrate(["G08", "R02"] if bonus else ["G08"], "Hebat sekali! " + msg, "")

## Pilihan jawaban sebanyak n (jawaban benar pasti ada), urutan acak.
func pick_options(answer: String, n: int) -> Array:
	var others: Array = GameData.choices()
	others.erase(answer)
	others.shuffle()
	var res: Array = [answer]
	res.append_array(others.slice(0, maxi(n - 1, 0)))
	res.shuffle()
	return res

func make_choice_buttons(it: Dictionary, x: float, y: float) -> Array:
	var opts := GameData.choices(it["a"])
	var res: Array = []
	for i in opts.size():
		var o: String = opts[i]
		var b := UI.button(layer, o, GameData.word_color(o), x, y + i * 100, 440, 88, 38)
		b.pressed.connect(_choice.bind(o, b, it))
		res.append(b)
	return res

func _choice(o: String, b: Button, it: Dictionary) -> void:
	if locked:
		return
	if o == it["a"]:
		UI.style_button(b, Color("3ec46d"))
		on_correct_choice(it, o)
	else:
		UI.shake(b)
		on_wrong_choice(it)

func on_correct_choice(_it: Dictionary, _o: String) -> void:
	round_correct()

func on_wrong_choice(_it: Dictionary) -> void:
	round_wrong()
