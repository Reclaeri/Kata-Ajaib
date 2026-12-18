extends MiniGameBase
## Memory Kata: balik dua kartu, cari pasangan (gambar <-> kata). 3 babak, jumlah pasangan menyesuaikan kelas.
## Kelas 1: gambar kata <-> tulisan (3/4/6 pasangan, waktu intip lama).
## Kelas 2: gambar kata <-> tulisan (4/6/8 pasangan).
## Kelas 3: gambar SITUASI (mis. buku menumpuk) <-> kata sopan yang cocok (5/7/8 pasangan, waktu intip singkat).
## Di awal babak semua kartu diperlihatkan sebentar ("Ingat-ingat!"), lalu ditutup.

const MINI := "res://assets/extra/mini/"
const CHARS := ["bimo", "sinta", "riko", "dinda"]
const SAY := {"tolong": "SAY_TOLONG", "terima_kasih": "SAY_TERIMA_KASIH", "maaf": "SAY_MAAF", "permisi": "SAY_PERMISI"}
## Kelas 3: gambar situasi yang menandai kata sopannya.
const SITUATION := {"tolong": "buku", "terima_kasih": "hadiah", "maaf": "air", "permisi": "pintu"}
const CARD_RATIO := 0.767   # lebar / tinggi gambar kartu
const GAP := 14.0
const AREA_W := 1120.0      # lebar area kartu (sebelumnya 1000 -> kartu terlalu kecil)
const AREA_H := 510.0
const COLS := {6: 3, 8: 4, 10: 5, 12: 6, 14: 7, 16: 6}
const PIC_TINT := Color("ffe9d6")    # kartu gambar: krem hangat
const TXT_TINT := Color("dcefff")    # kartu kata: biru muda

var _pairs := 3
var _allow := 3
var _cards: Array = []
var _open: Array = []
var _matched := 0
var _mism := 0
var _miss_streak := 0
var _busy := true
var _peeks := 1
var _info: Label
var _count: Label
var _peek_btn: Button

func _init() -> void:
	game_id = "memory_game"
	game_title = "Memory Kata"
	round_label = "Babak"

func make_items() -> Array:
	match clampi(GameManager.cur_class, 1, 3):
		1:
			return [
				{"pairs": 3, "preview": 3.4, "allow": 3, "chars": 0},
				{"pairs": 4, "preview": 3.8, "allow": 5, "chars": 1},
				{"pairs": 6, "preview": 4.6, "allow": 9, "chars": 2},
			]
		2:
			return [
				{"pairs": 4, "preview": 2.8, "allow": 4, "chars": 0},
				{"pairs": 6, "preview": 3.6, "allow": 8, "chars": 2},
				{"pairs": 8, "preview": 4.4, "allow": 14, "chars": 4},
			]
		_:
			return [
				{"pairs": 5, "preview": 2.4, "allow": 7, "chars": 1, "situation": true},
				{"pairs": 7, "preview": 3.0, "allow": 11, "chars": 3, "situation": true},
				{"pairs": 8, "preview": 3.6, "allow": 14, "chars": 4, "situation": true},
			]

## Umpan balik ditulis di spanduk atas (tidak menumpuk teks lain).
func feedback(text: String, good: bool) -> void:
	if is_instance_valid(_info) and text != "":
		_info.text = text
		_info.add_theme_color_override("font_color", Color("1e8e3e") if good else Color("c0392b"))

func build_round(it) -> void:
	_pairs = it["pairs"]; _allow = it["allow"]
	_cards.clear(); _open.clear(); _matched = 0; _mism = 0; _miss_streak = 0; _busy = true
	_peeks = 1
	lock_window = 1.6
	if idx == 0:
		VoiceManager.narrate(["MG12"], "Buka dua kartu, lalu cari pasangan yang sama!")
	else:
		VoiceManager.narrate(["MG15"], "Hebat! Sekarang kartunya lebih banyak!")
	UI.panel(layer, Color(1, 1, 1, 0.92), 330, 104, 620, 50, 25, Color("c9b6f5"), 3)
	_info = UI.label(layer, "Cari pasangan yang sama!", 330, 104, 620, 50, 27, Color("3b2a6b"))
	_info.add_theme_color_override("font_color", Color("3b2a6b"))
	# penghitung pasangan + penjelasan jenis kartu
	UI.panel(layer, Color(1, 1, 1, 0.92), 980, 104, 230, 50, 25, Color("c9b6f5"), 3)
	_count = UI.label(layer, "Pasangan 0/%d" % _pairs, 980, 104, 230, 50, 24, Color("4b2e83"))
	UI.panel(layer, Color(1, 1, 1, 0.85), 1088, 156, 160, 64, 16, Color("c9b6f5"), 2)
	UI.panel(layer, PIC_TINT, 1100, 160, 26, 26, 8, Color("e0a96d"), 3)
	UI.label(layer, "Gambar", 1130, 156, 120, 34, 22, Color("7a4a12"), HORIZONTAL_ALIGNMENT_LEFT)
	UI.panel(layer, TXT_TINT, 1100, 188, 26, 26, 8, Color("6aa5e8"), 3)
	UI.label(layer, "Kata", 1130, 184, 120, 34, 22, Color("14508c"), HORIZONTAL_ALIGNMENT_LEFT)
	# susun dek
	var words: Array = GameData.WORD_ORDER.duplicate()
	words.shuffle()
	var chars: Array = CHARS.duplicate()
	chars.shuffle()
	var n_chars: int = it["chars"]
	var n_words: int = mini(_pairs - n_chars, words.size())
	var situ: bool = bool(it.get("situation", false))
	var deck: Array = []
	for i in n_words:
		var id: String = words[i]
		var pic: String = Assets.obj(SITUATION[id]) if situ else Assets.word_icon(id)
		deck.append({"pid": id, "kind": "pic", "src": pic, "text": "", "word": id})
		deck.append({"pid": id, "kind": "txt", "src": "", "text": GameData.WORDS[id]["label"], "color": Color(GameData.WORDS[id]["color"]).darkened(0.2), "word": id})
	for i in n_chars:
		var c: String = chars[i]
		deck.append({"pid": c, "kind": "pic", "src": "res://assets/characters/%s/senang.png" % c, "text": "", "word": ""})
		deck.append({"pid": c, "kind": "txt", "src": "", "text": c.capitalize(), "color": Color("3b2a6b"), "word": ""})
	_pairs = deck.size() / 2
	deck.shuffle()
	_layout(deck)
	_peek_btn = UI.button(layer, "Intip lagi", Color("ff9f1c"), 24, 610, 176, 54, 24)
	_peek_btn.pressed.connect(_peek)
	_begin(it["preview"])

## Tata letak: baris dipusatkan, kartu sebesar mungkin di area 1120 x 540.
func _layout(deck: Array) -> void:
	var n := deck.size()
	var cols: int = COLS.get(n, 6)
	var rows := int(ceil(n / float(cols)))
	var ch := minf((AREA_H - (rows - 1) * GAP) / rows, ((AREA_W - (cols - 1) * GAP) / cols) / CARD_RATIO)
	var cw := ch * CARD_RATIO
	var y0 := 160.0 + (AREA_H - (rows * ch + (rows - 1) * GAP)) / 2.0
	for i in n:
		var row := i / cols
		var in_row := mini(cols, n - row * cols)
		var col := i % cols
		var x0 := 640.0 - (in_row * cw + (in_row - 1) * GAP) / 2.0
		_cards.append(_make_card(deck[i], x0 + col * (cw + GAP), y0 + row * (ch + GAP), cw, ch))

func _make_card(d: Dictionary, x: float, y: float, w: float, h: float) -> Dictionary:
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(root, x, y, w, h)
	root.pivot_offset = root.size / 2.0
	layer.add_child(root)
	var back := UI.icon(root, MINI + "kartu_belakang.png", 0, 0, w, h)
	var face := Control.new()
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.size = root.size
	face.visible = false
	root.add_child(face)
	UI.icon(face, MINI + "kartu_depan.png", 0, 0, w, h)
	var is_pic: bool = d["kind"] == "pic"
	# warna isi kartu: gambar = krem, kata = biru muda
	UI.panel(face, PIC_TINT if is_pic else TXT_TINT, w * 0.09, h * 0.07, w * 0.82, h * 0.86, 14)
	if is_pic:
		UI.icon(face, d["src"], w * 0.14, h * 0.14, w * 0.72, h * 0.72)
	else:
		var shown_text: String = str(d["text"]).replace(" ", "\n")
		var longest := 0.0
		for ln in shown_text.split("\n"):
			longest = maxf(longest, UI._bold.get_string_size(ln, HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x / 100.0)   # lebar per 1 px huruf
		var lines := shown_text.count("\n") + 1
		var fs := int(minf(46.0, minf(w * 0.8 * UI.S / maxf(longest, 0.1) / UI.S, h * 0.56 / (1.25 * lines))))
		fs = maxi(fs, 18)
		UI.label(face, shown_text, w * 0.06, h * 0.2, w * 0.88, h * 0.6, fs, d["color"])
	# bingkai hijau + bintang kecil: tampil saat pasangan ditemukan
	var done_mark := Control.new()
	done_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	done_mark.size = root.size
	done_mark.visible = false
	root.add_child(done_mark)
	UI.panel(done_mark, Color(0.2, 0.8, 0.4, 0.0), 2, 2, w - 4, h - 4, 18, Color("2fbf5b"), 6)
	UI.icon(done_mark, Assets.icon("star"), w - 40.0, -10, 46, 46)
	var btn := UI.button(root, "", Color.WHITE, 0, 0, w, h)
	for st in ["normal", "hover", "pressed", "disabled", "focus"]:
		btn.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	var c := {"root": root, "back": back, "face": face, "mark": done_mark, "pid": d["pid"], "word": d.get("word", ""), "text": d["text"], "up": false, "done": false}
	btn.pressed.connect(_on_card.bind(c))
	btn.mouse_entered.connect(func() -> void:
		if not c["up"] and not c["done"] and not _busy:
			root.create_tween().tween_property(root, "scale", Vector2(1.06, 1.06), 0.1))
	btn.mouse_exited.connect(func() -> void:
		if not c["done"]:
			root.create_tween().tween_property(root, "scale", Vector2.ONE, 0.1))
	return c

## Perlihatkan semua kartu sebentar, lalu tutup. Mulai setelah narator selesai.
func _begin(preview: float) -> void:
	await get_tree().process_frame
	while is_inside_tree() and is_instance_valid(_nlock):
		await get_tree().create_timer(0.1).timeout
	if not is_inside_tree():
		return
	for c in _cards:
		_show(c, true, false)
	_peek_btn.disabled = true
	var left := int(ceil(preview))
	var bar_bg := UI.panel(layer, Color(1, 1, 1, 0.7), 330, 155, 620, 7, 3)
	var bar_fill := UI.panel(layer, Color("ff8a00"), 330, 155, 620, 7, 3)
	bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_fill.create_tween().tween_property(bar_fill, "size:x", 0.0, float(left))
	while left > 0 and is_inside_tree():
		_info.text = "Ingat-ingat letaknya!  %d" % left
		_info.add_theme_color_override("font_color", Color("e8590c"))
		_info.pivot_offset = _info.size / 2.0
		_info.scale = Vector2(1.08, 1.08)
		_info.create_tween().tween_property(_info, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		await get_tree().create_timer(1.0).timeout
		left -= 1
	if not is_inside_tree():
		return
	bar_bg.queue_free()
	bar_fill.queue_free()
	for c in _cards:
		_flip(c, false)
	_info.text = "Sekarang cari pasangannya!"
	_info.add_theme_color_override("font_color", Color("3b2a6b"))
	_busy = false
	_peek_btn.disabled = _peeks <= 0

## Intip semua kartu sebentar (1 kali per babak).
func _peek() -> void:
	if _busy or locked or _peeks <= 0:
		return
	_peeks -= 1
	_peek_btn.disabled = true
	_busy = true
	var closed: Array = []
	for c in _cards:
		if not c["done"] and not c["up"]:
			closed.append(c)
			_flip(c, true)
	_info.text = "Ingat-ingat lagi!"
	await get_tree().create_timer(1.6).timeout
	if not is_inside_tree():
		return
	for c in closed:
		_flip(c, false)
	_info.text = "Sekarang cari pasangannya!"
	_busy = false

func _show(c: Dictionary, up: bool, _animate: bool) -> void:
	c["up"] = up
	(c["face"] as Control).visible = up
	(c["back"] as Control).visible = not up

func _flip(c: Dictionary, up: bool) -> void:
	var root: Control = c["root"]
	AudioManager.sfx("flip")
	var tw := root.create_tween()
	tw.tween_property(root, "scale:x", 0.0, 0.09)
	tw.tween_callback(_show.bind(c, up, false))
	tw.tween_property(root, "scale:x", 1.0, 0.09)

func _on_card(c: Dictionary) -> void:
	if _busy or locked or c["up"] or c["done"]:
		return
	_flip(c, true)
	_open.append(c)
	if _open.size() == 2:
		_busy = true
		_resolve()

func _resolve() -> void:
	await get_tree().create_timer(0.6).timeout
	if not is_inside_tree():
		return
	var a: Dictionary = _open[0]
	var b: Dictionary = _open[1]
	_open.clear()
	if a["pid"] == b["pid"]:
		_matched += 1
		_miss_streak = 0
		_count.text = "Pasangan %d/%d" % [_matched, _pairs]
		for c in [a, b]:
			c["done"] = true
			(c["mark"] as Control).visible = true
			var r: Control = c["root"]
			r.scale = Vector2(1.14, 1.14)
			r.create_tween().tween_property(r, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			var m := (r.position + r.size / 2.0) / UI.S
			UI.sparkle_burst(layer, m.x, m.y, 6)
		AudioManager.sfx("correct")   # suara benar + bintang saat pasangan ketemu
		AudioManager.sfx("star", 1.15)
		var pid: String = a["pid"]
		var shown: String = str(a["text"]) if str(a["text"]) != "" else str(b["text"])
		_word_popup(shown, GameData.word_color(shown) if str(a["word"]) != "" else Color("4b2e83"))
		if VoiceManager.first_time("mem_match"):
			VoiceManager.narrate(["MG13"], "Wah, kamu menemukan pasangannya!")
		elif SAY.has(pid) and VoiceManager.has_voice(SAY[pid]):
			VoiceManager.play_voice(SAY[pid])
		_busy = false
		if _matched >= _pairs:
			_round_done()
	else:
		_mism += 1
		_miss_streak += 1
		_streak = 0
		AudioManager.sfx("wrong")   # suara salah saat dua kartu tidak sama
		for c in [a, b]:
			UI.shake(c["root"])
			(c["root"] as Control).modulate = Color(1.0, 0.78, 0.78)
		VoiceManager.narrate_once("mem_miss", ["MG14"], "Hmm, belum sama. Ingat-ingat letaknya, ya!")
		await get_tree().create_timer(0.7).timeout
		if not is_inside_tree():
			return
		for c in [a, b]:
			(c["root"] as Control).modulate = Color.WHITE
		_flip(a, false)
		_flip(b, false)
		await get_tree().create_timer(0.25).timeout
		_busy = false
		if _miss_streak >= 3:
			_hint()

## Bantuan lembut: setelah 3 salah beruntun, satu kartu yang pasangannya belum ketemu berkedip.
func _hint() -> void:
	_miss_streak = 0
	for c in _cards:
		if c["done"] or c["up"]:
			continue
		var r: Control = c["root"]
		var tw := r.create_tween()
		for i in 3:
			tw.tween_property(r, "modulate", Color(1.0, 0.95, 0.55), 0.18)
			tw.tween_property(r, "modulate", Color.WHITE, 0.18)
		_info.text = "Petunjuk: ada kartu yang berkedip!"
		return

## Kata pasangan muncul besar sebentar di tengah layar.
func _word_popup(text: String, col: Color) -> void:
	var l := UI.label(layer, text, 340, 300, 600, 110, 78, col, HORIZONTAL_ALIGNMENT_CENTER, true)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.pivot_offset = l.size / 2.0
	l.scale = Vector2(0.4, 0.4)
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.45)
	tw.tween_property(l, "modulate:a", 0.0, 0.3)
	tw.tween_callback(l.queue_free)

func _round_done() -> void:
	_tries = 0 if _mism <= _allow else 1   # terlalu banyak salah: babak ini tidak dihitung "percobaan pertama"
	round_correct("Hebat! Semua pasangan ketemu!", "")
