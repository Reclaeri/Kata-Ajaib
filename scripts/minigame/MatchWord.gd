extends MiniGameBase
## Pasangkan Kata gaya sambung kabel: tekan gambar, tarik tali ke kata yang tepat, lalu lepas.
## Cocok -> tali menempel dan menyala. Salah / dilepas di tempat kosong -> tali kembali ke gambar.
## Kesulitan (GameData.MATCH_LEVEL): kelas 1 = 2 papan x 3 pasangan, kelas 2 = 2 papan x 4 pasangan,
## kelas 3 = 3 papan x 4 pasangan. Kartu hanya berisi gambar, wajah tokoh, dan SATU frasa pendek (maks 4 kata).
## Semua ukuran konstanta memakai koordinat desain 1280x720 (dikali UI.S saat digambar).

const CARD_X := 60.0
const CARD_W := 500.0
const CARD_H := 116.0      # tinggi kartu untuk 4 pasangan (3 pasangan: lebih tinggi, lihat _pitch)
const WORD_X := 840.0
const WORD_W := 380.0
const WORD_H := 100.0
const SOCKET_R := 17.0     # jari-jari colokan
const DROP_PAD := 30.0     # area sambut di sekeliling kata, supaya mudah bagi jari kecil
const ROPE_N := 22          # jumlah titik tali: makin banyak makin lentur
const ROPE_SLACK := 1.12    # panjang tali = jarak x ini, jadi selalu sedikit kendur dan melengkung
const CABLE_COLORS := [Color("ff5a5f"), Color("2f9bff"), Color("ffc933"), Color("ff7bc0")]

var _matched := 0
var _cards: Array = []        # Panel gambar+kalimat (kiri)
var _words: Array = []        # Button kata (kanan)
var _links := {}              # indeks kartu -> indeks kata (hanya yang benar)
var _taken: Array = []        # kata yang sudah tersambung
var _drag := -1               # kartu yang sedang ditarik
var _drag_pos := Vector2.ZERO # posisi ujung tali (piksel)
var _hover := -1              # kata yang sedang disorot saat menarik
var _ret_card := -1           # kartu yang talinya sedang kembali
var _ret_pos := Vector2.ZERO
var _ret_tw: Tween
var _wire: Control
var _t := 0.0
var _hint: Label
var _ropes := {}              # indeks kartu -> {"p": titik tali, "o": titik sebelumnya} (simulasi verlet)
var _end_smooth := Vector2.ZERO   # ujung tali di jari, bergerak halus mengikuti jari

func _init() -> void:
	game_id = "match_word"
	game_title = "Pasangkan Kata"
	fb_rect = Rect2(390, 100, 500, 52)

## Setiap papan: satu situasi untuk tiap kata (4 pasangan).
func make_items() -> Array:
	var lv: Array = GameData.MATCH_LEVEL[cls()]
	var boards: Array = []
	for b in int(lv[0]):
		var board: Array = []
		var ids: Array = GameData.WORD_ORDER.duplicate()
		ids.shuffle()
		for id in ids.slice(0, int(lv[1])):
			var cands: Array = GameData.MINI.filter(func(x: Dictionary) -> bool: return x["a"] == GameData.label_of(id))
			board.append(cands.pick_random())
		boards.append(board)
	return boards

func build_round(board) -> void:
	_matched = 0
	_cards.clear()
	_words.clear()
	_links.clear()
	_taken.clear()
	_drag = -1
	_hover = -1
	_ret_card = -1
	_ropes.clear()
	UI.panel(layer, Color(1, 1, 1, 0.9), 300, 96, 700, 50, 25, Color("c9b6f5"), 3)
	_hint = UI.label(layer, "Tarik tali ke kata yang cocok!", 300, 96, 700, 50, 30, Color("3b2a6b"))
	var tw := create_tween()   # papan pertama: MG03; papan berikutnya: MG06
	tw.tween_interval(0.4)
	tw.tween_callback(VoiceManager.narrate.bind(["MG03"] if idx == 0 else ["MG06"]))
	var order: Array = board.duplicate()
	order.shuffle()
	var n := order.size()
	var ch := CARD_H if n >= 4 else 134.0
	var pitch := 128.0 if n >= 4 else 152.0
	var y0 := 160.0 if n >= 4 else 172.0
	for i in n:
		var it: Dictionary = order[i]
		var ans: String = it["a"]
		var c := UI.panel(layer, Color.WHITE, CARD_X, y0 + i * pitch, CARD_W, ch, 24, CABLE_COLORS[i], 5)
		c.pivot_offset = c.size / 2.0
		# wajah tokoh (sesuai suasana) + gambar benda + satu frasa pendek
		UI.icon(c, Assets.character(it["c"], GameData.WORD_POSE.get(ans, "idle")), 8, 6, 100, ch - 12)
		UI.icon(c, Assets.obj(it["obj"]), 112, ch / 2.0 - 44.0, 88, 88)
		UI.label(c, it["k"], 208, 4, CARD_W - 208.0 - 36.0, ch - 8.0, 32, Color("3b2a6b"), HORIZONTAL_ALIGNMENT_LEFT)
		c.set_meta("answer", ans)
		_cards.append(c)
	var labels: Array = board.map(func(x: Dictionary) -> String: return x["a"])
	labels.shuffle()
	for i in labels.size():
		var o: String = labels[i]
		var w := UI.button(layer, o, GameData.word_color(o), WORD_X, y0 + 10.0 + i * pitch, WORD_W, ch - 16.0 if n < 4 else WORD_H, 38)
		w.mouse_filter = Control.MOUSE_FILTER_IGNORE   # sasaran dideteksi dari posisi jari, bukan klik
		w.set_meta("answer", o)
		_words.append(w)
		_taken.append(false)
	# Lapisan tali + colokan digambar paling atas supaya tali melintas di atas kartu dan kata.
	_wire = Control.new()
	_wire.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wire.size = Vector2(UI.W, UI.H) * UI.S
	_wire.draw.connect(_draw_wires)
	layer.add_child(_wire)

## Teks umpan balik memakai baris yang sama dengan petunjuk, jadi petunjuk disembunyikan begitu ada umpan balik.
func feedback(text: String, good: bool) -> void:
	super.feedback(text, good)
	if _hint != null and is_instance_valid(_hint) and text != "":
		_hint.visible = false

func _process(delta: float) -> void:
	_t += delta
	if _wire != null and is_instance_valid(_wire):
		_update_ropes(minf(delta, 1.0 / 30.0))
		_wire.queue_redraw()   # colokan berdenyut pelan sebagai ajakan "tarik aku"

# ---------- Tali lentur (simulasi verlet) ----------
func _rope_new(a: Vector2, b: Vector2) -> Dictionary:
	var pts := PackedVector2Array()
	for k in ROPE_N:
		pts.append(a.lerp(b, float(k) / float(ROPE_N - 1)))
	return {"p": pts, "o": pts.duplicate()}

## Ujung tali yang bebas: jari (halus), sasaran kata yang disorot, atau posisi tarik-balik.
func _rope_end(i: int) -> Vector2:
	if _links.has(i):
		return _word_socket(_links[i])
	if _drag == i:
		return _word_socket(_hover) if _hover >= 0 else _end_smooth
	return _ret_pos

func _update_ropes(dt: float) -> void:
	if _drag >= 0:   # ujung di jari ikut jari dengan sedikit tertinggal, supaya gerakannya mengalir
		_end_smooth = _end_smooth.lerp(_drag_pos, 1.0 - exp(-26.0 * dt))
	for i in _ropes.keys():
		_rope_step(_ropes[i], _card_socket(i), _rope_end(i), dt)

func _rope_step(r: Dictionary, a: Vector2, b: Vector2, dt: float) -> void:
	var p: PackedVector2Array = r["p"]
	var o: PackedVector2Array = r["o"]
	var seg := maxf(a.distance_to(b) * ROPE_SLACK, 90.0 * UI.S) / float(ROPE_N - 1)
	var g := Vector2(0.0, 2000.0 * UI.S) * dt * dt
	for k in range(1, ROPE_N - 1):   # gerak titik dengan redaman kecil + gravitasi
		var v := (p[k] - o[k]) * 0.965
		o[k] = p[k]
		p[k] += v + g
	for _it in 14:   # tali tidak boleh memanjang melebihi panjang segmennya
		p[0] = a
		p[ROPE_N - 1] = b
		for k in ROPE_N - 1:
			var d := p[k + 1] - p[k]
			var dl := d.length()
			if dl > seg and dl > 0.0001:
				var corr := d * ((dl - seg) / dl)
				if k == 0:
					p[k + 1] -= corr
				elif k == ROPE_N - 2:
					p[k] += corr
				else:
					p[k] += corr * 0.5
					p[k + 1] -= corr * 0.5
	p[0] = a
	p[ROPE_N - 1] = b
	r["p"] = p
	r["o"] = o

## Titik tali dihaluskan (Catmull-Rom) supaya lengkungnya mulus, tanpa sudut patah.
func _smooth(p: PackedVector2Array, sub: int = 4) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := p.size()
	for k in n - 1:
		var p0 := p[maxi(k - 1, 0)]
		var p1 := p[k]
		var p2 := p[k + 1]
		var p3 := p[mini(k + 2, n - 1)]
		for j in sub:
			var t := float(j) / float(sub)
			out.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t * t + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t * t * t))
	out.append(p[n - 1])
	return out

# ---------- Posisi ----------
func _card_socket(i: int) -> Vector2:
	var c: Control = _cards[i]
	return c.position + Vector2(c.size.x, c.size.y / 2.0)

func _word_socket(j: int) -> Vector2:
	var w: Control = _words[j]
	return w.position + Vector2(0.0, w.size.y / 2.0)

func _card_at(p: Vector2) -> int:
	for i in _cards.size():
		var c: Control = _cards[i]
		if not _links.has(i) and Rect2(c.position, c.size).has_point(p):
			return i
	return -1

## Kata terdekat yang belum tersambung dan areanya mengenai posisi p (area diperluas DROP_PAD).
func _word_at(p: Vector2) -> int:
	var best := -1
	var best_d := INF
	for j in _words.size():
		if _taken[j]:
			continue
		var w: Control = _words[j]
		var r := Rect2(w.position, w.size).grow(DROP_PAD * UI.S)
		if r.has_point(p):
			var d := (w.position + w.size / 2.0).distance_to(p)
			if d < best_d:
				best_d = d
				best = j
	return best

# ---------- Input ----------
func _input(event: InputEvent) -> void:
	if locked or _wire == null or not is_instance_valid(_wire):
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var p := make_canvas_position_local(event.position)
		if event.pressed:
			_begin(p)
		else:
			_end(p)
	elif event is InputEventMouseMotion and _drag >= 0:
		if not (event.button_mask & MOUSE_BUTTON_MASK_LEFT):   # tombol terlepas di luar jendela / saat jeda
			_end(_drag_pos)
			return
		_drag_pos = make_canvas_position_local(event.position)
		_set_hover(_word_at(_drag_pos))

func _begin(p: Vector2) -> void:
	var i := _card_at(p)
	if i < 0:
		return
	_stop_retract()
	_drag = i
	_drag_pos = p
	_end_smooth = _card_socket(i)
	_ropes[i] = _rope_new(_card_socket(i), _card_socket(i) + Vector2(40.0, 10.0) * UI.S)
	AudioManager.sfx("pickup")
	var c: Control = _cards[i]
	c.create_tween().tween_property(c, "scale", Vector2(1.03, 1.03), 0.08)

func _end(p: Vector2) -> void:
	if _drag < 0:
		return
	var i := _drag
	_drag = -1
	var j := _word_at(p)
	_set_hover(-1)
	var c: Control = _cards[i]
	c.create_tween().tween_property(c, "scale", Vector2.ONE, 0.12)
	if j < 0:   # dilepas di tempat kosong: tali kembali tanpa dianggap salah
		AudioManager.sfx("drop")
		_retract(i, p)
	elif String(c.get_meta("answer")) == String(_words[j].get_meta("answer")):
		_connect(i, j)
	else:
		UI.shake(c)
		UI.shake(_words[j])
		_retract(i, p)
		round_wrong("Coba lagi, ya!")

func _set_hover(j: int) -> void:
	if j == _hover:
		return
	if _hover >= 0 and _hover < _words.size():
		var old: Control = _words[_hover]
		old.create_tween().tween_property(old, "scale", Vector2.ONE, 0.1)
	_hover = j
	if j >= 0:
		var w: Control = _words[j]
		w.create_tween().tween_property(w, "scale", Vector2(1.07, 1.07), 0.1)

func _connect(i: int, j: int) -> void:
	_links[i] = j
	_taken[j] = true
	AudioManager.sfx("correct")
	var c: Panel = _cards[i]
	var sb := c.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	sb.bg_color = Color("e4f8e9")
	c.add_theme_stylebox_override("panel", sb)
	var w: Control = _words[j]
	var tw := w.create_tween()
	tw.tween_property(w, "scale", Vector2(1.12, 1.12), 0.1)
	tw.tween_property(w, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var sp := _word_socket(j) / UI.S
	UI.sparkle_burst(layer, sp.x, sp.y, 6)
	_matched += 1
	feedback("Cocok!", true)
	if _matched == _cards.size() - 1 and _cards.size() >= 3:
		VoiceManager.narrate(["MG07"])   # tinggal satu pasangan lagi
	if _matched >= _cards.size():
		round_correct("Hebat! Semua cocok!")

func _retract(i: int, from: Vector2) -> void:
	_stop_retract()
	_ret_card = i
	_ret_pos = _end_smooth if _drag_pos == from else from
	_ret_tw = create_tween()
	_ret_tw.tween_property(self, "_ret_pos", _card_socket(i), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_ret_tw.tween_callback(func() -> void:
		_ropes.erase(i)
		_ret_card = -1)

func _stop_retract() -> void:
	if _ret_tw != null and _ret_tw.is_valid():
		_ret_tw.kill()
	if _ret_card >= 0 and not _links.has(_ret_card):
		_ropes.erase(_ret_card)
	_ret_card = -1

# ---------- Gambar ----------
func _draw_wires() -> void:
	var s := UI.S
	for i in _ropes:   # tali tersambung, sedang ditarik, atau sedang kembali
		_draw_rope(_ropes[i], CABLE_COLORS[i])
	if _drag >= 0:
		var end := _word_socket(_hover) if _hover >= 0 else _end_smooth   # menempel ke colokan kata saat disorot
		_wire.draw_circle(end, (SOCKET_R - 1.0) * s, Color.WHITE)
		_wire.draw_circle(end, (SOCKET_R - 4.0) * s, CABLE_COLORS[_drag])
	# colokan kartu (kiri)
	for i in _cards.size():
		var linked := _links.has(i)
		var pulse := 0.0 if (linked or _drag >= 0) else 0.14 * sin(_t * 4.0 + i * 0.9)
		var c := _card_socket(i)
		_wire.draw_circle(c, (SOCKET_R + 5.0 + pulse * 10.0) * s, Color(1, 1, 1, 0.95))
		_wire.draw_circle(c, (SOCKET_R + pulse * 10.0) * s, CABLE_COLORS[i])
		_wire.draw_circle(c + Vector2(-4, -5) * s, 5.0 * s, Color(1, 1, 1, 0.55))
	# colokan kata (kanan)
	for j in _words.size():
		var wc := _word_socket(j)
		var col := Color("d9d9e6")
		for i in _links:
			if _links[i] == j:
				col = CABLE_COLORS[i]
		if j == _hover:
			_wire.draw_circle(wc, (SOCKET_R + 11.0) * s, Color(1, 0.95, 0.45, 0.85))
		_wire.draw_circle(wc, (SOCKET_R + 5.0) * s, Color.WHITE)
		_wire.draw_circle(wc, SOCKET_R * s, col)

## Tali: garis tepi gelap, isi berwarna, kilau tipis di atasnya. Titiknya dihaluskan agar mulus.
func _draw_rope(r: Dictionary, col: Color) -> void:
	var s := UI.S
	var pts := _smooth(r["p"])
	_wire.draw_polyline(pts, col.darkened(0.45), 21.0 * s, true)
	_wire.draw_polyline(pts, col, 13.0 * s, true)
	var hi := PackedVector2Array()
	for p in pts:
		hi.append(p + Vector2(0, -3.0 * s))
	_wire.draw_polyline(hi, Color(1, 1, 1, 0.32), 4.0 * s, true)
