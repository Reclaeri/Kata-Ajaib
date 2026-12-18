extends MiniGameBase
## Tangkap Kata: geser keranjang untuk menangkap BINTANG kata sopan, hindari AWAN kata kurang sopan.
## 3 babak makin cepat. Menangkap awan hanya mengurangi satu bintang (tidak ada "kalah"),
## tetapi babak itu tidak dihitung "berhasil pada percobaan pertama" untuk bintang bonus.

const MINI := "res://assets/extra/mini/"
const GOOD := ["Maaf", "Tolong", "Terima kasih", "Permisi", "Silakan", "Boleh", "Maaf ya", "Tolong ya"]
const BAD := ["Biarin!", "Minggir!", "Pergi!", "Ih, nggak mau!", "Cepat!", "Aku mau!"]
## Kecepatan jatuh (px/detik di kanvas 1280x720) dan jeda munculnya objek, per kelas dan per babak.
## Sebelumnya semua kelas: 150/190/230 dan jeda 1,25/1,0/0,85 detik.
const SPEED := {1: [230.0, 290.0, 350.0], 2: [290.0, 370.0, 450.0], 3: [350.0, 450.0, 560.0]}
const GAP := {1: [1.0, 0.85, 0.7], 2: [0.85, 0.7, 0.6], 3: [0.7, 0.6, 0.5]}
## Target tangkapan dan peluang awan per kelas dan per babak (kelas 1 paling ringan, kelas 3 paling padat).
const NEED := {1: [5, 7, 9], 2: [6, 8, 10], 3: [7, 10, 12]}
const BAD_RATE := {1: [0.18, 0.25, 0.3], 2: [0.25, 0.33, 0.4], 3: [0.3, 0.4, 0.5]}
const GOLD_RATE := 0.1            # peluang bintang emas (dihitung 2 tangkapan)
const BASKET_W := 150.0
const BASKET_Y := 535.0

var _need := 6
var _speed := 150.0
var _gap := 1.2
var _bad_rate := 0.25
var _caught := 0
var _running := false
var _basket: Control
var _basket_x := 640.0
var _target_x := 640.0
var _falling: Array = []
var _spawn_t := 0.0
var _bar_fill: Panel
var _count: Label
var _last_bad := 0
var _combo := 0
var _combo_lbl: Label
var _combo_pill: Panel

func _init() -> void:
	game_id = "tangkap_kata"
	game_title = "Tangkap Kata"
	round_label = "Babak"
	fb_rect = Rect2(300, 210, 680, 60)   # di bawah bilah progres; spanduk penuh warna agar terbaca di latar apa pun
	fb_hold = 2.6

func make_items() -> Array:
	var c := clampi(GameManager.cur_class, 1, 3)
	var out: Array = []
	for i in 3:
		out.append({"need": NEED[c][i], "speed": SPEED[c][i], "gap": GAP[c][i], "bad": BAD_RATE[c][i]})
	return out

func build_round(it) -> void:
	_need = it["need"]; _speed = it["speed"]; _gap = it["gap"]; _bad_rate = it["bad"]
	_caught = 0
	_running = false
	_falling.clear()
	_spawn_t = 0.4
	_last_bad = 0
	_combo = 0
	lock_window = 1.6 if idx == 0 else 0.0
	UI.panel(layer, Color(1, 1, 1, 0.92), 330, 104, 620, 54, 27, Color("c9b6f5"), 3)
	UI.label(layer, "Tangkap bintang kata sopan! Hindari awan!", 330, 104, 620, 54, 27, Color("3b2a6b"))
	UI.panel(layer, Color(1, 1, 1, 0.92), 390, 168, 500, 34, 17, Color("c9b6f5"), 3)
	_bar_fill = UI.panel(layer, Color("ffc933"), 394, 172, 6, 26, 13)
	_count = UI.label(layer, "0/%d" % _need, 390, 168, 500, 34, 22, Color("3b2a6b"))
	# spanduk beruntun: pil oranye berhuruf putih, tampil hanya saat beruntun >= 3
	_combo_pill = UI.panel(layer, Color("f08a00"), 930, 160, 300, 54, 27, Color.WHITE, 5)
	_combo_pill.z_index = 20
	_combo_pill.visible = false
	_combo_lbl = UI.label(_combo_pill, "", 10, 0, 280, 54, 30, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
	_combo_lbl.add_theme_color_override("font_outline_color", Color("8a4a00"))
	_basket = UI.icon(layer, MINI + "keranjang.png", 0, BASKET_Y, BASKET_W, BASKET_W)
	_basket.pivot_offset = _basket.size / 2.0
	_basket_x = 640.0
	_target_x = 640.0
	_basket.position.x = (_basket_x - BASKET_W / 2.0) * UI.S
	if idx == 0:
		VoiceManager.narrate(["MG08", "MG09"], "Geser keranjang untuk menangkap kata yang sopan! Awas, jangan tangkap kata yang kurang sopan!")
	_begin()

## Babak baru baru berjalan setelah narator selesai (area dikunci NarrationLock selama narator bicara).
func _begin() -> void:
	await get_tree().process_frame
	while is_inside_tree() and is_instance_valid(_nlock):
		await get_tree().create_timer(0.1).timeout
	if not is_inside_tree() or locked:
		return
	_running = true
	var go := UI.label(layer, "Ayo!", 440, 300, 400, 120, 90, Color("e8590c"))
	var tw := go.create_tween()
	tw.tween_property(go, "modulate:a", 0.0, 0.7).set_delay(0.3)
	tw.tween_callback(go.queue_free)

func _input(e: InputEvent) -> void:
	if not _running:
		return
	if e is InputEventMouseMotion or (e is InputEventMouseButton and e.pressed):
		_target_x = clampf(e.position.x / UI.S, BASKET_W / 2.0 + 20.0, 1280.0 - BASKET_W / 2.0 - 20.0)

func _process(dt: float) -> void:
	if not _running or locked or _basket == null:
		return
	if Input.is_key_pressed(KEY_LEFT):
		_target_x -= 700.0 * dt
	if Input.is_key_pressed(KEY_RIGHT):
		_target_x += 700.0 * dt
	_target_x = clampf(_target_x, BASKET_W / 2.0 + 20.0, 1280.0 - BASKET_W / 2.0 - 20.0)
	_basket_x = lerpf(_basket_x, _target_x, 1.0 - exp(-16.0 * dt))
	_basket.position.x = (_basket_x - BASKET_W / 2.0) * UI.S
	_spawn_t -= dt
	if _spawn_t <= 0.0:
		_spawn()
		_spawn_t = _gap * randf_range(0.8, 1.2)
	for it in _falling.duplicate():
		if not is_instance_valid(it):
			_falling.erase(it)
			continue
		var prev_c: float = it.position.y + it.size.y / 2.0
		# Mulai agak pelan di atas (kata sempat terbaca), lalu menukik makin cepat.
		var yd: float = prev_c / UI.S
		var ease_k := lerpf(0.72, 1.22, clampf((yd + 60.0) / 520.0, 0.0, 1.0))
		it.position.y += _speed * float(it.get_meta("k")) * ease_k * UI.S * dt
		var c: Vector2 = it.position + it.size / 2.0
		var lo := (BASKET_Y + 20.0) * UI.S
		var hi := (BASKET_Y + 90.0) * UI.S
		# Cek lintasan antar-frame agar objek cepat tidak "menembus" keranjang.
		var crossed: bool = (c.y >= lo and prev_c <= hi)
		if absf(c.x - _basket_x * UI.S) < 100.0 * UI.S and crossed:
			_falling.erase(it)
			_catch(it)
			if not _running:
				return
		elif it.position.y > 740.0 * UI.S:
			_falling.erase(it)
			it.queue_free()

func _spawn() -> void:
	var bad := randf() < _bad_rate and _last_bad < 2
	_last_bad = _last_bad + 1 if bad else 0
	var w := 168.0 if bad else 140.0
	var h := 144.0 if bad else 134.0
	var word: String = BAD.pick_random() if bad else GOOD.pick_random()
	var it := UI.icon(layer, MINI + ("awan_kata.png" if bad else "bintang_kata.png"), randf_range(60.0, 1280.0 - w - 60.0), -h - 10.0, w, h)
	it.set_meta("bad", bad)
	it.set_meta("word", word)
	it.set_meta("k", randf_range(0.9, 1.15))
	var gold := (not bad) and randf() < GOLD_RATE
	it.set_meta("gold", gold)
	if gold:
		it.modulate = Color(1.0, 0.8, 0.45)
		RewardFX.twinkle(it, w * 0.85, h * 0.12, 40)
	it.pivot_offset = it.size / 2.0
	var fs := 26
	var room := w * 0.58 * UI.S
	while fs > 14 and UI._bold.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs * UI.S)).x > room:
		fs -= 1
	UI.label(it, word, w * 0.17, h * (0.4 if bad else 0.3), w * 0.66, h * 0.4, fs, Color("a3201a") if bad else Color("4b2e83"))
	var sway := it.create_tween().set_loops()
	sway.tween_property(it, "rotation", 0.12, 0.6).set_trans(Tween.TRANS_SINE)
	sway.tween_property(it, "rotation", -0.12, 0.6).set_trans(Tween.TRANS_SINE)
	_falling.append(it)

func _catch(it: Control) -> void:
	var c: Vector2 = (it.position + it.size / 2.0) / UI.S
	if it.get_meta("bad"):
		_tries += 1
		_streak = 0
		_combo = 0
		_combo_pill.visible = false
		_caught = maxi(0, _caught - 1)
		AudioManager.sfx("splat")
		feedback("Ups, itu kata yang kurang sopan!", false)
		VoiceManager.narrate_once("tk_bad", ["MG10"], "Ups, itu kata yang kurang sopan!")
		var tw := _basket.create_tween()
		for s in [0.18, -0.18, 0.12, -0.12, 0.0]:
			tw.tween_property(_basket, "rotation", s, 0.05)
	else:
		var gain := 2 if bool(it.get_meta("gold")) else 1
		_caught += gain
		_combo += 1
		if _combo >= 3:
			_combo_lbl.text = "Beruntun x%d!" % _combo
			_combo_pill.visible = true
			_combo_pill.pivot_offset = _combo_pill.size / 2.0
			_combo_pill.scale = Vector2(1.25, 1.25)
			_combo_pill.create_tween().tween_property(_combo_pill, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if _combo >= 3 and _combo % 3 == 0:
			UI.sparkle_burst(layer, c.x, c.y - 40.0, 12)
		if gain == 2:
			feedback("Bintang emas! +2", true)
		AudioManager.sfx("catch")
		_say_word(str(it.get_meta("word")))
		UI.sparkle_burst(layer, c.x, c.y, 5)
		_basket.scale = Vector2(1.15, 0.9)
		_basket.create_tween().tween_property(_basket, "scale", Vector2.ONE, 0.15).set_trans(Tween.TRANS_BACK)
	it.queue_free()
	_caught = mini(_caught, _need)
	_update_bar()
	if _caught >= _need:
		_finish_round()

## Narator mengucapkan kata yang tertangkap (hanya bila klip SAY_ ada dan narator sedang diam).
func _say_word(word: String) -> void:
	var id := ""
	for k in {"Maaf": "SAY_MAAF", "Tolong": "SAY_TOLONG", "Terima": "SAY_TERIMA_KASIH", "Permisi": "SAY_PERMISI"}:
		if word.begins_with(k):
			id = {"Maaf": "SAY_MAAF", "Tolong": "SAY_TOLONG", "Terima": "SAY_TERIMA_KASIH", "Permisi": "SAY_PERMISI"}[k]
	if id != "" and VoiceManager.has_voice(id) and not VoiceManager.is_busy():
		VoiceManager.play_voice(id)

func _update_bar() -> void:
	var p := clampf(float(_caught) / _need, 0.0, 1.0)
	_bar_fill.size.x = maxf(6.0 * UI.S, 492.0 * UI.S * p)
	_count.text = "%d/%d" % [_caught, _need]

func _finish_round() -> void:
	_running = false
	for it in _falling:
		if is_instance_valid(it):
			it.queue_free()
	_falling.clear()
	round_correct("Hebat! Kamu menangkap kata-kata sopan!", "", ["MG11"] if idx == items.size() - 1 else ["G05"])
